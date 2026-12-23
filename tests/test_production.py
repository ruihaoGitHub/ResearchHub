"""Production authentication, account management, clean initialization (disposable database only)."""
import re
import sys
from pathlib import Path
from fastapi.testclient import TestClient
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
assert app.MODE=='production' and app.SECURE_COOKIE
assert app.one('SELECT COUNT(*) n FROM research_project')['n']=='0'
assert app.one('SELECT COUNT(*) n FROM user_account')['n']=='1'
# TestClient uses HTTPS semantics; the same app interacts with a real MySQL instance.
def client():return TestClient(app.app,base_url='https://campus.test')
def token(html,name):
    return re.search(fr'name="{name}" value="([^"]+)"',html).group(1)
def login(c,name,pw):
    t=token(c.get('/login').text,'login_token')
    return c.post('/login',data={'username':name,'password':pw,'login_token':t},follow_redirects=False)
def change(c,old,new):
    t=token(c.get('/account/password').text,'csrf')
    r=c.post('/account/password',data={'csrf':t,'current':old,'password':new,'confirmation':new},follow_redirects=False)
    assert r.status_code==303 and r.headers['location']=='/login'
def manage(c,**data):
    t=token(c.get('/accounts').text,'csrf')
    r=c.post('/accounts',data=dict(csrf=t,**data),follow_redirects=False)
    assert r.status_code==303 and 'notice=' in r.headers['location'],r.headers.get('location')
a=client();t=client();s=client()
assert a.post('/login',data={'username':'admin','password':'Demo2026!'}).status_code==403
r=login(a,'campus_admin','Init-test-only-123!')
assert r.headers['location']=='/account/password' and 'Secure' in r.headers.get('set-cookie','')
assert a.get('/',follow_redirects=False).headers['location']=='/account/password'
change(a,'Init-test-only-123!','Changed-admin-123!')
assert login(a,'campus_admin','Changed-admin-123!').headers['location']=='/'
assert a.get('/').status_code==200 and '科研培养概览' in a.get('/').text
assert a.post('/accounts',data={'operation':'create'}).status_code==403
manage(a,operation='create',login='teacher_live',name='教师测试',role='teacher',identity='T-01',department='计算机学院',password='Init-teacher-123!')
manage(a,operation='create',login='student_live',name='学生测试',role='student',identity='S-01',department='计算机',class_name='2026',password='Init-student-123!')
assert login(t,'teacher_live','Init-teacher-123!').headers['location']=='/account/password'
change(t,'Init-teacher-123!','Changed-teacher-123!')
assert login(t,'teacher_live','Changed-teacher-123!').headers['location']=='/'
assert t.get('/accounts').status_code==403 and t.get('/export/analysis').status_code==403
assert t.get('/').status_code==200 and '我的科研工作台' in t.get('/').text
assert login(s,'student_live','Init-student-123!').headers['location']=='/account/password'
change(s,'Init-student-123!','Changed-student-123!')
assert login(s,'student_live','Changed-student-123!').headers['location']=='/'
assert s.get('/').status_code==200 and '我的科研空间' in s.get('/').text
sid=app.one("SELECT user_account_user_id id FROM user_account WHERE user_account_login_name='student_live'")['id']
manage(a,operation='disable',target=sid)
assert s.get('/').url.path=='/login'
manage(a,operation='enable',target=sid)
assert s.get('/').url.path=='/login' # old session cannot revive
manage(a,operation='reset',target=sid,password='Reset-student-123!')
assert login(s,'student_live','Reset-student-123!').headers['location']=='/account/password'
assert app.one('SELECT COUNT(*) n FROM account_audit')['n']=='9'
print('PASS clean production database, first login, password change, three roles, CSRF, role isolation, disable/enable, reset, audit')
