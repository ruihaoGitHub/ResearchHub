"""Read-only HTTP checks on a freshly started demo (uses real DB-backed HTTP)."""
import json
import os
from http.cookiejar import CookieJar
from urllib.request import build_opener, HTTPCookieProcessor
from urllib.parse import urlencode

base = os.environ.get("IEEE_BASE_URL", "http://127.0.0.1:8765")
client = build_opener()
assert json.load(client.open(base + "/healthz", timeout=15))["status"] == "ok"
assert "登录工作台" in client.open(base + "/", timeout=15).read().decode()
assert client.open(base + "/static/fonts/LXGWWenKaiTC-Regular.woff2", timeout=15).status == 200
for username, heading in [
    ("teacher", "我的科研工作台"),
    ("student_a", "我的科研空间"),
    ("admin", "科研培养概览"),
]:
    c = build_opener(HTTPCookieProcessor(CookieJar()))
    response = c.open(base + "/login", urlencode({"username": username, "password": "Demo2026!"}).encode(), timeout=30)
    html = response.read().decode()
    assert response.status == 200 and heading in html and 'hero-flowers' in html, username
    print("PASS actual HTTP login and dashboard", username)
print("PASS deployment smoke checks")
