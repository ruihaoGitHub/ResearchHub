-- Application write interface. Project row lock serializes with existing routines.
DELIMITER $$
CREATE PROCEDURE sp_portal_write(IN op VARCHAR(30),IN actor INT,IN pid INT,IN d JSON)
BEGIN
 DECLARE st,role_code VARCHAR(30); DECLARE tid,mid,sid,x,y,newid INT DEFAULT NULL;
 DECLARE a,b TEXT; DECLARE dt1,dt2 DATE; DECLARE amount DECIMAL(14,2);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET TRANSACTION ISOLATION LEVEL READ COMMITTED; START TRANSACTION;
 SELECT user_account_system_role INTO role_code FROM user_account WHERE user_account_user_id=actor AND user_account_account_status='active';
 SELECT research_project_project_status,teacher_profile_teacher_id INTO st,tid FROM research_project WHERE research_project_project_id=pid FOR UPDATE;
 IF role_code IS NULL OR st IS NULL OR (st NOT IN ('approved','recruiting','executing') AND NOT (st='draft' AND op='edit_draft')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Active project and account required'; END IF;
 SET x=JSON_VALUE(d,'$.x' RETURNING UNSIGNED),y=JSON_VALUE(d,'$.y' RETURNING UNSIGNED),a=JSON_UNQUOTE(JSON_EXTRACT(d,'$.a')),b=JSON_UNQUOTE(JSON_EXTRACT(d,'$.b'));
 IF op IN ('recruit','invite','reject_application','phase','milestone','task','assign','budget','budget_item','edit_draft') THEN CALL sp_require_owner(pid,actor); END IF;
 IF op IN ('approve_budget','reject_reimbursement','pay') THEN CALL sp_require_admin(actor); END IF;
 IF op='edit_draft' THEN
 IF st<>'draft' OR a IS NULL OR CHAR_LENGTH(TRIM(a))=0 OR b IS NULL OR CHAR_LENGTH(TRIM(b))=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Draft and nonempty title/objective required'; END IF;
 UPDATE research_project SET research_project_project_name=a,research_project_objective=b WHERE research_project_project_id=pid;
 ELSEIF op='leave' THEN
 IF st NOT IN ('recruiting','executing') OR role_code<>'student' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Only student may leave an active project'; END IF;
 CALL sp_require_member(pid,actor,mid);
 IF EXISTS(SELECT 1 FROM task_assignment ta JOIN research_task t USING(research_task_task_id) WHERE ta.project_member_member_id=mid AND ta.task_assignment_ended_at IS NULL AND t.research_task_task_status<>'completed') OR EXISTS(SELECT 1 FROM reimbursement WHERE project_member_member_id=mid AND reimbursement_reimbursement_status IN ('draft','pending','approved')) OR EXISTS(SELECT 1 FROM output_claim WHERE project_member_member_id=mid AND output_claim_claim_status='pending') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unfinished assignments, reimbursements or claims block departure'; END IF;
 UPDATE project_member SET project_member_left_at=NOW() WHERE project_member_member_id=mid AND project_member_left_at IS NULL AND project_member_member_role='student';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Active student membership required'; END IF;
 ELSEIF op='withdraw_application' THEN
 IF st<>'recruiting' OR role_code<>'student' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Recruiting project and student required'; END IF;
 UPDATE student_application sa JOIN recruitment r USING(recruitment_recruitment_id) JOIN student_profile sp USING(student_profile_student_id) SET sa.student_application_application_status='withdrawn',sa.student_application_decided_at=NOW() WHERE sa.student_application_application_id=x AND r.research_project_project_id=pid AND sp.user_account_user_id=actor AND sa.student_application_application_status='pending';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Own pending application required'; END IF;
 ELSEIF op IN ('recruit','apply','invite','reject_application','reject_invitation') THEN
 IF st<>'recruiting' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Recruiting project required'; END IF;
 IF op='recruit' THEN
 INSERT INTO recruitment(research_project_project_id,recruitment_description,recruitment_capacity,recruitment_opens_at,recruitment_closes_at,recruitment_recruitment_status) VALUES(pid,a,x,NOW(),JSON_UNQUOTE(JSON_EXTRACT(d,'$.end')),'open');
 ELSEIF op IN ('apply','invite') THEN
 IF NOT EXISTS(SELECT 1 FROM recruitment WHERE recruitment_recruitment_id=x AND research_project_project_id=pid AND recruitment_recruitment_status='open' AND NOW() BETWEEN recruitment_opens_at AND recruitment_closes_at) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Recruitment not open'; END IF;
 IF op='apply' THEN SELECT student_profile_student_id INTO sid FROM student_profile WHERE user_account_user_id=actor AND role_code='student';
 ELSE SELECT student_profile_student_id INTO sid FROM student_profile JOIN user_account USING(user_account_user_id) WHERE student_profile_student_id=y AND user_account_system_role='student' AND user_account_account_status='active'; END IF;
 IF sid IS NULL OR EXISTS(SELECT 1 FROM project_member m JOIN student_profile s USING(user_account_user_id) WHERE m.research_project_project_id=pid AND s.student_profile_student_id=sid AND m.project_member_left_at IS NULL) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Student missing or already a member'; END IF;
 IF op='apply' THEN
 IF EXISTS(SELECT 1 FROM student_application WHERE recruitment_recruitment_id=x AND student_profile_student_id=sid AND student_application_application_status IN ('pending','accepted')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Duplicate application'; END IF;
 INSERT INTO student_application(recruitment_recruitment_id,student_profile_student_id,student_application_motivation,student_application_submitted_at,student_application_application_status) VALUES(x,sid,a,NOW(),'pending');
 ELSE
 IF EXISTS(SELECT 1 FROM teacher_invitation WHERE recruitment_recruitment_id=x AND student_profile_student_id=sid AND teacher_invitation_invitation_status IN ('pending','accepted')) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Duplicate invitation'; END IF;
 INSERT INTO teacher_invitation(recruitment_recruitment_id,teacher_profile_teacher_id,student_profile_student_id,teacher_invitation_message,teacher_invitation_invited_at,teacher_invitation_invitation_status) VALUES(x,tid,sid,a,NOW(),'pending'); END IF;
 ELSEIF op='reject_application' THEN
 UPDATE student_application sa JOIN recruitment r USING(recruitment_recruitment_id) SET sa.student_application_application_status='rejected',sa.teacher_profile_teacher_id=tid,sa.student_application_decided_at=NOW(),sa.student_application_decision_comment=a WHERE sa.student_application_application_id=x AND r.research_project_project_id=pid AND sa.student_application_application_status='pending';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending application required'; END IF;
 ELSE
 UPDATE teacher_invitation i JOIN recruitment r USING(recruitment_recruitment_id) JOIN student_profile s USING(student_profile_student_id) SET i.teacher_invitation_invitation_status='rejected',i.teacher_invitation_responded_at=NOW() WHERE i.teacher_invitation_invitation_id=x AND r.research_project_project_id=pid AND s.user_account_user_id=actor AND role_code='student' AND i.teacher_invitation_invitation_status='pending';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending invitation required'; END IF;
 END IF;
 ELSEIF op IN ('phase','milestone','task','assign') THEN
 IF st<>'executing' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Executing project required'; END IF;
 SET dt1=JSON_UNQUOTE(JSON_EXTRACT(d,'$.start')),dt2=JSON_UNQUOTE(JSON_EXTRACT(d,'$.end'));
 IF op='phase' THEN
 IF NOT EXISTS(SELECT 1 FROM research_project WHERE research_project_project_id=pid AND dt1>=research_project_start_date AND dt2<=research_project_end_date AND dt1<=dt2) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Phase dates outside project'; END IF;
 SELECT COALESCE(MAX(research_phase_sequence_no),0)+1 INTO x FROM research_phase WHERE research_project_project_id=pid;
 INSERT INTO research_phase(research_project_project_id,research_phase_phase_name,research_phase_sequence_no,research_phase_planned_start,research_phase_planned_end,research_phase_phase_status) VALUES(pid,a,x,dt1,dt2,'active');
 ELSEIF op='milestone' THEN
 IF NOT EXISTS(SELECT 1 FROM research_phase WHERE research_phase_phase_id=x AND research_project_project_id=pid AND research_phase_phase_status<>'completed' AND dt2 BETWEEN research_phase_planned_start AND research_phase_planned_end) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid phase or milestone date'; END IF;
 INSERT INTO milestone(research_phase_phase_id,milestone_milestone_name,milestone_due_date,milestone_acceptance_criteria,milestone_milestone_status) VALUES(x,a,dt2,b,'pending');
 ELSEIF op='task' THEN
 IF NOT EXISTS(SELECT 1 FROM milestone m JOIN research_phase p USING(research_phase_phase_id) WHERE m.milestone_milestone_id=x AND p.research_project_project_id=pid AND m.milestone_milestone_status<>'completed' AND dt2 BETWEEN p.research_phase_planned_start AND m.milestone_due_date) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid milestone or task date'; END IF;
 INSERT INTO research_task(milestone_milestone_id,research_task_task_name,research_task_task_description,research_task_due_date,research_task_task_status) VALUES(x,a,b,dt2,'pending');
 ELSE
 IF NOT EXISTS(SELECT 1 FROM research_task t JOIN milestone m USING(milestone_milestone_id) JOIN research_phase p USING(research_phase_phase_id) WHERE t.research_task_task_id=x AND p.research_project_project_id=pid AND t.research_task_task_status<>'completed') OR NOT EXISTS(SELECT 1 FROM project_member WHERE project_member_member_id=y AND research_project_project_id=pid AND project_member_left_at IS NULL) OR EXISTS(SELECT 1 FROM task_assignment WHERE research_task_task_id=x AND project_member_member_id=y AND task_assignment_ended_at IS NULL) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid or duplicate assignment'; END IF;
 INSERT INTO task_assignment(research_task_task_id,project_member_member_id,task_assignment_responsibility,task_assignment_assigned_at) VALUES(x,y,a,NOW()); END IF;
 ELSEIF op='budget' THEN
 INSERT INTO project_budget(research_project_project_id,teacher_profile_teacher_id,project_budget_budget_description,project_budget_budget_status,project_budget_created_at) VALUES(pid,tid,a,'draft',NOW());
 ELSEIF op='budget_item' THEN
 SELECT project_budget_budget_id INTO x FROM project_budget WHERE research_project_project_id=pid AND project_budget_budget_status='draft';
 IF x IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Draft budget required'; END IF;
 SET amount=JSON_VALUE(d,'$.amount' RETURNING DECIMAL(14,2));
 INSERT INTO budget_item(project_budget_budget_id,budget_item_category_name,budget_item_approved_amount) VALUES(x,a,amount);
 ELSEIF op='approve_budget' THEN
 UPDATE project_budget pb SET project_budget_budget_status='approved' WHERE research_project_project_id=pid AND project_budget_budget_status='draft' AND EXISTS(SELECT 1 FROM budget_item bi WHERE bi.project_budget_budget_id=pb.project_budget_budget_id);
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Draft budget with items required'; END IF;
 ELSEIF op='reimburse' THEN
 IF st NOT IN ('recruiting','executing') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Active execution required'; END IF;
 CALL sp_require_member(pid,actor,mid);
 IF NOT EXISTS(SELECT 1 FROM budget_item JOIN project_budget USING(project_budget_budget_id) WHERE budget_item_budget_item_id=x AND research_project_project_id=pid AND project_budget_budget_status='approved') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Approved project budget item required'; END IF;
 SET amount=JSON_VALUE(d,'$.amount' RETURNING DECIMAL(14,2));
 INSERT INTO reimbursement(research_project_project_id,project_member_member_id,reimbursement_purpose,reimbursement_submitted_at,reimbursement_reimbursement_status) VALUES(pid,mid,a,NOW(),'pending'); SET newid=LAST_INSERT_ID();
 INSERT INTO reimbursement_item(reimbursement_reimbursement_id,budget_item_budget_item_id,reimbursement_item_amount,reimbursement_item_voucher_no) VALUES(newid,x,amount,b);
 ELSEIF op='reject_reimbursement' THEN
 UPDATE reimbursement SET reimbursement_reimbursement_status='rejected',user_account_user_id=actor,reimbursement_reviewed_at=NOW(),reimbursement_review_comment=a WHERE reimbursement_reimbursement_id=x AND research_project_project_id=pid AND reimbursement_reimbursement_status='pending';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pending reimbursement required'; END IF;
 ELSEIF op='pay' THEN
 UPDATE reimbursement SET reimbursement_reimbursement_status='paid',reimbursement_paid_at=NOW() WHERE reimbursement_reimbursement_id=x AND research_project_project_id=pid AND reimbursement_reimbursement_status='approved';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Approved reimbursement required'; END IF;
 ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown operation'; END IF;
 COMMIT;
END$$
DELIMITER ;
