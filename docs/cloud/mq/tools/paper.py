# What a player reads in a village, on paper, for a reader who does not know it:  python3 paper.py <tree> <out folder>
import sys
TREE,OUT=sys.argv[1:3]
import json
d=json.load(open(''+TREE+'/data/themes/fantasy/hamlets/matters.json')); M={m['id']:m for m in d['matters']}
def paper(mid,n,path,end):
    m=M[mid]; o=[]; marks=[]
    def fits(r): return all(k in marks for k in r.get('if',[])) and not any(k in marks for k in r.get('not',[]))
    def f(t):
        if isinstance(t,list): t=[r['say'] for r in t if fits(r)][0]
        return t.format_map({**n,'title':m['title'],'about':m.get('about',''),'pay':'45 coppers','cost':'55 coppers'})
    def goal():
        g=[g for g in m['goal'] if fits(g)][0]; w=g['who']
        where='By '+n['place'] if w=='trace' else n[w]+', in '+(n['other'] if m['people'][w].get('in')=='other' else n['village'])
        return '      [goal line, and the compass points there] %s: %s.'%(where,f(g['why']))
    o.append('The notice on the board at home: "%s" %s'%(f(m['notice']['title']),f(m['notice']['offer'])))
    o.append('He rides there. [goal line] '+f(m['arrive']))
    o.append('Two villagers in the street: "%s" "%s"'%tuple(f(x) for x in m['overheard'][0]))
    for s in path:
        k,_,x=s.partition(':')
        if k=='ask':
            r=[r for r in m['says'][x] if fits(r)][0]; o.append(('He walks up to %s: '%n[x])+f(r['say'])); marks+=r.get('marks',[])+['met_'+x]; o.append(goal())
        elif k=='trace':
            o.append('Out by %s he looks at %s: %s'%(n['place'],m['trace']['name'],f(m['trace']['say']))); marks+=m['trace']['marks']; o.append(goal())
        else:
            w=[w for w in m['ways'] if w['id']==x][0]
            others=[f(q['label']) for q in m['ways'] if q is not w and fits(q) and q['at']==w['at']]
            if others: o.append('   (he could also say: '+' / '.join(others)+')')
            o.append('He says: "%s"'%f(w['label']))
            if 'hands' in w:
                h=w['hands']; o.append(f(h['begin']))
                for t in h['steps']: o.append('   key %s  -> %s'%(f(h['prompt']),f(t)))
            o.append(f(w['say'])); marks+=w.get('marks',[])
    e=m['ends'][end]
    o+=['The same evening, the first he speaks with: '+f(e['eve']),'What stays there, looked at: [%s] %s'%(f(e['keep']['name']),f(e['keep']['say'])),'Next day somebody calls out: '+e['greet'],'and somebody else says: '+f(e['folk']),
     'In %s they say: %s'%(n['other'],f(e['other'])),'A week later, %s: %s'%(n[e['week']['who']],f(e['week']['say']))]
    return '\n'.join(o)
a=paper('eleven_sheep',dict(village='Fenarbrook',other='Uliamund',dir='east',Dir='East',place='the farmstead',shepherd='Corwin',lender='Watard',weaver='Hugric'),['ask:shepherd','ask:lender','trace','ask:weaver','ask:shepherd','do:shear'],'shorn')
b=paper('black_rye',dict(village='Rosenfell',other='Evilfell',dir='south',Dir='South',place='the windmill',keeper='Edyth',mother='Hild',baker='Jory'),['ask:mother','trace','ask:keeper','ask:baker','do:warn','do:burn'],'burnt')
t='FIRST VILLAGE\n'+a+'\n\nSECOND VILLAGE, some days later in the same journey\n'+b
open(OUT+'/paper.txt','w').write(t); print(t)
N=dict(village='Rosenfell',other='Evilfell',dir='south',Dir='South',place='the granite tor')
R=[('cut_nets',dict(fisher='Edyth',elder='Aldred',finder='Jory'),['ask:fisher','ask:elder','trace','ask:elder','ask:finder','ask:fisher','do:fetch'],'fetched'),
('hung_saw',dict(sawyer='Cedric',mate='Lorcach',smith='Jory'),['ask:sawyer','ask:mate','trace','ask:smith','ask:sawyer','do:pull','ask:smith','do:halve'],'halved'),
('sent_back',dict(quarrier='Corwin',hewer='Hild',mason='Petra'),['ask:quarrier','ask:hewer','trace','ask:quarrier','ask:mason','ask:quarrier','do:rebuild','ask:mason','do:let'],'built'),
('night_hammer',dict(smith='Sigurd',neighbour='Hild',host='Marn'),['ask:smith','ask:neighbour','trace','ask:smith','ask:host','ask:smith','do:finish'],'eleven'),
('no_driver',dict(trader='Artal',porter='Bram',waiting='Catriona'),['ask:trader','ask:porter','trace','ask:trader','ask:waiting','do:tell','ask:trader','do:send'],'sent')]
t='\n\n'.join('VILLAGE %d\n'%(i+1)+paper(m,{**N,**who},path,end) for i,(m,who,path,end) in enumerate(R))
open(OUT+'/paper3.txt','w').write(t); print(t)
