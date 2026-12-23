"""Generate separate, per-installation credentials. Never overwrite existing configuration."""
import argparse
import os
from pathlib import Path
import secrets
p=argparse.ArgumentParser()
p.add_argument('--demo',action='store_true',help='isolated sample-data installation')
a=p.parse_args()
target=Path(__file__).resolve().parents[1]/('.env.demo' if a.demo else '.env')
if target.exists():
    print(f'{target.name} already exists; reusing it.')
else:
    fd=os.open(target,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
    with os.fdopen(fd,'w',encoding='ascii',newline='\n') as f:
        f.write(f"MYSQL_ROOT_PASSWORD={secrets.token_hex(32)}\nIEEE_APP_PASSWORD={secrets.token_hex(32)}\nIEEE_MODE={'demo' if a.demo else 'production'}\nIEEE_SECURE_COOKIE={0 if a.demo else 1}\nIEEE_PORT={8766 if a.demo else 8765}\n")
    print(f'Generated {target.name}. Keep it private and back it up securely.')
