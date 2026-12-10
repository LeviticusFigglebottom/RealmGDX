"""Locate the claude_voxel / claude_ui functions in the reference fork without whole-program analysis.

1. Find the module's strings in the binary (error-macro FUNCTION_STR names, source paths, task names).
2. Disassemble every function listed in .pdata (exact x64 function bounds) and keep those whose code makes
   a RIP-relative reference to one of those strings.
3. Add their direct call targets that are also small module-local helpers (one level).
Output: analysis/module_funcs.json  [{start, end, refs:[strings], kind:'anchor'|'callee'}]
Usage: python find_module_funcs.py <exe> <out.json>
"""
import sys, json, struct, re
import pefile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
from capstone.x86 import X86_OP_MEM, X86_REG_RIP, X86_OP_IMM

exe, out = sys.argv[1], sys.argv[2]
pe = pefile.PE(exe, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_EXCEPTION']])
base = pe.OPTIONAL_HEADER.ImageBase
data = pe.__data__

def rva_to_off(rva):
    return pe.get_offset_from_rva(rva)

# 1. strings of interest -> their RVAs
KEYS = [b'VoxelVolume::', b'VoxelConditions::', b'VoxelLiquid::', b'MatterSim::', b'WebView::',
        b'claude_voxel\\', b'claude_ui\\', b'VoxelVolume sky', b'VoxelVolume chunks', b'MatterSim ']
targets = {}
for sec in pe.sections:
    raw = sec.get_data()
    for m in re.finditer(rb'[\x20-\x7e]{6,}\x00', raw):
        s = m.group()[:-1]
        if any(k in s for k in KEYS):
            targets[sec.VirtualAddress + m.start()] = s.decode('latin-1')
print('strings of interest:', len(targets), file=sys.stderr)

# 2. functions from .pdata
funcs = []
for e in pe.DIRECTORY_ENTRY_EXCEPTION:
    funcs.append((e.struct.BeginAddress, e.struct.EndAddress))
funcs.sort()
print('pdata functions:', len(funcs), file=sys.stderr)

md = Cs(CS_ARCH_X86, CS_MODE_64)
md.detail = True
text = next(s for s in pe.sections if s.Name.startswith(b'.text'))
tlo, thi = text.VirtualAddress, text.VirtualAddress + text.Misc_VirtualSize
tdata = text.get_data()

def code(start, end):
    return tdata[start - tlo:end - tlo]

anchors = {}
calls_of = {}
for (st, en) in funcs:
    if not (tlo <= st < thi):
        continue
    refs = set(); calls = set()
    for ins in md.disasm(code(st, en), base + st):
        for op in ins.operands:
            if op.type == X86_OP_MEM and op.mem.base == X86_REG_RIP:
                tgt = ins.address + ins.size + op.mem.disp - base
                if tgt in targets:
                    refs.add(targets[tgt])
        if ins.mnemonic == 'call' and ins.operands and ins.operands[0].type == X86_OP_IMM:
            calls.add(ins.operands[0].imm - base)
    if refs:
        anchors[st] = (en, sorted(refs))
        calls_of[st] = calls
print('anchor functions:', len(anchors), file=sys.stderr)

bounds = dict(funcs)
result = [{'start': hex(base + s), 'end': hex(base + e), 'size': e - s, 'refs': r, 'kind': 'anchor'} for s, (e, r) in sorted(anchors.items())]
seen = set(anchors)
# 3. one level of callees: keep small-to-medium functions only (helpers, not engine internals like Vector::resize)
counter = {}
for st, cs in calls_of.items():
    for c in cs:
        counter[c] = counter.get(c, 0) + 1
for c, n in sorted(counter.items()):
    if c in seen or c not in bounds:
        continue
    size = bounds[c] - c
    if 40 <= size <= 6000 and n <= 6:   # widely shared callees are engine utilities
        result.append({'start': hex(base + c), 'end': hex(base + bounds[c]), 'size': size, 'refs': [], 'kind': 'callee', 'callers': n})
        seen.add(c)
json.dump(result, open(out, 'w'), indent=1)
print('wrote', len(result), 'functions', file=sys.stderr)
