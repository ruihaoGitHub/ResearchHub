-- Execution operations. A project row lock serializes each workflow against closure.
DELIMITER $$
CREATE PROCEDURE sp_lock_execution(IN p_project INT)
BEGIN
 DECLARE v_status VARCHAR(30) DEFAULT NULL;
 SELECT research_project_project_status INTO v_status FROM research_project WHERE research_project_project_id=p_project FOR UPDATE;
 IF v_status IS NULL OR v_status<>'executing' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Executing project required'; END IF;
END$$
CREATE PROCEDURE sp_require_member(IN p_project INT,IN p_actor INT,OUT p_member INT)
BEGIN
 SET p_member=NULL;
 SELECT m.project_member_member_id INTO p_member FROM project_member m JOIN user_account u USING(user_account_user_id) WHERE m.research_project_project_id=p_project AND m.user_account_user_id=p_actor AND m.project_member_left_at IS NULL AND u.user_account_account_status='active';
 IF p_member IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Active member required'; END IF;
END$$
CREATE PROCEDURE sp_log_progress(IN p_assignment INT,IN p_actor INT,IN p_percent INT,IN p_note TEXT)
BEGIN
 DECLARE v_project,v_member,v_assignee INT DEFAULT NULL; DECLARE v_task_status VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT p.research_project_project_id INTO v_project FROM task_assignment a JOIN research_task t USING(research_task_task_id) JOIN milestone m USING(milestone_milestone_id) JOIN research_phase p USING(research_phase_phase_id) WHERE a.task_assignment_assignment_id=p_assignment;
 CALL sp_lock_execution(v_project); CALL sp_require_member(v_project,p_actor,v_member);
 SELECT a.project_member_member_id,t.research_task_task_status INTO v_assignee,v_task_status FROM task_assignment a JOIN research_task t USING(research_task_task_id) WHERE a.task_assignment_assignment_id=p_assignment AND a.task_assignment_ended_at IS NULL FOR UPDATE;
 IF v_assignee IS NULL OR v_assignee<>v_member OR v_task_status='completed' OR p_percent IS NULL OR p_percent NOT BETWEEN 0 AND 100 OR p_note IS NULL OR TRIM(p_note)='' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid progress or assignment'; END IF;
 INSERT INTO progress_log(task_assignment_assignment_id,progress_log_progress_percent,progress_log_progress_note,progress_log_logged_at) VALUES(p_assignment,p_percent,p_note,NOW()); COMMIT;
END$$
CREATE PROCEDURE sp_complete_work(IN p_kind VARCHAR(20),IN p_id INT,IN p_actor INT)
BEGIN
 DECLARE v_project INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 CASE p_kind
 WHEN 'task' THEN SELECT p.research_project_project_id INTO v_project FROM research_task t JOIN milestone m USING(milestone_milestone_id) JOIN research_phase p USING(research_phase_phase_id) WHERE t.research_task_task_id=p_id;
 WHEN 'milestone' THEN SELECT p.research_project_project_id INTO v_project FROM milestone m JOIN research_phase p USING(research_phase_phase_id) WHERE m.milestone_milestone_id=p_id;
 WHEN 'phase' THEN SELECT research_project_project_id INTO v_project FROM research_phase WHERE research_phase_phase_id=p_id;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid work kind'; END CASE;
 CALL sp_lock_execution(v_project); CALL sp_require_owner(v_project,p_actor);
 CASE p_kind
 WHEN 'task' THEN
 IF NOT EXISTS(SELECT 1 FROM v_task_progress WHERE task_id=p_id AND active_assignments>0 AND progress_percent=100) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='All active assignments must reach 100'; END IF;
 UPDATE research_task SET research_task_task_status='completed',research_task_completed_at=NOW() WHERE research_task_task_id=p_id AND research_task_task_status<>'completed';
 WHEN 'milestone' THEN
 IF EXISTS(SELECT 1 FROM research_task WHERE milestone_milestone_id=p_id AND research_task_task_status<>'completed') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Milestone requires completed tasks'; END IF;
 UPDATE milestone SET milestone_milestone_status='completed',milestone_completed_at=NOW() WHERE milestone_milestone_id=p_id AND milestone_milestone_status<>'completed';
 WHEN 'phase' THEN
 IF EXISTS(SELECT 1 FROM milestone WHERE research_phase_phase_id=p_id AND milestone_milestone_status<>'completed') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phase requires completed milestones'; END IF;
 UPDATE research_phase SET research_phase_phase_status='completed' WHERE research_phase_phase_id=p_id AND research_phase_phase_status<>'completed';
 END CASE;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Work already completed'; END IF;
 COMMIT;
END$$
CREATE PROCEDURE sp_register_output(IN p_project INT,IN p_actor INT,IN p_type VARCHAR(30),IN p_title VARCHAR(255),IN p_identifier VARCHAR(255),IN p_url VARCHAR(500))
BEGIN
 DECLARE v_member INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION; CALL sp_lock_execution(p_project); CALL sp_require_member(p_project,p_actor,v_member);
 IF p_type IS NULL OR p_title IS NULL OR TRIM(p_type)='' OR TRIM(p_title)='' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Output type and title required'; END IF;
 INSERT INTO research_output(research_project_project_id,project_member_member_id,research_output_output_type,research_output_title,research_output_external_identifier,research_output_resource_url,research_output_registered_at) VALUES(p_project,v_member,p_type,p_title,p_identifier,p_url,NOW()); COMMIT;
