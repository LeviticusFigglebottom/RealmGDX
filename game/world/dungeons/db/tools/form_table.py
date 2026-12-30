#!/usr/bin/env python3
"""The table of run_db_form.gd's lines: python3 form_table.py a.jsonl [b.jsonl ...]"""
import collections, json, statistics, sys
rows = [json.loads(l) for f in sys.argv[1:] for l in open(f, encoding='utf-8') if l.strip()]
pc = lambda a, b: f'{100 * a / b:.0f} %' if b else '-'
def line(name, R):
    foes = [n for r in R for n in r.get('foes', [])]; met = [m for r in R for m in r.get('met', [])]
    c = collections.Counter(min(n, 6) for n in foes); held = len(foes) - c[0]
    inside = sum(m[0] == 'in' for m in met); never = sum(m[0] == 'never' for m in met)
    out = [m for m in met if m[0] == 'out']
    rid = [x for r in R for x in r['riddles']]; far = [x for x in rid if x[2]]; keys = [k for r in R for k in r['keys']]
    med = lambda v: f'{statistics.median(v):.0f}' if v else '-'
    a = [name, len(R), ' / '.join(pc(c[i], len(foes)) for i in range(6)) , pc(c[2], held), pc(inside, len(met)), pc(inside + sum(m[4] <= 2.5 for m in out), len(met)), pc(never, len(met)), med([m[1] for m in met if m[0] != 'never']),
         pc(sum(r['need']['twice'] for r in R), sum(r['need']['rooms'] for r in R)), pc(sum(r['whole']['twice'] for r in R), sum(r['whole']['rooms'] for r in R)), max(r['whole']['most'] for r in R),
         f"{len(far)} of {len(rid)}", f"{med([x[3] for x in far])} m, {med([x[4] for x in far])}" if far else '-', f"{med([k[0] for k in keys])} m, {med([k[1] for k in keys])}" if keys else '-',
         pc(sum(not x[6] for x in rid), len(rid)), pc(sum(r['alike'] for r in R), sum(r['rooms'] for r in R)), f"{statistics.mean(r['heights'] for r in R):.1f}"]
    print('| ' + ' | '.join(map(str, a)) + ' |')
    return out
print('| kind | places | rooms with 0 / 1 / 2 / 3 / 4 / 5 foes | of the rooms with foes: just two | notice him only when he is in the room | ... or on its threshold (2.5 m) | never | median m | rooms walked twice, what he must | the same, all there is | one room, most often | riddles told of elsewhere | the farthest clue: way, rooms | lock to key: way, rooms | riddles that need the words | rooms with a twin | heights a place |')
print('|' + '---|' * 17)
kinds = sorted({r['kind'] for r in rows})
for k in kinds: line(k, [r for r in rows if r['kind'] == k])
for s in ('den', 'hold', 'delve', 'deep_delve'):
    R = [r for r in rows if r['size'] == s]
    if R: line('**' + s + '**', R)
out = line('**all**', rows)
print('\nWho noticed him from another room, by what lay between:', dict(collections.Counter(m[2] for m in out).most_common()))
print('Foes in a room, exactly:', dict(sorted(collections.Counter(n for r in rows for n in r.get('foes', [])).items())))
