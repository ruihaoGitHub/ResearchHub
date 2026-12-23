"""Run on a fresh dedicated test DB after 01, 02, 03 scripts. MYSQL command may be overridden."""
import os,shlex,subprocess,concurrent.futures,threading
cmd=shlex.split(os.environ.get('MYSQL_COMMAND','mysql -uroot'))+['--batch','--skip-column-names',os.environ.get('TEST_DB','ieee_research')]
def run(sql):
 return subprocess.run(cmd+['-e',sql],capture_output=True,text=True)
def good(name,sql,expected=None):
 r=run(sql); assert r.returncode==0,(name,r.stderr); out=r.stdout.strip(); assert expected is None or out==expected,(name,out,expected); print('PASS',name, out if out else '')
def bad(name,sql,fragment):
 r=run(sql); assert r.returncode!=0 and fragment in r.stderr,(name,r.stderr); print('PASS',name,r.stderr.strip().splitlines()[-1])
good('MySQL version','SELECT VERSION()','8.0.46')
bad('unique login','INSERT INTO user_account SELECT 99,user_account_login_name,user_account_password_hash,user_account_display_name,user_account_system_role,user_account_account_status,user_account_email,user_account_created_at FROM user_account WHERE user_account_user_id=1','Duplicate entry')
bad('unauthorized admission','CALL sp_accept_member("application",1,3)','Only project owner')
barrier=threading.Barrier(2)
def compete(n):
 barrier.wait(); return run(f'CALL sp_accept_member("application",{n},2)')
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex: res=list(ex.map(compete,[1,2]))
assert sorted(r.returncode==0 for r in res)==[False,True],[(r.returncode,r.stderr) for r in res]
assert 'Recruitment full' in next(r.stderr for r in res if r.returncode),res
print('PASS concurrent admissions: one success, one rejected (Recruitment full)')
good('accepted count','SELECT COUNT(*) FROM student_application WHERE student_application_application_status="accepted"','1')
good('failed admission rolled back','SELECT COUNT(*) FROM student_application WHERE student_application_application_status="pending"','1')
good('invitation route','CALL sp_accept_member("invitation",1,5)')
bad('duplicate active member','INSERT INTO project_member(research_project_project_id,user_account_user_id,project_member_member_role,project_member_joined_at,project_member_join_source) VALUES(1,5,"student",NOW(),"direct")','Duplicate entry')
bad('mutually exclusive origin','UPDATE project_member SET project_member_join_source="direct" WHERE teacher_invitation_invitation_id=1','ck_member_source')
bad('cross-project assignment','INSERT INTO task_assignment(research_task_task_id,project_member_member_id,task_assignment_responsibility,task_assignment_assigned_at) VALUES(1,2,"wrong",NOW())','Assignment requires active member')
good('valid assignment','INSERT INTO task_assignment VALUES(1,1, (SELECT project_member_member_id FROM project_member WHERE teacher_invitation_invitation_id=1),"实验",NOW(),NULL)')
bad('progress above 100','INSERT INTO progress_log VALUES(1,1,101,"invalid",NOW())','ck_progress_range')
good('progress log','INSERT INTO progress_log VALUES(1,1,50,"first",NOW()),(2,1,80,"second",NOW())')
good('latest task progress','SELECT ROUND(progress_percent,0) FROM v_task_progress WHERE task_id=1','80')
good('cooperation view','SELECT COUNT(*) FROM v_teacher_student_cooperation','2')
good('budget view','SELECT remaining_amount FROM v_budget_execution WHERE budget_item_id=1','2000.00')
