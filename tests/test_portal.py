"""Run on fresh seeded demo database only. HTTP test via ASGI, actual MySQL account."""
import sys,os,re,uuid
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
from fastapi.testclient import TestClient
from datetime import datetime,timedelta
assert app.DB.startswith('ieee_web_'), 'Only isolated web test DB'
clients={}; tokens={}
def login(name):
 c=TestClient(app.app); r=c.post('/login',data={'username':name,'password':'Demo2026!'});assert r.url.path=='/' and r.status_code==200;clients[name]=c; tokens[id(c)]=re.search(r'name="csrf" value="([^"]+)"',r.text).group(1); print('PASS login',name,flush=True);return c
def token(c,path='/'):
 r=c.get(path); assert r.status_code==200,(r.status_code,r.text[:300]); return re.search(r'name="csrf" value="([^"]+)"',r.text).group(1)
def act(c,pid,key,**d):
 d['csrf']=tokens[id(c)];r=c.post(f'/action/{pid}/{key}',data=d,follow_redirects=False);assert r.status_code==303 and 'error=' not in r.headers['location'],(key,r.status_code,r.headers.get('location'),r.text[:300]);print('PASS action',key,flush=True);return r.headers['location']
def val(sql):return next(iter(app.one(sql).values()))
def last(table,short,where='1=1'):return val(f'SELECT MAX({table}_{short}_id) FROM {table} WHERE {where}')
a=login('admin');t=login('teacher');s=login('student_a');b=login('student_b');other=login('student_c')
assert TestClient(app.app).get('/project/1').status_code==401;print('PASS anonymous access blocked',flush=True)
assert other.get('/project/2').status_code==403;print('PASS private project access blocked',flush=True)
assert a.post('/action/0/create',data={'csrf':token(a)}).status_code==403;print('PASS admin cannot impersonate teacher',flush=True)
assert t.post('/action/0/create',data={}).status_code==403;print('PASS CSRF check',flush=True)
code='WEB-'+uuid.uuid4().hex[:8]
pid=int(act(t,0,'create',code=code,name='灵巧手接触动力学研究',goal='验证碰撞预测与接触状态估计',start='2026-12-01',end='2027-06-01').split('/')[2].split('?')[0]);P=f'research_project_project_id={pid}'
act(t,pid,'proposal',materials='研究方案与预期成果');pro=last('project_proposal','proposal',P)
assert t.post(f'/action/{pid}/decide_proposal',data={'csrf':token(t,f'/project/{pid}'),'id':pro,'accept':'1','comment':'越权'}).status_code==403;print('PASS teacher cannot approve proposal',flush=True)
act(a,pid,'decide_proposal',id=pro,accept='1',comment='同意立项');act(t,pid,'advance',target='recruiting')
now=datetime.now();close=(now+timedelta(days=7)).strftime('%Y-%m-%dT%H:%M');act(t,pid,'recruit',a='招募研究同学',x='2',end=close);rec=last('recruitment','recruitment',P)
act(s,pid,'apply',x=rec,a='希望参与研究');sa=last('student_application','application',f'recruitment_recruitment_id={rec}');act(t,pid,'accept_application',id=sa)
act(t,pid,'invite',x=rec,y='2',a='邀请参与研究');inv=last('teacher_invitation','invitation',f'recruitment_recruitment_id={rec}');act(b,pid,'accept_invitation',id=inv)
assert val(f'SELECT COUNT(*) FROM project_member WHERE {P}')=='3';print('PASS membership persisted',flush=True)
act(t,pid,'advance',target='executing');assert other.get(f'/project/{pid}').status_code==403;print('PASS non-member execution data hidden',flush=True)
act(t,pid,'phase',a='问题验证',start='2026-12-01',end='2027-01-31');ph=last('research_phase','phase',P)
act(t,pid,'milestone',x=ph,a='刚度扫描',b='完成可复现实验',end='2027-01-31');mi=last('milestone','milestone',f'research_phase_phase_id={ph}')
act(t,pid,'task',x=mi,a='碰撞预测实验',b='整理实验曲线',end='2027-01-20');ta=last('research_task','task',f'milestone_milestone_id={mi}')
mem=val(f'SELECT project_member_member_id FROM project_member WHERE {P} AND user_account_user_id=3');act(t,pid,'assign',x=ta,y=mem,a='运行并记录实验');ass=last('task_assignment','assignment',f'research_task_task_id={ta}')
act(s,pid,'progress',id=ass,percent='100',note='已完成');act(t,pid,'complete_task',id=ta);act(t,pid,'complete_milestone',id=mi);act(t,pid,'complete_phase',id=ph)
act(t,pid,'budget',a='设备与实验预算');act(t,pid,'budget_item',a='材料费',amount='10000');act(a,pid,'approve_budget');bud=last('project_budget','budget',P);bi=last('budget_item','budget_item',f'project_budget_budget_id={bud}')
act(s,pid,'reimburse',x=bi,a='实验耗材',b=code+'-V1',amount='1200');reim=last('reimbursement','reimbursement',P);act(a,pid,'approve_reimbursement',id=reim);act(a,pid,'pay',x=reim)
act(s,pid,'output',type='paper',title='非光滑动力学实验报告',identifier='',url='');out=last('research_output','output',P);act(s,pid,'claim',id=out,contribution='实验',order='1');cl=last('output_claim','claim',f'research_output_output_id={out}');act(t,pid,'decide_claim',id=cl,accept='1',comment='确认贡献')
start=(now-timedelta(hours=2)).strftime('%Y-%m-%dT%H:%M');end=(now-timedelta(hours=1)).strftime('%Y-%m-%dT%H:%M');act(t,pid,'activity',kind='meeting',topic='科研组会',start=start,end=end,location='实验室',minutes='讨论实验结果');ac=last('academic_activity','activity',P);act(s,pid,'attendance',id=ac,status='present')
act(t,pid,'change',kind='end_date',value='2027-07-01',reason='增加验证周期');ch=last('change_request','change',P);act(a,pid,'decide_change',id=ch,accept='1',comment='批准延期')
act(t,pid,'review',kind='midterm',materials='中期实验记录');rv=last('project_review','review',P);act(a,pid,'decide_review',id=rv,accept='1',comment='通过');act(t,pid,'review',kind='final',materials='成果报告');rv=last('project_review','review',P);act(a,pid,'decide_review',id=rv,accept='1',comment='验收通过')
assert val(f'SELECT research_project_project_status FROM research_project WHERE {P}')=='closed';print('PASS final closed status persisted',flush=True)
assert '师生合作网络' in a.get('/').text and '灵巧手接触动力学研究' in t.get('/').text;print('PASS dashboard render',flush=True)
try:app.db('UPDATE research_project SET research_project_project_name=\'bad\' WHERE '+P);raise AssertionError('direct write allowed')
except app.DBError:print('PASS application DB user direct update denied',flush=True)
print('PROJECT_ID',pid)
