"""Local ASGI and SQL-read-model checks without a running MySQL server.
All SQL writes are captured (not executed). Preview pages contain synthetic fixtures.
Does NOT replace test_v08_mysql.py.
"""
import sys, re, sqlite3
from pathlib import Path
from unittest.mock import patch
from urllib.parse import parse_qs,urlparse
from datetime import date,timedelta
from fastapi.testclient import TestClient
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
N=0
def check(ok,name):
 global N
 assert ok,name
 N+=1; print('PASS',name,flush=True)

USERS={'teacher':dict(id='2',name='教师甲',role='teacher',csrf='token'),
       'student':dict(id='3',name='学生甲',role='student',csrf='token'),
       'admin':dict(id='1',name='科研管理办公室',role='admin',csrf='token'),
       'other':dict(id='4',name='学生乙',role='student',csrf='token')}
today=date.today(); end=str(today+timedelta(days=90)); start=str(today)
def project(pid,state,name):
 return dict(id=str(pid),code='R-'+str(pid).zfill(3),owner_id='2',owner='教师甲',name=name,status=state,start=start,end=end,goal='围绕具体研究问题开展可复现实验。',members='2',outputs=str({1:0,2:1,3:3,4:2,5:0}.get(pid,0)),open_tasks='0')
PROJECTS=[project(1,'approved','接触动力学建模'),project(2,'recruiting','多模态感知与机器人操作'),project(3,'executing','灵巧手控制策略研究'),project(4,'executing','实验数据与基准复现'),project(5,'draft','低成本视觉感知')]
def readiness(pid,**overrides):
 return dict(project_id=str(pid),midterm_passed='1',open_phases='0',open_milestones='0',open_tasks='0',pending_claims='0',pending_changes='0',pending_expenses='0',**{}) | overrides
READY=[readiness(3,midterm_passed='0',pending_claims='1'),readiness(4)]
PENDING=[dict(role='teacher',actor_id='2',project_id='2',project_name=PROJECTS[1]['name'],item_id='1',kind='学生申请',detail='学生甲 · 计算机 · 对机器人研究感兴趣 · 剩余 2 名额',action_key='accept_application',alt_key='reject_application')]
PORTFOLIO=[dict(project_id='3',name=PROJECTS[2]['name'],owner='教师甲',status='executing',joined=start,left_at=None,confirmed_outputs='1')]
OPPS=[dict(project_id='2',name=PROJECTS[1]['name'],owner='教师甲',remaining='2',deadline=end,goal='研究多模态感知在操作任务中的应用。',description='熟悉 Python，有兴趣即可。',recruit_id='1')]
def session(req,required=True):return USERS[req.headers.get('x-test-role','teacher')]
def access(pid,u):
 p=next((x for x in PROJECTS if x['id']==str(pid)),None)
 if not p: raise app.HTTPException(404)
 isowner=u['role']=='teacher'; member=isowner or (u['id']=='3' and pid==3); admin=u['role']=='admin'
 if not (isowner or member or admin or p['status']=='recruiting'):raise app.HTTPException(403)
 return dict(p,owner='2',member='1' if member else '0'),isowner,member,admin
def sets(*a):return {}
def rows(sql):
 if 'v_workbench_pending' in sql:return PENDING if "74656163686572" in sql else []
 if 'v_project_closure_readiness' in sql:return READY
 if 'midterm_pending' in sql:return [dict(project_id='3',midterm_pending='0')]
 if 'v_student_portfolio' in sql:return PORTFOLIO
 if 'v_student_output_claim_status' in sql:return [dict(title='抓握策略实验报告',project_name=PROJECTS[2]['name'],contribution='数据分析',status='pending',comment=None)]
 if 'SELECT o.research_project_project_id' in sql:return [dict(project_id='3',id='5',name='团队实验数据')]
 if 'v_student_confirmed_outputs' in sql:return [dict(project_name=PROJECTS[2]['name'],title='策略评估代码',contribution='实验验证',type='code')]
 if 'v_research_opportunities' in sql:return OPPS
 if 'v_student_application_history' in sql:return []
 if 'v_teacher_student_cooperation' in sql:return []
 if 'v_admin_status_distribution' in sql:return [dict(status=x['status'],project_count=str(sum(y['status']==x['status'] for y in PROJECTS))) for x in PROJECTS if x['id']!='4']
 if 'v_admin_output_distribution' in sql:return [dict(output_type='code',output_count='1')]
 if 'v_admin_project_analysis' in sql:return [dict(id=x['id'],code=x['code'],name=x['name'],owner=x['owner'],status=x['status'],deadline=x['end'],students='1' if x['id']=='3' else '0',outputs='1' if x['id']=='3' else '0',budget='10000' if x['id']=='3' else '0',committed='2500' if x['id']=='3' else '0',paid='1000' if x['id']=='3' else '0',deadline_flag='normal') for x in PROJECTS]
 return []
