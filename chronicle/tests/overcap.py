# Over-cap save builder for tests/overcap.sh (S11 round 2: relations and facts live inline in the Person row,
# InlineVec<Rel, 16> and InlineVec<Fact, 8>). Re-encodes a save with one person's INFO (or RELN) list one over
# the cap, keeping the list sorted and fixing the chunk CRC and the header state hash, so only the cap check
# can reject it. Usage: python3 overcap.py in.sav INFO|RELN out.sav   (from the S11 round 2 verifier)
import struct, sys
M = (1 << 64) - 1
def mix64(z):
    z = (z + 0x9E3779B97F4A7C15) & M
    z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & M
    z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & M
    return z ^ (z >> 31)
def crc32(b):
    import zlib; return zlib.crc32(b) & 0xFFFFFFFF
def hchunk(tag, b):
    h = mix64(struct.unpack('<I', tag)[0])
    for i in range(0, len(b), 8):
        w = int.from_bytes(b[i:i+8], 'little'); h = mix64(h ^ w)
    return h
src, which, out = sys.argv[1], sys.argv[2], sys.argv[3]
d = open(src, 'rb').read()
pos = 8; fmt, ma, mi = struct.unpack_from('<IHH', d, pos); pos += 8
seed, tick = struct.unpack_from('<Qq', d, pos); pos += 16
for _ in range(3):
    n = struct.unpack_from('<I', d, pos)[0]; pos += 4 + n
jc_pos = pos; pos += 8; hash_pos = pos; pos += 8
chunks = []
while pos < len(d):
    cc, ver, fl, ln, crc = struct.unpack_from('<IHHQI', d, pos); pos += 20
    chunks.append([cc.to_bytes(4, 'little'), ver, fl, bytearray(d[pos:pos+ln])]); pos += ln
H = mix64(((ma << 32) | mi) ^ seed)
for tag, ver, fl, b in chunks:
    if fl == 1: H = mix64(H ^ hchunk(tag, bytes(b)))
assert H == struct.unpack_from('<Q', d, hash_pos)[0], "hash model wrong"
tag = which.encode(); cap, rs = (8, 27) if which == 'INFO' else (16, 8 + 2 + 1 + 2)
for c in chunks:
    if c[0] == tag:
        b = c[3]; p = 0; idx = 0
        while p < len(b):
            n = struct.unpack_from('<I', b, p)[0]
            if n == cap:
                last = b[p + 4 + (n - 1) * rs: p + 4 + n * rs]
                k = struct.unpack_from('<Q', last, 0)[0]
                extra = struct.pack('<Q', k + 1) + bytes(last[8:])   # sorted: key above the last one
                b[p:p+4] = struct.pack('<I', n + 1); b[p + 4 + n * rs:p + 4 + n * rs] = extra
                print(f"{which}: person #{idx} count {n} -> {n+1}"); break
            p += 4 + n * rs; idx += 1
        else: sys.exit("no row at cap")
H = mix64(((ma << 32) | mi) ^ seed)
for t, ver, fl, b in chunks:
    if fl == 1: H = mix64(H ^ hchunk(t, bytes(b)))
o = bytearray(d[:hash_pos]) + struct.pack('<Q', H)
for t, ver, fl, b in chunks:
    o += t + struct.pack('<HHQI', ver, fl, len(b), crc32(bytes(b))) + b
open(out, 'wb').write(o)
