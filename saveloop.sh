#!/bin/bash
export GIT_AUTHOR_NAME=LeviticusFigglebottom GIT_AUTHOR_EMAIL=LeviticusFigglebottom@users.noreply.github.com GIT_COMMITTER_NAME=LeviticusFigglebottom GIT_COMMITTER_EMAIL=LeviticusFigglebottom@users.noreply.github.com
# every 15 minutes: the handoff section in STATUS_GT3.md, and queue, tools and verdicts on claude/cloud-gt3-runner
cd /home/user/w
while true; do
  python3 handoff.py
  ( cd toolsb && cp ../{add,addcore,extend,memguard,mix,peaks,push,runner,split305,table,handoff}.py ../{direct,prep,pushkeep,say,take,watch,ways3,saveloop,openreq,partreq}.sh ../handoff_text.md ../reqs.json ../runner.log . && rm -f queue/*.json && cp ../q/*.json queue/ 2>/dev/null; cp ../q_hold/*.json queue/ 2>/dev/null
    git add -u . ; git add saveloop.sh queue/*.json; git diff --cached --quiet || { git commit -q -m "GT3's queue at $(date -u +%H:%M) UTC" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01UPFyE8qbgi3FsZa9QsRnUm" && git push -q origin claude/cloud-gt3-runner && echo "$(date -u +%T) branch pushed"; } )
  sleep 900
done
