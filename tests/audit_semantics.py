"""Read-only checks for controlled redundant project IDs and cross-project links."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
queries={
 'reimbursement member project': 'SELECT COUNT(*) n FROM reimbursement x JOIN project_member m USING(project_member_member_id) WHERE x.research_project_project_id<>m.research_project_project_id',
 'output registrant project': 'SELECT COUNT(*) n FROM research_output x JOIN project_member m USING(project_member_member_id) WHERE x.research_project_project_id<>m.research_project_project_id',
 'activity organizer project': 'SELECT COUNT(*) n FROM academic_activity x JOIN project_member m USING(project_member_member_id) WHERE x.research_project_project_id<>m.research_project_project_id',
 'attendance project': 'SELECT COUNT(*) n FROM activity_attendance x JOIN project_member m USING(project_member_member_id) JOIN academic_activity a USING(academic_activity_activity_id) WHERE a.research_project_project_id<>m.research_project_project_id',
 'claim project': 'SELECT COUNT(*) n FROM output_claim x JOIN project_member m USING(project_member_member_id) JOIN research_output o USING(research_output_output_id) WHERE o.research_project_project_id<>m.research_project_project_id',
 'assignment project': 'SELECT COUNT(*) n FROM task_assignment x JOIN project_member m USING(project_member_member_id) JOIN research_task t USING(research_task_task_id) JOIN milestone mi USING(milestone_milestone_id) JOIN research_phase p USING(research_phase_phase_id) WHERE p.research_project_project_id<>m.research_project_project_id',
 'expense budget project': 'SELECT COUNT(*) n FROM reimbursement_item x JOIN reimbursement r USING(reimbursement_reimbursement_id) JOIN budget_item i USING(budget_item_budget_item_id) JOIN project_budget b USING(project_budget_budget_id) WHERE r.research_project_project_id<>b.research_project_project_id',
 'active owner membership': "SELECT COUNT(*) n FROM research_project p JOIN teacher_profile t USING(teacher_profile_teacher_id) WHERE NOT EXISTS(SELECT 1 FROM project_member m WHERE m.research_project_project_id=p.research_project_project_id AND m.user_account_user_id=t.user_account_user_id AND m.project_member_left_at IS NULL AND m.project_member_member_role='leader')",
 'overcommitted budget': 'SELECT COUNT(*) n FROM v_budget_execution WHERE remaining_amount<0',
}
for name,sql in queries.items():
 count=int(app.one(sql)['n']);print(name+': '+str(count));assert count==0,name
print('PASS 9 current-data consistency checks; not proof for arbitrary future writes')