END$$
CREATE PROCEDURE sp_claim_output(IN p_output INT,IN p_actor INT,IN p_contribution VARCHAR(80),IN p_order INT)
BEGIN
 DECLARE v_project,v_member INT DEFAULT NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT research_project_project_id INTO v_project FROM research_output WHERE research_output_output_id=p_output;
 CALL sp_lock_execution(v_project); CALL sp_require_member(v_project,p_actor,v_member);
 IF p_contribution IS NULL OR TRIM(p_contribution)='' OR (p_order IS NOT NULL AND p_order<1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid contribution'; END IF;
 IF EXISTS(SELECT 1 FROM output_claim WHERE research_output_output_id=p_output AND project_member_member_id=v_member AND output_claim_claim_status IN ('pending','approved')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Duplicate active claim'; END IF;
 INSERT INTO output_claim(research_output_output_id,project_member_member_id,output_claim_contribution_type,output_claim_author_order,output_claim_claim_status,output_claim_claimed_at) VALUES(p_output,v_member,p_contribution,p_order,'pending',NOW()); COMMIT;
END$$
CREATE PROCEDURE sp_decide_claim(IN p_claim INT,IN p_actor INT,IN p_accept BOOLEAN,IN p_comment TEXT)
BEGIN
 DECLARE v_project,v_teacher,v_output,v_order INT DEFAULT NULL; DECLARE v_status VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT o.research_project_project_id INTO v_project FROM output_claim c JOIN research_output o USING(research_output_output_id) WHERE c.output_claim_claim_id=p_claim;
 CALL sp_lock_execution(v_project); CALL sp_require_owner(v_project,p_actor);
 SELECT teacher_profile_teacher_id INTO v_teacher FROM research_project WHERE research_project_project_id=v_project;
 SELECT output_claim_claim_status,research_output_output_id,output_claim_author_order INTO v_status,v_output,v_order FROM output_claim WHERE output_claim_claim_id=p_claim FOR UPDATE;
 IF v_status IS NULL OR v_status<>'pending' OR p_accept IS NULL OR p_accept NOT IN (0,1) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending claim required'; END IF;
 IF p_accept AND v_order IS NOT NULL AND EXISTS(SELECT 1 FROM output_claim WHERE research_output_output_id=v_output AND output_claim_author_order=v_order AND output_claim_claim_status='approved') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Author order already assigned'; END IF;
 UPDATE output_claim SET output_claim_claim_status=IF(p_accept,'approved','rejected'),teacher_profile_teacher_id=v_teacher,output_claim_reviewed_at=NOW(),output_claim_review_comment=p_comment WHERE output_claim_claim_id=p_claim; COMMIT;
END$$
CREATE PROCEDURE sp_create_activity(IN p_project INT,IN p_actor INT,IN p_kind VARCHAR(30),IN p_topic VARCHAR(200),IN p_start TIMESTAMP,IN p_end TIMESTAMP,IN p_location VARCHAR(200),IN p_minutes TEXT)
BEGIN
 DECLARE v_member INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION; CALL sp_lock_execution(p_project); CALL sp_require_owner(p_project,p_actor); CALL sp_require_member(p_project,p_actor,v_member);
 IF p_kind IS NULL OR p_topic IS NULL OR TRIM(p_kind)='' OR TRIM(p_topic)='' OR p_start IS NULL OR p_end IS NULL OR p_end<=p_start THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid activity'; END IF;
 INSERT INTO academic_activity(research_project_project_id,project_member_member_id,academic_activity_activity_type,academic_activity_topic,academic_activity_starts_at,academic_activity_ends_at,academic_activity_location,academic_activity_minutes) VALUES(p_project,v_member,p_kind,p_topic,p_start,p_end,p_location,p_minutes); COMMIT;
END$$
CREATE PROCEDURE sp_confirm_attendance(IN p_activity INT,IN p_actor INT,IN p_status VARCHAR(20))
BEGIN
 DECLARE v_project,v_member INT DEFAULT NULL; DECLARE v_start TIMESTAMP;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT research_project_project_id,academic_activity_starts_at INTO v_project,v_start FROM academic_activity WHERE academic_activity_activity_id=p_activity;
 CALL sp_lock_execution(v_project); CALL sp_require_member(v_project,p_actor,v_member);
 IF p_status IS NULL OR p_status NOT IN ('present','absent','excused') OR v_start>NOW() THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid attendance or activity not started'; END IF;
 INSERT INTO activity_attendance(academic_activity_activity_id,project_member_member_id,activity_attendance_attendance_status,activity_attendance_confirmed_at) VALUES(p_activity,v_member,p_status,NOW()) ON DUPLICATE KEY UPDATE activity_attendance_attendance_status=p_status,activity_attendance_confirmed_at=NOW(); COMMIT;
END$$
DELIMITER ;
