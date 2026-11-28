#!/usr/bin/env python3
"""Time the actual desktop-effect drawing code into a bitmap, with each kernel variant."""
from pathlib import Path
import json
import statistics
import subprocess

root = Path(__file__).resolve().parent.parent
out = root / '.build/bench'
out.mkdir(parents=True, exist_ok=True)
resources = root / 'dist/Pasjans Fortel Assembly dla Yosemite/Pasjans Fortel Assembly.app/Contents/Resources'
assert (resources / 'parade-card-7.png').exists(), 'Build the app once to generate the card sprites.'
assert (out / 'Warp.c.O3.o').exists(), 'Run bench/run.py first.'
flags = ['-arch', 'x86_64', '-mmacosx-version-min=10.10', '-fno-objc-arc', '-fblocks', '-Os',
         '-DPF_ASSEMBLY_EDITION=1', '-Wno-deprecated-declarations']
sources = ['Game.m', 'TableView.m', 'Mahjong.m', 'MahjongDraw.m', 'MahjongView.m', 'History.m',
           'CPURace.m', 'AssemblyView.m', 'TimeMachine.m', 'Parade_x86_64.S']
objects = [out / name for name in ('Kernels.c.o', 'Warp.c.o', 'Kernels.c.O3.o', 'Warp.c.O3.o',
                                   'Kernels_x86_64.S.o', 'Warp_x86_64.S.o')]
for source in sources:
    obj = out / (source + '.o')
    subprocess.run(['xcrun', 'clang', *flags, '-c', str(root / 'native' / source), '-o', str(obj)], check=True)
    objects.append(obj)
for variant in ('C_Os', 'ASM', 'C_O3'):
    mappings = [] if variant == 'ASM' else ['-DPFWarpFrameAsm=PFWarpFrameC' + ('_O3' if variant == 'C_O3' else ''),
                                          '-DPFFillPixelsAsm=PFFillPixelsC' + ('_O3' if variant == 'C_O3' else '')]
    obj = out / ('DesktopBend.' + variant + '.o')
    subprocess.run(['xcrun', 'clang', *flags, *mappings, '-c', str(root / 'native/DesktopBend.m'), '-o', str(obj)], check=True)
    subprocess.run(['xcrun', 'clang', *flags, str(root / 'bench/drawing.m'), str(obj), *map(str, objects),
                    '-framework', 'Cocoa', '-framework', 'CoreGraphics', '-lz', '-o', str(out / ('drawing-' + variant))], check=True)
runs = []
for variant in ('C_Os', 'ASM', 'C_O3', 'C_O3', 'ASM', 'C_Os'):
    print('Drawing:', variant, flush=True)
    result = subprocess.run([str(out / ('drawing-' + variant)), str(root), str(resources)], capture_output=True, text=True, check=True)
    run = json.loads(result.stdout)
    run['variant'] = variant
    runs.append(run)
    (out / 'drawing.json').write_text(json.dumps(runs, indent=2) + '\n')
assert len({r['sha256'] for r in runs}) == 1, 'Rendered pixels differ.'
for variant in ('C_Os', 'ASM', 'C_O3'):
    samples = [s for r in runs if r['variant'] == variant for s in r['samples']]
    cpu = statistics.median(s['cpu_seconds'] / 240 for s in samples)
    footprint = statistics.median(s['footprint_bytes'] for s in samples)
    print(f'{variant:4}: {cpu*1000:.4f} ms CPU/frame; footprint {footprint/1048576:.2f} MiB')
print('All 240 full-size rendered frames match across all variants.')
