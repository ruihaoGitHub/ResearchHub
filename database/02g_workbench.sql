-- V0.6 read models. Existing tables and write procedures unchanged.
CREATE OR REPLACE VIEW v_project_overview AS
SELECT p.research_project_project_id id,p.research_project_project_no code,p.research_project_project_name name,
 p.research_project_project_status status,p.research_project_start_date `start`,p.research_project_end_date `end`,
 p.research_project_objective goal,t.user_account_user_id owner_id,u.user_account_display_name owner,
 (SELECT COUNT(*) FROM project_member m WHERE m.research_project_project_id=p.research_project_project_id AND m.project_member_left_at IS NULL) members,
 (SELECT COUNT(*) FROM research_output o WHERE o.research_project_project_id=p.research_project_project_id) outputs,
 (SELECT COUNT(*) FROM research_task k JOIN milestone m USING(milestone_milestone_id) JOIN research_phase f USING(research_phase_phase_id) WHERE f.research_project_project_id=p.research_project_project_id AND k.research_task_task_status<>'completed') open_tasks
FROM research_project p JOIN teacher_profile t USING(teacher_profile_teacher_id) JOIN user_account u USING(user_account_user_id);
CREATE OR REPLACE VIEW v_research_opportunities AS
SELECT p.id project_id,p.name,p.owner,p.goal,r.recruitment_recruitment_id recruit_id,r.recruitment_description description,r.recruitment_closes_at deadline,
 GREATEST(0,r.recruitment_capacity-(SELECT COUNT(*) FROM project_member m LEFT JOIN student_application a USING(student_application_application_id) LEFT JOIN teacher_invitation i USING(teacher_invitation_invitation_id) WHERE a.recruitment_recruitment_id=r.recruitment_recruitment_id OR i.recruitment_recruitment_id=r.recruitment_recruitment_id)) remaining
FROM v_project_overview p JOIN recruitment r ON r.research_project_project_id=p.id
WHERE p.status='recruiting' AND r.recruitment_recruitment_status='open' AND NOW() BETWEEN r.recruitment_opens_at AND r.recruitment_closes_at;
CREATE OR REPLACE VIEW v_student_portfolio AS
SELECT m.user_account_user_id student_id,m.project_member_member_id member_id,p.id project_id,p.name,p.owner,p.status,m.project_member_joined_at joined,m.project_member_left_at left_at,
 (SELECT COUNT(*) FROM output_claim c WHERE c.project_member_member_id=m.project_member_member_id AND c.output_claim_claim_status='approved') confirmed_outputs
FROM project_member m JOIN v_project_overview p ON p.id=m.research_project_project_id JOIN user_account u ON u.user_account_user_id=m.user_account_user_id AND u.user_account_system_role='student';
CREATE OR REPLACE VIEW v_student_confirmed_outputs AS
SELECT m.user_account_user_id student_id,p.id project_id,p.name project_name,o.research_output_title title,o.research_output_output_type type,c.output_claim_contribution_type contribution,c.output_claim_author_order author_order,p.owner
FROM output_claim c JOIN research_output o USING(research_output_output_id) JOIN project_member m ON m.project_member_member_id=c.project_member_member_id JOIN v_project_overview p ON p.id=o.research_project_project_id WHERE c.output_claim_claim_status='approved' AND m.research_project_project_id=p.id;
CREATE OR REPLACE VIEW v_admin_statistics AS SELECT
 (SELECT COUNT(*) FROM research_project) projects,
 (SELECT COUNT(DISTINCT m.user_account_user_id) FROM project_member m JOIN user_account u USING(user_account_user_id) JOIN research_project p USING(research_project_project_id) WHERE u.user_account_system_role='student' AND m.project_member_left_at IS NULL AND p.research_project_project_status IN ('recruiting','executing','closing')) students,
 (SELECT COUNT(DISTINCT teacher_profile_teacher_id) FROM research_project) teachers,
 (SELECT COUNT(*) FROM research_project WHERE research_project_project_status='closed') closed,
 (SELECT COUNT(*) FROM research_project WHERE research_project_project_status='executing') executing,
 (SELECT COUNT(*) FROM research_output) outputs,
 (SELECT COALESCE(SUM(v.approved_amount),0) FROM v_budget_execution v JOIN project_budget b ON b.project_budget_budget_id=v.budget_id WHERE b.project_budget_budget_status='approved') budget,
 (SELECT COALESCE(SUM(v.committed_amount),0) FROM v_budget_execution v JOIN project_budget b ON b.project_budget_budget_id=v.budget_id WHERE b.project_budget_budget_status='approved') committed;
