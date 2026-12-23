"""Render actual HTTP response markup from ASGI + real MySQL with Chromium.
Offline rendering, not a live network browser test. Fragment transport is replaced
with saved, real server responses for the DOM interaction check only.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
from fastapi.testclient import TestClient
from playwright.sync_api import sync_playwright
out=Path(__file__).resolve().parent/'screenshots_v07';out.mkdir(exist_ok=True)
css=(app.BASE/'static/style.css').read_text();js=(app.BASE/'static/workbench.js').read_text()
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
 for role,username,heading in [('admin','admin','科研培养概览'),('teacher','teacher','我的科研工作台'),('student','student_a','我的科研空间')]:
  c=TestClient(app.app);r=c.post('/login',data={'username':username,'password':'Demo2026!'});assert r.status_code==200
  html=r.text.replace('<link rel="stylesheet" href="/static/style.css">','<style>'+css+'</style>').replace('<script src="/static/workbench.js" defer></script>','')
  page=b.new_page(viewport={'width':1440,'height':1000},device_scale_factor=1);page.set_content(html);assert page.get_by_role('heading',name=heading).is_visible()
  assert page.evaluate('document.documentElement.scrollWidth <= window.innerWidth')
  page.screenshot(path=str(out/(role+'_dashboard.png')),full_page=True);print('PASS actual HTML render',role,flush=True)
  if role=='admin':
   page.locator('.analysis-report').screenshot(path=str(out/'admin_analysis.png'));assert page.locator('.analysis-donut').is_visible();assert page.locator('.analysis-report a[href="/export/analysis"]').is_visible();print('PASS report graphic and export link',flush=True)
  if role=='teacher':
   fragment=c.get('/project/1?fragment=1');assert fragment.status_code==200
   # Offline fixture for JS toggle, populated only with the actual authorized response.
   page.evaluate('markup => { window.fetch = async () => ({ok:true,text:async()=>markup}); }',fragment.text)
   page.add_script_tag(content=js);panel=page.locator('details[data-project="1"]');panel.locator(':scope > summary').click();panel.locator('.project-body .module').first.wait_for();panel.locator('.module > summary').filter(has_text='师生双选').click();panel.locator('summary').filter(has_text='发布招募').click();assert panel.get_by_role('button',name='确认发布招募').is_visible()
   page.screenshot(path=str(out/'teacher_inline_project.png'),full_page=True);print('PASS actual JS toggle, fragment render, inline form (offline transport)',flush=True)
  page.close()
  small=b.new_page(viewport={'width':390,'height':844});small.set_content(html);assert small.evaluate('document.documentElement.scrollWidth <= window.innerWidth'),role;small.screenshot(path=str(out/(role+'_mobile.png')),full_page=True);small.close();print('PASS 390px layout',role,flush=True)
 b.close()
