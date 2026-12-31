#!/bin/bash
# puthandoff.sh : puts handoff_now.md at the head of STATUS_GT3.md, in place of its older self
exec 9>/home/user/w/hub.lock; flock 9; cd /home/user/w/hub
export GIT_AUTHOR_NAME=LeviticusFigglebottom GIT_AUTHOR_EMAIL=LeviticusFigglebottom@users.noreply.github.com GIT_COMMITTER_NAME=LeviticusFigglebottom GIT_COMMITTER_EMAIL=LeviticusFigglebottom@users.noreply.github.com
for i in $(seq 20); do
  git fetch -q origin claude/cloud-hub && git checkout -q -B hub origin/claude/cloud-hub --force || { sleep 2; continue; }
  python3 - <<'P'
import re
p='docs/cloud/STATUS_GT3.md'; s=open(p).read(); h=open('/home/user/w/handoff_now.md').read()
s=re.sub(r'## HANDOFF 30 December, second session.*?(?=^## )','',s,flags=re.S|re.M)
i=s.index('\n## HANDOFF')+1; open(p,'w').write(s[:i]+h+s[i:])
P
  git add docs/cloud/STATUS_GT3.md; git diff --cached --quiet && { echo nothing; exit; }
  git commit -q -m "GT3: handoff of the second session of 30 December" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01UPFyE6Sf1MRHU7fkHyYwHT"
  git push -q origin HEAD:claude/cloud-hub 2>/dev/null && { echo pushed; git show --stat HEAD | tail -2; exit; }
  sleep $((RANDOM%4))
done; echo PUSH-FAILED
