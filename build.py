#!/usr/bin/env python3
"""Build the native Intel AppKit Mac app, without external dependencies."""
from pathlib import Path
import plistlib
import subprocess
import shutil
import zipfile
import os

ROOT = Path(__file__).resolve().parent
OUT = Path(os.environ.get('FORTEL_BUILD_OUT', ROOT / 'dist'))
PACKAGE = OUT / 'Pasjans Fortel Assembly dla Yosemite'
APP = PACKAGE / 'Pasjans Fortel Assembly.app'
CONTENTS = APP / 'Contents'
RESOURCES = CONTENTS / 'Resources'
WORK = ROOT / '.build'
# Remove obsolete prototype output.
for old in (PACKAGE / 'Pasjans Fortel.html', RESOURCES / 'Pasjans Fortel.html'):
    if old.exists(): old.unlink()
for folder in (OUT, PACKAGE, CONTENTS / 'MacOS', RESOURCES, WORK):
    folder.mkdir(parents=True, exist_ok=True)
plist = {
    'CFBundleExecutable': 'PasjansFortel', 'CFBundleIdentifier': os.environ.get('FORTEL_BUNDLE_ID', 'local.pasjans.fortel.assembly'),
    'CFBundleName': 'Pasjans Fortel Assembly', 'CFBundleDisplayName': 'Pasjans Fortel Assembly', 'CFBundlePackageType': 'APPL',
    'CFBundleShortVersionString': '1.6', 'CFBundleVersion': '10', 'CFBundleDevelopmentRegion': 'pl', 'CFBundleLocalizations': ['pl'], 'CFBundleIconFile': 'Pasjans',
    'LSMinimumSystemVersion': '10.10', 'LSMinimumSystemVersionByArchitecture': {'x86_64':'10.10'},
    'NSHighResolutionCapable': True, 'NSPrincipalClass': 'NSApplication',
    'NSHumanReadableCopyright': 'Spokojny pasjans bez internetu.'
}
(CONTENTS / 'Info.plist').write_bytes(plistlib.dumps(plist))
(CONTENTS / 'PkgInfo').write_text('APPL????')
shutil.copyfile(ROOT / 'assets/card-back.png', RESOURCES / 'card-back.png')
shutil.copyfile(ROOT / 'assets/card-photo.png', RESOURCES / 'card-photo.png')
shutil.copytree(ROOT / 'assets/beagle-deck', RESOURCES / 'beagle-deck', dirs_exist_ok=True)

def run(*args):
    subprocess.run([str(a) for a in args], check=True)

sources = [ROOT / 'native' / name for name in ['Game.m', 'TableView.m', 'Mahjong.m', 'MahjongDraw.m', 'MahjongView.m', 'Kernels.c', 'History.m', 'Warp.c', 'CPURace.m', 'AssemblyView.m', 'TimeMachine.m', 'DesktopBend.m', 'Kernels_x86_64.S', 'Warp_x86_64.S', 'Parade_x86_64.S']]
flags = ['-arch', 'x86_64', '-mmacosx-version-min=10.10', '-fno-objc-arc', '-fblocks', '-Os', '-Werror=unguarded-availability', '-DPF_ASSEMBLY_EDITION=1', '-Wno-deprecated-declarations']
frameworks = ['-framework', 'Cocoa', '-framework', 'CoreGraphics', '-lz']
run('xcrun', 'clang', *flags, ROOT / 'native/main.m', *sources, *frameworks, '-o', WORK / 'Pasjans-x86_64')
shutil.copy2(WORK / 'Pasjans-x86_64', CONTENTS / 'MacOS/PasjansFortel')
# Export sprites for the desktop animation.
run('xcrun', 'clang', *flags, ROOT / 'native/MakeParadeSprites.m', *sources, *frameworks, '-o', WORK / 'make-parade-sprites')
run(WORK / 'make-parade-sprites', ROOT / 'assets', RESOURCES)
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
