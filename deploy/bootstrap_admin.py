"""Create the first administrator of an empty production installation; no default password."""
import argparse, getpass, hashlib, re, secrets, subprocess
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--username',default='admin')
p.add_argument('--name',default='科研管理管理员')
p.add_argument('--recover',action='store_true',help='Reset an existing administrator as server operator')
a=p.parse_args()
if not re.fullmatch(r'[A-Za-z0-9_.@-]{3,80}',a.username) or not a.name.strip() or len(a.name)>80:
    p.error('Invalid username or display name')
pw=getpass.getpass('Initial administrator password (at least 12 characters): ')
if len(pw)<12 or len(pw)>256 or pw!=getpass.getpass('Confirm password: '):
    p.error('Password length or confirmation is invalid')
salt=secrets.token_hex(16)
h='scrypt2$'+salt+'$'+hashlib.scrypt(pw.encode(),salt=bytes.fromhex(salt),n=32768,r=8,p=1,maxmem=64*1024*1024).hex()
q=lambda v:"CONVERT(X'"+v.encode().hex()+"' USING utf8mb4)"
sql=('CALL sp_recover_admin('+','.join(map(q,(a.username,h))) if a.recover else 'CALL sp_bootstrap_admin('+','.join(map(q,(a.username,a.name,h))))+');\n'
subprocess.run(['docker','compose','exec','-T','db','sh','-c','MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot --protocol=socket --default-character-set=utf8mb4 ieee_web_v08'],input=sql,text=True,check=True,cwd=Path(__file__).resolve().parents[1])
print('Administrator credentials initialized. Change the initial password on first login.')
