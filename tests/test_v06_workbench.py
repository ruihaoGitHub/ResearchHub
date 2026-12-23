"""V0.6 UI-specific checks using real MySQL. Run on isolated seeded database."""
import sys,re,csv,io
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
def login(name):
 c=TestClient(app.app);r=c.post('/login',data={'username':name,'password':'Demo2026!'});assert r.status_code==200 and r.url.path=='/'
 return c,BeautifulSoup(r.text,'html.parser')
a,ah=login('admin');t,th=login('teacher');s,sh=login('student_a');z,zh=login('student_c')
check('科研培养概览' in ah.h1.text and '我的科研工作台' in th.h1.text and '我的科研空间' in sh.h1.text,'role-specific headings')
check(ah.select_one('form[action="/action/1/approve_reimbursement"]') is not None,'admin pending direct action')
check(th.select_one('form[action="/action/1/accept_application"]') is not None,'teacher pending direct action')
check(sh.select_one('form[action="/action/1/accept_application"]') is None,'student cannot see teacher approvals')
check(zh.select_one('form[action="/action/1/accept_invitation"]') is not None and sh.select_one('form[action="/action/1/accept_invitation"]') is None,'invitation scoped to recipient')
check(zh.select_one('form[action="/action/1/apply"]') is not None,'opportunity form inline')
check(s.get('/project/2?fragment=1').status_code==403,'private project fragment authorization')
r=t.get('/project/2?fragment=1');check(r.status_code==200 and '<html' not in r.text and '阶段与任务' in r.text,'project fragment rendering')
def readcsv(c,url):
 r=c.get(url);assert r.status_code==200 and r.headers['content-type'].startswith('text/csv') and r.content.startswith(b'\xef\xbb\xbf');return list(csv.reader(io.StringIO(r.content.decode('utf-8-sig'))))
check(len(readcsv(a,'/export/statistics'))==2,'global CSV summary')
check(len(readcsv(a,'/export/projects?q=P001'))==2,'filtered project export')
check(len(readcsv(a,'/export/budget'))>=2,'budget export')
check(s.get('/export/budget').status_code==403 and t.get('/export/statistics').status_code==403,'admin export role restriction')
check(a.get('/export/portfolio').status_code==403,'student export role restriction')
check(len(readcsv(s,'/export/portfolio'))>=2 and len(readcsv(z,'/export/portfolio'))==1,'portfolio only own memberships')
check(len(readcsv(s,'/export/outputs'))>=2 and len(readcsv(z,'/export/outputs'))==1,'confirmed output export scoped to student')
csrf=th.select_one('input[name=csrf]')['value'];r=t.post('/action/1/accept_application',data={'csrf':csrf,'id':'1','return_home':'1'},follow_redirects=False)
check(r.status_code==303 and r.headers['location'].startswith('/?notice='),'direct decision returns to workbench')
check(app.one('SELECT student_application_application_status s FROM student_application WHERE student_application_application_id=1')['s']=='accepted','direct decision persisted')
check('教师' in t.get('/').text and app.one('SELECT remaining FROM v_research_opportunities WHERE recruit_id=1')['remaining']=='0','remaining capacity recalculated')
check(not any(x['recruit_id']=='1' for x in app.rows('SELECT * FROM v_research_opportunities WHERE remaining>0')),'full recruitment removed from available view query')
check(BeautifulSoup(t.get('/').text,'html.parser').select_one('form[action="/action/1/accept_application"]') is None,'full recruitment disables direct acceptance')
check(len(readcsv(s,'/export/portfolio'))>=3,'portfolio refreshes after admission')
print(f'{N}/{N} V0.6 workbench checks passed')
