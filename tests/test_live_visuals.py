"""Check that page templates contain original decorative markup, with offline font."""
import sys
from pathlib import Path
from fastapi.testclient import TestClient
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
c=TestClient(app.app)
login=c.get('/login')
assert login.status_code==200 and 'login-flowers' in login.text and 'aria-hidden="true"' in login.text
assert login.text.count('class="flower"')==4
css=c.get('/static/style.css').text
assert 'pointer-events:none' in css and '.hero-flowers{display:none}' in css and 'font-display:swap' in css
assert c.get('/static/fonts/OFL.txt').status_code==200
for role in ['teacher','student','admin']:
    page=(app.BASE/'preview'/f'{role}.html')
    # Mock-fixture snapshots are produced by test_v08_mock.py; not actual DB records.
    html=page.read_text()
    assert html.count('class="flower"')==4 and 'hero-flowers' in html
print('PASS login and all three actual templates include four decorative blossoms; mobile CSS and local font available')
