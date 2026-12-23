"""Research management portal backed by MySQL."""
import os, re, json, secrets, hashlib, hmac, subprocess, shlex, time, threading
from pathlib import Path
from fastapi import FastAPI, Request, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse, Response
import csv, io
from urllib.parse import quote
from fastapi.staticfiles import StaticFiles
from jinja2 import Environment, FileSystemLoader, select_autoescape
from datetime import date
from role_dashboard import build_role_dashboard
BASE=Path(__file__).resolve().parent
DB=os.environ.get('IEEE_DB','ieee_web_v08')
assert re.fullmatch(r'[a-zA-Z0-9_]+',DB)
MYSQL=shlex.split(os.environ['IEEE_MYSQL_COMMAND']) if 'IEEE_MYSQL_COMMAND' in os.environ else (['mysql','--defaults-file=app-db.cnf'] if (BASE/'app-db.cnf').exists() else ['mysql','--login-path=ieee_app'])
MODE=os.environ.get('IEEE_MODE','demo')
if MODE not in ('production','demo'):raise RuntimeError('Invalid IEEE_MODE')
SECURE_COOKIE=os.environ.get('IEEE_SECURE_COOKIE','1' if MODE=='production' else '0')=='1'
app=FastAPI(title='科研课题管理',docs_url=None,redoc_url=None,openapi_url=None)
app.mount('/static',StaticFiles(directory=BASE/'static'),name='static')
env=Environment(loader=FileSystemLoader(BASE/'templates'),autoescape=select_autoescape(['html']))
SESSIONS={}; LOCK=threading.Lock(); LOGIN_FAILURES={}
class DBError(Exception):pass

def sqlval(v):
    if v is None:return 'NULL'
    if isinstance(v,int):return str(v)
    return "CONVERT(X'"+str(v).encode('utf-8').hex()+"' USING utf8mb4)"
def db(sql):
    p=subprocess.run(MYSQL+['--batch','--default-character-set=utf8mb4',DB],input="SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;\n"+sql,text=True,encoding="utf-8",capture_output=True,timeout=20,cwd=BASE)
    if p.returncode:
        m=re.search(r'ERROR (\d+) \(.*?\).*?: (.*)',p.stderr)
        # Do not return raw SQL, credentials or stack traces to browser.
        msg=m.group(2) if m and m.group(1)=='1644' else '数据库拒绝该操作（约束冲突、数据格式或状态不合法）'
        print(p.stderr, flush=True) if os.environ.get("IEEE_DEBUG") else None; raise DBError(msg)
    return p.stdout

def unescape(s):
    return re.sub(r'\\([nt0r\\])',lambda m:{'n':'\n','t':'\t','0':'\0','r':'\r','\\':'\\'}[m[1]],s)
def rows(sql):
    lines=db(sql).splitlines()
    if not lines:return []
    keys=lines[0].split('\t'); return [dict(zip(keys,[None if s=='NULL' else unescape(s) for s in line.split('\t')])) for line in lines[1:]]
def one(sql):
    r=rows(sql);return r[0] if r else None

def hash_password(p,salt=None,legacy=False):
    salt=salt or secrets.token_hex(16)
    return ('scrypt$' if legacy else 'scrypt2$')+salt+'$'+hashlib.scrypt(p.encode(),salt=bytes.fromhex(salt),n=16384 if legacy else 32768,r=8,p=1,maxmem=64*1024*1024).hex()
def verify(p,h):
    try:
        if h.split('$')[0] not in ('scrypt','scrypt2'):return False
        return hmac.compare_digest(hash_password(p,h.split('$')[1],h.startswith('scrypt$')),h)
    except (ValueError,IndexError,TypeError,AttributeError):return False
def session(req,required=True,allow_change=False):
    token=req.cookies.get('ieee_session',''); s=SESSIONS.get(token)
    if s and s['expires']>time.time():
        u=one(f"""SELECT u.user_account_user_id id,u.user_account_display_name name,u.user_account_system_role role,
          u.user_account_password_hash credential,COALESCE(c.must_change,0) must_change,COALESCE(c.version,0) version
          FROM user_account u LEFT JOIN account_control c ON c.user_id=u.user_account_user_id
          WHERE u.user_account_user_id={int(s['uid'])} AND u.user_account_account_status='active'""")
        if u and hmac.compare_digest(u['credential'],s['credential']) and u['version']==s['version']:
            if u['must_change']=='1' and not allow_change:raise HTTPException(303,headers={'Location':'/account/password'})
            return dict(id=u['id'],name=u['name'],role=u['role'],csrf=s['csrf'],must_change=u['must_change'])
        with LOCK:SESSIONS.pop(token,None)
    if required:raise HTTPException(401,'请先登录')
    return None
def render(t,**ctx):return HTMLResponse(env.get_template(t).render(**ctx))
def redirect(url):return RedirectResponse(url,status_code=303)
@app.get('/healthz', include_in_schema=False)
def healthz():
    try:
        one('SELECT COUNT(*) AS n FROM v_project_overview')
        if os.getenv('IEEE_MODE') and one('SELECT mode FROM deployment_state WHERE id=1')['mode']!=MODE:raise DBError('Deployment mode mismatch')
    except (DBError, OSError, subprocess.TimeoutExpired):
        return Response(content='database not ready',status_code=503,media_type='text/plain')
    return {'status':'ok'}

@app.get('/favicon.ico', include_in_schema=False)
def favicon():
    return Response(status_code=204)

@app.get('/login')
def login_page():
    token=secrets.token_urlsafe(32)
    resp=render('login.html',error=None,login_token=token)
    resp.set_cookie('ieee_login',token,httponly=True,samesite='strict',secure=SECURE_COOKIE,max_age=600)
    return resp
@app.middleware('http')
async def security_headers(req,call_next):
    response=await call_next(req)
    response.headers['X-Content-Type-Options']='nosniff'
    response.headers['X-Frame-Options']='DENY'
    response.headers['Referrer-Policy']='no-referrer'
    response.headers['Content-Security-Policy']="default-src 'self'; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; form-action 'self'; base-uri 'none'"
    if not req.url.path.startswith('/static/'):response.headers['Cache-Control']='no-store'
    if SECURE_COOKIE:response.headers['Strict-Transport-Security']='max-age=31536000'
    return response
