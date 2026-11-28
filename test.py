#!/usr/bin/env python3
"""Native engine and AppKit geometry checks; no writes to user game saves."""
import argparse
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument('--arch', choices=['x86_64', 'arm64'], default='arm64')
parser.add_argument('--only', choices=['native', 'freecell', 'mahjong', 'layout', 'assembly', 'assembly-ui'])
args = parser.parse_args()
work = root / '.build'
work.mkdir(exist_ok=True)
for name in ([args.only] if args.only else ['native', 'freecell', 'mahjong', 'layout', 'assembly', 'assembly-ui']):
    sources = ['Game.m', 'Mahjong.m', 'Kernels.c'] + (['Kernels_x86_64.S'] if args.arch == 'x86_64' else [])
    if name in ('layout', 'assembly-ui'):
        sources += ['TableView.m', 'MahjongDraw.m', 'MahjongView.m', 'AssemblyView.m']
    binary = work / (name + '-tests-' + args.arch)
    subprocess.run(['xcrun', 'clang', '-arch', args.arch,
        '-mmacosx-version-min=' + ('10.10' if args.arch == 'x86_64' else '11.0'),
        '-DPF_ASSEMBLY_EDITION=1', '-fno-objc-arc', '-fblocks', '-Os', '-Werror=unguarded-availability',
        '-Wno-deprecated-declarations', str(root / 'tests' / (name + '-tests.m')),
        *[str(root / 'native' / s) for s in sources],
        '-framework', 'Cocoa' if name in ('layout', 'assembly-ui') else 'Foundation', '-o', str(binary)], check=True)
    subprocess.run([str(binary)], check=True)
