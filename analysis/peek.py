"""peek.py: read constants and disassemble ranges of the reference fork.
  python peek.py const <hexaddr> [<hexaddr> ...]       -> float32 / float64 / int32 at each address
  python peek.py dis <hexstart> <hexend>                -> disassembly (Intel syntax)
"""
import os
import sys, struct, pefile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64

pe = pefile.PE(os.path.expanduser(r'~\Documents\GitHub\RealmGDX\reference\engine\godot.windows.editor.x86_64.exe'), fast_load=True)
B = pe.OPTIONAL_HEADER.ImageBase


def read(addr, n):
    return pe.get_data(addr - B, n)


if sys.argv[1] == 'const':
    for a in sys.argv[2:]:
        ad = int(a, 16)
        b = read(ad, 8)
        print(f'{a}: f32={struct.unpack("<f", b[:4])[0]!r:>22}  f64={struct.unpack("<d", b)[0]!r:>24}  i32={struct.unpack("<i", b[:4])[0]}')
elif sys.argv[1] == 'dis':
    s, e = int(sys.argv[2], 16), int(sys.argv[3], 16)
    md = Cs(CS_ARCH_X86, CS_MODE_64)
    for ins in md.disasm(read(s, e - s), s):
        print(f'{ins.address:x}  {ins.mnemonic:8} {ins.op_str}')