@app.post('/login')
async def login(req:Request):
    f=await req.form(); name=str(f.get('username',''))[:80].strip(); password=str(f.get('password',''))[:256]
    if MODE=='production':
        token=req.cookies.get('ieee_login','')
        if not token or not hmac.compare_digest(token,str(f.get('login_token',''))):raise HTTPException(403,'请重新打开登录页面')
        if one('SELECT mode FROM deployment_state WHERE id=1')['mode']!=MODE:raise HTTPException(503,'部署模式不匹配')
    peer=req.client.host if req.client else 'unknown'; now=time.monotonic()
    keys=(('peer',peer),('account',name.casefold()))
    with LOCK:
        for k in list(LOGIN_FAILURES):
            if LOGIN_FAILURES[k][1]<=now:LOGIN_FAILURES.pop(k,None)
        if any(LOGIN_FAILURES.get(k,(0,0))[0]>=limit for k,limit in zip(keys,(30,8))):return HTMLResponse('登录失败次数过多，请五分钟后重试。',status_code=429)
    u=one(f"""SELECT u.user_account_user_id id,u.user_account_password_hash hash,COALESCE(c.must_change,0) must_change,COALESCE(c.version,0) version
        FROM user_account u LEFT JOIN account_control c ON c.user_id=u.user_account_user_id
        WHERE u.user_account_login_name={sqlval(name)} AND u.user_account_account_status='active'""")
    if not u or not verify(password,u['hash']):
        with LOCK:
            for k in keys:
                count,deadline=LOGIN_FAILURES.get(k,(0,now+300));LOGIN_FAILURES[k]=(count+1,deadline)
        token=secrets.token_urlsafe(32)
        resp=render('login.html',error='账号或密码错误',login_token=token)
        resp.set_cookie('ieee_login',token,httponly=True,samesite='strict',secure=SECURE_COOKIE,max_age=600)
        return resp
    token=secrets.token_urlsafe(32)
    with LOCK:
        LOGIN_FAILURES.pop(keys[1],None)
        for k in list(SESSIONS):
            if SESSIONS[k]['expires']<time.time():SESSIONS.pop(k,None)
        SESSIONS.pop(req.cookies.get('ieee_session',''),None); SESSIONS[token]={'uid':u['id'],'credential':u['hash'],'version':u['version'],'csrf':secrets.token_urlsafe(24),'expires':time.time()+8*3600}
    resp=redirect('/account/password' if u['must_change']=='1' else '/')
    resp.set_cookie('ieee_session',token,httponly=True,samesite='strict',secure=SECURE_COOKIE,max_age=28800)
    resp.delete_cookie('ieee_login',secure=SECURE_COOKIE,samesite='strict')
    return resp
@app.post('/logout')
async def logout(req:Request):
    u=session(req,allow_change=True); f=await req.form(); csrf(u,f); SESSIONS.pop(req.cookies.get('ieee_session',''),None);r=redirect('/login');r.delete_cookie('ieee_session');return r

def csrf(u,f):
    if not hmac.compare_digest(u['csrf'],str(f.get('csrf',''))):raise HTTPException(403,'CSRF 校验失败')

def account_text(f,key,limit,required=True):
    v=str(f.get(key,'')).strip()
    if len(v)>limit or (required and not v):raise ValueError('请检查表单字段长度与必填项')
    return v
def password_value(f,key='password'):
    v=str(f.get(key,''))
    if not 12<=len(v)<=256:raise ValueError('密码须为 12–256 个字符')
    return v
def call_account(proc,args):
    db('CALL '+proc+'('+','.join(map(sqlval,args))+');')
@app.get('/account/password')
def password_page(req:Request):
    u=session(req,allow_change=True)
    return render('password.html',u=u,error=None)
@app.post('/account/password')
async def password_change(req:Request):
    u=session(req,allow_change=True);f=await req.form();csrf(u,f)
    try:
        p=password_value(f)
        old=str(f.get('current',''))[:256]
        if p!=f.get('confirmation') or p==old:raise ValueError('请确认两次新密码一致且不同于旧密码')
        credential=one(f"SELECT user_account_password_hash h FROM user_account WHERE user_account_user_id={int(u['id'])}")['h']
        if not verify(old,credential):raise ValueError('当前密码错误')
        call_account('sp_change_account_password',[int(u['id']),credential,hash_password(p)])
    except (ValueError,DBError) as e:return render('password.html',u=u,error=str(e))
    with LOCK:
        SESSIONS.pop(req.cookies.get('ieee_session',''),None)
    resp=redirect('/login');resp.delete_cookie('ieee_session',secure=SECURE_COOKIE,samesite='strict');return resp
def account_admin(req):
    u=session(req)
    if u['role']!='admin':raise HTTPException(403,'仅管理人员可管理账号')
    return u
@app.get('/accounts')
def accounts(req:Request):
    u=account_admin(req)
    people=rows("""SELECT u.user_account_user_id id,u.user_account_login_name login_name,u.user_account_display_name name,
    u.user_account_system_role role,u.user_account_account_status status,COALESCE(c.must_change,0) must_change
    FROM user_account u LEFT JOIN account_control c ON c.user_id=u.user_account_user_id ORDER BY u.user_account_user_id DESC""")
    audit=rows("""SELECT a.occurred_at time,a.event,u.user_account_display_name actor,t.user_account_display_name target
    FROM account_audit a JOIN user_account u ON u.user_account_user_id=a.actor_id JOIN user_account t ON t.user_account_user_id=a.target_id ORDER BY a.id DESC LIMIT 50""")
    return render('accounts.html',u=u,people=people,audit=audit,error=req.query_params.get('error',''),notice=req.query_params.get('notice',''))
@app.post('/accounts')
async def accounts_write(req:Request):
    u=account_admin(req);f=await req.form();csrf(u,f)
    op=str(f.get('operation',''))
    try:
        uid=int(u['id']); target=0; login=name=role=credential=identity=department=class_name=email=''
        if op=='create':
            login=account_text(f,'login',80);name=account_text(f,'name',80);role=account_text(f,'role',20)
            if not re.fullmatch(r'[A-Za-z0-9_.@-]{3,80}',login) or role not in ('teacher','student'):raise ValueError('请检查账号和角色')
            identity=account_text(f,'identity',30);department=account_text(f,'department',100);class_name=account_text(f,'class_name',80,role=='student');email=account_text(f,'email',160,False)
            credential=hash_password(password_value(f))
        elif op in ('reset','disable','enable'):
            target=int(f.get('target',0))
            if target<1:raise ValueError('请选择账号')
            if op=='reset':credential=hash_password(password_value(f))
        else:raise ValueError('无效操作')
        call_account('sp_manage_account',[uid,op,target,login,name,role,credential,identity,department,class_name,email])
        return redirect('/accounts?'+urlencode({'notice':'账号操作已完成'}))
    except (ValueError,DBError) as e:return redirect('/accounts?'+urlencode({'error':str(e)[:200]}))

