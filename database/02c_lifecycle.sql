-- Run after 02b_budget.sql. Actor IDs must come from authenticated backend.
-- All project writes must use the same project row lock; procedures own their transactions.
DELIMITER $$
CREATE PROCEDURE sp_require_admin(IN p_actor INT)
BEGIN
 IF NOT EXISTS(SELECT 1 FROM user_account WHERE user_account_user_id=p_actor AND user_account_system_role='admin' AND user_account_account_status='active') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Admin required'; END IF;
END$$
CREATE PROCEDURE sp_require_owner(IN p_project INT, IN p_actor INT)
BEGIN
 IF NOT EXISTS(SELECT 1 FROM research_project p JOIN teacher_profile t USING(teacher_profile_teacher_id) JOIN user_account u USING(user_account_user_id) JOIN project_member m ON m.research_project_project_id=p.research_project_project_id AND m.user_account_user_id=u.user_account_user_id AND m.project_member_left_at IS NULL AND m.project_member_member_role='leader' WHERE p.research_project_project_id=p_project AND u.user_account_user_id=p_actor AND u.user_account_system_role='teacher' AND u.user_account_account_status='active') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Active project owner required'; END IF;
END$$
CREATE TRIGGER trg_project_transition BEFORE UPDATE ON research_project FOR EACH ROW
BEGIN
 IF OLD.research_project_project_status <> NEW.research_project_project_status THEN
 IF @ieee_actor IS NULL OR NOT EXISTS(SELECT 1 FROM user_account WHERE user_account_user_id=@ieee_actor AND user_account_account_status='active') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Status change requires actor'; END IF;
 IF NOT ((OLD.research_project_project_status='draft' AND NEW.research_project_project_status='submitted') OR (OLD.research_project_project_status='submitted' AND NEW.research_project_project_status IN ('draft','approved')) OR (OLD.research_project_project_status='approved' AND NEW.research_project_project_status='recruiting') OR (OLD.research_project_project_status='recruiting' AND NEW.research_project_project_status='executing') OR (OLD.research_project_project_status='executing' AND NEW.research_project_project_status='closing') OR (OLD.research_project_project_status='closing' AND NEW.research_project_project_status IN ('executing','closed'))) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Illegal project transition'; END IF;
 END IF;
END$$
CREATE TRIGGER trg_project_history AFTER UPDATE ON research_project FOR EACH ROW
BEGIN
 IF OLD.research_project_project_status <> NEW.research_project_project_status THEN
 INSERT INTO project_status_history(research_project_project_id,user_account_user_id,project_status_history_old_status,project_status_history_new_status,project_status_history_changed_at,project_status_history_reason) VALUES(NEW.research_project_project_id,@ieee_actor,OLD.research_project_project_status,NEW.research_project_project_status,NOW(),@ieee_reason);
 END IF;
END$$
CREATE PROCEDURE sp_create_project(IN p_actor INT,IN p_no VARCHAR(30),IN p_name VARCHAR(200),IN p_goal TEXT,IN p_start DATE,IN p_end DATE)
BEGIN
 DECLARE v_teacher,v_id INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT t.teacher_profile_teacher_id INTO v_teacher FROM teacher_profile t JOIN user_account u USING(user_account_user_id) WHERE u.user_account_user_id=p_actor AND u.user_account_system_role='teacher' AND u.user_account_account_status='active';
 IF v_teacher IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Teacher required'; END IF;
 INSERT INTO research_project(teacher_profile_teacher_id,research_project_project_no,research_project_project_name,research_project_objective,research_project_start_date,research_project_end_date,research_project_project_status,research_project_created_at) VALUES(v_teacher,p_no,p_name,p_goal,p_start,p_end,'draft',NOW());
 SET v_id=LAST_INSERT_ID();
 INSERT INTO project_member(research_project_project_id,user_account_user_id,project_member_member_role,project_member_joined_at,project_member_join_source) VALUES(v_id,p_actor,'leader',NOW(),'direct');
 INSERT INTO project_status_history(research_project_project_id,user_account_user_id,project_status_history_old_status,project_status_history_new_status,project_status_history_changed_at,project_status_history_reason) VALUES(v_id,p_actor,NULL,'draft',NOW(),'created');
 COMMIT;
 SELECT v_id AS project_id;
