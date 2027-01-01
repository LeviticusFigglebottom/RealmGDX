#!/bin/bash
# hist.sh <suite> <regex>: rows of the suite and matching lines, by request
cd /home/user/w/hub/docs/cloud/gate; grep -HE "^\|.*\b$1\b" RES_123[01]* | sed 's/RES_//' | tail -8 | cut -c1-150; [ -n "$2" ] && grep -HE "$2" RES_1231_* | sed 's/RES_1231_//' | sort -u | tail -${3:-10} | cut -c1-230
