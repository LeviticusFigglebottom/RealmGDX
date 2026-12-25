"""take.py REQ PRIO [N | suite ...]: takes what nobody has named or answered (at most N, or those suites), after seen.py; claims, queues, prefetches"""
import sys,re,subprocess,time,os
H='/home/user/gt10/'; REPO='/home/user/RealmGDX'; HUB='/home/user/hub'; O='origin/claude/cloud-hub'; D='docs/cloud/gate/'
run=lambda *a,**k: subprocess.run(a,capture_output=True,text=True,**k).stdout
g=lambda *a: run('git','-C',REPO,*a)
req,prio,*want=sys.argv[1:]
for _ in range(3):
    if subprocess.run(['git','-C',REPO,'fetch','-q','origin','claude/cloud-hub'],capture_output=True).returncode==0: break
    time.sleep(1)
q=g('show',f'{O}:{D}REQ_{req}.md'); br=re.search(r'branch: (\S+)',q)[1]; c=re.search(r'commit: (\w+)',q)[1]
if g('cat-file','-t',c).strip()!='commit': g('fetch','-q','origin',br)
c=g('rev-parse',c).strip() or c; g('fetch','-q','origin',br); tip=g('rev-parse','origin/'+br).strip()
def others(): return {t:g('show',f'{O}:{t}') for t in g('ls-tree','--name-only',O,D).split() if f'RES_{req}' in t and 'gt10' not in t}
S=list(dict.fromkeys(re.findall(r'\btest_\w+|\bdata_tools\b',re.split(r'\n- |\n\n',q.split('suites:',1)[1])[0]))); have=' '.join(others().values())
o=[] if 'all of it' in have else [s for s in S if not re.search(r'\b'+s+r'\b',have)]
print('commit',c[:9],'tip',tip[:9],'| all',len(S),'| free',o)
T=[t.split('/')[-1][:-3] for t in g('ls-tree','-r','--name-only',c,'game').split() if '/test_' in t]
gone=[s for s in o if s not in T and s!='data_tools']; o=[s for s in o if s not in gone]
if gone: print('NOT ON THE BRANCH',gone)
seen=run('python3',HUB+'/'+D+'seen.py','--repo',REPO,'--sha',c,*[s for s in o if s!='data_tools']) if o else ''
for l in seen.splitlines(): print('  ',l[:190])
same=[l.split()[1] for l in seen.splitlines() if l.startswith('SAME')]
o=[s for s in o if s not in same]
if want and want[0].isdigit(): o=o[-int(want[0]):]
elif want: o=[s for s in o if s in want]
if not o or '--dry' in sys.argv: print('nothing taken'); sys.exit()
r=req+'_gt10'; n=f"**Taken by GT10, {time.strftime('%H:%M',time.gmtime())} UTC: {', '.join(o)}.** What is not named here is free."
if same: n+='\nnot run: '+'; '.join(re.sub(r'^SAME\s+','',l) for l in seen.splitlines() if l.startswith('SAME'))+', nothing that reaches them changed (seen.py).'
if gone: n+='\nNot on this commit under these names: '+', '.join(gone)+'.'
open(H+f'notes/{r}.md','a').write(n+'\n')
SEC=re.split(r'\n- |\n\n',q.split('suites:',1)[1])[0]
def spec(s):
    m=re.search(r'\b'+s+r'\b((?:\s*\([^)]*\))+)',SEC); p=m[1] if m else ''
    a=re.search(r'args:?\s*([^);]*?)(?=\s*[);]|,?\s+env\b)',p); e=re.findall(r'\b([A-Z][A-Z0-9_]+=[^\s);]+)',p[p.find('env'):] if 'env' in p else '')
    w=re.search(r'\b'+s+r'\[run-with:--fixed-fps[_ =](\d+)\]',SEC)
    d=re.search(r'\b'+s+r' -- ([\w=,.]+?)(?=,?\s|,?$|\()',SEC)
    x=s+(' -- '+d[1] if d else '')+(' -- '+a[1].strip() if a and a[1].strip() else '')+(' ;;' if e or w else '')+(' env='+';'.join(e) if e else '')+(' fps='+w[1]+' tag=fixed_fps_'+w[1] if w else '')
    if p or w or d: print('   as asked:',x,'| from',p.strip())
    return x
print(run('python3',H+'add.py',r,br,c,prio,*map(spec,o)).count('added'),'queued'); print(run('python3',H+'runner.py',r).strip())
g('fetch','-q','origin','claude/cloud-hub'); have=' '.join(others().values()); b=[s for s in o if re.search(r'\b'+s+r'\b',have)]
print('ALSO NAMED BY OTHERS' if b else 'alone on it',b)
subprocess.Popen(['python3',H+'prefetch.py',c],stdout=open(H+'logs/prefetch.log','a'),stderr=subprocess.STDOUT,start_new_session=True)
