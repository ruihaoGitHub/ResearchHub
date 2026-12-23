-- MySQL 8.0.16+; run after 01_schema.sql. All state names are application conventions.
ALTER TABLE project_member ADD CONSTRAINT ck_member_source CHECK (
 (project_member_join_source='application' AND student_application_application_id IS NOT NULL AND teacher_invitation_invitation_id IS NULL) OR
 (project_member_join_source='invitation' AND teacher_invitation_invitation_id IS NOT NULL AND student_application_application_id IS NULL) OR
 (project_member_join_source='direct' AND student_application_application_id IS NULL AND teacher_invitation_invitation_id IS NULL));
ALTER TABLE project_member ADD CONSTRAINT ck_member_dates CHECK (project_member_left_at IS NULL OR project_member_left_at>=project_member_joined_at);
-- Generated column: historical members may coexist; active membership is unique.
ALTER TABLE project_member ADD COLUMN active_user_id INT GENERATED ALWAYS AS (IF(project_member_left_at IS NULL,user_account_user_id,NULL)) STORED,
 ADD UNIQUE KEY ux_active_project_member (research_project_project_id,active_user_id);
ALTER TABLE progress_log ADD CONSTRAINT ck_progress_range CHECK (progress_log_progress_percent BETWEEN 0 AND 100);
ALTER TABLE recruitment ADD CONSTRAINT ck_recruit_capacity CHECK (recruitment_capacity>0), ADD CONSTRAINT ck_recruit_dates CHECK (recruitment_opens_at<recruitment_closes_at);
ALTER TABLE budget_item ADD CONSTRAINT ck_budget_amount CHECK (budget_item_approved_amount>=0);
ALTER TABLE reimbursement_item ADD CONSTRAINT ck_reimb_amount CHECK (reimbursement_item_amount>0), ADD UNIQUE KEY ux_voucher (reimbursement_item_voucher_no);
ALTER TABLE research_project ADD CONSTRAINT ck_project_dates CHECK (research_project_end_date>=research_project_start_date);
ALTER TABLE academic_activity ADD CONSTRAINT ck_activity_dates CHECK (academic_activity_ends_at>academic_activity_starts_at);
ALTER TABLE research_phase ADD CONSTRAINT ck_phase_dates CHECK (research_phase_planned_end>=research_phase_planned_start);
CREATE VIEW v_budget_execution AS
 SELECT b.budget_item_budget_item_id AS budget_item_id,b.project_budget_budget_id AS budget_id,b.budget_item_category_name AS category,b.budget_item_approved_amount AS approved_amount,
 COALESCE(SUM(CASE WHEN r.reimbursement_reimbursement_status IN ('approved','paid') THEN i.reimbursement_item_amount ELSE 0 END),0) AS committed_amount,
 b.budget_item_approved_amount-COALESCE(SUM(CASE WHEN r.reimbursement_reimbursement_status IN ('approved','paid') THEN i.reimbursement_item_amount ELSE 0 END),0) AS remaining_amount
 FROM budget_item b LEFT JOIN reimbursement_item i USING (budget_item_budget_item_id) LEFT JOIN reimbursement r USING (reimbursement_reimbursement_id)
 GROUP BY b.budget_item_budget_item_id,b.project_budget_budget_id,b.budget_item_category_name,b.budget_item_approved_amount;
CREATE VIEW v_teacher_student_cooperation AS
 SELECT t.user_account_user_id AS teacher_user_id,s.user_account_user_id AS student_user_id,COUNT(DISTINCT t.research_project_project_id) AS shared_projects
 FROM project_member t JOIN project_member s ON t.research_project_project_id=s.research_project_project_id
 JOIN user_account tu ON tu.user_account_user_id=t.user_account_user_id AND tu.user_account_system_role='teacher'
 JOIN user_account su ON su.user_account_user_id=s.user_account_user_id AND su.user_account_system_role='student'
 WHERE t.project_member_joined_at<=COALESCE(s.project_member_left_at,CURRENT_TIMESTAMP) AND s.project_member_joined_at<=COALESCE(t.project_member_left_at,CURRENT_TIMESTAMP)
 GROUP BY t.user_account_user_id,s.user_account_user_id;
CREATE VIEW v_task_progress AS
 SELECT t.research_task_task_id AS task_id,COUNT(a.task_assignment_assignment_id) AS active_assignments,
 AVG(CASE WHEN a.task_assignment_assignment_id IS NULL THEN NULL ELSE COALESCE(l.progress_log_progress_percent,0) END) AS progress_percent
 FROM research_task t LEFT JOIN task_assignment a ON a.research_task_task_id=t.research_task_task_id AND a.task_assignment_ended_at IS NULL
 LEFT JOIN (SELECT task_assignment_assignment_id,progress_log_progress_percent,ROW_NUMBER() OVER(PARTITION BY task_assignment_assignment_id ORDER BY progress_log_logged_at DESC,progress_log_progress_id DESC) AS rn FROM progress_log) l ON l.task_assignment_assignment_id=a.task_assignment_assignment_id AND l.rn=1
 GROUP BY t.research_task_task_id;