STATUS={'disabled':'已停用','draft':'草稿','submitted':'待立项','approved':'已批准','recruiting':'招募中','executing':'执行中','closing':'待结题','closed':'已结题','pending':'待处理','rejected':'已驳回','completed':'已完成','active':'进行中','accepted':'已接受','open':'开放','paid':'已支付','present':'出席','absent':'缺席','excused':'请假','leader':'负责人','student':'学生','teacher':'教师','admin':'管理员','midterm':'中期','final':'结题','application':'主动申请','invitation':'教师邀请','direct':'直接加入','withdrawn':'已撤回'}
env.filters['status']=lambda v:STATUS.get(v,v or '—')

def project_access(pid,u):
    uid=int(u['id']); p=one(f'''SELECT p.research_project_project_id id,p.research_project_project_name name,p.research_project_project_no code,p.research_project_objective goal,p.research_project_start_date `start`,p.research_project_end_date `end`,p.research_project_project_status status,t.user_account_user_id owner,(SELECT COUNT(*) FROM project_member m WHERE m.research_project_project_id=p.research_project_project_id AND m.user_account_user_id={uid} AND m.project_member_left_at IS NULL) `member` FROM research_project p JOIN teacher_profile t USING(teacher_profile_teacher_id) WHERE p.research_project_project_id={pid}''')
    if not p:raise HTTPException(404,'课题不存在')
    owner=u['role']=='teacher' and p['owner']==u['id']; member=p['member']!='0'; admin=u['role']=='admin'
    if not (owner or member or admin or p['status']=='recruiting'):raise HTTPException(403,'不可访问该课题')
    return p,owner,member,admin
def workbench_projects(u):
    uid=int(u['id']); role=u['role']
    scope='1=1' if role=='admin' else f"(owner_id={uid} OR EXISTS(SELECT 1 FROM project_member m WHERE m.research_project_project_id=v_project_overview.id AND m.user_account_user_id={uid} AND m.project_member_left_at IS NULL))"
    return rows(f'SELECT * FROM v_project_overview WHERE {scope} ORDER BY id DESC')

def filtered_projects(projects,q,status):
    return [p for p in projects if (not q or q.casefold() in ' '.join([p['name'],p['code'],p['owner']]).casefold()) and (not status or p['status']==status)]

# Read models for the management report. All data remains global, independent of project-list filters.
ANALYSIS_STATES=['draft','submitted','approved','recruiting','executing','closing','closed']
ANALYSIS_COLORS=['#c3ceca','#c18b45','#85a49f','#5d9e9b','#146c66','#7f83a4','#437a51']
OUTPUT_LABELS={'paper':'论文','code':'代码','patent':'专利','report':'研究报告'}
def admin_analysis():
    from decimal import Decimal
    counts={r['status']:int(r['project_count']) for r in rows('SELECT * FROM v_admin_status_distribution')}
    keys=ANALYSIS_STATES+[k for k in counts if k not in ANALYSIS_STATES]
    total=sum(counts.values()); pos=0; segments=[]; states=[]
    for i,k in enumerate(keys):
        n=counts.get(k,0); color=ANALYSIS_COLORS[i%len(ANALYSIS_COLORS)]
        states.append(dict(key=k,label=STATUS.get(k,k),count=n,color=color))
        if n and total:
            end=pos+n/total*100;segments.append(f'{color} {pos:.6f}% {end:.6f}%');pos=end
    outputs=rows('SELECT * FROM v_admin_output_distribution ORDER BY output_count DESC,output_type')
    outputs=[dict(label=OUTPUT_LABELS.get(r['output_type'],r['output_type']),count=int(r['output_count'])) for r in outputs]
    projects=rows('SELECT * FROM v_admin_project_analysis ORDER BY deadline,id')
    funded=[r for r in projects if Decimal(r['budget'])>0]
    funded.sort(key=lambda r: Decimal(r['budget']),reverse=True)
    for r in funded:
        budget=Decimal(r['budget']);paid=Decimal(r['paid']);committed=Decimal(r['committed'])
        r['paid_pct']=float(max(0,min(100,paid/budget*100)))
        r['reserved_pct']=float(max(0,min(100-r['paid_pct'],(committed-paid)/budget*100)))
    participants=sorted((r for r in projects if int(r['students'])>0),key=lambda r:-int(r['students']))
    total_budget=sum((Decimal(r['budget']) for r in projects),Decimal(0))
    total_committed=sum((Decimal(r['committed']) for r in projects),Decimal(0))
    total_paid=sum((Decimal(r['paid']) for r in projects),Decimal(0))
    money=lambda v:f'{v:,.2f}'
    budget_totals=dict(budget=money(total_budget),committed=money(total_committed),paid=money(total_paid),reserved=money(total_committed-total_paid),remaining=money(total_budget-total_committed),percent=f'{total_committed/total_budget*100:.1f}' if total_budget else '—')
    return dict(total=total,states=states,gradient=','.join(segments) or '#e3eeeb 0% 100%',outputs=outputs,output_max=max([r['count'] for r in outputs]+[1]),projects=projects,funded=funded,participants=participants,student_max=max([int(r['students']) for r in participants]+[1]),alerts=[r for r in projects if r['deadline_flag']!='normal'],budget_totals=budget_totals)

