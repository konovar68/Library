"""Integration check for the release ZIP, using a local SDK test double."""
from contextlib import contextmanager
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import shutil
import tempfile
import threading
import zipfile

from playwright.sync_api import sync_playwright

ARCHIVE = Path(__file__).resolve().parents[1] / 'build' / 'BetweenShelves-Yandex.zip'
SDK = """
window.calls = [];
window.listeners = {};
window.YaGames = {init: async () => ({
    environment: {i18n: {lang: 'en'}},
    on(name, callback) {listeners[name] = callback},
    features: {
        LoadingAPI: {ready() {calls.push('ready')}},
        GameplayAPI: {start() {calls.push('start')}, stop() {calls.push('stop')}}
    }
})};
"""


@contextmanager
def serve():
    with tempfile.TemporaryDirectory() as folder, zipfile.ZipFile(ARCHIVE) as z:
        assert sum(entry.file_size for entry in z.infolist()) < 100_000_000
        assert all(name.isascii() and ' ' not in name for name in z.namelist())
        assert 'sdk.js' not in z.namelist()
        assert b'src="/sdk.js"' in z.read('index.html')
        assert z.namelist().count('index.html') == 1
        z.extractall(folder)
        Path(folder, 'sdk.js').write_text(SDK)
        with ThreadingHTTPServer(('127.0.0.1', 0), lambda *args: SimpleHTTPRequestHandler(
                *args, directory=folder)) as server:
            threading.Thread(target=server.serve_forever, daemon=True).start()
            try:
                yield f'http://127.0.0.1:{server.server_port}/'
            finally:
                server.shutdown()


def launch(pw):
    return pw.chromium.launch(executable_path=shutil.which("chromium"),
                              args=['--enable-unsafe-swiftshader', '--use-angle=swiftshader'])


def check(browser, url, mobile):
    w, h = (360, 640) if mobile else (1280, 720)
    page = browser.new_page(viewport={'width': w, 'height': h},
                            has_touch=mobile, is_mobile=mobile,
                            device_scale_factor=3 if mobile else 1)
    errors = []
    page.on('pageerror', lambda error: errors.append(str(error)))
    page.on('console', lambda msg: errors.append(msg.text) if msg.type == 'error' else None)
    book = 'Library.read("user://shift.cfg").includes(\'"selected": 0\')'

    def tap(x, y):
        point = (w / 2 + (x - 360) * h / 1280, y * h / 1280)
        (page.touchscreen.tap if mobile else page.mouse.click)(*point)

    def open_game():
        page.wait_for_selector('body.ready', state='attached', timeout=75000)
        assert page.evaluate('calls') == ['ready']
        assert page.evaluate('document.documentElement.lang') == 'ru'
        assert page.locator('#pause').is_visible() != mobile
        tap(360, 1000)
        page.wait_for_function('calls.at(-1) === "start"')

    try:
        page.goto(url)
        open_game()
        if mobile:
            assert page.evaluate('[canvas.width, canvas.height]') == [1080, 1920]
        tap(66, 196)
        page.wait_for_function('calls.at(-1) === "stop"')
        tap(360, 1180)
        page.wait_for_function('calls.at(-1) === "start"')
        if not mobile:
            page.locator('#pause').click()
        page.evaluate('listeners.game_api_pause()')
        if not mobile:
            page.locator('#resume').click()
        tap(136, 884)
        page.wait_for_timeout(500)
        assert not page.evaluate(book)
        page.evaluate('listeners.game_api_resume()')
        assert page.evaluate('calls') == ['ready', 'start', 'stop', 'start', 'stop', 'start']
        tap(136, 884)
        page.wait_for_function(book)
        page.reload()
        open_game()
        assert page.evaluate(book)
        assert page.locator('#topic').text_content() == 'Просьба читателя'
        if mobile:
            for width, height in [(844, 390), (390, 844), (600, 1100)]:
                page.set_viewport_size({'width': width, 'height': height})
                page.wait_for_function("""() => {
                    const canvas = document.querySelector('canvas');
                    const r = canvas.getBoundingClientRect();
                    const ratio = Math.min(devicePixelRatio, 1440 / r.width, 2560 / r.height);
                    return Math.abs(canvas.width - r.width * ratio) < 1 &&
                        Math.abs(canvas.height - r.height * ratio) < 1 &&
                        Math.abs(r.x * 2 + r.width - innerWidth) < 1 &&
                        Math.abs(r.y * 2 + r.height - innerHeight) < 1;
                }""")
            assert page.evaluate(book)
        else:
            tap(204, 195)  # Мой день
            page.wait_for_function('document.querySelector("#topic").textContent === "Из дневника"')
            tap(360, 990)  # Фото
            page.wait_for_timeout(500)
            tap(520, 880)
            page.wait_for_function('document.querySelector("#photo").naturalWidth > 0')
            assert page.evaluate('calls.at(-1)') == 'stop'
            page.locator('button[value="close"]').click()
            page.wait_for_function('calls.at(-1) === "start"')
        assert not errors, errors
        print('Touch' if mobile else 'Mouse', 'OK', flush=True)
    finally:
        if errors:
            print(errors)
        page.context.close()


if __name__ == '__main__':
    with serve() as url, sync_playwright() as pw:
        browser = launch(pw)
        for mobile in [False, True]:
            check(browser, url, mobile)
        browser.close()