END$$
CREATE PROCEDURE sp_submit_proposal(IN p_project INT,IN p_actor INT,IN p_materials TEXT)
BEGIN
 DECLARE v_status VARCHAR(30); DECLARE v_version INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET @ieee_actor=NULL,@ieee_reason=NULL; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT research_project_project_status INTO v_status FROM research_project WHERE research_project_project_id=p_project FOR UPDATE;
 CALL sp_require_owner(p_project,p_actor);
 IF v_status<>'draft' OR p_materials IS NULL OR TRIM(p_materials)='' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Draft and materials required'; END IF;
 SELECT COALESCE(MAX(project_proposal_version_no),0)+1 INTO v_version FROM project_proposal WHERE research_project_project_id=p_project;
 INSERT INTO project_proposal(research_project_project_id,teacher_profile_teacher_id,project_proposal_version_no,project_proposal_title_snapshot,project_proposal_objective_snapshot,project_proposal_start_snapshot,project_proposal_end_snapshot,project_proposal_materials,project_proposal_submitted_at,project_proposal_review_status)
 SELECT research_project_project_id,teacher_profile_teacher_id,v_version,research_project_project_name,research_project_objective,research_project_start_date,research_project_end_date,p_materials,NOW(),'pending' FROM research_project WHERE research_project_project_id=p_project;
 SET @ieee_actor=p_actor,@ieee_reason='proposal submitted';
 UPDATE research_project SET research_project_project_status='submitted' WHERE research_project_project_id=p_project;
 SET @ieee_actor=NULL,@ieee_reason=NULL;
 COMMIT;
