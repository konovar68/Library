"""Package the single-threaded build for a static HTTPS site, including subpaths."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import zipfile


def build_phone(root, source, files):
    here = Path(__file__).parent
    dest = root / 'build' / 'iphone'
    dest.mkdir(exist_ok=True)
    assets = list(files) + ['manifest.webmanifest', 'phone.css', 'phone.js', 'welcome.webp']
    for name in files:
        if name != 'index.html':
            shutil.copyfile(source / name, dest / name)
    for name in ['manifest.webmanifest', 'phone.css', 'phone.js']:
        shutil.copyfile(here / name, dest / name)
    for size in (180, 192, 512):
        name = f'icon-{size}.png'
        subprocess.run(['magick', '-background', '#1e5651', here / 'icon.png',
                        '-resize', f'{size}x{size}', '-alpha', 'remove', '-alpha', 'off',
                        '-strip', dest / name], check=True)
        assets.append(name)
    subprocess.run(['magick', root / 'assets/welcome.png', '-quality', '89',
                    dest / 'welcome.webp'], check=True)
    html = (source / 'index.html').read_text()
    meta = '''<link rel="manifest" href="manifest.webmanifest">
  <link rel="apple-touch-icon" sizes="180x180" href="icon-180.png">
  <link rel="icon" href="icon-192.png">
  <meta name="theme-color" content="#281711">
  <meta name="apple-mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-title" content="Между полок">
  <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">'''
    replacements = {
        '<link rel="icon" href="data:,">': meta,
        '<script src="/sdk.js"></script>': '<link rel="stylesheet" href="phone.css">',
        '<div id="loading" class="shade">': (here / 'intro.html').read_text()
        + '<div id="loading" class="shade" hidden>',
        '<script>Library.start(': '<script src="phone.js"></script>\n  <script>installGame(',
    }
    for old, new in replacements.items():
        if html.count(old) != 1:
            raise ValueError(f'Unexpected web template, missing unique {old}')
        html = html.replace(old, new)
    (dest / 'index.html').write_text(html)
    worker = (here / 'sw.js').read_text()
    digest = hashlib.sha256(worker.encode())
    for name in assets:
        digest.update(name.encode())
        digest.update((dest / name).read_bytes())
    header = f'const revision = "{digest.hexdigest()[:20]}";\nconst assets = {json.dumps(assets)};\n'
    wasm = hashlib.sha256((dest / 'index.wasm').read_bytes()).hexdigest()
    header += f'const engineHash = "{wasm}";\n'
    (dest / 'sw.js').write_text(header + worker)
    (dest / '.nojekyll').touch()
    archive = root / 'build' / 'BetweenShelves-iPhone.zip'
    with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
        for name in assets + ['sw.js', '.nojekyll']:
            z.write(dest / name, name)
    print(f'{archive}: {archive.stat().st_size:,} bytes zipped')
