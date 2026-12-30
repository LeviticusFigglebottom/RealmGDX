import re,glob,collections,sys
def rd(q):
    d={}
    for l in open(glob.glob(f'/home/user/gt7/logs/{q}*lord_rooms.log')[0]):
        m=re.search(r'\[(FAIL|PASS)\] (LM\d+) :: (.+?) in (\w+) tier (\d).*air for it on (\d+) of',l)
        if m: d[(m[3],m[4],m[5])]=(m[1],int(m[6]))
    return d
a,b=rd(sys.argv[1]),rd(sys.argv[2])
fa={k for k in a if a[k][0]=='FAIL'}; fb={k for k in b if b[k][0]=='FAIL'}
c=collections.defaultdict(lambda:[0,0,101,101])
for k in fa|fb:
    w=k[0].split(' ')[0] if not k[0].startswith('the troll') else 'the troll with his pillar'
    x=c[w]
    if k in fa: x[0]+=1; x[2]=min(x[2],a[k][1])
    if k in fb: x[1]+=1; x[3]=min(x[3],b[k][1])
print(len(fa),len(fb),'cured',len(fa-fb),'new',len(fb-fa))
print('| lord | red before | red now | worst before | worst now |\n|---|---|---|---|---|')
for w,x in sorted(c.items(),key=lambda t:-t[1][1]): print(f'| {w} | {x[0]} | {x[1]} | {x[2] if x[0] else "-"} | {x[3] if x[1] else "-"} |')
print('new:',sorted(fb-fa)[:12])
ch=[(k,a[k][1],b[k][1]) for k in b if k in a and a[k][1]!=b[k][1]]
print('changed',len(ch)); 
for x in sorted(ch,key=lambda t:-abs(t[2]-t[1]))[:24]: print(x)
