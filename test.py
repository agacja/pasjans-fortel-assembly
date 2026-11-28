#!/usr/bin/env python3
"""Native engine and AppKit geometry checks; no writes to user game saves."""
import argparse
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument('--arch', choices=['x86_64', 'arm64'], default='arm64')
parser.add_argument('--only', choices=['native', 'freecell', 'mahjong', 'layout', 'assembly', 'assembly-ui', 'card-kernel', 'time-machine', 'parade', 'parade-ui', 'assembly-audit'])
args = parser.parse_args()
work = root / '.build'
work.mkdir(exist_ok=True)
names = ['native', 'freecell', 'mahjong', 'layout', 'assembly', 'assembly-ui', 'card-kernel', 'time-machine']
if args.arch == 'x86_64': names += ['parade', 'parade-ui', 'assembly-audit']
if args.only in ('parade', 'parade-ui', 'assembly-audit') and args.arch != 'x86_64':
    parser.error('desktop animation requires --arch x86_64')
for name in ([args.only] if args.only else names):
    sources = ['Game.m', 'Mahjong.m', 'Kernels.c', 'History.m', 'Warp.c', 'CPURace.m'] + (['Kernels_x86_64.S', 'Warp_x86_64.S'] if args.arch == 'x86_64' else [])
    if name in ('layout', 'assembly-ui'):
        sources += ['TableView.m', 'MahjongDraw.m', 'MahjongView.m', 'AssemblyView.m', 'TimeMachine.m', 'DesktopBend.m'] + (['Parade_x86_64.S'] if args.arch == 'x86_64' else [])
    if name in ('parade', 'parade-ui'):
        sources = ['Parade_x86_64.S', 'Kernels_x86_64.S']
    if name == 'assembly-audit':
        sources = ['Kernels.c', 'Kernels_x86_64.S', 'Warp.c', 'Warp_x86_64.S', 'Parade_x86_64.S', '../tests/abi-probe.S']
    binary = work / (name + '-tests-' + args.arch)
    if name == 'parade-ui':
        sources += ['../tests/abi-probe.S']
        import shutil
        bundle = work / 'parade-tests.app' / 'Contents'
        (bundle / 'MacOS').mkdir(parents=True, exist_ok=True)
        resources = root / 'dist/Pasjans Fortel Assembly dla Yosemite/Pasjans Fortel Assembly.app/Contents/Resources'
        if not (resources / 'parade-card-0.png').exists(): parser.error('run build.py before parade-ui tests')
        shutil.copytree(resources, bundle / 'Resources', dirs_exist_ok=True)
        binary = bundle / 'MacOS/parade-tests'
    subprocess.run(['xcrun', 'clang', '-arch', args.arch,
        '-mmacosx-version-min=' + ('10.10' if args.arch == 'x86_64' else '11.0'),
        '-DPF_ASSEMBLY_EDITION=1', '-DPF_PARADE_TESTING=1', '-fno-objc-arc', '-fblocks', '-Os', '-Werror=unguarded-availability',
        '-Wno-deprecated-declarations', str(root / 'tests' / (name + '-tests.m')),
        *[str(root / 'native' / s) for s in sources],
        '-framework', 'Cocoa' if name in ('layout', 'assembly-ui', 'card-kernel', 'time-machine', 'parade', 'parade-ui', 'assembly-audit') else 'Foundation', '-framework', 'CoreGraphics', '-lz', '-o', str(binary)], check=True)
    subprocess.run([str(binary)], check=True)
    if name == 'assembly-audit':
        import sys
        subprocess.run([sys.executable, str(root / 'tests/check-assembly.py')], check=True)
