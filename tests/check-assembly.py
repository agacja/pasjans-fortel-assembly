#!/usr/bin/env python3
"""Check stack balance and call alignment in the assembled x86-64 code."""
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parent.parent
functions = calls = 0
for source in sorted((root / 'native').glob('*.S')):
    obj = root / '.build' / (source.stem + '-audit.o')
    subprocess.run(['xcrun', 'clang', '-arch', 'x86_64', '-mmacosx-version-min=10.10',
                    '-c', str(source), '-o', str(obj)], check=True)
    listing = subprocess.check_output(['xcrun', 'llvm-objdump', '-d', '--no-show-raw-insn', str(obj)], text=True)
    blocks = []
    for line in listing.splitlines():
        label = re.match(r'^[0-9a-f]+ <([^>]+)>:', line)
        instruction = re.match(r'^\s*([0-9a-f]+):\s+(\S+)\s*(.*)', line)
        if label:
            blocks.append((label[1], []))
        elif instruction:
            blocks[-1][1].append((int(instruction[1], 16), instruction[2], instruction[3].split('##')[0].strip()))
    for name, instructions in blocks:
        functions += 1
        by_address = {item[0]: i for i, item in enumerate(instructions)}
        pending = [(0, 8)]
        visited = {}
        while pending:
            i, stack = pending.pop()
            if i in visited:
                assert visited[i] == stack, (name, 'inconsistent stack at join', i)
                continue
            visited[i] = stack
            address, op, args = instructions[i]
            if op == 'pushq':
                stack -= 8
            elif op == 'popq':
                stack += 8
            elif op in ('subq', 'addq') and args.endswith(', %rsp'):
                amount = int(args.split(',')[0][1:], 0)
                stack += amount if op == 'addq' else -amount
            elif op == 'callq':
                assert stack % 16 == 0, (name, hex(address), 'unaligned call')
                calls += 1
            elif op == 'retq':
                assert stack == 8, (name, hex(address), 'unbalanced return')
                continue
            elif op.startswith('j'):
                target = int(args.split()[0], 0)
                if target in by_address:
                    pending.append((by_address[target], stack))
                else:
                    assert op == 'jmp' and stack == 8, (name, hex(address), 'invalid tail call')
                if op == 'jmp':
                    continue
            assert i + 1 < len(instructions), (name, 'fell through function')
            pending.append((i + 1, stack))
print(f'PASS: balanced stack paths in {functions} functions; {calls} call sites aligned to 16 bytes.')