def one(sql):
 if 'v_admin_statistics' in sql:return dict(projects='5',students='1',teachers='1',closed='0',executing='2',outputs='1',budget='10000',committed='2500')
 if 'v_project_closure_readiness' in sql:return READY[0] if 'project_id=3' in sql else READY[1]
 return None
calls=[]
def db(sql):
 calls.append(sql)
 return 'project_id\n6\n' if 'sp_create_project_quick(' in sql else ''
def client(role):return TestClient(app.app,headers={'x-test-role':role})
def post(c,pid,key,**data):
 return c.post(f'/action/{pid}/{key}',data={'csrf':'token','return_home':'1',**data},follow_redirects=False)
def good(r):return r.status_code==303 and 'error=' not in r.headers['location']
def bad(r):return r.status_code==303 and 'error=' in r.headers['location']
new=dict(name='新项目',goal='研究计划',start=start,end=end,mode='1')
recruit=dict(description='欢迎参与',capacity='2',end=end+'T18:00')
output=dict(type='code',title='评估代码',identifier='',url='',contribution='实验',order='')
with patch.object(app,'session',session),patch.object(app,'project_access',access),patch.object(app,'datasets',sets),patch.object(app,'workbench_projects',lambda u:PROJECTS),patch.object(app,'rows',rows),patch.object(app,'one',one),patch.object(app,'db',db):
 t,s,a,o=map(client,['teacher','student','admin','other'])
 th=t.get('/');sh=s.get('/');ah=a.get('/')
 check(all(r.status_code==200 for r in (th,sh,ah)),'three role home templates via ASGI')
 check('/action/0/create_quick' in th.text and '/action/0/create_quick' not in sh.text and '/action/0/create_quick' not in ah.text,'new project teacher only')
 check('/action/1/publish_recruitment' in th.text and '/action/2/start_execution' in th.text,'state-specific shortcuts')
 check('/action/3/midterm_quick' in th.text and '/action/3/final_quick' not in th.text and '/action/4/final_quick' in th.text,'closure readiness controls shortcut visibility')
 check('中期检查未通过' in th.text and '1 项成果认领待确认' in th.text,'explicit closure blockers')
 check('/action/3/output_claim' in sh.text and '申请加入' in sh.text,'student direct shortcut and opportunities')
 check('待教师确认' in sh.text and '团队实验数据' in sh.text and '/action/3/claim' in sh.text,'student claim status and existing output shortcut')
 check('科研培养分析报表' in ah.text and '科研培养分析报表' not in th.text+sh.text,'management chart retained, role restricted')
 check(good(post(t,0,'create_quick',**new)) and calls[-1].startswith('CALL sp_create_project_quick(2,') and calls[-1].endswith(',1);'),'submission dispatches one transaction procedure')
 check(good(post(t,0,'create_quick',**(new|dict(mode='0')))) and calls[-1].endswith(',0);'),'draft dispatches same transaction procedure')
 n=len(calls)
 check(bad(post(t,0,'create_quick',**(new|dict(mode='8')))) and len(calls)==n,'invalid submission mode never reaches DB')
 check(post(a,0,'create_quick',**new).status_code==403 and post(s,0,'create_quick',**new).status_code==403 and len(calls)==n,'nonteacher create denied')
 check(t.post('/action/0/create_quick',data=new).status_code==403,'CSRF retained')
 check(good(post(t,1,'publish_recruitment',**recruit)) and calls[-1].startswith('CALL sp_publish_recruitment(1,2,'),'publication routes one call')
 n=len(calls)
 check(bad(post(t,1,'publish_recruitment',**(recruit|dict(capacity='0')))) and len(calls)==n,'invalid capacity rejected before call')
 check(post(s,1,'publish_recruitment',**recruit).status_code==403,'student cannot publish')
 check(bad(post(t,2,'start_execution')) and len(calls)==n,'explicit recruitment closure confirmation required')
 check(good(post(t,2,'start_execution',confirm='yes')) and calls[-1].startswith('CALL sp_advance_project(2,2,'),'confirmed start uses existing transition')
 check(good(post(s,3,'output_claim',**output)) and calls[-1].startswith('CALL sp_register_and_claim(3,3,') and calls[-1].endswith(',NULL);'),'atomic output call and optional author order')
 n=len(calls)
 check(bad(post(s,3,'output_claim',**(output|dict(contribution='')))) and len(calls)==n,'empty contribution cannot create output')
 check(bad(post(s,3,'output_claim',**(output|dict(order='0')))) and len(calls)==n,'invalid author order rejected before insert')
 check(o.post('/action/3/output_claim',data={'csrf':'token',**output}).status_code==403,'nonmember cannot post output')
 check(good(post(t,4,'final_quick',materials='结题研究总结')) and calls[-1].startswith('CALL sp_submit_review(4,2,'),'final dispatches existing transactional review')
 check(post(s,3,'final_quick',materials='no').status_code==403,'student cannot submit final')
 check(t.get('/project/3?fragment=1').status_code==200,'project fragment renders with readiness')
 # Save static, clearly labelled fixture previews; submit/links disabled.
 out=Path(__file__).resolve().parent.parent/'preview';out.mkdir(exist_ok=True)
 css=(app.BASE/'static/style.css').read_text()
 for role,r in [('teacher',th),('student',sh),('admin',ah)]:
  html=r.text.replace('<link rel="stylesheet" href="/static/style.css">','<style>'+css+'</style>').replace('<script src="/static/workbench.js" defer></script>','')
  html=html.replace('<main>','<main><p class="notice">V0.9 界面预览 · 示例数据 · 不连接数据库，提交操作已禁用。</p>',1)
  html=re.sub(r'<a class="link" href="/project/\d+">独立详情页（备用）</a>','<small>详情在正式系统中加载。</small>',html)
  html=html.replace('展开后加载课题详情…','此静态预览不加载详情；正式系统中可原地展开。')
  html=re.sub(r'href="(/[^"]*)"', 'href="#"',html)
  html=re.sub(r'action="(/[^"]*)"', 'action="#"',html)
  html=html.replace('</body>','<script>document.addEventListener("submit",e=>{e.preventDefault();});</script></body>')
  (out/(role+'.html')).write_text(html,encoding='utf-8')
