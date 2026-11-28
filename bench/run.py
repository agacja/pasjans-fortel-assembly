#!/usr/bin/env python3
"""Compare the shipped x86-64 kernels with C, using identical inputs."""
from pathlib import Path
import subprocess
import csv
import json
import statistics
import datetime
import hashlib
import platform

root = Path(__file__).resolve().parent.parent
out = root / '.build' / 'bench'
out.mkdir(parents=True, exist_ok=True)
flags = ['-arch', 'x86_64', '-mmacosx-version-min=10.10', '-Os']
metadata = {
    'recorded_at': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'host_architecture': platform.machine(),
    'macos': platform.mac_ver()[0],
    'benchmark_architecture': 'x86_64',
    'flags': flags,
    'compiler': subprocess.check_output(['xcrun', 'clang', '--version'], text=True).strip(),
    'game_commit': subprocess.check_output(['git', '-C', str(root), 'rev-parse', 'HEAD'], text=True).strip(),
    'source_sha256': {str(p.relative_to(root)): hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in sorted((root / 'native').glob('*')) if p.is_file()},
}
try:
    metadata['cpu'] = subprocess.check_output(['sysctl', '-n', 'machdep.cpu.brand_string'], text=True, stderr=subprocess.DEVNULL).strip()
except subprocess.CalledProcessError:
    metadata['cpu'] = 'not available'
(out / 'environment.json').write_text(json.dumps(metadata, indent=2) + '\n')
renames = ['PFCardAcceptC', 'PFCanRemoveC', 'PFFillPixelsC', 'PFXorBytesC', 'PFIntersectionC', 'PFWarpFrameC']
objects = []
for source in ('Kernels.c', 'Warp.c', 'Kernels_x86_64.S', 'Warp_x86_64.S'):
    obj = out / (source + '.o')
    subprocess.run(['xcrun', 'clang', *flags, '-c', str(root / 'native' / source), '-o', str(obj)], check=True)
    objects.append(str(obj))
    if source.endswith('.c'):
        obj = out / (source + '.O3.o')
        subprocess.run(['xcrun', 'clang', *flags, '-O3', *['-D' + n + '=' + n + '_O3' for n in renames],
                        '-c', str(root / 'native' / source), '-o', str(obj)], check=True)
        objects.append(str(obj))
binary = out / 'compare'
subprocess.run(['xcrun', 'clang', *flags, str(root / 'bench/compare.c'), *objects, '-o', str(binary)], check=True)
with (out / 'kernels.csv').open('w') as f:
    subprocess.run([str(binary)], stdout=f, check=True)
groups = {}
for row in csv.DictReader((out / 'kernels.csv').open()):
    key = (row['case'], row['variant'])
    divisor = int(row['repeats']) * int(row['operations_per_repeat'])
    groups.setdefault(key, []).append({k: float(row[k]) / divisor for k in ('wall_seconds', 'cpu_seconds')})
summary = []
for (case, variant), samples in groups.items():
    result = {'case': case, 'variant': variant, 'samples': len(samples)}
    for key in ('wall_seconds', 'cpu_seconds'):
        values = [s[key] for s in samples]
        result[key] = statistics.median(values)
        result[key + '_min'] = min(values)
        result[key + '_max'] = max(values)
    summary.append(result)
(out / 'kernels.json').write_text(json.dumps(summary, indent=2) + '\n')
for case in dict.fromkeys(s['case'] for s in summary):
    variants = {s['variant']: s for s in summary if s['case'] == case}
    c, a, fast = (variants[v]['cpu_seconds'] for v in ('C_Os', 'ASM', 'C_O3'))
    print(f'{case:26} C -Os {c*1e6:10.4f} us  ASM {a*1e6:10.4f} us  C -O3 {fast*1e6:10.4f} us  C/ASM {c/a:6.3f}x')
