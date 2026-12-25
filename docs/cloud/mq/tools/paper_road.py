# The matter of the road, on paper:  python3 paper_road.py <tree> <out folder>
import sys
TREE,OUT=sys.argv[1:3]
import json
m=[m for m in json.load(open(''+TREE+'/data/themes/fantasy/hamlets/matters.json'))['matters'] if m['id']=='cradle'][0]
n=dict(village='Rosenfell',other='Evilfell',carrier='Aldred',young='Petra',place='the road to Rosenfell',dir='south')
f=lambda t:(t if isinstance(t,str) else t[0]['say']).format_map(n)
w={x['id']:x for x in m['ways']}; o=['He is on his way along the road to Rosenfell. Ahead somebody sits by the road.','He speaks with them (key): '+f(m['trace']['say']),'He can say:  1 '+f(w['walk']['label'])+'  2 '+f(w['take']['label'])+'  3 '+f(w['home']['label'])]
o.append('\n--- if he says 1 ---\n'+f(w['walk']['hands']['begin'])+'\n[goal line] With Aldred, on the road: '+f(w['walk']['hands']['why'])+'. They walk for about two minutes; Aldred waits when he falls behind, and says, one after another, some 25 seconds apart:')
o+=['   '+f(s) for s in w['walk']['hands']['steps']]+[f(w['walk']['say']),'[goal line] Petra, in Rosenfell: '+f(m['goal'][0]['why']),'At Petra\'s door: '+f(m['says']['young'][0]['say']),'He can say:  A '+f(w['truth']['label'])+'  B '+f(w['gate']['label'])]
o.append('\n--- if he says 2 ---\n'+f(w['take']['say'])+'\n[goal line] Petra, in Rosenfell: '+f(m['goal'][1]['why'])+'\nAt Petra\'s door: '+f(m['says']['young'][1]['say'])+'\nHe can say:  C '+f(w['stone']['label']))
for k,h,e in (('A','truth','together'),('B','gate','gate'),('C','stone','carried'),('3','home','home')):
    x=m['ends'][e]; o.append(f'\n--- {k} ---\n'+f(w[h]['say'])+'\nThe same evening in Rosenfell somebody says: '+f(x['eve'])+'\nThe next days somebody calls out: '+x['greet']+'\nand says: '+f(x['folk'])+'\nIn Evilfell: '+f(x['other'])+'\nA traveller, later: '+f(x['road'])+'\nWhat stays, looked at: ['+f(x['keep']['name'])+'] '+f(x['keep']['say'])+'\nA week later, '+n[x['week']['who']]+': '+f(x['week']['say'])+(f" ({x['week']['give']} coppers)" if x['week']['give'] else ''))
x=m['ends']['left']; o.append('\n--- if he walks past and never speaks ---\n'+f(x['folk'])+'\nIn Evilfell: '+f(x['other'])+'\nA week later, Petra: '+f(x['week']['say']))
open(OUT+'/paper4.txt','w').write('\n'.join(o)); print(len('\n'.join(o)))
