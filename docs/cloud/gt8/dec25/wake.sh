#!/bin/bash
# wake.sh: what the watcher found, short
cd /home/user/gt8; ./look.sh watch.out | grep -v '^OPEN' | cut -c1-900; date -u
for f in $(sed -n '/^NEW/,/^DONE/p' watch.out | grep -oh 'REQ_122[45][^ ]*.md' |sort -u); do n=$(basename ${f#REQ_} .md); echo "$n $(sed -n 's/^- branch: //p;s/^- commit: //p' /home/user/w/hub/docs/cloud/gate/$f | cut -c1-50| xargs)"; ./open.sh $n | cut -c1-500; done
git -C /home/user/w/hub log -1 --format='%h %ci %s' -- docs/cloud/INBOX_GT8.md docs/cloud/gate/QUEUE.md; ls jobs | wc -l; ./dup.sh
