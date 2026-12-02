"""앱스토어 스크린샷용 앱 화면 캡처(probe.js 의 PC·파이썬 판). usage: probe.py <웹 빌드 폴더> <state 폴더> <lang...>
430x932 x2.5, 화면: 홈, 기질 리포트, 양육자 비교, 형제 궁합, 오늘 미션 -> raw/<lang>_0..4.png"""
import sys, threading, functools, http.server, socketserver
from playwright.sync_api import sync_playwright
root, sdir, *langs = sys.argv[1:]
http.server.SimpleHTTPRequestHandler.log_message = lambda *a: None
srv = socketserver.ThreadingTCPServer(("127.0.0.1", 0), functools.partial(http.server.SimpleHTTPRequestHandler, directory=root))
port = srv.server_address[1]; threading.Thread(target=srv.serve_forever, daemon=True).start()
LOC = {'ko': 'ko-KR', 'en': 'en-US', 'ja': 'ja-JP', 'zh': 'zh-CN', 'zh-Hant': 'zh-TW', 'es': 'es-ES', 'vi': 'vi-VN'}
STEPS = ["215,600", "k", "128,900", "k", "214,80", "k", "372,80", "k", "302,900", "k"]
with sync_playwright() as pw:
    b = pw.chromium.launch()
    for lang in langs:
        state = open(f"{sdir}/state_{lang}.json", encoding="utf-8").read()
        p = b.new_context(viewport={"width": 430, "height": 932}, device_scale_factor=2.5, locale=LOC[lang]).new_page()
        p.goto(f"http://127.0.0.1:{port}/"); p.wait_for_timeout(1500)
        p.evaluate("s => { localStorage.clear(); localStorage.setItem('flutter.childmbti', JSON.stringify(s)); }", state)
        p.goto(f"http://127.0.0.1:{port}/?l={lang}"); p.wait_for_timeout(10000)
        n = 0
        for st in STEPS:
            if st == "k": p.screenshot(path=f"raw/{lang}_{n}.png"); n += 1; continue
            x, y = map(int, st.split(",")); p.mouse.click(x, y); p.wait_for_timeout(2500)
        p.context.close(); print(lang, "ok")
    b.close()
srv.shutdown()
