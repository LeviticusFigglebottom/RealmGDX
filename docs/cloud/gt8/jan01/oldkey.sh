#!/bin/bash
# oldkey.sh <prefix> <suite>: queues a copy of the suite in which E acts by the world alone (LivingValley.planted_unsaid), as before the join
cd /home/user/w/w11; f=$(find game -name $2.gd | head -1); o=${f%.gd}_oldkey.gd
python3 - "$f" "$o" <<'P'
import sys,re
s=open(sys.argv[1]).read()
m=re.search(r'^func _run\(\)[^\n]*:\n',s,re.M) or re.search(r'^func _initialize\(\)[^\n]*:\n',s,re.M)
assert m, 'no _run'
s=s[:m.end()]+'\tLivingValley.planted_unsaid = true\n'+s[m.end():]
open(sys.argv[2],'w').write(s)
P
printf "#wt=w11\n#gb=4.5\n/home/user/gt8/g.sh w11 2700 $2_oldkey\n" > /home/user/gt8/jobs/0001_$1.$2_oldkey
