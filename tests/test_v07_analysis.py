"""Actual DB and ASGI validation of the admin analytic views and export. Run on --showcase fixture."""
import csv,io,sys
from decimal import Decimal
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
from fastapi.testclient import TestClient
from bs4 import BeautifulSoup
N=0
def check(ok,label):
 global N
 assert ok,label
 N+=1;print('PASS',label,flush=True)
def val(sql):return next(iter(app.one(sql).values()))
def login(name):
 c=TestClient(app.app);r=c.post('/login',data={'username':name,'password':'Demo2026!'});assert r.status_code==200;return c,BeautifulSoup(r.text,'html.parser')
a,ah=login('admin');t,th=login('teacher');s,sh=login('student_a')
check(ah.select_one('#analysis-title') is not None,'admin report present')
check(th.select_one('#analysis-title') is None and sh.select_one('#analysis-title') is None,'report hidden from teacher/student')
check(t.get('/export/analysis').status_code==403 and s.get('/export/analysis').status_code==403,'analysis export role restriction')
check(TestClient(app.app).get('/export/analysis').status_code==401,'anonymous export denied')
x=app.admin_analysis();stats=app.one('SELECT * FROM v_admin_statistics')
check(x['total']==int(stats['projects'])==int(val('SELECT COUNT(*) FROM research_project')),'state counts reconcile with base table')
check(sum(r['count'] for r in x['outputs'])==int(stats['outputs'])==int(val('SELECT COUNT(*) FROM research_output')),'output counts reconcile with base table')
check(len(x['projects'])==len({p['id'] for p in x['projects']})==x['total'],'project analysis one row per project')
check(sum(Decimal(r['budget']) for r in x['projects'])==Decimal(stats['budget']),'approved budgets reconcile')
check(sum(Decimal(r['committed']) for r in x['projects'])==Decimal(stats['committed']),'commitments reconcile')
paid=Decimal(val("SELECT COALESCE(SUM(i.reimbursement_item_amount),0) FROM reimbursement_item i JOIN reimbursement r USING(reimbursement_reimbursement_id) JOIN budget_item bi USING(budget_item_budget_item_id) JOIN project_budget pb USING(project_budget_budget_id) WHERE r.reimbursement_reimbursement_status='paid' AND pb.project_budget_budget_status='approved'"))
check(sum(Decimal(r['paid']) for r in x['projects'])==paid,'paid amounts reconcile')
check(all(Decimal(r['paid'])<=Decimal(r['committed'])<=Decimal(r['budget']) for r in x['projects']),'budget segmentation consistent')
check(all(int(r['students'])==int(val(f"SELECT COUNT(DISTINCT m.user_account_user_id) FROM project_member m JOIN user_account u USING(user_account_user_id) WHERE m.research_project_project_id={int(r['id'])} AND m.project_member_left_at IS NULL AND u.user_account_system_role='student'")) for r in x['projects']),'students counted distinctly per project')
check(any(r['code']=='P002' and r['deadline_flag']=='due_soon' for r in x['alerts']),'30-day alert visible for synthetic P002')
check('科研培养分析报表' in a.get('/?q=nonexistent').text and '暂无符合条件的课题' in a.get('/?q=nonexistent').text,'global analysis independent of list filter')
r=a.get('/export/analysis');data=list(csv.reader(io.StringIO(r.content.decode('utf-8-sig'))));check(r.status_code==200 and r.content.startswith(b'\xef\xbb\xbf') and len(data)==x['total']+1,'analysis export BOM and row count')
bycode={r['code']:r for r in x['projects']};check(all(Decimal(row[7])==Decimal(bycode[row[0]]['budget']) and Decimal(row[8])==Decimal(bycode[row[0]]['committed']) and Decimal(row[9])==Decimal(bycode[row[0]]['paid']) for row in data[1:]),'export numeric values match analysis views')
check(all(0<=r['paid_pct']<=100 and 0<=r['reserved_pct']<=100 and r['paid_pct']+r['reserved_pct']<=100.000001 for r in x['funded']),'budget graphic bounded')
check(len(x['outputs'])>=3 and len(x['funded'])>=2,'showcase includes varied outputs and budget scenarios')
print(f'{N}/{N} V0.7 analysis checks passed')
print('Showcase totals:',stats,'paid:',paid,'alerts:',len(x['alerts']))
