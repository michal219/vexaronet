"""Instalátor: rozbalí lokální balíček, nainstaluje (Linux install.sh), spustí nainstalovanou aplikaci přes launcher
v prohlížeči s vlastním profilem, ověří ukládání dat přes restart a odinstalaci (data zůstanou). Windows soubory kontroluje staticky."""
import glob, os, re, subprocess, sys, tempfile, time, zipfile, stat
from playwright.sync_api import sync_playwright
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
subprocess.run([sys.executable, ROOT + '/tools/export_local.py'], check=True, stdout=subprocess.DEVNULL)
T = tempfile.mkdtemp(prefix='vx-inst-'); zipfile.ZipFile(ROOT + '/vexaronet-lokalni.zip').extractall(T); os.remove(ROOT + '/vexaronet-lokalni.zip')
bad = []
def chk(n, c):
    print(('OK  ' if c else 'FAIL'), n)
    if not c: bad.append(n)
# --- Windows (statická kontrola) ---
bat = open(T + '/Instalovat.bat', 'rb').read(); ps = open(T + '/instalator/instalator.ps1', 'rb').read(); un = open(T + '/instalator/odinstalovat.ps1', 'rb').read()
chk('bat je ASCII s CRLF', bat.isascii() and b'\r\n' in bat and b'instalator\\instalator.ps1' in bat)
chk('ps1 mají BOM a CRLF', ps[:3] == b'\xef\xbb\xbf' and un[:3] == b'\xef\xbb\xbf' and b'\r\n' in ps)
pt = ps.decode('utf-8-sig'); ut = un.decode('utf-8-sig')
chk('ps1: verze doplněná, bez zbytků značek', '__VERZE__' not in pt and "$verze = '1." in pt or re.search(r"\$verze = '\d", pt) is not None)
chk('ps1: závorky a uvozovky vyvážené', all(t.count('{') == t.count('}') and t.count('(') == t.count(')') and t.count('"') % 2 == 0 and t.count("'") % 2 == 0 for t in (pt, ut)))
chk('ps1: zkratky, registr odinstalace, Edge/Chrome, profil', all(k in pt for k in ('CreateShortcut', 'Uninstall\\Vexaronet', 'msedge.exe', 'chrome.exe', '--user-data-dir', '--app=', 'UninstallString')))
chk('odinstalace: data se mažou jen na ANO', "-eq 'ANO'" in ut and 'Uninstall\\Vexaronet' in ut)
# --- Linux (skutečná instalace a běh) ---
P = T + '/prefix'; D = T + '/data'; A = T + '/apps'
env = dict(os.environ, VEXARONET_PREFIX=P, VEXARONET_DATA=D, VEXARONET_APPS=A)
r = subprocess.run(['sh', T + '/install.sh'], env=env, capture_output=True, text=True)
chk('install.sh doběhl', r.returncode == 0)
chk('soubory nainstalovány', os.path.isfile(P + '/aplikace/Vexaronet.html') and os.path.isfile(P + '/vexaronet.sh') and os.path.isfile(A + '/vexaronet.desktop'))
dt = open(A + '/vexaronet.desktop').read()
chk('.desktop je platný', dt.startswith('[Desktop Entry]') and ('Exec=' + P + '/vexaronet.sh') in dt and os.path.isfile(P + '/vexaronet.png'))
r = subprocess.run([P + '/vexaronet.sh', '--dry-run'], env=dict(env, VEXARONET_BROWSER='/usr/bin/fakebrowser'), capture_output=True, text=True)
chk('launcher: --app a vlastní profil', '--app=file://' + P + '/aplikace/Vexaronet.html' in r.stdout and '--user-data-dir=' + D in r.stdout)
r = subprocess.run(['sh', T + '/install.sh'], env=env, capture_output=True, text=True)
chk('přeinstalace (aktualizace) funguje', r.returncode == 0)
with sync_playwright() as p:
    chrome = p.chromium.executable_path
    wrap = T + '/chrome-headless.sh'
    open(wrap, 'w').write('#!/bin/sh\nexec "%s" --headless=new --no-sandbox --remote-debugging-port=9333 "$@"\n' % chrome); os.chmod(wrap, 0o755)
    def run_app(action):
        proc = subprocess.Popen([P + '/vexaronet.sh'], env=dict(env, VEXARONET_BROWSER=wrap), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            b = None
            for _ in range(60):
                try: b = p.chromium.connect_over_cdp('http://127.0.0.1:9333'); break
                except Exception: time.sleep(0.5)
            if not b: return None
            pg = None
            for _ in range(40):
                for c in b.contexts:
                    for q in c.pages:
                        if 'Vexaronet.html' in q.url: pg = q
                if pg: break
                time.sleep(0.5)
            if not pg: return None
            pg.wait_for_selector('#vxapp', timeout=15000); pg.wait_for_timeout(800)
            res = action(pg)
            try: b.new_browser_cdp_session().send('Browser.close')
            except Exception: pass
            time.sleep(1.5)
            return res
        finally:
            proc.terminate()
            try: proc.wait(10)
            except Exception: proc.kill()
            subprocess.run(['pkill', '-f', 'remote-debugging-port=9333'], capture_output=True); time.sleep(1.5)
    def add(pg):
        pg.evaluate("document.querySelector('#vxapp [data-tab=zakaznici]').click()"); pg.wait_for_timeout(400)
        pg.click('#appMain button:has-text("Nový zákazník")'); pg.wait_for_selector('#entForm'); pg.fill('#e_name', 'Instalační Test s.r.o.')
        pg.click('#entForm button[type=submit]'); pg.wait_for_timeout(600); return True
    def read(pg):
        pg.evaluate("document.querySelector('#vxapp [data-tab=zakaznici]').click()"); pg.wait_for_timeout(500)
        return 'Instalační Test s.r.o.' in pg.inner_text('#appMain')
    chk('nainstalovaná aplikace se spustí z launcheru a uloží data', run_app(add) is True)
    chk('data přežijí zavření a nové spuštění', run_app(read) is True)
    subprocess.run(['sh', P + '/uninstall.sh'], env=env, capture_output=True)
    chk('odinstalace smaže program a zástupce, data zůstanou', not os.path.exists(P) and not os.path.exists(A + '/vexaronet.desktop') and os.path.isdir(D) and len(os.listdir(D)) > 0)
    subprocess.run(['sh', T + '/install.sh'], env=env, capture_output=True)
    chk('po nové instalaci jsou data zpět', run_app(read) is True)
sys.exit(1 if bad else 0)
