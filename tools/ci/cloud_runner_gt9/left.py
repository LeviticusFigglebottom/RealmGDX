import json
d={json.loads(l)['id'] for l in open('/home/user/gt9/results.jsonl')}
print(len({json.loads(l)['id'] for l in open('/home/user/gt9/jobs.jsonl')}-d))
