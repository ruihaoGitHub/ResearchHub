"""Repeat 5 pairs of independent admission and reimbursement calls. Writes only disposable demo DB.
Set IEEE_DB and IEEE_MYSQL_COMMAND to a fresh or disposable seeded IEEE Web database.
"""
import sys,threading,concurrent.futures,uuid,json
from pathlib import Path
from datetime import datetime,timedelta
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
assert app.DB.startswith('ieee_web_')
def call(proc,*args):return app.db('CALL '+proc+'('+','.join(map(app.sqlval,args))+');')
def write(op,actor,pid,**d):return call('sp_portal_write',op,actor,pid,json.dumps(d))
def val(sql):return next(iter(app.one(sql).values()))
def latest(t,c,w):return int(val(f'SELECT MAX({t}_{c}_id) FROM {t} WHERE {w}'))
def race(fn,ids):
 barrier=threading.Barrier(2)
 def work(i):
  barrier.wait()
  try:fn(i);return 'success'
  except app.DBError as e:return str(e)
 with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:return list(pool.map(work,ids))
for i in range(5):
 code='RACE-'+uuid.uuid4().hex[:10]
 pid=int(call('sp_create_project',2,code,'并发实验','synthetic','2026-12-01','2027-08-01').splitlines()[-1]);P=f'research_project_project_id={pid}'
 call('sp_submit_proposal',pid,2,'test');pr=latest('project_proposal','proposal',P);call('sp_decide_proposal',pr,1,1,'ok');call('sp_advance_project',pid,2,'recruiting')
 write('recruit',2,pid,a='test',x=1,end=(datetime.now()+timedelta(days=2)).strftime('%Y-%m-%d %H:%M:%S'));rec=latest('recruitment','recruitment',P)
 for u in [3,4]:write('apply',u,pid,x=rec,a='test')
 ids=[int(r['id']) for r in app.rows(f'SELECT student_application_application_id id FROM student_application WHERE recruitment_recruitment_id={rec}')]
 result=race(lambda x:call('sp_accept_member','application',x,2),ids)
 assert result.count('success')==1 and 'Recruitment full' in result,result
 assert val(f'SELECT COUNT(*) FROM project_member WHERE {P} AND project_member_member_role="student"')=='1'
 print(f'PASS admission pair {i+1}: one success, one full',flush=True)
 call('sp_advance_project',pid,2,'executing');write('budget',2,pid,a='test');write('budget_item',2,pid,a='材料费',amount='10000');write('approve_budget',1,pid)
 bud=latest('project_budget','budget',P);bi=latest('budget_item','budget_item',f'project_budget_budget_id={bud}')
 # One teacher submits both requests; independent approval transactions compete.
 write('reimburse',2,pid,x=bi,a='initial',b=code+'-0',amount='8000');r=latest('reimbursement','reimbursement',P);call('sp_approve_reimbursement',r,1);write('pay',1,pid,x=r)
 for j in [1,2]:write('reimburse',2,pid,x=bi,a='test',b=code+f'-{j}',amount='1500')
 ids=[int(r['id']) for r in app.rows(f'SELECT reimbursement_reimbursement_id id FROM reimbursement WHERE {P} AND reimbursement_reimbursement_status="pending"')]
 result=race(lambda x:call('sp_approve_reimbursement',x,1),ids)
 assert result.count('success')==1 and 'Budget exceeded' in result,result
 assert val(f'SELECT remaining_amount FROM v_budget_execution WHERE budget_item_id={bi}')=='500.00'
 print(f'PASS reimbursement pair {i+1}: one success, one budget exceeded; remaining 500',flush=True)
print('10/10 paired concurrency checks passed; not a load/stress test')
