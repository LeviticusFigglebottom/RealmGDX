#!/usr/bin/env python3
"""What need not run again. For each suite: the newest green row in docs/cloud/gate, and what changed since.
   python3 seen.py --repo <game checkout> [--sha HEAD] test_a test_b ...
   SAME  nothing but tests of others, docs or tools changed since it was green: skip it and name that sha
   LOOK  game files changed since: they are listed by folder; run it only if one of them can reach what it tests
   RUN   never green, or its own file changed, or native code or the shared base changed"""
import argparse, collections, glob, os, re, subprocess
ap = argparse.ArgumentParser(); ap.add_argument('--repo', required=True); ap.add_argument('--sha', default='HEAD'); ap.add_argument('suites', nargs='+')
a = ap.parse_args(); here = '/home/user/hub/docs/cloud/gate'
def git(*w):
    return subprocess.run(['git', '-C', a.repo, *w], capture_output=True, text=True, encoding='utf-8', errors='replace')
want = {s.split('/')[-1].replace('.gd', '') for s in a.suites}; green = collections.defaultdict(list)
for f in sorted([p for p in glob.glob(os.path.join(here, 'RES_*.md')) if os.path.basename(p)[4:8] >= '1230' or os.path.basename(p)[4:8] < '0700'], key=lambda p: (os.path.basename(p)[4:8] < '0700', os.path.basename(p)[4:15]), reverse=True):
    t = open(f, encoding='utf-8', errors='replace').read(); head = re.search(r'@ ?`?([0-9a-f]{7,40})', t) or re.search(r'\b([0-9a-f]{9,40})\b', t)
    for l in t.splitlines():
        m = re.match(r'\| *`?(test_\w+)`?([^|]*)\|(.*)', l)
        if m and m[1] in want and re.search(r'\|? *pass\b', m[3], re.I) and 'base' not in m[2] and 'parent' not in m[2]:
            s = re.search(r'\b(?=[0-9a-f]*[0-9])([0-9a-f]{8,40})\b', m[3]); s = s[1] if s else (head[1] if head else None)
            if s and s not in green[m[1]] and len(green[m[1]]) < 4: green[m[1]].append(s)
diffs = {}
def changed(s):
    if s not in diffs:
        r = git('diff', '--name-only', s, a.sha); diffs[s] = r.stdout.split('\n')[:-1] if r.returncode == 0 else None
    return diffs[s]
for t in sorted(want):
    best = None
    for s in green[t]:
        d = changed(s)
        if d is not None and (best is None or len(d) < len(best[1])): best = (s, d)
    if not best: print(f'RUN   {t}  (no green row on a commit known here)'); continue
    s, d = best
    own = [f for f in d if os.path.basename(f) == t + '.gd']
    hard = [f for f in d if re.search(r'\.(dll|so|cpp|h|hpp)$|^game/project\.godot$|shipped_cache/', f)]
    live = [f for f in d if f.startswith(('game/', 'data/', 'chronicle/')) and '/tests/' not in f and not f.endswith(('.uid', '.md')) and '/tools/' not in f]
    if own or hard: print(f'RUN   {t}  green on {s[:9]}, since then: ' + ('its own file' if own else 'native code, project or shipped cache'))
    elif not live: print(f'SAME  {t}  green on {s[:9]}')
    else:
        c = collections.Counter('/'.join(f.split('/')[:3]) for f in live)
        print(f'LOOK  {t}  green on {s[:9]}, {len(live)} game files since: ' + ', '.join(f'{k} {n}' for k, n in c.most_common(6)))
