from playwright.sync_api import sync_playwright
from pathlib import Path
import os
base=os.getenv('IEEE_URL','http://127.0.0.1:8765'); out=Path(__file__).resolve().parent/'screenshots';out.mkdir(exist_ok=True)
with sync_playwright() as p:
    browser=p.chromium.launch(executable_path=os.getenv('CHROMIUM','/usr/bin/chromium'),headless=True,args=['--no-sandbox'])
    for role,username in [('teacher','teacher'),('admin','admin'),('student','student_a')]:
        page=browser.new_page(viewport={'width':1440,'height':1000},device_scale_factor=1)
        page.goto(base+'/login');page.wait_for_load_state('networkidle')
        if role=='teacher': page.screenshot(path=str(out/'01_login.png'))
        page.locator('[name=username]').fill(username);page.locator('[name=password]').fill('Demo2026!');page.get_by_role('button',name='登录系统').click();page.wait_for_url(base+'/');page.wait_for_load_state('networkidle');assert page.get_by_role('heading',name='课题总览').is_visible(); page.screenshot(path=str(out/f'02_{role}_dashboard.png'))
        page.get_by_role('link').filter(has_text='接触动力学建模').first.click();page.wait_for_load_state('networkidle');assert page.get_by_role('heading',name='接触动力学建模').is_visible();page.screenshot(path=str(out/f'03_{role}_project.png'))
        if role=='teacher':
            page.locator('summary').filter(has_text='发布招募').click();assert page.get_by_role('button',name='确认发布招募').is_visible();page.screenshot(path=str(out/'04_teacher_form.png'))
        if role=='student':
            assert page.locator('summary').filter(has_text='申请加入课题').count()==1
            assert page.locator('summary').filter(has_text='发布招募').count()==0
        print('PASS browser login and navigation',role,flush=True);page.close()
    browser.close()