@app.get('/')
def home(req:Request):
    u=session(req,False)
    if not u:return redirect('/login')
    uid=int(u['id']); role=u['role']; all_projects=workbench_projects(u)
    q=req.query_params.get('q','').strip()[:100]; status=req.query_params.get('status','')
    projects=filtered_projects(all_projects,q,status)
    pending=rows(f"SELECT w.*,p.name project_name FROM v_workbench_pending w JOIN v_project_overview p ON p.id=w.project_id WHERE w.role={sqlval(role)} AND (w.actor_id={uid} OR w.role='admin') ORDER BY w.project_id,w.kind,w.item_id")
    for item in pending:
        item['actions']=[OPS[k] for k in (item['action_key'],item['alt_key']) if k in OPS]
    stats=one('SELECT * FROM v_admin_statistics') if role=='admin' else None
    analysis=admin_analysis() if role=='admin' else None
    portfolio=outputs=history=opportunities=claim_status=[]
    claimable={}
    if role=='student':
        portfolio=rows(f'SELECT * FROM v_student_portfolio WHERE student_id={uid} ORDER BY joined DESC')
        outputs=rows(f'SELECT * FROM v_student_confirmed_outputs WHERE student_id={uid} ORDER BY project_id,title')
        claim_status=rows(f"SELECT c.* FROM v_student_output_claim_status c WHERE c.student_id={uid} AND c.status IN ('pending','rejected') AND NOT EXISTS(SELECT 1 FROM v_student_output_claim_status newer WHERE newer.student_id=c.student_id AND newer.output_id=c.output_id AND newer.claim_id>c.claim_id) ORDER BY c.claimed_at DESC,c.claim_id DESC")
        for r in rows(f"""SELECT o.research_project_project_id project_id,o.research_output_output_id id,o.research_output_title name
        FROM research_output o JOIN project_member m USING(research_project_project_id)
        JOIN research_project p USING(research_project_project_id)
        WHERE m.user_account_user_id={uid} AND m.project_member_left_at IS NULL AND p.research_project_project_status='executing'
         AND NOT EXISTS(SELECT 1 FROM output_claim c WHERE c.research_output_output_id=o.research_output_output_id AND c.project_member_member_id=m.project_member_member_id AND c.output_claim_claim_status IN ('pending','approved'))
        ORDER BY o.research_output_title,o.research_output_output_id"""):
            claimable.setdefault(r['project_id'],[]).append((r['id'],r['name']))
        history=rows(f'SELECT * FROM v_student_application_history WHERE student_id={uid} ORDER BY time DESC')
        opportunities=rows(f"SELECT * FROM v_research_opportunities v WHERE remaining>0 AND NOT EXISTS(SELECT 1 FROM project_member m WHERE m.research_project_project_id=v.project_id AND m.user_account_user_id={uid} AND m.project_member_left_at IS NULL) AND NOT EXISTS(SELECT 1 FROM student_application a JOIN student_profile s USING(student_profile_student_id) WHERE a.recruitment_recruitment_id=v.recruit_id AND s.user_account_user_id={uid} AND a.student_application_application_status='pending') ORDER BY deadline")
    coop_scope='1=1' if role=='admin' else f'(teacher_user_id={uid} OR student_user_id={uid})'
    coop=rows(f"SELECT t.user_account_display_name teacher,s.user_account_display_name student,shared_projects `count` FROM v_teacher_student_cooperation JOIN user_account t ON t.user_account_user_id=teacher_user_id JOIN user_account s ON s.user_account_user_id=student_user_id WHERE {coop_scope} ORDER BY shared_projects DESC")
    # Project-specific shortcuts; no new navigation. View scoped to owned projects.
    readiness={}
    review_states={}
    if role=='teacher':
        readiness={r['project_id']:r for r in rows(f"SELECT v.* FROM v_project_closure_readiness v JOIN v_project_overview p ON p.id=v.project_id WHERE p.owner_id={uid} AND p.status IN ('executing','closing')")}
        review_states={r['project_id']:r for r in rows(f"""SELECT p.id project_id,
             EXISTS(SELECT 1 FROM project_review r WHERE r.research_project_project_id=p.id AND r.project_review_review_type='midterm' AND r.project_review_review_status='pending') midterm_pending
             FROM v_project_overview p WHERE p.owner_id={uid} AND p.status='executing'""")}
    role_dashboard=build_role_dashboard(role,uid,all_projects,pending,portfolio,outputs,claim_status,opportunities)
    return render('home.html',role_dashboard=role_dashboard,u=u,projects=projects,all_projects=all_projects,pending=pending,stats=stats,analysis=analysis,portfolio=portfolio,outputs=outputs,history=history,opportunities=opportunities,coop=coop,q=q,selected_status=status,statuses=['draft','submitted','approved','recruiting','executing','closing','closed'],notice=req.query_params.get('notice',''),error=req.query_params.get('error',''),ops=OPS,fixed=FIXED,readiness=readiness,review_states=review_states,claim_status=claim_status,claimable=claimable)

def csv_response(name,headers,data):
    def safe(v):
        v='' if v is None else str(v)
        return "'"+v if v.lstrip().startswith(('=','+','-','@')) or v.startswith(('\t','\r','\n')) else v
    buf=io.StringIO(newline=''); writer=csv.writer(buf);writer.writerow(headers)
    writer.writerows([safe(v) for v in r] for r in data)
    return Response(buf.getvalue().encode('utf-8-sig'),media_type='text/csv; charset=utf-8',headers={'Content-Disposition':"attachment; filename*=UTF-8''"+quote(name+'.csv')})

@app.get('/export/{kind}')
def export(req:Request,kind:str):
    u=session(req); uid=int(u['id']); role=u['role']
    if kind=='projects' and role in ('admin','teacher'):
        data=filtered_projects(workbench_projects(u),req.query_params.get('q','')[:100],req.query_params.get('status',''))
        return csv_response('科研课题清单',['编号','名称','负责人','状态','开始','结束','当前成员数','成果数','未完成任务数'],[[r['code'],r['name'],r['owner'],STATUS.get(r['status'],r['status']),r['start'],r['end'],r['members'],r['outputs'],r['open_tasks']] for r in data])
    if kind=='analysis' and role=='admin':
        data=rows('SELECT * FROM v_admin_project_analysis ORDER BY id')
        return csv_response('科研分析明细',['课题编号','名称','负责人','状态','截止日期','当前学生人数','登记成果数','核定经费','审批占用（含已付）','已付款','期限提醒'],[[r['code'],r['name'],r['owner'],STATUS.get(r['status'],r['status']),r['deadline'],r['students'],r['outputs'],r['budget'],r['committed'],r['paid'],{'normal':'无','due_soon':'30天内到期','overdue':'已逾期'}[r['deadline_flag']]] for r in data])
    if kind=='statistics' and role=='admin':
        r=one('SELECT * FROM v_admin_statistics')
        return csv_response('科研培养统计',['课题总数','进行中课题学生数（去重）','课题负责人（去重）','已结题','执行中','成果数','核定经费','已审批占用'],[[r[k] for k in ('projects','students','teachers','closed','executing','outputs','budget','committed')]])
    if kind=='budget' and role=='admin':
        data=rows('SELECT p.code,p.name,v.category,v.approved_amount,v.committed_amount,v.remaining_amount FROM v_budget_execution v JOIN project_budget b ON b.project_budget_budget_id=v.budget_id JOIN v_project_overview p ON p.id=b.research_project_project_id WHERE b.project_budget_budget_status=\'approved\' ORDER BY p.id,v.category')
        return csv_response('经费执行明细',['课题编号','课题','科目','核定金额','已占用','余额'],[list(r.values()) for r in data])
    if kind=='portfolio' and role=='student':
        data=rows(f'SELECT * FROM v_student_portfolio WHERE student_id={uid} ORDER BY joined')
        return csv_response('个人科研经历',['课题','指导教师','加入时间','退出时间','状态','已确认成果数'],[[r['name'],r['owner'],r['joined'],r['left_at'],STATUS.get(r['status'],r['status']),r['confirmed_outputs']] for r in data])
    if kind=='outputs' and role=='student':
        data=rows(f'SELECT * FROM v_student_confirmed_outputs WHERE student_id={uid} ORDER BY project_id,title')
        return csv_response('已确认成果',['课题','成果','类型','贡献','署名顺序','指导教师'],[[r[k] for k in ('project_name','title','type','contribution','author_order','owner')] for r in data])
    raise HTTPException(403,'无权导出该报表')

