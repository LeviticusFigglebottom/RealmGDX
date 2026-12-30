import json
for l in open('/home/user/gt7/results.jsonl'):
    o=json.loads(l)
    if o['req'].startswith('1229_222413') and (o['id'].endswith('_base') or o['id'].endswith('_alone')): print(o['end'],o['id'][6:],'rc',o['rc'],o['secs'],'|'.join(x[:150] for x in o['fails'][:3]))
