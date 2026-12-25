import os
import sys, numpy as np, pefile
pe = pefile.PE(os.path.expanduser(r'~\Documents\GitHub\RealmGDX\reference\engine\godot.windows.editor.x86_64.exe'), fast_load=True)
B = pe.OPTIONAL_HEADER.ImageBase
targets = [int(a, 16) for a in sys.argv[1:]]
for s in pe.sections:
    if not (s.Characteristics & 0x20000000): continue
    data = np.frombuffer(s.get_data(), dtype=np.uint8)
    va = B + s.VirtualAddress
    n = len(data) - 4
    d = (data[0:n].astype(np.int64) | (data[1:n+1].astype(np.int64) << 8) | (data[2:n+2].astype(np.int64) << 16) | (data[3:n+3].astype(np.int64) << 24))
    d = np.where(d >= 2**31, d - 2**32, d)
    pos = va + np.arange(n, dtype=np.int64) + 4
    for t in targets:
        for k in range(0, 5):
            hits = np.nonzero(pos + k + d == t)[0]
            for h in hits[:40]:
                print(hex(t), 'k', k, 'disp@', hex(va + h))