# Operation specifications are a fixed allowlist; actor is never accepted from form input.
# field descriptors: name, label, input kind, optional choices key
F=lambda key,label,kind='text',choices=None:(key,label,kind,choices)
OPS={}
def op(key,title,roles,states,fields,proc,args):OPS[key]=dict(key=key,title=title,roles=roles,states=states.split() if states else [],fields=fields,proc=proc,args=args)
owner='owner'; admin='admin'; member='member'; student='student'
op('create','创建科研课题','teacher','',[F('code','课题编号'),F('name','课题名称'),F('goal','研究目标','textarea'),F('start','开始日期','date'),F('end','结束日期','date')],'sp_create_project',['@actor','code','name','goal','start','end'])
op('create_quick','新建科研课题','teacher','',[F('name','课题名称'),F('goal','研究目标与计划','textarea'),F('start','开始日期','date'),F('end','结束日期','date'),F('mode','提交方式','select','create_modes')],'sp_create_project_quick',['@actor','name','goal','start','end','mode'])
op('publish_recruitment','发布招募',owner,'approved recruiting',[F('description','招募要求','textarea'),F('capacity','名额','number'),F('end','招募截止时间','datetime-local')],'sp_publish_recruitment',['@pid','@actor','description','capacity','end'])
op('start_execution','结束招募并开始研究',owner,'recruiting',[],'sp_advance_project',['@pid','@actor','=executing'])
op('proposal','提交立项申报',owner,'draft',[F('materials','申报材料','textarea')],'sp_submit_proposal',['@pid','@actor','materials'])
op('decide_proposal','立项审批',admin,'submitted',[F('id','申报记录','select','proposals_pending'),F('accept','审批结果','select','decision'),F('comment','审批意见')],'sp_decide_proposal',['id','@actor','accept','comment'])
op('advance','推进课题状态',owner,'approved recruiting',[F('target','下一状态','select','next_state')],'sp_advance_project',['@pid','@actor','target'])
def portal(key,title,roles,states,fields):op(key,title,roles,states,fields,'sp_portal_write',None)
portal('edit_draft','编辑课题草稿',owner,'draft',[F('a','新课题名称'),F('b','新研究目标','textarea')])
portal('withdraw_application','撤回本人申请',student,'recruiting',[F('x','待审核申请','select','applications_pending')])
portal('leave','退出科研课题','student_member','recruiting executing',[])
portal('recruit','发布招募',owner,'recruiting',[F('a','招募要求','textarea'),F('x','名额','number'),F('end','截止日期时间','datetime-local')])
portal('apply','申请加入课题',student,'recruiting',[F('x','招募计划','select','recruits'),F('a','申请理由','textarea')])
portal('invite','邀请学生',owner,'recruiting',[F('x','招募计划','select','recruits'),F('y','学生','select','students'),F('a','邀请说明')])
op('accept_application','录取学生',owner,'recruiting',[F('id','待审核申请','select','applications_pending')],'sp_accept_member',['=application','id','@actor'])
portal('reject_application','驳回申请',owner,'recruiting',[F('x','待审核申请','select','applications_pending'),F('a','原因')])
op('accept_invitation','接受邀请',student,'recruiting',[F('id','待回复邀请','select','invitations_pending')],'sp_accept_member',['=invitation','id','@actor'])
portal('reject_invitation','拒绝邀请',student,'recruiting',[F('x','待回复邀请','select','invitations_pending')])
portal('phase','创建研究阶段',owner,'executing',[F('a','阶段名称'),F('start','开始日期','date'),F('end','结束日期','date')])
portal('milestone','创建里程碑',owner,'executing',[F('x','所属阶段','select','phases_open'),F('a','名称'),F('b','验收标准'),F('end','截止日期','date')])
portal('task','创建任务',owner,'executing',[F('x','所属里程碑','select','milestones_open'),F('a','任务名称'),F('b','任务描述'),F('end','截止日期','date')])
portal('assign','分配科研任务',owner,'executing',[F('x','任务','select','tasks_open'),F('y','成员','select','members_active'),F('a','职责说明')])
op('progress','填报任务进度',member,'executing',[F('id','本人任务分工','select','my_assignments'),F('percent','完成百分比（0–100）','number'),F('note','进展说明','textarea')],'sp_log_progress',['id','@actor','percent','note'])
for kind,label,choice in [('task','任务','tasks_open'),('milestone','里程碑','milestones_open'),('phase','阶段','phases_open')]:op('complete_'+kind,'确认'+label+'完成',owner,'executing',[F('id',label,'select',choice)],'sp_complete_work',['='+kind,'id','@actor'])
portal('budget','建立经费预算',owner,'approved recruiting executing',[F('a','预算说明','textarea')])
portal('budget_item','增加预算科目',owner,'approved recruiting executing',[F('a','科目名称'),F('amount','金额（元）','decimal')])
portal('approve_budget','批准预算',admin,'approved recruiting executing',[])
portal('reimburse','提交报销',member,'recruiting executing',[F('x','预算科目','select','budget_items'),F('a','用途'),F('b','唯一凭证号'),F('amount','金额（元）','decimal')])
op('approve_reimbursement','批准报销',admin,'recruiting executing',[F('id','待审批报销','select','reimburse_pending')],'sp_approve_reimbursement',['id','@actor'])
portal('reject_reimbursement','驳回报销',admin,'recruiting executing',[F('x','待审批报销','select','reimburse_pending'),F('a','原因')])
portal('pay','确认付款',admin,'recruiting executing',[F('x','已批准报销','select','reimburse_approved')])
op('output','登记科研成果',member,'executing',[F('type','成果类型','select','output_types'),F('title','成果名称'),F('identifier','DOI 或编号（选填）','optional'),F('url','资源地址（选填）','optional')],'sp_register_output',['@pid','@actor','type','title','identifier','url'])
op('output_claim','登记成果并申请认领',member,'executing',[F('type','成果类型','select','output_types'),F('title','成果名称'),F('identifier','DOI 或编号（选填）','optional'),F('url','资源地址（选填）','optional'),F('contribution','我的实际贡献'),F('order','署名顺序（选填）','optional_number')],'sp_register_and_claim',['@pid','@actor','type','title','identifier','url','contribution','order'])
op('claim','认领成果',member,'executing',[F('id','科研成果','select','outputs'),F('contribution','贡献类型'),F('order','署名顺序（选填）','optional_number')],'sp_claim_output',['id','@actor','contribution','order'])
op('decide_claim','成果认领审核',owner,'executing',[F('id','待审核认领','select','claims_pending'),F('accept','结果','select','decision'),F('comment','审核意见')],'sp_decide_claim',['id','@actor','accept','comment'])
op('activity','创建组会或学术活动',owner,'executing',[F('kind','活动类型','select','activity_types'),F('topic','主题'),F('start','开始时间','datetime-local'),F('end','结束时间','datetime-local'),F('location','地点'),F('minutes','会议纪要','textarea')],'sp_create_activity',['@pid','@actor','kind','topic','start','end','location','minutes'])
op('attendance','确认本人出席',member,'executing',[F('id','学术活动','select','activities'),F('status','出席情况','select','attendance_status')],'sp_confirm_attendance',['id','@actor','status'])
op('review','提交中期或结题检查',owner,'executing',[F('kind','检查类型','select','review_types'),F('materials','检查材料','textarea')],'sp_submit_review',['@pid','@actor','kind','materials'])
op('midterm_quick','提交中期报告',owner,'executing',[F('materials','研究进展、问题与计划','textarea')],'sp_submit_review',['@pid','@actor','=midterm','materials'])
op('final_quick','提交结题报告',owner,'executing',[F('materials','工作总结、结果与未解决问题','textarea')],'sp_submit_review',['@pid','@actor','=final','materials'])
op('decide_review','中期或结题审批',admin,'executing closing',[F('id','待审批检查','select','reviews_pending'),F('accept','审批结果','select','decision'),F('comment','意见')],'sp_decide_review',['id','@actor','accept','comment'])
op('change','申请课题变更 / 延期',owner,'executing',[F('kind','变更类型','select','change_types'),F('value','新值（日期用 YYYY-MM-DD）'),F('reason','变更原因','textarea')],'sp_submit_change',['@pid','@actor','kind','value','reason'])
op('decide_change','审批变更',admin,'executing',[F('id','待审批变更','select','changes_pending'),F('accept','审批结果','select','decision'),F('comment','审批意见')],'sp_decide_change',['id','@actor','accept','comment'])
GROUPS=[('立项与状态','edit_draft proposal decide_proposal'),('师生双选','publish_recruitment start_execution apply invite accept_application reject_application withdraw_application accept_invitation reject_invitation leave'),('阶段与任务','phase milestone task assign progress complete_task complete_milestone complete_phase'),('经费预算与报销','budget budget_item approve_budget reimburse approve_reimbursement reject_reimbursement pay'),('成果与活动','output_claim output claim decide_claim activity attendance'),('检查与变更','midterm_quick final_quick decide_review change decide_change')]
FIXED={'create_modes':[('1','提交立项'),('0','仅保存草稿')],'decision':[('1','批准'),('0','驳回')],'output_types':[('paper','论文'),('code','代码'),('patent','专利'),('report','研究报告')],'activity_types':[('meeting','组会'),('seminar','学术报告')],'attendance_status':[('present','出席'),('absent','缺席'),('excused','请假')],'review_types':[('midterm','中期检查'),('final','结题验收')],'change_types':[('name','课题名称'),('objective','研究目标'),('end_date','结束日期')]}

