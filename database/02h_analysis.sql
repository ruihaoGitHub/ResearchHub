-- V0.7: read-only management analysis. One row per project; aggregate before joining.
CREATE OR REPLACE VIEW v_admin_project_analysis AS
SELECT p.id,p.code,p.name,p.owner,p.status,p.`end` deadline,
 COALESCE(s.students,0) students,p.outputs,
 COALESCE(b.budget,0) budget,COALESCE(b.committed,0) committed,
 COALESCE(b.paid,0) paid,
 CASE WHEN p.status IN ('approved','recruiting','executing','closing') AND p.`end` < CURRENT_DATE THEN 'overdue'
 WHEN p.status IN ('approved','recruiting','executing','closing') AND p.`end` <= CURRENT_DATE+INTERVAL 30 DAY THEN 'due_soon' ELSE 'normal' END deadline_flag
FROM v_project_overview p
LEFT JOIN (SELECT m.research_project_project_id project_id,COUNT(DISTINCT m.user_account_user_id) students
 FROM project_member m JOIN user_account u USING(user_account_user_id)
 WHERE m.project_member_left_at IS NULL AND u.user_account_system_role='student' GROUP BY m.research_project_project_id) s ON s.project_id=p.id
LEFT JOIN (SELECT pb.research_project_project_id project_id,SUM(v.approved_amount) budget,SUM(v.committed_amount) committed,SUM(COALESCE(pay.paid,0)) paid
 FROM project_budget pb JOIN v_budget_execution v ON v.budget_id=pb.project_budget_budget_id
 LEFT JOIN (SELECT i.budget_item_budget_item_id item_id,SUM(i.reimbursement_item_amount) paid FROM reimbursement_item i JOIN reimbursement r USING(reimbursement_reimbursement_id) WHERE r.reimbursement_reimbursement_status='paid' GROUP BY i.budget_item_budget_item_id) pay ON pay.item_id=v.budget_item_id
 WHERE pb.project_budget_budget_status='approved' GROUP BY pb.research_project_project_id) b ON b.project_id=p.id;
CREATE OR REPLACE VIEW v_admin_status_distribution AS
SELECT status,COUNT(*) project_count FROM v_admin_project_analysis GROUP BY status;
CREATE OR REPLACE VIEW v_admin_output_distribution AS
SELECT research_output_output_type output_type,COUNT(*) output_count FROM research_output GROUP BY research_output_output_type;
