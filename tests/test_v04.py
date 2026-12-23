"""V0.4 acceptance, on a disposable seeded MySQL schema. Uses actual low privilege account."""
import sys,uuid,re
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
from fastapi.testclient import TestClient
from datetime import datetime,timedelta
assert app.DB.startswith('ieee_web_')
N=0
def check(condition,label):
 global N
 assert condition,label
 N+=1; print('PASS',label,flush=True)
def login(name):
 c=TestClient(app.app);r=c.post('/login',data={'username':name,'password':'Demo2026!'});assert r.url.path=='/'
 return c,re.search(r'name="csrf" value="([^"]+)"',r.text).group(1)
a,ac=login('admin');t,tc=login('teacher');s,sc=login('student_a');b,bc=login('student_b')
def action(c,token,pid,key,ok=True,**data):
 r=c.post(f'/action/{pid}/{key}',data=dict(csrf=token,**data),follow_redirects=False)
 assert r.status_code==303,(key,r.status_code,r.text)
 assert ('error=' not in r.headers['location'])==ok,(key,r.headers['location'])
 return r.headers['location']
def val(sql):return next(iter(app.one(sql).values()))
def maxid(table,field,scope):return val(f'SELECT MAX({table}_{field}_id) FROM {table} WHERE {scope}')
code='V04-'+uuid.uuid4().hex[:8]; name='V04退出验证-'+code
pid=int(action(t,tc,0,'create',code=code,name='old name',goal='old goal',start='2026-12-01',end='2027-08-01').split('/')[2].split('?')[0]);P=f'research_project_project_id={pid}'
action(t,tc,pid,'edit_draft',a=name,b='验证退出边界');check(val(f'SELECT research_project_project_name FROM research_project WHERE {P}')==name,'draft edit persisted')
filtered=t.get('/',params={'q':code,'status':'draft'}).text
check(name in filtered and 'data-project="1"' not in filtered,'search and status filtering (project list only)')
check(name not in s.get('/',params={'q':code}).text,'search cannot expose private drafts')
action(t,tc,pid,'proposal',materials='proposal');pr=maxid('project_proposal','proposal',P);action(a,ac,pid,'decide_proposal',id=pr,accept='1',comment='ok');action(t,tc,pid,'advance',target='recruiting')
check(t.post(f'/action/{pid}/edit_draft',data={'csrf':tc,'a':'illegal','b':'illegal'},follow_redirects=False).status_code==403,'draft edit after approval denied')
end=(datetime.now()+timedelta(days=7)).strftime('%Y-%m-%dT%H:%M');action(t,tc,pid,'recruit',a='test',x='2',end=end);rec=maxid('recruitment','recruitment',P);R=f'recruitment_recruitment_id={rec}'
action(s,sc,pid,'apply',x=rec,a='apply');sa=maxid('student_application','application',R)
action(b,bc,pid,'withdraw_application',False,x=sa);check(val(f'SELECT student_application_application_status FROM student_application WHERE student_application_application_id={sa}')=='pending','cannot withdraw another student application')
action(s,sc,pid,'withdraw_application',x=sa);check(val(f'SELECT student_application_application_status FROM student_application WHERE student_application_application_id={sa}')=='withdrawn','withdrawal persisted')
action(s,sc,pid,'apply',x=rec,a='apply again');sa2=maxid('student_application','application',R);check(sa!=sa2,'reapplication retains withdrawn history');action(t,tc,pid,'accept_application',id=sa2);mem=val(f'SELECT project_member_member_id FROM project_member WHERE {P} AND user_account_user_id=3')
action(s,sc,pid,'leave',False);check(val(f'SELECT project_member_left_at FROM project_member WHERE project_member_member_id={mem}') is None,'departure confirmation required')
action(t,tc,pid,'advance',target='executing');action(t,tc,pid,'phase',a='phase',start='2026-12-01',end='2027-01-31');ph=maxid('research_phase','phase',P);action(t,tc,pid,'milestone',x=ph,a='milestone',b='criteria',end='2027-01-31');mi=maxid('milestone','milestone',f'research_phase_phase_id={ph}');action(t,tc,pid,'task',x=mi,a='task',b='desc',end='2027-01-20');ta=maxid('research_task','task',f'milestone_milestone_id={mi}');action(t,tc,pid,'assign',x=ta,y=mem,a='work');ass=maxid('task_assignment','assignment',f'research_task_task_id={ta}')
action(s,sc,pid,'leave',False,confirm='yes');check(val(f'SELECT project_member_left_at FROM project_member WHERE project_member_member_id={mem}') is None,'unfinished task blocks departure')
action(s,sc,pid,'progress',id=ass,percent='100',note='done');action(t,tc,pid,'complete_task',id=ta)
action(t,tc,pid,'budget',a='budget');action(t,tc,pid,'budget_item',a='材料费',amount='100');action(a,ac,pid,'approve_budget');bud=maxid('project_budget','budget',P);bi=maxid('budget_item','budget_item',f'project_budget_budget_id={bud}');action(s,sc,pid,'reimburse',x=bi,a='材料',b=code+'-voucher',amount='10');r=maxid('reimbursement','reimbursement',P)
action(s,sc,pid,'leave',False,confirm='yes');check(val(f'SELECT project_member_left_at FROM project_member WHERE project_member_member_id={mem}') is None,'pending reimbursement blocks departure');action(a,ac,pid,'approve_reimbursement',id=r);action(a,ac,pid,'pay',x=r)
action(s,sc,pid,'output',type='paper',title='paper',identifier='',url='');out=maxid('research_output','output',P);action(s,sc,pid,'claim',id=out,contribution='experiment',order='1');cl=maxid('output_claim','claim',f'research_output_output_id={out}');action(s,sc,pid,'leave',False,confirm='yes');check(val(f'SELECT project_member_left_at FROM project_member WHERE project_member_member_id={mem}') is None,'pending claim blocks departure');action(t,tc,pid,'decide_claim',id=cl,accept='1',comment='ok')
action(s,sc,pid,'leave',confirm='yes');check(val(f'SELECT project_member_left_at FROM project_member WHERE project_member_member_id={mem}') is not None,'departure persisted');check(val(f'SELECT COUNT(*) FROM progress_log WHERE task_assignment_assignment_id={ass}')=='1' and val(f'SELECT ROUND(progress_percent,0) FROM v_task_progress WHERE task_id={ta}')=='100','history and completed task progress retained');check(s.get(f'/project/{pid}').status_code==403,'former member loses private access');check(s.post(f'/action/{pid}/progress',data={'csrf':sc,'id':ass,'percent':'90','note':'illegal'},follow_redirects=False).status_code==403,'former member cannot update progress')
check('Content-Security-Policy'.lower() in t.get('/').headers and t.get('/').headers['cache-control']=='no-store','security headers')
try:app.db(f'CALL sp_require_owner({pid},2)');raise AssertionError('helper executable')
except app.DBError:check(True,'internal helper execution denied')
client=TestClient(app.app)
for i in range(8):assert client.post('/login',data={'username':'wrong','password':'wrong'}).status_code==200
check(client.post('/login',data={'username':'wrong','password':'wrong'}).status_code==429,'login failure throttled')
print(f'{N}/{N} V0.4 checks passed')
