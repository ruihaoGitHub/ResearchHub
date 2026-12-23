"""Render actual ASGI response HTML with local CSS. Not a live browser interaction test."""
import sys,re
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
from fastapi.testclient import TestClient
from playwright.sync_api import sync_playwright
out=Path(__file__).resolve().parent/'screenshots';out.mkdir(exist_ok=True)
css=(app.BASE/'static/style.css').read_text()
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
 def shot(html,name):
  page=b.new_page(viewport={'width':1440,'height':1000},device_scale_factor=1)
  page.set_content(html.replace('<link rel="stylesheet" href="/static/style.css">','<style>'+css+'</style>'))
  page.screenshot(path=str(out/name));page.close();print('PASS HTML render',name,flush=True)
 c=TestClient(app.app);shot(c.get('/login').text,'01_login.png')
 for username in ['teacher','admin','student_a']:
  c=TestClient(app.app);r=c.post('/login',data={'username':username,'password':'Demo2026!'});assert r.status_code==200
  shot(r.text,'02_'+username+'_dashboard.png');r=c.get('/project/1');assert r.status_code==200;shot(r.text,'03_'+username+'_project.png')
 b.close()
