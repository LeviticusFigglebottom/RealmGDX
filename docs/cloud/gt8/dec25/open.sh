#!/bin/bash
# open.sh <request>...: suites of a request with no verdict row yet in any RES of it
cd /home/user/w/hub/docs/cloud/gate
for r in "$@"; do echo -n "$r:"; for s in $(grep -h '^- suites' REQ_${r}*.md | grep -oE '(test_[a-z0-9_]+|data_tools)' | sort -u); do cat RES_${r}*.md 2>/dev/null | grep -qE "^\|[^|]*\b$s\b" || echo -n " $s($(grep -lw $s RES_${r}*.md 2>/dev/null | grep -oE 'gt[0-9]+' | xargs | tr ' ' ,))"; done; for f in RES_${r}*.md; do [ -f "$f" ] && echo "$f" | grep -vq gt8 && head -1 "$f" | grep -oE "[0-9]+ to come[^)]*by GT[0-9]+" | sed "s/^/   <- /"; done; echo; done
