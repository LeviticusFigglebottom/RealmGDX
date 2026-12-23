#!/bin/bash
# note.sh REQ "text" : a line under Notes, and one in STATUS's log
cd /home/user/hub; f=docs/cloud/gate/RES_$1.md; python3 - "$f" "$2" "$1" <<'P'
import sys,time
f,t,r=sys.argv[1:]; s=open(f).read().rstrip('\n')
s+=('\n' if '\n## Notes' in s else '\n\n## Notes\n')+'- '+t+'\n'; open(f,'w').write(s)
g='docs/cloud/STATUS_GT5.md'; s=open(g).read().rstrip('\n')+f"\n- {time.strftime('%F %H:%M',time.gmtime())} UTC: {r}: {t}\n"; open(g,'w').write(s)
P
/home/user/gt/push.sh "GT5: a note on $1" $f docs/cloud/STATUS_GT5.md
