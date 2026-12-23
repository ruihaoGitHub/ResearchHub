"""V0.8 acceptance using a fresh, disposable MySQL demo schema and actual app account.
Run after setup_demo.py and before mutating legacy tests. This script writes test data.
"""
import sys, re
from pathlib import Path
from datetime import date, datetime, timedelta
from urllib.parse import urlparse, parse_qs
from fastapi.testclient import TestClient
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
assert app.DB.startswith('ieee_web_'), 'Only isolated web test DB'
N=0
def check(ok,label):
 global N
 assert ok,label
 N+=1; print('PASS',label,flush=True)
def login(name):
 c=TestClient(app.app);r=c.post('/login',data={'username':name,'password':'Demo2026!'})
 assert r.status_code==200 and r.url.path=='/'
 return c,re.search(r'name="csrf" value="([^"]+)"',r.text).group(1)
def v(sql):return next(iter(app.one(sql).values()))
def last(table,short,where):return v(f'SELECT MAX({table}_{short}_id) FROM {table} WHERE {where}')
def count(table,where='1=1'):return int(v(f'SELECT COUNT(*) FROM {table} WHERE {where}'))
def action(client,pid,key,ok=True,**data):
 c,csrf=client;r=c.post(f'/action/{pid}/{key}',data=dict(csrf=csrf,**data),follow_redirects=False)
 assert r.status_code==303 and ('error=' not in r.headers['location'])==ok,(key,r.status_code,r.headers.get('location'),r.text[:300])
 return r.headers['location']
def state(pid):return v(f'SELECT research_project_project_status FROM research_project WHERE research_project_project_id={pid}')
def denied(client,pid,key,**data):
 c,csrf=client;return c.post(f'/action/{pid}/{key}',data=dict(csrf=csrf,**data),follow_redirects=False).status_code==403
