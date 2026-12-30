#!/bin/bash
# new.sh <watch output>: what is new, each new request with who has it
cat $1 | grep -v '^$'; cd /home/user/gt9; for f in $(grep -oE 'REQ_[^ ]+\.md' $1 | sort -u); do r=${f#REQ_}; ./rq.sh ${r%.md} | cut -c1-900; done; grep -q 'INBOX_GT9\|QUEUE' $1 && git -C ../RealmGDX show origin/claude/cloud-hub:docs/cloud/INBOX_GT9.md | tail -4 | cut -c1-1500; tail -4 results.jsonl | cut -d, -f1,4,5; python3 left.py; ps -eo rss,etimes,args | grep 'godot --head' | grep -v grep | awk '{print $1/1e6,$2,$NF}'
