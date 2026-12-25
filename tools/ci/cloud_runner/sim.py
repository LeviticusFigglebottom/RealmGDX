import json,runner as R,os,time
log=open(R.H+'/logs/runner.log').read(); dn={r['id'] for r in R.rd(R.H+'/results.jsonl')}
jobs=R.rd(R.H+'/jobs.jsonl'); run=[j for j in jobs if j['id'] not in dn and log.rfind('start '+j['id']+'\n')>log.rfind('OOM during '+j['id']+' ')]
print('running',[(j['suite'],R.need(j)) for j in run]); td=[j for j in jobs if j['id'] not in dn and j not in run]; td.sort(key=lambda j:j.get('prio',5))
print(len(td),[(j['suite'],j['commit'][:8],j['prio'],R.need(j)) for j in td[:6]],'avail',R.availgb())
