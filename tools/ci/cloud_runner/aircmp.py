import re,sys,glob
def rd(p):
    D={}
    for l in open(glob.glob(p)[0]):
        m=re.search(r'AIR way (\d), (.*?), (\w+), (\w+) :: top ([-\d.]+), middle ([-\d.]+), foot ([-\d.]+) cm; its middle ([-\d.]+) from his back; in what is beneath ([-\d.]+)',l)
        if m: D[int(m[1]),m[2],m[3],m[4]]=[float(m[i]) for i in range(5,10)]
    return D
n=rd('/home/user/gt6/logs/0101_061007*probe_board_air_one_word*.log'); o=rd('/home/user/gt6/logs/0101_061011*probe_board_air_one_word*.log')
print('rows',len(o),len(n),'same',sum(k in o for k in n), sorted({k[0] for k in o}),sorted({k[0] for k in n}))
def tab(state,way=0):
    print('\n| %s | middle from his back, old | new | air at the foot, old | new | top, old | new |\n|---|---|---|---|---|---|---|'%state)
    for k in n:
        if k[0]==way and k[2]==state and k[3]=='shield_back':
            a=o.get(k); b=n[k]; f=lambda x,i:'%.1f'%x[i] if x else '-'
            print('| %s | %s | %s | %s | %s | %s | %s |'%(k[1],f(a,3),f(b,3),f(a,2),f(b,2),f(a,0),f(b,0)))
for s in sys.argv[1:]: tab(s)
d=[(k,o[k],n[k]) for k in n if k in o and k[0]==0 and k[3]=='shield_back']
for i,w in ((3,'middle from back'),(2,'foot'),(0,'top'),(4,'deep')): print('\nmean',w,'old %.1f new %.1f'%(sum(x[1][i] for x in d)/max(1,len(d)),sum(x[2][i] for x in d)/max(1,len(d))),'better',sum(x[2][i]<x[1][i]-.5 for x in d),'worse',sum(x[2][i]>x[1][i]+.5 for x in d),'of',len(d))
