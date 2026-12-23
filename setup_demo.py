"""Create a fresh isolated demo database. Requires MySQL 8.0 server and CLI on PATH.
Set IEEE_ADMIN_COMMAND to an authenticated administrator command (e.g. mysql --login-path=lab_admin).
Never run on a database you need to preserve. Existing database names are refused.
"""
import os,shlex,subprocess,secrets,re,argparse
from pathlib import Path
BASE=Path(__file__).resolve().parent
p=argparse.ArgumentParser();p.add_argument('--db',default='ieee_web_v08');p.add_argument('--host',default='localhost');p.add_argument('--port',type=int,default=3306);p.add_argument('--socket');p.add_argument('--config',default='app-db.cnf');p.add_argument('--showcase',action='store_true',help='Install extra synthetic demo projects');a=p.parse_args()
assert re.fullmatch('[A-Za-z0-9_]{1,24}',a.db),'Invalid database name'
assert '\n' not in a.host and '\r' not in a.host and (not a.socket or '\n' not in a.socket and '\r' not in a.socket)
config=Path(a.config);assert not config.exists(),'Config already exists; refuse overwrite'
admin=shlex.split(os.getenv('IEEE_ADMIN_COMMAND','mysql --login-path=lab_admin'))
def run(sql,db=None):
 return subprocess.run(admin+['--default-character-set=utf8mb4','--batch','--skip-column-names']+([db] if db else []),input=sql,text=True,encoding="utf-8",capture_output=True,check=True).stdout
if run(f"SELECT SCHEMA_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME='{a.db}'").strip():raise SystemExit('数据库已存在：为保护数据，安装中止。请另选数据库名。')
user=a.db+'_app'; password=secrets.token_hex(24)
run(f'CREATE DATABASE `{a.db}` CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;')
try:
 for f in [BASE/'database/01_schema.sql',*sorted((BASE/'database').glob('02*.sql')),BASE/'database/03_demo.sql',*([BASE/'database/04_showcase.sql'] if a.showcase else [])]:
  run(f.read_text(encoding='utf-8'),a.db);print('Installed',f.name)
 run("INSERT INTO deployment_state VALUES(1,'demo');",a.db)
 routines=run(f"SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA='{a.db}'").splitlines()
 sql=f"CREATE USER '{user}'@'localhost' IDENTIFIED BY '{password}'; GRANT SELECT ON `{a.db}`.* TO '{user}'@'localhost';"
 for proc in routines:
  if proc in {'sp_accept_member','sp_approve_reimbursement','sp_create_project','sp_submit_proposal','sp_decide_proposal','sp_advance_project','sp_submit_review','sp_decide_review','sp_submit_change','sp_decide_change','sp_log_progress','sp_complete_work','sp_register_output','sp_claim_output','sp_decide_claim','sp_create_activity','sp_confirm_attendance','sp_portal_write','sp_create_project_quick','sp_publish_recruitment','sp_register_and_claim','sp_manage_account','sp_change_account_password'}:sql+=f"GRANT EXECUTE ON PROCEDURE `{a.db}`.`{proc}` TO '{user}'@'localhost';"
 run(sql)
 with config.open('x',encoding='utf-8') as f:f.write(f'[client]\nuser={user}\npassword={password}\nhost={a.host}\nport={a.port}\n'+(f'socket={a.socket}\n' if a.socket else ''))
 try:config.chmod(0o600)
 except OSError:pass
 print(f'数据库 {a.db} 已创建。应用配置：{config.resolve()}。仅限演示，不要将配置或密码上传 Git。')
except subprocess.CalledProcessError as e:
 # Do not print SQL or password. Leave isolated DB for investigation.
 raise SystemExit('安装失败。已创建的独立数据库可能不完整；未自动删除。请管理员检查数据库日志。') from None
