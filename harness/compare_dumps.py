"""Compare two behaviour-dump folders file by file. Usage: python compare_dumps.py <ref_dir> <ours_dir>"""
import sys, os, hashlib
ref, ours = sys.argv[1], sys.argv[2]
ok = bad = missing = 0
for f in sorted(os.listdir(ref)):
    if f == 'summary.json': continue
    a = open(os.path.join(ref, f), 'rb').read()
    p = os.path.join(ours, f)
    if not os.path.exists(p): missing += 1; print(f'  MISSING  {f}'); continue
    b = open(p, 'rb').read()
    if a == b: ok += 1; print(f'  EXACT    {f}')
    else:
        bad += 1
        n = min(len(a), len(b)); first = next((i for i in range(n) if a[i] != b[i]), n)
        print(f'  DIFF     {f}  len {len(a)} vs {len(b)}, first diff at byte {first}')
print(f'\nexact {ok} · diff {bad} · missing {missing} · of {ok + bad + missing}')
