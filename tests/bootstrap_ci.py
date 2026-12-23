"""Bootstrap only the isolated production database used by GitHub Actions."""
import hashlib, secrets, subprocess
salt=secrets.token_hex(16)
h='scrypt2$'+salt+'$'+hashlib.scrypt(b'Init-test-only-123!',salt=bytes.fromhex(salt),n=32768,r=8,p=1,maxmem=64*1024*1024).hex()
sql="CALL sp_bootstrap_admin('campus_admin','CI administrator','"+h+"');"
subprocess.run(['docker','compose','exec','-T','db','sh','-c','MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot --protocol=socket ieee_web_v08'],input=sql,text=True,check=True)
