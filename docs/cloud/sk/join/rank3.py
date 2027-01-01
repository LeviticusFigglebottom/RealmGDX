"""Settles the clash of talk_menu.json's one-line dicts/lists key by key, three ways; prints keys on which both sides differ (ours kept)."""
import subprocess,re,json
F='data/dialogue/talk_menu.json'
def g(n):
    x=subprocess.run(['git','show',f':{n}:{F}'],capture_output=True,text=True,check=True).stdout
    for _ in range(4): x=re.sub(r'<<<<<<<+ [^\n]*\n(.*?)(?:\|\|\|\|\|\|\|+ [^\n]*\n.*?)?=======+\n.*?>>>>>>>+ [^\n]*\n',r'\1',x,flags=re.S)
    return json.loads(x)
b,o,t=g(1),g(2),g(3); s=open(F,encoding='utf8').read()
RX=re.compile(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',re.S)
def find(d,k):
    for x in d.values():
        if isinstance(x,dict):
            if k in x: return x[k]
            r=find(x,k)
            if r is not None: return r
    return None
def m3(k):
    B,O,T=(find(x,k) for x in (b,o,t))
    if isinstance(O,dict):
        r=dict(O)
        for kk in T:
            if T[kk]!=(B or {}).get(kk):
                if kk in O and O[kk]!=(B or {}).get(kk) and O[kk]!=T[kk]: print('BOTH',k,kk,'ours',O[kk],'theirs',T[kk]); continue
                r[kk]=T[kk]
        for kk in list(r):
            if kk in (B or {}) and kk not in T: print('theirs took out',k,kk); del r[kk]
        return r
    return O+[x for x in T if x not in O and x not in (B or [])]
def fix(m):
    o_,t_=m[1].splitlines(),m[2].splitlines(); keys=[re.match(r'\s*"([^"]+)"',l)[1] for l in o_]
    assert keys==[re.match(r'\s*"([^"]+)"',l)[1] for l in t_],(keys,)
    out=[]
    for l,k in zip(o_,keys):
        v=m3(k); ind=re.match(r'\s*',l)[0]; assert isinstance(v,(dict,list)),k
        out.append(f'{ind}"{k}": {json.dumps(v,ensure_ascii=False)}'+(',' if l.rstrip().endswith(',') else ''))
    return '\n'.join(out)+'\n'
s=RX.sub(fix,s); json.loads(s); open(F,'w',encoding='utf8').write(s)