CREATE OR REPLACE VIEW v_workbench_pending AS
SELECT p.id project_id,x.project_proposal_proposal_id item_id,'admin' role,NULL actor_id,'立项申请' kind,x.project_proposal_materials detail,'decide_proposal' action_key,'' alt_key FROM project_proposal x JOIN v_project_overview p ON p.id=x.research_project_project_id WHERE x.project_proposal_review_status='pending' AND p.status='submitted'
UNION ALL
SELECT p.id project_id,x.project_budget_budget_id item_id,'admin' role,NULL actor_id,'预算审批' kind,x.project_budget_budget_description detail,'approve_budget' action_key,'' alt_key FROM project_budget x JOIN v_project_overview p ON p.id=x.research_project_project_id WHERE x.project_budget_budget_status='draft' AND EXISTS(SELECT 1 FROM budget_item bi WHERE bi.project_budget_budget_id=x.project_budget_budget_id) AND p.status IN ('approved','recruiting','executing')
UNION ALL
SELECT p.id project_id,x.reimbursement_reimbursement_id item_id,'admin' role,NULL actor_id,'报销审批' kind,CONCAT((SELECT u.user_account_display_name FROM project_member m JOIN user_account u USING(user_account_user_id) WHERE m.project_member_member_id=x.project_member_member_id),' · ',x.reimbursement_purpose,' · ¥',COALESCE((SELECT SUM(i.reimbursement_item_amount) FROM reimbursement_item i WHERE i.reimbursement_reimbursement_id=x.reimbursement_reimbursement_id),0)) detail,'approve_reimbursement' action_key,'reject_reimbursement' alt_key FROM reimbursement x JOIN v_project_overview p ON p.id=x.research_project_project_id WHERE x.reimbursement_reimbursement_status='pending' AND p.status IN ('recruiting','executing')
UNION ALL
SELECT p.id project_id,x.reimbursement_reimbursement_id item_id,'admin' role,NULL actor_id,'待付款' kind,x.reimbursement_purpose detail,'pay' action_key,'' alt_key FROM reimbursement x JOIN v_project_overview p ON p.id=x.research_project_project_id WHERE x.reimbursement_reimbursement_status='approved' AND p.status IN ('recruiting','executing')
UNION ALL
SELECT p.id project_id,x.project_review_review_id item_id,'admin' role,NULL actor_id,'检查验收' kind,CONCAT(IF(x.project_review_review_type='midterm','中期：','结题：'),x.project_review_materials) detail,'decide_review' action_key,'' alt_key FROM project_review x JOIN v_project_overview p ON p.id=x.research_project_project_id WHERE x.project_review_review_status='pending' AND p.status IN ('executing','closing')
UNION ALL
SELECT p.id project_id,x.change_request_change_id item_id,'admin' role,NULL actor_id,'变更申请' kind,CONCAT(x.change_request_reason,' · ',x.change_request_old_value,' → ',x.change_request_proposed_value) detail,'decide_change' action_key,'' alt_key FROM change_request x JOIN v_project_overview p ON p.id=x.research_project_project_id WHERE x.change_request_change_status='pending' AND p.status='executing'
UNION ALL
SELECT p.id project_id,x.student_application_application_id item_id,'teacher' role,p.owner_id actor_id,'学生申请' kind,CONCAT(u.user_account_display_name,' · ',s.student_profile_major,' · ',x.student_application_motivation,' · ',IF(COALESCE(v.remaining,0)>0,CONCAT('剩余 ',v.remaining,' 名额'),'名额已满或招募已结束')) detail,IF(COALESCE(v.remaining,0)>0 AND NOT EXISTS(SELECT 1 FROM project_member pm WHERE pm.research_project_project_id=p.id AND pm.user_account_user_id=s.user_account_user_id AND pm.project_member_left_at IS NULL),'accept_application','') action_key,'reject_application' alt_key FROM student_application x JOIN recruitment r USING(recruitment_recruitment_id) JOIN v_project_overview p ON p.id=r.research_project_project_id JOIN student_profile s USING(student_profile_student_id) JOIN user_account u ON u.user_account_user_id=s.user_account_user_id LEFT JOIN v_research_opportunities v ON v.recruit_id=r.recruitment_recruitment_id WHERE x.student_application_application_status='pending' AND p.status='recruiting'
UNION ALL
SELECT p.id project_id,x.teacher_invitation_invitation_id item_id,'student' role,s.user_account_user_id actor_id,'教师邀请' kind,CONCAT(x.teacher_invitation_message,' · ',IF(COALESCE(v.remaining,0)>0,CONCAT('剩余 ',v.remaining,' 名额'),'名额已满或招募已结束')) detail,IF(COALESCE(v.remaining,0)>0 AND NOT EXISTS(SELECT 1 FROM project_member pm WHERE pm.research_project_project_id=p.id AND pm.user_account_user_id=s.user_account_user_id AND pm.project_member_left_at IS NULL),'accept_invitation','') action_key,'reject_invitation' alt_key FROM teacher_invitation x JOIN recruitment r USING(recruitment_recruitment_id) JOIN v_project_overview p ON p.id=r.research_project_project_id JOIN student_profile s USING(student_profile_student_id) JOIN user_account u ON u.user_account_user_id=s.user_account_user_id LEFT JOIN v_research_opportunities v ON v.recruit_id=r.recruitment_recruitment_id WHERE x.teacher_invitation_invitation_status='pending' AND p.status='recruiting'
UNION ALL
SELECT p.id project_id,x.output_claim_claim_id item_id,'teacher' role,p.owner_id actor_id,'成果确认' kind,CONCAT(u.user_account_display_name,' · ',o.research_output_title,' · ',x.output_claim_contribution_type,IF(x.output_claim_author_order IS NULL,'',CONCAT(' · 署名顺序 ',x.output_claim_author_order))) detail,'decide_claim' action_key,'' alt_key FROM output_claim x JOIN research_output o USING(research_output_output_id) JOIN v_project_overview p ON p.id=o.research_project_project_id JOIN project_member m ON m.project_member_member_id=x.project_member_member_id JOIN user_account u ON u.user_account_user_id=m.user_account_user_id WHERE x.output_claim_claim_status='pending' AND p.status='executing'
UNION ALL
SELECT p.id,a.task_assignment_assignment_id,'student',m.user_account_user_id,'科研任务',CONCAT(t.research_task_task_name,' · ',a.task_assignment_responsibility,' · 截止 ',t.research_task_due_date),'progress','' FROM task_assignment a JOIN project_member m USING(project_member_member_id) JOIN v_project_overview p ON p.id=m.research_project_project_id JOIN research_task t USING(research_task_task_id) WHERE m.project_member_left_at IS NULL AND a.task_assignment_ended_at IS NULL AND p.status='executing' AND t.research_task_task_status<>'completed';
CREATE OR REPLACE VIEW v_student_application_history AS
SELECT s.user_account_user_id student_id,p.id project_id,p.name,p.status project_status,'申请' kind,a.student_application_application_id item_id,a.student_application_application_status status,a.student_application_submitted_at time
FROM student_application a JOIN student_profile s USING(student_profile_student_id) JOIN recruitment r USING(recruitment_recruitment_id) JOIN v_project_overview p ON p.id=r.research_project_project_id
UNION ALL
SELECT s.user_account_user_id,p.id,p.name,p.status,'邀请',i.teacher_invitation_invitation_id,i.teacher_invitation_invitation_status,i.teacher_invitation_invited_at
FROM teacher_invitation i JOIN student_profile s USING(student_profile_student_id) JOIN recruitment r USING(recruitment_recruitment_id) JOIN v_project_overview p ON p.id=r.research_project_project_id;
