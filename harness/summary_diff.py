"""summary_diff.py a.json b.json: structural diff of two dump summaries (prints differing paths)."""
import json, sys
a, b = (json.load(open(p)) for p in sys.argv[1:3])
n = 0
def walk(x, y, p=''):
    global n
    if type(x) != type(y):
        n += 1; print('TYPE', p, str(x)[:120], '|', str(y)[:120]); return
    if isinstance(x, dict):
        for k in sorted(set(x) | set(y)):
            if k not in x or k not in y:
                n += 1; print('KEY', p + '/' + k, 'only in', 'b' if k not in x else 'a'); continue
            walk(x[k], y[k], p + '/' + k)
    elif isinstance(x, list):
        if len(x) != len(y): n += 1; print('LEN', p, len(x), len(y))
        for i, (u, v) in enumerate(zip(x, y)): walk(u, v, f'{p}[{i}]')
    elif x != y:
        n += 1; print('VAL', p, str(x)[:120], '|', str(y)[:120])
walk(a, b)
print('summary differences:', n)
