-- Optimistic original-value validation plus project-row locking for approval.
DELIMITER $$
CREATE PROCEDURE sp_submit_change(IN p_project INT,IN p_actor INT,IN p_kind VARCHAR(30),IN p_value TEXT,IN p_reason TEXT)
BEGIN
 DECLARE v_status VARCHAR(30); DECLARE v_teacher INT; DECLARE v_old TEXT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT research_project_project_status,teacher_profile_teacher_id,CASE p_kind WHEN 'name' THEN research_project_project_name WHEN 'objective' THEN research_project_objective WHEN 'end_date' THEN CAST(research_project_end_date AS CHAR) END INTO v_status,v_teacher,v_old FROM research_project WHERE research_project_project_id=p_project FOR UPDATE;
 CALL sp_require_owner(p_project,p_actor);
 IF v_status<>'executing' OR v_old IS NULL OR p_value IS NULL OR TRIM(p_value)='' OR p_reason IS NULL OR TRIM(p_reason)='' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid change request'; END IF;
 IF BINARY v_old=BINARY p_value THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Change must differ'; END IF;
 INSERT INTO change_request(research_project_project_id,teacher_profile_teacher_id,change_request_change_type,change_request_old_value,change_request_proposed_value,change_request_reason,change_request_submitted_at,change_request_change_status) VALUES(p_project,v_teacher,p_kind,v_old,p_value,p_reason,NOW(),'pending');
 COMMIT;
END$$
CREATE PROCEDURE sp_decide_change(IN p_id INT,IN p_actor INT,IN p_accept BOOLEAN,IN p_comment TEXT)
BEGIN
 DECLARE v_project INT DEFAULT NULL; DECLARE v_status,v_pending,v_kind VARCHAR(30); DECLARE v_old,v_new,v_current TEXT; DECLARE v_date,v_start DATE;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION; CALL sp_require_admin(p_actor);
 SELECT research_project_project_id INTO v_project FROM change_request WHERE change_request_change_id=p_id;
 SELECT research_project_project_status,research_project_start_date INTO v_status,v_start FROM research_project WHERE research_project_project_id=v_project FOR UPDATE;
 SELECT change_request_change_status,change_request_change_type,change_request_old_value,change_request_proposed_value INTO v_pending,v_kind,v_old,v_new FROM change_request WHERE change_request_change_id=p_id FOR UPDATE;
 IF v_project IS NULL OR v_status<>'executing' OR v_pending<>'pending' OR p_accept IS NULL OR p_accept NOT IN (0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending change required'; END IF;
 IF p_accept THEN
 SELECT CASE v_kind WHEN 'name' THEN research_project_project_name WHEN 'objective' THEN research_project_objective WHEN 'end_date' THEN CAST(research_project_end_date AS CHAR) END INTO v_current FROM research_project WHERE research_project_project_id=v_project;
 IF v_current IS NULL OR BINARY v_current<>BINARY v_old THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stale original value'; END IF;
 CASE v_kind
 WHEN 'name' THEN
 IF CHAR_LENGTH(v_new)>200 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Name too long'; END IF;
 UPDATE research_project SET research_project_project_name=v_new WHERE research_project_project_id=v_project;
 WHEN 'objective' THEN UPDATE research_project SET research_project_objective=v_new WHERE research_project_project_id=v_project;
 WHEN 'end_date' THEN
 IF v_new NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid date format'; END IF;
 SET v_date=CAST(v_new AS DATE);
 IF v_date IS NULL OR v_date<v_start OR EXISTS(SELECT 1 FROM research_phase WHERE research_project_project_id=v_project AND research_phase_planned_end>v_date) OR EXISTS(SELECT 1 FROM milestone m JOIN research_phase p USING(research_phase_phase_id) WHERE p.research_project_project_id=v_project AND m.milestone_due_date>v_date) OR EXISTS(SELECT 1 FROM research_task t JOIN milestone m USING(milestone_milestone_id) JOIN research_phase p USING(research_phase_phase_id) WHERE p.research_project_project_id=v_project AND t.research_task_due_date>v_date) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Date conflicts with research plan'; END IF;
 UPDATE research_project SET research_project_end_date=v_date WHERE research_project_project_id=v_project;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown change type'; END CASE;
 END IF;
 UPDATE change_request SET change_request_change_status=IF(p_accept,'approved','rejected'),user_account_user_id=p_actor,change_request_reviewed_at=NOW(),change_request_review_comment=p_comment WHERE change_request_change_id=p_id;
 COMMIT;
END$$
DELIMITER ;
