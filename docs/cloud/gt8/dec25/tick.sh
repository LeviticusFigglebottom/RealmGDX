#!/bin/bash
# tick.sh <from hhmmss>: the whole look at one waking
cd /home/user/gt8; date -u; ./look.sh watch.out | grep -vE '^OPEN|^RUN|SCRIPT ERROR: Compile' | cut -c1-450 | head -50; echo "running: $(ls running | xargs)"; echo "jobs $(ls jobs | wc -l): $(ls jobs | head -8 | xargs)"; free -g | sed -n 2p | awk '{print "free",$7}'; ./new.sh $1