def datasets(pid,u,p,owner,member,admin):
    uid=int(u['id']); privileged=owner or admin; inside=privileged or member
    # All queries are fixed and scoped to the project; applicant/invitee views limited to self.
    R=lambda table,cols,where:rows(f'SELECT {cols} FROM {table} WHERE {where} ORDER BY 1')
    P=f'research_project_project_id={pid}'
    sets={}
    sets['recruits']=R('recruitment','recruitment_recruitment_id id,recruitment_description name,recruitment_capacity capacity,recruitment_closes_at deadline,recruitment_recruitment_status status',P)
    scope='' if privileged else f' AND s.user_account_user_id={uid}'
    for table,k,short in [('student_application','applications','application'),('teacher_invitation','invitations','invitation')]:
        sets[k]=R(f'{table} a JOIN recruitment r USING(recruitment_recruitment_id) JOIN student_profile s USING(student_profile_student_id) JOIN user_account u ON u.user_account_user_id=s.user_account_user_id',f'a.{table}_{short}_id id,u.user_account_display_name name,a.{table}_{short}_status status',f'r.{P}'+scope)
    if not inside:return sets
    sets['members']=R('project_member m JOIN user_account u USING(user_account_user_id)','m.project_member_member_id id,u.user_account_display_name name,m.project_member_member_role status,m.project_member_joined_at joined,m.project_member_left_at left_at',f'm.{P}')
    sets['proposals']=R('project_proposal','project_proposal_proposal_id id,project_proposal_title_snapshot name,project_proposal_version_no version,project_proposal_review_status status,project_proposal_materials materials,project_proposal_review_comment comment',P)
    sets['phases']=R('research_phase','research_phase_phase_id id,research_phase_phase_name name,research_phase_planned_start `start`,research_phase_planned_end deadline,research_phase_phase_status status',P)
    sets['milestones']=R('milestone m JOIN research_phase p USING(research_phase_phase_id)','m.milestone_milestone_id id,m.milestone_milestone_name name,p.research_phase_phase_name phase,m.milestone_due_date deadline,m.milestone_milestone_status status',f'p.{P}')
    taskjoin='research_task t JOIN milestone m USING(milestone_milestone_id) JOIN research_phase p USING(research_phase_phase_id)'
    sets['tasks']=R(taskjoin+' LEFT JOIN v_task_progress v ON v.task_id=t.research_task_task_id','t.research_task_task_id id,t.research_task_task_name name,m.milestone_milestone_name milestone,t.research_task_due_date deadline,t.research_task_task_status status,ROUND(v.progress_percent,1) progress',f'p.{P}')
    sets['assignments']=R('task_assignment a JOIN project_member pm USING(project_member_member_id) JOIN user_account u USING(user_account_user_id) JOIN research_task t USING(research_task_task_id)','a.task_assignment_assignment_id id,CONCAT(t.research_task_task_name," · ",u.user_account_display_name) name,pm.user_account_user_id uid,a.task_assignment_responsibility responsibility,a.task_assignment_ended_at ended,t.research_task_task_status status',f'pm.{P}')
    sets['progress_logs']=R('progress_log l JOIN task_assignment a USING(task_assignment_assignment_id) JOIN project_member pm USING(project_member_member_id)','l.progress_log_progress_id id,a.task_assignment_assignment_id assignment,l.progress_log_progress_percent progress,l.progress_log_progress_note note,l.progress_log_logged_at time',f'pm.{P}')
    sets['budgets']=R('project_budget','project_budget_budget_id id,project_budget_budget_description name,project_budget_budget_status status',P)
    sets['budget_items']=R('v_budget_execution v JOIN project_budget b ON b.project_budget_budget_id=v.budget_id','v.budget_item_id id,v.category name,v.approved_amount amount,v.committed_amount committed,v.remaining_amount remaining,b.project_budget_budget_status status',f'b.{P}')
    sets['reimbursements']=R('reimbursement r JOIN project_member m USING(project_member_member_id) JOIN user_account u ON u.user_account_user_id=m.user_account_user_id JOIN reimbursement_item i USING(reimbursement_reimbursement_id)','r.reimbursement_reimbursement_id id,r.reimbursement_purpose name,u.user_account_display_name applicant,i.reimbursement_item_amount amount,r.reimbursement_reimbursement_status status',f'r.{P}'+('' if privileged else f' AND m.user_account_user_id={uid}'))
    sets['outputs']=R('research_output','research_output_output_id id,research_output_title name,research_output_output_type type,research_output_external_identifier identifier',P)
    sets['claims']=R('output_claim c JOIN research_output o USING(research_output_output_id) JOIN project_member pm ON pm.project_member_member_id=c.project_member_member_id JOIN user_account u USING(user_account_user_id)','c.output_claim_claim_id id,CONCAT(o.research_output_title," · ",u.user_account_display_name) name,c.output_claim_contribution_type contribution,c.output_claim_author_order author_order,c.output_claim_claim_status status',f'o.{P}')
    sets['activities']=R('academic_activity','academic_activity_activity_id id,academic_activity_topic name,academic_activity_starts_at `start`,academic_activity_ends_at `end`,academic_activity_location location,academic_activity_minutes materials',P)
    sets['attendance']=R('activity_attendance a JOIN academic_activity ac USING(academic_activity_activity_id) JOIN project_member pm ON pm.project_member_member_id=a.project_member_member_id JOIN user_account u USING(user_account_user_id)','a.activity_attendance_attendance_id id,ac.academic_activity_topic name,u.user_account_display_name `member`,a.activity_attendance_attendance_status status',f'ac.{P}')
    sets['reviews']=R('project_review','project_review_review_id id,project_review_review_type name,project_review_review_status status,project_review_materials materials,project_review_review_comment comment',P)
    sets['changes']=R('change_request','change_request_change_id id,change_request_change_type name,change_request_old_value old_value,change_request_proposed_value new_value,change_request_change_status status,change_request_reason reason',P)
    sets['history']=R('project_status_history h JOIN user_account u USING(user_account_user_id)','h.project_status_history_history_id id,h.project_status_history_old_status old_status,h.project_status_history_new_status status,u.user_account_display_name operator,h.project_status_history_changed_at time,h.project_status_history_reason reason',f'h.{P}')
    return sets

