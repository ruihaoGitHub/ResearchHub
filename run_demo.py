"""Local demo launcher. Install dependencies and initialize first; never runs as DB root."""
import os, sys, subprocess, shutil, importlib.util
from pathlib import Path
base=Path(__file__).resolve().parent
os.chdir(base)
if not os.getenv('IEEE_MYSQL_COMMAND') and not shutil.which('mysql'):
    sys.exit('找不到 mysql 客户端。请将 MySQL 安装目录的 bin 添加到 PATH 后重新打开终端。')
if not os.getenv('IEEE_MYSQL_COMMAND') and not (base/'app-db.cnf').is_file():
    sys.exit('未找到 app-db.cnf。请按 README 的初始化步骤执行 setup_demo.py。')
if not importlib.util.find_spec('uvicorn'):
    sys.exit('请先执行 python -m pip install -r requirements.txt')
print('本地演示地址：http://127.0.0.1:8765/ （Ctrl+C 停止）',flush=True)
raise SystemExit(subprocess.call([sys.executable,'-m','uvicorn','app:app','--host','127.0.0.1','--port','8765']))
