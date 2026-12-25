#!/bin/bash
# lists suites of today's requests that no RES names (rough)
cd /home/user/w/hub/docs/cloud/gate
for q in $(ls REQ_1224_19* REQ_1224_2* REQ_1225_* 2>/dev/null); do r=${q#REQ_}; r=${r%.md}; grep -qiE "taken by GT[0-9]+[^.]*(all four|all of it|whole|all [a-z]+)" RES_${r}*.md 2>/dev/null && continue; f=; for s in $(grep -h '^- suites' $q | grep -oE '(test_[a-z0-9_]+|data_tools|caches)' | sort -u); do cat RES_${r}*.md 2>/dev/null | grep -qw $s || f="$f $s"; done; [ -n "$f" ] && echo "$r [$(sed -n 's/^- branch: //p' $q | cut -c1-45) $(sed -n 's/^- commit: //p' $q | cut -c1-8)]:$f" | cut -c1-600; done