def choices_for(sets,u,p,owner):
    c=dict(FIXED); c['next_state']=[('recruiting','开始招募')] if p['status']=='approved' else [('executing','开始执行')]
    def select(key,source,pred=lambda r:True):c[key]=[(r['id'],r.get('name',r['id'])) for r in sets.get(source,[]) if pred(r)]
    for source in ['recruits','outputs','activities']:select(source,source,lambda r: r.get('status')!='closed')
    for source in ['proposals','applications','invitations','claims','reviews','changes']:select(source+'_pending',source,lambda r:r['status']=='pending')
    for source in ['phases','milestones','tasks']:select(source+'_open',source,lambda r:r['status']!='completed')
    select('members_active','members',lambda r:r['left_at'] is None);select('my_assignments','assignments',lambda r:r['uid']==u['id'] and r['ended'] is None and r['status']!='completed')
    select('budget_items','budget_items',lambda r:r['status']=='approved');select('reimburse_pending','reimbursements',lambda r:r['status']=='pending');select('reimburse_approved','reimbursements',lambda r:r['status']=='approved')
    c['students']=[]
    if owner and p['status']=='recruiting':c['students']=[(r['id'],r['name']) for r in rows("SELECT s.student_profile_student_id id,u.user_account_display_name name FROM student_profile s JOIN user_account u USING(user_account_user_id) WHERE u.user_account_account_status='active' ORDER BY name")]
    return c
