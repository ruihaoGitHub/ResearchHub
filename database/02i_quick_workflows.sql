-- V0.8: compact workflows. Each procedure owns exactly one transaction.
DELIMITER $$
CREATE PROCEDURE sp_create_project_quick(IN p_actor INT,IN p_name VARCHAR(200),IN p_goal TEXT,IN p_start DATE,IN p_end DATE,IN p_submit TINYINT)
BEGIN
 DECLARE v_teacher,v_id INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET @ieee_actor=NULL,@ieee_reason=NULL; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT t.teacher_profile_teacher_id INTO v_teacher FROM teacher_profile t JOIN user_account u USING(user_account_user_id)
 WHERE u.user_account_user_id=p_actor AND u.user_account_system_role='teacher' AND u.user_account_account_status='active';
 IF v_teacher IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Teacher required'; END IF;
 IF p_name IS NULL OR TRIM(p_name)='' OR p_goal IS NULL OR TRIM(p_goal)='' OR p_start IS NULL OR p_end IS NULL OR p_end<p_start OR p_submit IS NULL OR p_submit NOT IN (0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid project or submission'; END IF;
 INSERT INTO research_project(teacher_profile_teacher_id,research_project_project_no,research_project_project_name,research_project_objective,research_project_start_date,research_project_end_date,research_project_project_status,research_project_created_at)
 VALUES(v_teacher,CONCAT('R-',LEFT(REPLACE(UUID(),'-',''),24)),p_name,p_goal,p_start,p_end,'draft',NOW());
 SET v_id=LAST_INSERT_ID();
 INSERT INTO project_member(research_project_project_id,user_account_user_id,project_member_member_role,project_member_joined_at,project_member_join_source) VALUES(v_id,p_actor,'leader',NOW(),'direct');
 INSERT INTO project_status_history(research_project_project_id,user_account_user_id,project_status_history_old_status,project_status_history_new_status,project_status_history_changed_at,project_status_history_reason) VALUES(v_id,p_actor,NULL,'draft',NOW(),'created');
 IF p_submit=1 THEN
  INSERT INTO project_proposal(research_project_project_id,teacher_profile_teacher_id,project_proposal_version_no,project_proposal_title_snapshot,project_proposal_objective_snapshot,project_proposal_start_snapshot,project_proposal_end_snapshot,project_proposal_materials,project_proposal_submitted_at,project_proposal_review_status)
  VALUES(v_id,v_teacher,1,p_name,p_goal,p_start,p_end,p_goal,NOW(),'pending');
  SET @ieee_actor=p_actor,@ieee_reason='proposal submitted';
  UPDATE research_project SET research_project_project_status='submitted' WHERE research_project_project_id=v_id;
  SET @ieee_actor=NULL,@ieee_reason=NULL;
 END IF;
 COMMIT;
 SELECT v_id AS project_id;
END$$

CREATE PROCEDURE sp_publish_recruitment(IN p_project INT,IN p_actor INT,IN p_description TEXT,IN p_capacity INT,IN p_end DATETIME)
BEGIN
 DECLARE v_status VARCHAR(30) DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET @ieee_actor=NULL,@ieee_reason=NULL; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT research_project_project_status INTO v_status FROM research_project WHERE research_project_project_id=p_project FOR UPDATE;
 CALL sp_require_owner(p_project,p_actor);
 IF v_status IS NULL OR v_status NOT IN ('approved','recruiting') OR p_description IS NULL OR TRIM(p_description)='' OR p_capacity IS NULL OR p_capacity<1 OR p_end IS NULL OR p_end<=NOW() THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid recruitment details'; END IF;
 IF EXISTS(SELECT 1 FROM recruitment WHERE research_project_project_id=p_project AND recruitment_recruitment_status='open' AND recruitment_description=p_description AND recruitment_capacity=p_capacity AND recruitment_closes_at=p_end) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Recruitment already published'; END IF;
 INSERT INTO recruitment(research_project_project_id,recruitment_description,recruitment_capacity,recruitment_opens_at,recruitment_closes_at,recruitment_recruitment_status) VALUES(p_project,p_description,p_capacity,NOW(),p_end,'open');
 IF v_status='approved' THEN
  SET @ieee_actor=p_actor,@ieee_reason='recruitment published';
  UPDATE research_project SET research_project_project_status='recruiting' WHERE research_project_project_id=p_project;
  SET @ieee_actor=NULL,@ieee_reason=NULL;
 END IF;
 COMMIT;
END$$

CREATE PROCEDURE sp_register_and_claim(IN p_project INT,IN p_actor INT,IN p_type VARCHAR(30),IN p_title VARCHAR(255),IN p_identifier VARCHAR(255),IN p_url VARCHAR(500),IN p_contribution VARCHAR(80),IN p_order INT)
BEGIN
 DECLARE v_member,v_output INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 CALL sp_lock_execution(p_project); CALL sp_require_member(p_project,p_actor,v_member);
 IF p_type IS NULL OR p_type NOT IN ('paper','code','patent','report') OR p_title IS NULL OR TRIM(p_title)='' OR p_contribution IS NULL OR TRIM(p_contribution)='' OR (p_order IS NOT NULL AND p_order<1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid output or contribution'; END IF;
 -- Repeated quick submission should not create another copy. Use the existing-output claim workflow.
 IF EXISTS(SELECT 1 FROM research_output WHERE research_project_project_id=p_project AND ((research_output_output_type=p_type AND research_output_title=p_title) OR (p_identifier IS NOT NULL AND TRIM(p_identifier)<>'' AND research_output_external_identifier=p_identifier))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Output already registered'; END IF;
 INSERT INTO research_output(research_project_project_id,project_member_member_id,research_output_output_type,research_output_title,research_output_external_identifier,research_output_resource_url,research_output_registered_at)
 VALUES(p_project,v_member,p_type,p_title,p_identifier,p_url,NOW());
 SET v_output=LAST_INSERT_ID();
 INSERT INTO output_claim(research_output_output_id,project_member_member_id,output_claim_contribution_type,output_claim_author_order,output_claim_claim_status,output_claim_claimed_at)
 VALUES(v_output,v_member,p_contribution,p_order,'pending',NOW());
 COMMIT;
END$$
DELIMITER ;

-- Read model: personal claim status, including pending/rejected attempts.
CREATE VIEW v_student_output_claim_status AS
SELECT m.user_account_user_id student_id,p.research_project_project_id project_id,p.research_project_project_name project_name,
 o.research_output_output_id output_id,o.research_output_title title,c.output_claim_claim_id claim_id,
 c.output_claim_contribution_type contribution,c.output_claim_author_order author_order,c.output_claim_claim_status status,
 c.output_claim_claimed_at claimed_at,c.output_claim_review_comment comment
FROM output_claim c JOIN research_output o USING(research_output_output_id)
JOIN project_member m ON m.project_member_member_id=c.project_member_member_id AND m.research_project_project_id=o.research_project_project_id
JOIN user_account u ON u.user_account_user_id=m.user_account_user_id AND u.user_account_system_role='student'
JOIN research_project p ON p.research_project_project_id=o.research_project_project_id;
