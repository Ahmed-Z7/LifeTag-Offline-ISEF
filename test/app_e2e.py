"""Drives the real guardian app on an emulator: register, link a bracelet, receive an alert. Run by CI.

The bracelet code belongs to a test account made for this check. Nothing else on the server is changed.
"""
import json
import os
import re
import subprocess
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET

APK, TAG, OUT = sys.argv[1:4]
PKG, API = 'com.lifetag.guardian', 'https://life-tag.runasp.net/api'
os.makedirs(OUT, exist_ok=True)
shots = 0


def adb(*args, timeout=90):
    r = subprocess.run(['adb', *args], capture_output=True, timeout=timeout)
    return (r.stdout + r.stderr).decode('utf8', 'replace')


def api(method, path, body=None):
    data = json.dumps(body).encode() if body else None
    req = urllib.request.Request(f'{API}/{path}', method=method, data=data, headers={'Content-Type': 'application/json'})
    return json.load(urllib.request.urlopen(req, timeout=40))


def shot(name):
    global shots
    shots += 1
    png = subprocess.run(['adb', 'exec-out', 'screencap', '-p'], capture_output=True).stdout
    with open(f'{OUT}/{shots:02d}-{name}.png', 'wb') as f:
        f.write(png)


def nodes():
    adb('shell', 'uiautomator', 'dump', '/sdcard/d.xml')
    xml = subprocess.run(['adb', 'exec-out', 'cat', '/sdcard/d.xml'], capture_output=True).stdout
    try:
        return list(ET.fromstring(xml).iter('node'))
    except ET.ParseError:
        return []


def label(node):
    return ' '.join(filter(None, (node.get('text'), node.get('content-desc'), node.get('hint'))))


def press(node):
    x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
    adb('shell', 'input', 'tap', str((x1 + x2) // 2), str((y1 + y2) // 2))
    time.sleep(1.5)


def wait(text, seconds=40):
    end = time.time() + seconds
    while time.time() < end:
        found = nodes()
        for node in found:
            if re.search(text, label(node)):
                return node
        for node in found:  # a system dialog on top of the app
            if node.get('package') != PKG and re.fullmatch(r'(Allow|ALLOW|Wait|Got it)', node.get('text') or ''):
                press(node)
        time.sleep(1)
    shot('missing')
    print('SCREEN:', [label(n) for n in nodes() if label(n).strip()])
    print(adb('logcat', '-d', '-t', '150')[-6000:])
    sys.exit(f'FAIL: "{text}" never appeared')


def tap(text):
    press(wait(text))


def inputs():
    return [n for n in nodes() if n.get('class') == 'android.widget.EditText']


def fill(*values):
    for i, value in enumerate(values):
        press(inputs()[i])
        adb('shell', 'input', 'text', value.replace(' ', '%s'))
        time.sleep(1)
        for _ in range(3):  # back closes the keyboard, and only when it is open
            if 'mInputShown=true' not in adb('shell', 'dumpsys', 'input_method'):
                break
            adb('shell', 'input', 'keyevent', 'BACK')
            time.sleep(1.5)


result = adb('install', '-r', APK, timeout=240)
print('INSTALL:', result.strip())
assert 'Success' in result
adb('shell', 'pm', 'grant', PKG, 'android.permission.POST_NOTIFICATIONS')
adb('shell', 'dumpsys', 'deviceidle', 'whitelist', '+' + PKG)
adb('shell', 'appops', 'set', PKG, 'USE_FULL_SCREEN_INTENT', 'allow')
adb('shell', 'settings', 'put', 'global', 'hide_error_dialogs', '1')  # the slow test phone, not the app
adb('logcat', '-c')
adb('shell', 'monkey', '-p', PKG, '-c', 'android.intent.category.LAUNCHER', '1')

wait('Always Connected', 90)
shot('open')
print('APP OPENS')
for _ in range(8):  # a slow test phone can drop a tap
    button = wait('^(Next|Get Started)')
    press(button)
    if label(button).startswith('Get Started'):
        break
wait('Emergency Guardian')
tap('^Get Started')
wait('Create Account')
stamp = int(time.time())
fill('QA App', f'qa.app.{stamp}@example.com', f'Qa-{stamp}')
shot('register')
tap('^Register')
wait('Protect a Loved One', 60)
print('REGISTERED')
shot('home')
fill(TAG)
tap('^Link Tag')
wait('Your Life Tag is connected')
print('LINKED', TAG)
shot('linked')

for _ in range(30):
    log = adb('logcat', '-d')
    if 'FCM Token synced' in log:
        print('FCM TOKEN SYNCED')
        break
    if 'Failed to sync FCM' in log:
        sys.exit('FAIL: ' + re.search(r'.*Failed to sync FCM.*', log)[0])
    time.sleep(2)
else:
    sys.exit('FAIL: no FCM token')

adb('shell', 'input', 'keyevent', 'HOME')
time.sleep(3)
guid = api('GET', f'tag/{TAG}/pin-status')['data']['guid']
alert = api('POST', 'emergency/trigger', {'tagGuid': guid, 'latitude': 30.0444, 'longitude': 31.2357})
print('ALERT SENT', alert.get('success'), alert.get('message'))
start = time.time()
while time.time() - start < 90:
    if 'EmergencyAlarmService' in adb('shell', 'dumpsys', 'activity', 'services', PKG):
        print(f'PHONE RINGS after {time.time() - start:.0f}s')
        break
    time.sleep(1)
else:
    shot('noalarm')
    print('\n'.join(l for l in adb('logcat', '-d').splitlines() if re.search('LifeTag|FCM|GCM|SOS', l))[-4000:])
    sys.exit('FAIL: the push did not ring')
time.sleep(3)
shot('alarm')
print('ALL PASSED')