LABELS={'recruits':'招募计划','applications':'学生申请','invitations':'教师邀请','members':'课题成员','proposals':'立项申报','phases':'研究阶段','milestones':'里程碑','tasks':'科研任务','assignments':'任务分工','progress_logs':'进度记录','budgets':'预算','budget_items':'预算科目','reimbursements':'报销记录','outputs':'科研成果','claims':'成果认领','activities':'学术活动','attendance':'出席记录','reviews':'检查验收','changes':'变更申请','history':'状态历史'}
COLS={'id':'编号','name':'名称 / 说明','status':'状态','capacity':'名额','deadline':'截止','start':'开始','end':'结束','joined':'加入时间','left_at':'退出时间','version':'版本','materials':'材料 / 纪要','comment':'意见','phase':'阶段','milestone':'里程碑','progress':'进度 %','responsibility':'职责','ended':'结束时间','assignment':'分工编号','note':'进展','time':'时间','amount':'金额','committed':'已占用','remaining':'余额','applicant':'申请人','type':'类型','identifier':'成果编号','contribution':'贡献','author_order':'署名顺序','location':'地点','member':'成员','old_value':'原值','new_value':'新值','reason':'原因','old_status':'原状态','operator':'操作者','uid':'账号编号'}
SECTIONS=[['proposals','history'],['recruits','applications','invitations','members'],['phases','milestones','tasks','assignments','progress_logs'],['budgets','budget_items','reimbursements'],['outputs','claims','activities','attendance'],['reviews','changes']]
def allowed(o,u,p,owner,member,admin):return (o['roles']=='owner' and owner or o['roles']=='member' and member or o['roles']=='admin' and admin or o['roles']=='student' and u['role']=='student' or o['roles']=='student_member' and u['role']=='student' and member) and p['status'] in o['states']
@app.get('/project/{pid}')
def project(req:Request,pid:int):
    u=session(req);p,owner,member,admin=project_access(pid,u);sets=datasets(pid,u,p,owner,member,admin);c=choices_for(sets,u,p,owner)
    groups=[]
    readiness=one(f'SELECT * FROM v_project_closure_readiness WHERE project_id={pid}') if owner and p['status']=='executing' else None
    for (title,keys),section in zip(GROUPS,SECTIONS):
        actions=[OPS[k] for k in keys.split() if allowed(OPS[k],u,p,owner,member,admin) and all(f[2]!='select' or c.get(f[3]) for f in OPS[k]['fields'])]
        if readiness:
            if int(readiness['midterm_passed']) or any(r['name']=='midterm' and r['status']=='pending' for r in sets.get('reviews',[])):
                actions=[a for a in actions if a['key']!='midterm_quick']
            if not int(readiness['midterm_passed']) or any(int(readiness[k]) for k in ('open_phases','open_milestones','open_tasks','pending_claims','pending_changes','pending_expenses')):
                actions=[a for a in actions if a['key']!='final_quick']
        tables=[(LABELS[k],sets[k]) for k in section if k in sets]
        if tables or actions:groups.append((title,actions,tables))
    return render('project_fragment.html' if req.query_params.get('fragment')=='1' else 'project.html',u=u,p=p,groups=groups,choices=c,cols=COLS,readiness=readiness,embedded=req.query_params.get('fragment')=='1',notice=req.query_params.get('notice',''),error=req.query_params.get('error',''))

def clean_form(o,f,c=None):
    d={}
    for name,label,kind,key in o['fields']:
        v=str(f.get(name,'')).strip()
        if not v and kind.startswith('optional'):d[name]=None;continue
        if not v or len(v)>4000:raise ValueError('请输入有效的'+label)
        limits={'name':200,'title':255,'identifier':255,'url':500,'contribution':80}
        if o['key'] in ('create_quick','output_claim','publish_recruitment') and name in limits and len(v)>limits[name]:raise ValueError(label+'过长')
        if kind in ('number','optional_number'):v=int(v)
        if o['key'] in ('output_claim','publish_recruitment') and name in ('order','capacity') and v<1:raise ValueError(label+'必须大于零')
        if kind=='select':
            if c is not None and v not in [x[0] for x in c.get(key,[])]:raise ValueError('选择项无效或已失效')
            if key not in FIXED and key!='next_state' or key in ('decision','create_modes'):v=int(v)
        if kind=='datetime-local':v=v.replace('T',' ')
        d[name]=v
    return d
from urllib.parse import urlencode
@app.post('/action/{pid}/{key}')
async def action(req:Request,pid:int,key:str):
    u=session(req);f=await req.form();csrf(u,f);o=OPS.get(key)
    if not o:raise HTTPException(404)
    uid=int(u['id']);target='/' if key in ('create','create_quick') else f'/project/{pid}'
    if key in ('create','create_quick'):
        if u['role']!='teacher' or pid!=0:raise HTTPException(403)
        c=FIXED if key=='create_quick' else None
    else:
        p,owner,member,admin=project_access(pid,u)
        if not allowed(o,u,p,owner,member,admin):raise HTTPException(403,'角色或课题状态不允许该操作')
        c=choices_for(datasets(pid,u,p,owner,member,admin),u,p,owner)
    try:
        if key=='start_execution' and f.get('confirm')!='yes':raise ValueError('请确认结束招募')
        if key=='leave' and f.get('confirm')!='yes':raise ValueError('请确认退出课题')
        d=clean_form(o,f,c)
        if o['proc']=='sp_portal_write':args=[key,uid,pid,json.dumps(d,ensure_ascii=False)]
        else:args=[uid if a=='@actor' else pid if a=='@pid' else a[1:] if a.startswith('=') else d[a] for a in o['args']]
        out=db('CALL '+o['proc']+'('+','.join(map(sqlval,args))+');')
        if key in ('create','create_quick'):target='/project/'+str(int(out.splitlines()[-1]))
        if key=='leave':target='/'
        if f.get('return_home')=='1':
            target='/'
            if key=='create_quick':return redirect('/?'+urlencode({'notice':'立项申请已提交' if d['mode']==1 else '课题草稿已保存'}))
            if key=='create':return redirect('/?'+urlencode({'notice':o['title']+'成功','open':out.splitlines()[-1]}))
        params={'notice':o['title']+'成功'}
        if f.get('return_home')=='1' and f.get('open_project')=='1' and key!='leave':params.update(open=pid,group=str(f.get('open_group',''))[:2])
        return redirect(target+'?'+urlencode(params))
    except (DBError,ValueError) as e:
        messages={'Approved midterm required':'请先完成中期检查。','Unfinished research work':'已登记的研究任务、里程碑或阶段仍未完成。','Pending output claims':'请先处理待审核的成果认领。','Unresolved change or reimbursement':'请先处理未完成的变更和报销。','Invalid recruitment details':'请填写有效名额、招募要求和未来截止时间。','Recruitment already published':'该招募计划已经发布。','Invalid project or submission':'请检查日期和课题信息。','Invalid output or contribution':'成果或贡献内容不合法。','Output already registered':'该成果已登记，请直接认领已有成果，避免重复登记。'}
        params={'error':messages.get(str(e),str(e)[:200])}
        if f.get('return_home')=='1' and f.get('open_project')=='1':params.update(open=pid,group=str(f.get('open_group',''))[:2])
        return redirect(('/' if f.get('return_home')=='1' else target)+'?'+urlencode(params))
