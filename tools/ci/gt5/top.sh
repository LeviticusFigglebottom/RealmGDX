#!/bin/bash
# top.sh RES "- **RED, ...**" : a red's line at the top of a RES file, above its '- branch:' line
python3 - "/home/user/hub/docs/cloud/gate/RES_$1.md" "$2" <<'P'
import sys
p,t=sys.argv[1:]; s=open(p).read(); i=s.index('- branch: '); open(p,'w').write(s[:i]+t+'\n'+s[i:])
P
/home/user/gt/push.sh "GT5: a red of $1" docs/cloud/gate/RES_$1.md 2>&1 | grep -v 'error: failed'
