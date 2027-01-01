#!/bin/bash
# lays the finished survey_W.json on claude/cloud-gt7-survey, one push per new file
cd /home/user/RealmGDX; [ -d /home/user/svyw ] || { git fetch -q origin claude/cloud-hub; git worktree add -q -b claude/cloud-gt7-survey /home/user/svyw origin/claude/cloud-hub --no-track; }
cd /home/user/svyw; end=$((SECONDS+5000)); while [ $SECONDS -lt $end ]; do
 for f in /home/user/gt7/survey/*/survey_*.json; do python3 -c "import json,sys;json.load(open(sys.argv[1]))" $f 2>/dev/null && cp -u $f docs/cloud/gate/ && git add docs/cloud/gate/$(basename $f); done
 git diff --cached --quiet || { git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com commit -q -m "GT7: surveys of the worlds on a00c5f874 (REQ 0101_111221)" -m "<the attribution lines of your own session>"; }
 git push -q -u origin claude/cloud-gt7-survey && [ $(git ls-files 'docs/cloud/gate/survey_*.json' | wc -l) = 6 ] && { echo ALL_SIX; exit 0; }; sleep 20; done; echo TIMEOUT