a,t,s,z=[login(n) for n in ('admin','teacher','student_a','student_c')]
today=date.today();end=today+timedelta(days=90);close=(datetime.now()+timedelta(days=7)).strftime('%Y-%m-%dT%H:%M')
base=dict(name='V08 轻量科研计划',goal='研究探索过程和初步结果',start=str(today),end=str(end),mode='1')
check(denied(a,0,'create_quick',**base) and denied(s,0,'create_quick',**base),'create route role restriction')
before=count('research_project')
action(t,0,'create_quick',False,**(base|dict(end=str(today-timedelta(days=1)))))
check(count('research_project')==before,'invalid date does not leave partial project')
pid=int(urlparse(action(t,0,'create_quick',**base)).path.rsplit('/',1)[1]);P=f'research_project_project_id={pid}'
check(state(pid)=='submitted' and count('project_proposal',P)==1 and count('project_member',P)==1,'create and submit stores leader and proposal')
check(v(f'SELECT research_project_project_no FROM research_project WHERE {P}').startswith('R-'),'automatic unique code')
check(v(f'SELECT GROUP_CONCAT(project_status_history_new_status ORDER BY project_status_history_history_id) FROM project_status_history WHERE {P}')=='draft,submitted','transition audit preserved')
proposal=last('project_proposal','proposal',P)
action(a,pid,'decide_proposal',id=proposal,accept='1',comment='同意')
check(state(pid)=='approved','normal administrative approval preserved')
action(t,pid,'publish_recruitment',False,description='招生',capacity='2',end=(datetime.now()-timedelta(days=1)).strftime('%Y-%m-%dT%H:%M'))
check(state(pid)=='approved' and count('recruitment',P)==0,'failed publication leaves approved project unchanged')
action(t,pid,'publish_recruitment',description='招生',capacity='2',end=close)
rec=last('recruitment','recruitment',P)
check(state(pid)=='recruiting' and count('recruitment',P)==1 and count('v_research_opportunities',f'recruit_id={rec}')==1,'publish creates immediately visible recruitment')
action(t,pid,'publish_recruitment',False,description='招生',capacity='2',end=close)
check(count('recruitment',P)==1,'duplicate quick publication blocked')
action(s,pid,'apply',x=rec,a='申请')
application=last('student_application','application',f'recruitment_recruitment_id={rec}')
action(t,pid,'accept_application',id=application)
action(t,pid,'start_execution',False)
check(state(pid)=='recruiting','confirmation required before closing admission')
action(t,pid,'start_execution',confirm='yes')
check(state(pid)=='executing' and v(f'SELECT recruitment_recruitment_status FROM recruitment WHERE recruitment_recruitment_id={rec}')=='closed','start execution closes admissions')
out=dict(type='code',title='实验代码',identifier='',url='',contribution='实现与实验',order='1')
check(denied(z,pid,'output_claim',**out),'nonmember cannot register output')
action(s,pid,'output_claim',False,**(out|dict(order='0')))
check(count('research_output',P)==0,'invalid contribution leaves no partial output')
action(s,pid,'output_claim',**out)
oid=last('research_output','output',P)
cl=last('output_claim','claim',f'research_output_output_id={oid}')
check(count('research_output',P)==1 and v(f'SELECT output_claim_claim_status FROM output_claim WHERE output_claim_claim_id={cl}')=='pending','register and claim in one call')
action(s,pid,'output_claim',False,**out)
check(count('research_output',P)==1,'repeated quick registration blocked')
check(count('v_student_output_claim_status',f'project_id={pid} AND student_id=3 AND status=\'pending\'')==1 and '待教师确认' in s[0].get('/').text,'student sees own pending claim')
check(count('v_student_confirmed_outputs',f'project_id={pid} AND student_id=3')==0,'unreviewed contribution not in verified portfolio')
action(t,pid,'final_quick',False,materials='总结')
check(state(pid)=='executing' and count('project_review',P)==0,'midterm still required')
action(t,pid,'midterm_quick',materials='中期汇报')
r=last('project_review','review',P);action(a,pid,'decide_review',id=r,accept='1',comment='通过')
action(t,pid,'final_quick',False,materials='总结')
check(state(pid)=='executing','pending claim blocks closure')
action(t,pid,'decide_claim',id=cl,accept='1',comment='确认贡献')
check(count('v_student_confirmed_outputs',f'project_id={pid} AND student_id=3')==1,'verified portfolio updated after approval')
action(t,pid,'phase',a='研究探索',start=str(today),end=str(end));phase=last('research_phase','phase',P)
action(t,pid,'final_quick',False,materials='总结')
check(state(pid)=='executing','open optional plan still blocks closure')
action(t,pid,'complete_phase',id=phase)
check(v(f'SELECT research_phase_phase_status FROM research_phase WHERE research_phase_phase_id={phase}')=='completed','phase may complete without inventing a milestone')
action(t,pid,'final_quick',materials='总结')
check(state(pid)=='closing','final submitted after blockers clear')
r=last('project_review','review',P);action(a,pid,'decide_review',id=r,accept='1',comment='验收')
check(state(pid)=='closed','final approved')
# A separate project genuinely has no task or output records.
pid2=int(urlparse(action(t,0,'create_quick',**(base|dict(name='V08 无定量产出探索',mode='0')))).path.rsplit('/',1)[1]);P2=f'research_project_project_id={pid2}'
check(state(pid2)=='draft' and count('project_proposal',P2)==0,'save draft only')
action(t,pid2,'proposal',materials='研究计划');pr=last('project_proposal','proposal',P2);action(a,pid2,'decide_proposal',id=pr,accept='1',comment='通过')
action(t,pid2,'publish_recruitment',description='招生',capacity='1',end=close);action(t,pid2,'start_execution',confirm='yes')
action(t,pid2,'midterm_quick',materials='探索过程')
r=last('project_review','review',P2);action(a,pid2,'decide_review',id=r,accept='1',comment='通过')
action(t,pid2,'final_quick',materials='如实记录负结果、研究过程和限制')
r=last('project_review','review',P2);action(a,pid2,'decide_review',id=r,accept='1',comment='通过')
check(state(pid2)=='closed' and count('research_phase',P2)==0 and count('research_output',P2)==0,'no invented milestones or outputs for legitimate closure')
# Prove low privilege account may not call internal closure helper.
try:
 app.db(f'CALL sp_check_closure({pid2})')
 raise AssertionError('internal helper exposed')
except app.DBError:check(True,'internal procedure execution denied')
print(f'{N}/{N} V0.8 real-MySQL checks passed')
