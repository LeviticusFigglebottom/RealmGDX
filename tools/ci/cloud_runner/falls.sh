#!/bin/bash
# the line of falls and LW4 of each lord, kept in the note of 0101_121006
cd /home/user/gt7; n=notes/0101_121006_dungeons-deal_gt7.md; sed -i '/^\*\*The falls,/,$d' $n
{ echo '**The falls, test_db_lord_why -- --falls=20 --lord=...: line of falls and LW4 of each (the first is the suite as it stands):**'; echo '```'; for f in $(ls -tr logs/0101_121006_test_db_lord_why*.log); do grep -qE "^SUMMARY" $f || continue; echo "$(basename $f .log | sed 's/0101_121006_test_db_lord_why//; s/_20_falls_//; s/^$/as it stands/')  $(grep -E '^SUMMARY' $f)"; grep -E "falls of|LW4" $f | cut -c1-400; done; echo '```'; } >> $n
