#!/usr/bin/env python3
"""Build the native AppKit universal Mac app, without external dependencies."""
from pathlib import Path
import plistlib
import subprocess
import shutil
import zipfile

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'dist'
PACKAGE = OUT / 'Pasjans Fortel Assembly dla Yosemite'
APP = PACKAGE / 'Pasjans Fortel Assembly.app'
CONTENTS = APP / 'Contents'
RESOURCES = CONTENTS / 'Resources'
WORK = ROOT / '.build'
# Remove only obsolete generated HTML from the earlier prototype.
for old in (PACKAGE / 'Pasjans Fortel.html', RESOURCES / 'Pasjans Fortel.html'):
    if old.exists(): old.unlink()
for folder in (OUT, PACKAGE, CONTENTS / 'MacOS', RESOURCES, WORK):
    folder.mkdir(parents=True, exist_ok=True)
plist = {
    'CFBundleExecutable': 'PasjansFortel', 'CFBundleIdentifier': 'local.pasjans.fortel.assembly',
    'CFBundleName': 'Pasjans Fortel Assembly', 'CFBundleDisplayName': 'Pasjans Fortel Assembly', 'CFBundlePackageType': 'APPL',
    'CFBundleShortVersionString': '1.4.1', 'CFBundleVersion': '7', 'CFBundleDevelopmentRegion': 'pl', 'CFBundleLocalizations': ['pl'], 'CFBundleIconFile': 'Pasjans',
    'LSMinimumSystemVersion': '10.10', 'LSMinimumSystemVersionByArchitecture': {'x86_64':'10.10'},
    'NSHighResolutionCapable': True, 'NSPrincipalClass': 'NSApplication',
    'NSHumanReadableCopyright': 'Spokojny pasjans bez internetu.'
}
(CONTENTS / 'Info.plist').write_bytes(plistlib.dumps(plist))
(CONTENTS / 'PkgInfo').write_text('APPL????')
shutil.copyfile(ROOT / 'assets/card-back.png', RESOURCES / 'card-back.png')
shutil.copyfile(ROOT / 'assets/card-photo.png', RESOURCES / 'card-photo.png')

def run(*args):
    subprocess.run([str(a) for a in args], check=True)

for arch, target in [('x86_64', '10.10')]:
    run('xcrun', 'clang', '-arch', arch, '-mmacosx-version-min=' + target, '-fno-objc-arc', '-fblocks', '-Os',
        '-Werror=unguarded-availability', '-DPF_ASSEMBLY_EDITION=1', '-Wno-deprecated-declarations',
        ROOT / 'native/main.m', ROOT / 'native/Game.m', ROOT / 'native/TableView.m', ROOT / 'native/Mahjong.m', ROOT / 'native/MahjongDraw.m', ROOT / 'native/MahjongView.m', ROOT / 'native/Kernels.c', ROOT / 'native/AssemblyView.m',
        *([ROOT / 'native/Kernels_x86_64.S'] if arch == 'x86_64' else []), '-framework', 'Cocoa', '-o', WORK / ('Pasjans-' + arch))
shutil.copy2(WORK / 'Pasjans-x86_64', CONTENTS / 'MacOS/PasjansFortel')
run('xcrun', 'clang', '-fobjc-arc', '-Wno-deprecated-declarations', ROOT / 'native/icon.m', '-framework', 'Cocoa', '-o', WORK / 'make-icon')
run(WORK / 'make-icon', WORK / 'icon.png')
iconset = WORK / 'Pasjans.iconset'
iconset.mkdir(exist_ok=True)
for size in (16, 32, 128, 256, 512):
    for scale in (1, 2):
        filename = 'icon_' + str(size) + 'x' + str(size) + ('@2x' if scale == 2 else '') + '.png'
        run('sips', '-z', size * scale, size * scale, WORK / 'icon.png', '--out', iconset / filename)
run('iconutil', '-c', 'icns', iconset, '-o', RESOURCES / 'Pasjans.icns')
run('codesign', '--force', '--sign', '-', '--timestamp=none', '--digest-algorithm=sha1,sha256', APP)
shutil.copyfile(ROOT / 'ZACZNIJ TUTAJ.txt', PACKAGE / 'ZACZNIJ TUTAJ.txt')
archive = OUT / 'Pasjans-Fortel-Assembly-Yosemite.zip'
with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as z:
    for path in sorted(PACKAGE.rglob('*')):
        z.write(path, path.relative_to(OUT))
print('\nBuilt:', archive)
print('ZIP size:', archive.stat().st_size, 'bytes')
