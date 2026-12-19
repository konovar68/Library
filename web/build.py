"""Build the Yandex Games ZIP and, with --iphone, a standalone HTTPS version."""
import argparse
from pathlib import Path
import shutil
import subprocess
import zipfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--iphone', action='store_true', help='also package the installable web app')
parser.add_argument('--iphone-only', action='store_true', help='standalone build without Yandex archive')
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
out = root / 'build' / 'yandex'
out.mkdir(parents=True, exist_ok=True)
(root / 'build' / '.gdignore').touch()
subprocess.run(['godot', '--headless', '--import'], cwd=root, check=True)
subprocess.run(['godot', '--headless', '--export-release', 'Yandex Games'], cwd=root, check=True)
for name in ['library.css', 'library.js']:
    shutil.copyfile(root / 'web' / name, out / name)
subprocess.run(['magick', root / 'assets/quiet.png', '-quality', '87', out / 'hall.jpg'], check=True)
files = ['index.html', 'index.js', 'index.pck', 'index.wasm', 'index.audio.worklet.js',
         'index.audio.position.worklet.js', 'library.css', 'library.js', 'hall.jpg']
size = sum((out / name).stat().st_size for name in files)
with (out / 'index.wasm').open('rb') as wasm:
    header = wasm.read(4)
if (size > 100_000_000 and not args.iphone_only) or header != b'\0asm':
    raise ValueError(f'Invalid export ({size} bytes)')
if args.iphone_only:
    from iphone.build_phone import build_phone
    build_phone(root, out, files)
    raise SystemExit(0)
archive = root / 'build' / 'BetweenShelves-Yandex.zip'
with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
    for name in files:
        z.write(out / name, name)
print(f'{archive}: {size:,} bytes unpacked, {archive.stat().st_size:,} bytes zipped')

if args.iphone:
    from iphone.build_phone import build_phone
    build_phone(root, out, files)
