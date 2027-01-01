#!/usr/bin/env python3
"""The table of places_table.gd's lines, and which two places of one country are alike: python places_table.py a.jsonl [b.jsonl ...]
Alike: of one kind, and at least ALIKE of the nine things a player tells them apart by are the same."""
import collections, itertools, json, sys
ALIKE = 5
rows = [json.loads(l) for f in sys.argv[1:] for l in open(f, encoding='utf-8') if l.strip()]
worlds = collections.OrderedDict()
for r in rows: worlds.setdefault((r['world'], r['seed']), []).append(r)
def near(a, b):
    "how much of two bags is the same, 0..1"
    a, b = collections.Counter(a), collections.Counter(b); u = sum((a | b).values())
    return sum((a & b).values()) / u if u else 1.0
THINGS = {
 'lord': lambda a, b: a['lord'] == b['lord'], 'thing of its own': lambda a, b: a['own'] == b['own'], 'moment': lambda a, b: a['moment'] == b['moment'],
 'ending': lambda a, b: a['ending'] == b['ending'], 'layout': lambda a, b: a['layout'] == b['layout'] and near(a['shapes'], b['shapes']) > 0.7,
 'rooms': lambda a, b: near(a['rooms'], b['rooms']) > 0.6, 'great room': lambda a, b: sorted(a['set_rooms']) == sorted(b['set_rooms']),
 'mouth': lambda a, b: a['mouth'].rsplit('/v', 1)[0] == b['mouth'].rsplit('/v', 1)[0], 'locks': lambda a, b: sorted(a['locks'] + a['mechanics']) == sorted(b['locks'] + b['mechanics'])}
def pairs(R):
    for a, b in itertools.combinations(R, 2):
        if a['kind'] == b['kind']:
            yield a, b, [k for k, f in THINGS.items() if f(a, b)]
print('| world, seed | places | kinds | lords | most of one kind | most of one lord | pairs of a kind | alike |\n|' + '---|' * 8)
bad = []
for w, R in worlds.items():
    k = collections.Counter(r['kind'] for r in R); l = collections.Counter(r['lord'] for r in R); P = list(pairs(R)); A = [p for p in P if len(p[2]) >= ALIKE]; bad += [(w, *p) for p in A]
    print(f"| {w[0]} {w[1]} | {len(R)} | {len(k)} | {len(l)} | {k.most_common(1)[0][0]} {k.most_common(1)[0][1]} | {l.most_common(1)[0][0]} {l.most_common(1)[0][1]} | {len(P)} | {len(A)} |")
print('\nWhat pairs of a kind share:', dict(collections.Counter(x for R in worlds.values() for p in pairs(R) for x in p[2]).most_common()))
print(f'\nAlike ({ALIKE} of {len(THINGS)} or more):')
for w, a, b, s in sorted(bad, key=lambda x: -len(x[3])): print(f"- {w[0]} {w[1]}: {a['kind']} {a['id']} and {b['id']}: {', '.join(s)}")
print('\n| kind | places | lords | great rooms | things of their own | mouths | ways out | rewards of the lord |\n|' + '---|' * 8)
top = lambda C, n=6: ', '.join(f'{k or "-"} {v}' for k, v in C.most_common(n)) + (f' (+{len(C) - n})' if len(C) > n else '')
for k in sorted({r['kind'] for r in rows}):
    R = [r for r in rows if r['kind'] == k]; c = lambda f: collections.Counter(x for r in R for x in f(r))
    print(f"| {k} | {len(R)} | {top(c(lambda r: [r['lord']]))} | {top(c(lambda r: r['set_rooms']))} | {len(c(lambda r: [r['own']]))} | {top(c(lambda r: [r['mouth'].split('/')[0]]), 4)} | {top(c(lambda r: [r['way_out']]))} | {len(c(lambda r: r['reward']))} |")
if '--all' in sys.argv: pass