DELIMITER $$
CREATE TRIGGER trg_assignment_same_project BEFORE INSERT ON task_assignment FOR EACH ROW
BEGIN
 IF NOT EXISTS(SELECT 1 FROM research_task t JOIN milestone m USING(milestone_milestone_id) JOIN research_phase p USING(research_phase_phase_id) JOIN project_member pm ON pm.research_project_project_id=p.research_project_project_id WHERE t.research_task_task_id=NEW.research_task_task_id AND pm.project_member_member_id=NEW.project_member_member_id AND pm.project_member_left_at IS NULL) THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Assignment requires active member of same project'; END IF;
END$$
CREATE TRIGGER trg_assignment_same_project_update BEFORE UPDATE ON task_assignment FOR EACH ROW
BEGIN
 IF NEW.research_task_task_id<>OLD.research_task_task_id OR NEW.project_member_member_id<>OLD.project_member_member_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Assignment endpoints immutable'; END IF;
END$$
-- All admission routes must use this procedure; actor ID is provided by authenticated backend.
-- Lock project first, then recruitment: serializes admissions across recruitment plans too.
CREATE PROCEDURE sp_accept_member(IN p_kind VARCHAR(20),IN p_source INT,IN p_actor INT)
BEGIN
 DECLARE v_recruit,v_project,v_owner,v_student,v_user,v_capacity,v_count,v_locked INT DEFAULT NULL;
 DECLARE v_status,v_recruit_status,v_project_status VARCHAR(30);
 DECLARE v_open,v_close TIMESTAMP;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 IF p_kind='application' THEN SELECT recruitment_recruitment_id INTO v_recruit FROM student_application WHERE student_application_application_id=p_source;
 ELSEIF p_kind='invitation' THEN SELECT recruitment_recruitment_id INTO v_recruit FROM teacher_invitation WHERE teacher_invitation_invitation_id=p_source;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown admission route'; END IF;
 SELECT research_project_project_id INTO v_project FROM recruitment WHERE recruitment_recruitment_id=v_recruit;
 SELECT teacher_profile_teacher_id,research_project_project_status INTO v_owner,v_project_status FROM research_project WHERE research_project_project_id=v_project FOR UPDATE;
 SELECT recruitment_capacity,recruitment_recruitment_status,recruitment_opens_at,recruitment_closes_at INTO v_capacity,v_recruit_status,v_open,v_close FROM recruitment WHERE recruitment_recruitment_id=v_recruit AND research_project_project_id=v_project FOR UPDATE;
 IF v_capacity IS NULL OR v_recruit_status<>'open' OR v_project_status<>'recruiting' OR CURRENT_TIMESTAMP NOT BETWEEN v_open AND v_close THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Recruitment not open'; END IF;
 IF p_kind='application' THEN
 SELECT student_profile_student_id,student_application_application_status INTO v_student,v_status FROM student_application WHERE student_application_application_id=p_source AND recruitment_recruitment_id=v_recruit FOR UPDATE;
 IF NOT EXISTS(SELECT 1 FROM teacher_profile tp JOIN user_account u USING(user_account_user_id) WHERE tp.teacher_profile_teacher_id=v_owner AND u.user_account_user_id=p_actor AND u.user_account_system_role='teacher' AND u.user_account_account_status='active') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Only project owner can accept application'; END IF;
 ELSE
 SELECT student_profile_student_id,teacher_invitation_invitation_status INTO v_student,v_status FROM teacher_invitation WHERE teacher_invitation_invitation_id=p_source AND recruitment_recruitment_id=v_recruit AND teacher_profile_teacher_id=v_owner FOR UPDATE;
 IF NOT EXISTS(SELECT 1 FROM student_profile WHERE student_profile_student_id=v_student AND user_account_user_id=p_actor) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Only invitee can accept invitation'; END IF;
 END IF;
 IF v_student IS NULL OR v_status<>'pending' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Source is not pending'; END IF;
 SELECT sp.user_account_user_id INTO v_user FROM student_profile sp JOIN user_account u USING(user_account_user_id) WHERE sp.student_profile_student_id=v_student AND u.user_account_system_role='student' AND u.user_account_account_status='active';
 IF v_user IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Student inactive'; END IF;
 -- Locking reads see latest committed rows, including after waiting on project lock.
 SELECT COUNT(*) INTO v_count FROM project_member pm LEFT JOIN student_application a USING(student_application_application_id) LEFT JOIN teacher_invitation i USING(teacher_invitation_invitation_id) WHERE a.recruitment_recruitment_id=v_recruit OR i.recruitment_recruitment_id=v_recruit FOR UPDATE;
 IF v_count>=v_capacity THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Recruitment full'; END IF;
 INSERT INTO project_member(research_project_project_id,user_account_user_id,student_application_application_id,teacher_invitation_invitation_id,project_member_member_role,project_member_joined_at,project_member_join_source) VALUES(v_project,v_user,IF(p_kind='application',p_source,NULL),IF(p_kind='invitation',p_source,NULL),'student',CURRENT_TIMESTAMP,p_kind);
 IF p_kind='application' THEN UPDATE student_application SET student_application_application_status='accepted',teacher_profile_teacher_id=v_owner,student_application_decided_at=CURRENT_TIMESTAMP WHERE student_application_application_id=p_source;
 ELSE UPDATE teacher_invitation SET teacher_invitation_invitation_status='accepted',teacher_invitation_responded_at=CURRENT_TIMESTAMP WHERE teacher_invitation_invitation_id=p_source; END IF;
 COMMIT;
END$$
DELIMITER ;