END$$
CREATE PROCEDURE sp_decide_proposal(IN p_id INT,IN p_actor INT,IN p_accept BOOLEAN,IN p_comment TEXT)
BEGIN
 DECLARE v_project INT DEFAULT NULL; DECLARE v_status,v_pending VARCHAR(30);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET @ieee_actor=NULL,@ieee_reason=NULL; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION; CALL sp_require_admin(p_actor);
 SELECT research_project_project_id INTO v_project FROM project_proposal WHERE project_proposal_proposal_id=p_id;
 SELECT research_project_project_status INTO v_status FROM research_project WHERE research_project_project_id=v_project FOR UPDATE;
 SELECT project_proposal_review_status INTO v_pending FROM project_proposal WHERE project_proposal_proposal_id=p_id FOR UPDATE;
 IF v_project IS NULL OR v_status<>'submitted' OR v_pending<>'pending' OR p_accept IS NULL OR p_accept NOT IN (0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending proposal required'; END IF;
 UPDATE project_proposal SET project_proposal_review_status=IF(p_accept,'approved','rejected'),user_account_user_id=p_actor,project_proposal_reviewed_at=NOW(),project_proposal_review_comment=p_comment WHERE project_proposal_proposal_id=p_id;
 SET @ieee_actor=p_actor,@ieee_reason=p_comment;
 UPDATE research_project SET research_project_project_status=IF(p_accept,'approved','draft') WHERE research_project_project_id=v_project;
 SET @ieee_actor=NULL,@ieee_reason=NULL; COMMIT;
END$$
CREATE PROCEDURE sp_advance_project(IN p_project INT,IN p_actor INT,IN p_target VARCHAR(30))
BEGIN
 DECLARE v_status VARCHAR(30);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET @ieee_actor=NULL,@ieee_reason=NULL; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT research_project_project_status INTO v_status FROM research_project WHERE research_project_project_id=p_project FOR UPDATE;
 CALL sp_require_owner(p_project,p_actor);
 IF p_target IS NULL OR NOT ((v_status='approved' AND p_target='recruiting') OR (v_status='recruiting' AND p_target='executing')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid owner transition'; END IF;
 IF p_target='executing' THEN UPDATE recruitment SET recruitment_recruitment_status='closed' WHERE research_project_project_id=p_project AND recruitment_recruitment_status='open'; END IF;
 SET @ieee_actor=p_actor,@ieee_reason='owner advances project';
 UPDATE research_project SET research_project_project_status=p_target WHERE research_project_project_id=p_project;
 SET @ieee_actor=NULL,@ieee_reason=NULL; COMMIT;
END$$
-- The same readiness view drives the UI and transaction-level validation.
CREATE VIEW v_project_closure_readiness AS
SELECT p.research_project_project_id project_id,
 EXISTS(SELECT 1 FROM project_review r WHERE r.research_project_project_id=p.research_project_project_id AND r.project_review_review_type='midterm' AND r.project_review_review_status='approved') midterm_passed,
 (SELECT COUNT(*) FROM research_phase f WHERE f.research_project_project_id=p.research_project_project_id AND f.research_phase_phase_status<>'completed') open_phases,
 (SELECT COUNT(*) FROM milestone m JOIN research_phase f USING(research_phase_phase_id) WHERE f.research_project_project_id=p.research_project_project_id AND m.milestone_milestone_status<>'completed') open_milestones,
 (SELECT COUNT(*) FROM research_task t JOIN milestone m USING(milestone_milestone_id) JOIN research_phase f USING(research_phase_phase_id) WHERE f.research_project_project_id=p.research_project_project_id AND t.research_task_task_status<>'completed') open_tasks,
 (SELECT COUNT(*) FROM output_claim c JOIN research_output o USING(research_output_output_id) WHERE o.research_project_project_id=p.research_project_project_id AND c.output_claim_claim_status='pending') pending_claims,
 (SELECT COUNT(*) FROM change_request c WHERE c.research_project_project_id=p.research_project_project_id AND c.change_request_change_status='pending') pending_changes,
 (SELECT COUNT(*) FROM reimbursement r WHERE r.research_project_project_id=p.research_project_project_id AND r.reimbursement_reimbursement_status IN ('pending','approved','draft')) pending_expenses
FROM research_project p$$
CREATE PROCEDURE sp_check_closure(IN p_project INT)
BEGIN
 DECLARE v_midterm,v_work,v_claims,v_other INT DEFAULT NULL;
 SELECT midterm_passed,open_phases+open_milestones+open_tasks,pending_claims,pending_changes+pending_expenses
 INTO v_midterm,v_work,v_claims,v_other FROM v_project_closure_readiness WHERE project_id=p_project;
 IF v_midterm IS NULL OR v_midterm=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Approved midterm required'; END IF;
 IF v_work>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unfinished research work'; END IF;
 IF v_claims>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending output claims'; END IF;
 IF v_other>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unresolved change or reimbursement'; END IF;
END$$
CREATE PROCEDURE sp_submit_review(IN p_project INT,IN p_actor INT,IN p_kind VARCHAR(20),IN p_materials TEXT)
BEGIN
 DECLARE v_status VARCHAR(30); DECLARE v_teacher INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET @ieee_actor=NULL,@ieee_reason=NULL; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT research_project_project_status,teacher_profile_teacher_id INTO v_status,v_teacher FROM research_project WHERE research_project_project_id=p_project FOR UPDATE;
 CALL sp_require_owner(p_project,p_actor);
 IF v_status<>'executing' OR p_kind IS NULL OR p_kind NOT IN ('midterm','final') OR p_materials IS NULL OR TRIM(p_materials)='' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Executing project and review materials required'; END IF;
 IF EXISTS(SELECT 1 FROM project_review WHERE research_project_project_id=p_project AND project_review_review_type=p_kind AND project_review_review_status IN ('pending','approved')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Review already pending or approved'; END IF;
 IF p_kind='final' THEN CALL sp_check_closure(p_project); END IF;
 INSERT INTO project_review(research_project_project_id,teacher_profile_teacher_id,project_review_review_type,project_review_materials,project_review_submitted_at,project_review_review_status) VALUES(p_project,v_teacher,p_kind,p_materials,NOW(),'pending');
 IF p_kind='final' THEN SET @ieee_actor=p_actor,@ieee_reason='final review submitted'; UPDATE research_project SET research_project_project_status='closing' WHERE research_project_project_id=p_project; END IF;
 SET @ieee_actor=NULL,@ieee_reason=NULL; COMMIT;
END$$
CREATE PROCEDURE sp_decide_review(IN p_id INT,IN p_actor INT,IN p_accept BOOLEAN,IN p_comment TEXT)
BEGIN
 DECLARE v_project INT DEFAULT NULL; DECLARE v_status,v_pending,v_kind VARCHAR(30);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET @ieee_actor=NULL,@ieee_reason=NULL; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION; CALL sp_require_admin(p_actor);
 SELECT research_project_project_id INTO v_project FROM project_review WHERE project_review_review_id=p_id;
 SELECT research_project_project_status INTO v_status FROM research_project WHERE research_project_project_id=v_project FOR UPDATE;
 SELECT project_review_review_status,project_review_review_type INTO v_pending,v_kind FROM project_review WHERE project_review_review_id=p_id FOR UPDATE;
 IF v_project IS NULL OR v_pending<>'pending' OR p_accept IS NULL OR p_accept NOT IN (0,1) OR NOT ((v_kind='midterm' AND v_status='executing') OR (v_kind='final' AND v_status='closing')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending review required'; END IF;
 IF v_kind='final' AND p_accept THEN CALL sp_check_closure(v_project); END IF;
 UPDATE project_review SET project_review_review_status=IF(p_accept,'approved','rejected'),user_account_user_id=p_actor,project_review_reviewed_at=NOW(),project_review_review_comment=p_comment WHERE project_review_review_id=p_id;
 IF v_kind='final' THEN SET @ieee_actor=p_actor,@ieee_reason=p_comment; UPDATE research_project SET research_project_project_status=IF(p_accept,'closed','executing') WHERE research_project_project_id=v_project; END IF;
 SET @ieee_actor=NULL,@ieee_reason=NULL; COMMIT;
END$$
DELIMITER ;
