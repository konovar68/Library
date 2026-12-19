"""Check the install page, first play and offline restart under a project subpath."""
from contextlib import contextmanager
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import shutil
import sys
import tempfile
import threading
import zipfile

from playwright.sync_api import sync_playwright

ARCHIVE = Path(__file__).resolve().parents[1] / 'build' / 'BetweenShelves-iPhone.zip'


@contextmanager
def serve():
    with tempfile.TemporaryDirectory() as folder, zipfile.ZipFile(ARCHIVE) as z:
        z.extractall(Path(folder) / 'Library')
        manifest = json.loads(z.read('manifest.webmanifest'))
        assert manifest['scope'] == manifest['start_url'] == './'
        assert manifest['display'] == 'standalone'
        assert b'/sdk.js' not in z.read('index.html')
        assert b'icon-180.png' in z.read('index.html')
        with ThreadingHTTPServer(('127.0.0.1', 0), lambda *args: SimpleHTTPRequestHandler(
                *args, directory=folder)) as server:
            threading.Thread(target=server.serve_forever, daemon=True).start()
            try:
                yield f'http://127.0.0.1:{server.server_port}/Library/', server
            finally:
                server.shutdown()


def check(browser, device, url, server):
    context = browser.new_context(**device)
    page = context.new_page()
    page.on('pageerror', lambda e: print('Page error', e, flush=True))
    page.on('console', lambda m: print(m.type, m.text[:300], flush=True)
            if m.type in ('error', 'warning') else None)
    page.goto(url)
    assert page.locator('#intro').is_visible()
    page.locator('summary').tap()
    assert page.locator('details p').first.is_visible()
    page.locator('summary').tap()
    page.locator('#play').tap()
    page.wait_for_selector('body.ready', timeout=95000)
    assert page.evaluate('!!navigator.serviceWorker.controller')
    assert page.evaluate('typeof YaGames') == 'undefined'

    def tap(x, from_bottom):
        rect = page.locator('#canvas').bounding_box()
        scale = rect['width'] / 720
        page.touchscreen.tap(rect['x'] + x * scale, rect['y'] + rect['height'] - from_bottom * scale)

    tap(360, 465)
    page.wait_for_function('document.querySelector("#topic").textContent === "Живой зал"')
    tap(360, 899)
    page.wait_for_function('document.querySelector("#topic").textContent === "Почта у окна"')
    rect = page.locator('#canvas').bounding_box()
    center = rect['height'] * 360 / rect['width']
    tap(155, center - 105)  # First letter is addressed to Timur, on the right.
    tap(560, center - 105)
    post = 'Library.read("user://shift.cfg").includes(\'"mail": 32\')'
    page.wait_for_function(post)
    tap(360, center - 520)
    page.wait_for_function('document.querySelector("#topic").textContent === "Живой зал"')
    print('Window mail delivery OK', flush=True)
    tap(500, 94)
    tap(165, 94)
    page.wait_for_function('document.querySelector("#topic").textContent === "Между полок"')
    print('Live hall navigation OK', flush=True)
    tap(510, 160)
    page.wait_for_function('document.querySelector("#topic").textContent === "У камина"')
    fire_off = 'Library.read("user://shift.cfg").includes(\'"fire": 0\')'
    tap(210, 195)
    page.wait_for_function(fire_off)
    tap(210, 195)
    page.wait_for_function('!' + fire_off)
    tap(210, 305)
    page.wait_for_function('document.querySelector("#topic").textContent === "Сказки Рыжика"')
    tap(210, 245)
    collection = 'Library.read("user://shift.cfg").includes(\'"tales": 3\')'
    page.wait_for_function('Library.read("user://shift.cfg").includes(\'"tales": 1\')')
    tap(210, 245)
    tap(510, 245)
    page.wait_for_function(collection)
    tap(360, 126)
    page.wait_for_function('document.querySelector("#topic").textContent === "У камина"')
    tap(360, 89)
    page.wait_for_function('document.querySelector("#topic").textContent === "Между полок"')
    tap(360, center * 2 - 312)  # Новая игра с Рыжиком
    guided = 'Library.read("user://shift.cfg").includes(\'"simple_menu": 1\')'
    page.wait_for_function(guided)
    tap(600, center * 2 - 262)
    page.wait_for_function('document.querySelector("#topic").textContent === "Задания"')
    tap(360, 96)
    page.wait_for_function('document.querySelector("#topic").textContent === "У стойки"')
    tap(136, 410)
    book = 'Library.read("user://shift.cfg").includes(\'"selected": 0\')'
    page.wait_for_function(book)
    rect = page.locator('canvas').bounding_box()
    height = rect['height'] * 720 / rect['width']
    tap(66, height - 196)
    page.wait_for_function('document.querySelector("#topic").textContent === "Меню"')
    tap(163, height - 94)
    page.wait_for_function('document.querySelector("#topic").textContent === "Город читателей"')
    tap(164, height - 249)
    page.wait_for_timeout(450)
    tap(355, 241)
    district = 'Library.read("user://shift.cfg").includes(\'"paths": PackedInt32Array(1, 2,\')'
    page.wait_for_function(district)
    tap(360, 96)
    page.wait_for_timeout(450)
    tap(360, 96)
    page.wait_for_function('document.querySelector("#topic").textContent === "Меню"')
    tap(360, 96)
    page.wait_for_function('document.querySelector("#topic").textContent === "Просьба читателя"')
    assert page.evaluate(book)
    print('Online play and navigation OK', flush=True)
    page.close()
    # Stop the origin itself. WebKit network emulation can block even cached navigation.
    server.shutdown()
    server.server_close()
    page = context.new_page()
    page.add_init_script('Object.defineProperty(navigator, "standalone", {value: true})')
    page.goto(url)
    page.wait_for_selector('body.ready', timeout=95000)
    assert not page.locator('#intro').is_visible()
    tap(360, 273)
    page.wait_for_function('document.querySelector("#topic").textContent === "Просьба читателя"')
    assert page.evaluate(district) and page.evaluate(guided) and page.evaluate(book) and page.evaluate(collection) and page.evaluate(post)
    print('Offline restart and selection OK', flush=True)
    context.close()


if __name__ == '__main__':
    with serve() as (url, server), sync_playwright() as pw:
        if '--webkit' in sys.argv:
            browser = pw.webkit.launch(executable_path=pw.webkit.executable_path)
        else:
            browser = pw.chromium.launch(executable_path=shutil.which('chromium'),
                                         args=['--enable-unsafe-swiftshader', '--use-angle=swiftshader'])
        check(browser, pw.devices['iPhone 14'], url, server)
        browser.close()