# Execute the actual view SELECT in SQLite against minimal comparable schemas.
# This validates counts and zero-row behavior of the relational expression, not MySQL dialect/runtime.
con=sqlite3.connect(':memory:')
con.executescript("""
CREATE TABLE research_project(research_project_project_id INT);
CREATE TABLE project_review(research_project_project_id INT,project_review_review_type TEXT,project_review_review_status TEXT);
CREATE TABLE research_phase(research_phase_phase_id INT,research_project_project_id INT,research_phase_phase_status TEXT);
CREATE TABLE milestone(milestone_milestone_id INT,research_phase_phase_id INT,milestone_milestone_status TEXT);
CREATE TABLE research_task(milestone_milestone_id INT,research_task_task_status TEXT);
CREATE TABLE research_output(research_output_output_id INT,research_project_project_id INT);
CREATE TABLE output_claim(research_output_output_id INT,output_claim_claim_status TEXT);
CREATE TABLE change_request(research_project_project_id INT,change_request_change_status TEXT);
CREATE TABLE reimbursement(research_project_project_id INT,reimbursement_reimbursement_status TEXT);
INSERT INTO research_project VALUES(1),(2);
INSERT INTO project_review VALUES(1,'midterm','approved'),(2,'midterm','rejected');
""")
sql=(app.BASE/'database/02c_lifecycle.sql').read_text().split('CREATE VIEW v_project_closure_readiness AS',1)[1].split('$$',1)[0]
con.executescript('CREATE VIEW v_project_closure_readiness AS'+sql+';')
def ready(pid):return con.execute('SELECT * FROM v_project_closure_readiness WHERE project_id=?',(pid,)).fetchone()
check(ready(1)==(1,1,0,0,0,0,0,0),'readiness view: no fabricated phases or outputs needed')
con.executescript("""INSERT INTO research_phase VALUES(10,1,'active'),(20,2,'active');
INSERT INTO milestone VALUES(10,10,'pending'),(20,20,'pending');
INSERT INTO research_task VALUES(10,'pending'),(20,'pending');
INSERT INTO research_output VALUES(10,1),(20,2);
INSERT INTO output_claim VALUES(10,'pending'),(20,'pending');
INSERT INTO change_request VALUES(1,'pending'),(2,'pending');
INSERT INTO reimbursement VALUES(1,'approved'),(1,'paid'),(2,'pending');
""")
check(ready(1)==(1,1,1,1,1,1,1,1),'readiness view counts each outstanding category only in project')
check(ready(2)==(2,0,1,1,1,1,1,1),'readiness view does not treat rejected midterm as passed')
con.executescript("""UPDATE research_phase SET research_phase_phase_status='completed' WHERE research_phase_phase_id=10;
UPDATE milestone SET milestone_milestone_status='completed' WHERE milestone_milestone_id=10;
UPDATE research_task SET research_task_task_status='completed' WHERE milestone_milestone_id=10;
UPDATE output_claim SET output_claim_claim_status='rejected' WHERE research_output_output_id=10;
UPDATE change_request SET change_request_change_status='approved' WHERE research_project_project_id=1;
UPDATE reimbursement SET reimbursement_reimbursement_status='paid' WHERE research_project_project_id=1;""")
check(ready(1)==(1,1,0,0,0,0,0,0),'readiness view clears resolved records, including rejected claims')
# Same output-claim status view, including cross-project safety.
con.executescript("""
ALTER TABLE research_project ADD COLUMN research_project_project_name TEXT;
UPDATE research_project SET research_project_project_name='测试课题';
ALTER TABLE research_output ADD COLUMN research_output_title TEXT;
UPDATE research_output SET research_output_title='测试成果';
ALTER TABLE output_claim ADD COLUMN output_claim_claim_id INT;
ALTER TABLE output_claim ADD COLUMN project_member_member_id INT;
ALTER TABLE output_claim ADD COLUMN output_claim_contribution_type TEXT;
ALTER TABLE output_claim ADD COLUMN output_claim_author_order INT;
ALTER TABLE output_claim ADD COLUMN output_claim_claimed_at TEXT;
ALTER TABLE output_claim ADD COLUMN output_claim_review_comment TEXT;
UPDATE output_claim SET output_claim_claim_id=research_output_output_id,project_member_member_id=research_output_output_id,output_claim_contribution_type='实验';
CREATE TABLE project_member(project_member_member_id INT,research_project_project_id INT,user_account_user_id INT);
CREATE TABLE user_account(user_account_user_id INT,user_account_system_role TEXT);
INSERT INTO project_member VALUES(10,1,3),(20,1,4);
INSERT INTO user_account VALUES(3,'student'),(4,'student');
""")
sql2=(app.BASE/'database/02i_quick_workflows.sql').read_text().split('CREATE VIEW v_student_output_claim_status AS',1)[1].split(';',1)[0]
con.executescript('CREATE VIEW v_student_output_claim_status AS'+sql2+';')
check(con.execute('SELECT student_id,project_id,status FROM v_student_output_claim_status').fetchall()==[(3,1,'rejected')],'claim view retains own status and excludes mismatched project membership')
print(f'{N}/{N} local checks (mocked writes and SQLite view evaluation); NOT real MySQL integration')
