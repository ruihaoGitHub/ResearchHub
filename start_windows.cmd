@echo off
setlocal
cd /d "%~dp0"
where mysql >nul 2>&1
if errorlevel 1 set "PATH=C:\Program Files\MySQL\MySQL Server 8.0\bin;%PATH%"
where mysql >nul 2>&1
if errorlevel 1 goto fail
set "IEEE_DB=ieee_web_v08"
set "IEEE_MYSQL_COMMAND=mysql --defaults-file=app-db.cnf"
if not exist ".venv\Scripts\python.exe" (
    python -m venv .venv
    if errorlevel 1 goto fail
)
.venv\Scripts\python.exe -c "import fastapi, uvicorn, jinja2, multipart" >nul 2>&1
if errorlevel 1 (
    .venv\Scripts\python.exe -m pip install -r requirements.txt
    if errorlevel 1 goto fail
)
if not exist "app-db.cnf" (
    .venv\Scripts\python.exe setup_demo.py --showcase
    if errorlevel 1 goto fail
)
.venv\Scripts\python.exe run_demo.py
if errorlevel 1 goto fail
exit /b 0
:fail
echo Startup failed. Check README. No database will be deleted automatically.
pause
exit /b 1
