# Request 1225_180254_perf-four
- lane: perf-four
- branch: claude/prod-perf-four and claude/prod-perf-orphans
- commit: 033e3bf6de626d5691cc63bb43a378b22ba647d3 (four), 9a202aef1b934e3c97eb1e29f9f71629bf427cba (orphans)
- suites: none, only the note
- note: what stays behind when a world is left. After perf-who, perf-near-pair and everything for the owner's version; it may grow to 6 GB, so please with little beside it.
  A (on 033e3bf6): four worlds in one run (a new journey, then Continue three times, each left for the title):
  mkdir -p /tmp/fo/s /tmp/fo/p; REALM_REGION=1 timeout 1800 godot --headless --verbose --path game -- --flow-probe --flow-probe-settle=8 --saves-root=/tmp/fo/s --prefs-dir=/tmp/fo/p > /tmp/fo/log.txt 2>&1
  Please the exit code, all lines that begin with "AT TITLE", "ORPHAN" or "AGAIN", the first three SCRIPT ERROR lines, the line "ObjectDB instances were leaked", and
  grep "^Leaked instance" /tmp/fo/log.txt | sed 's/:[0-9]\{4,\}//; s/<[^>]*>//g; s/[0-9]\{4,\}/N/g' | sort | uniq -c | sort -rn | head -60
  B (on 9a202aef): the valley closed early: the same three things (exit code, the leaked line, the sorted list) for
  mkdir -p /tmp/fb/s /tmp/fb/p; timeout 600 godot --headless --verbose --path game --quit-after 120 -- --scene valley --saves-root=/tmp/fb/s --prefs-dir=/tmp/fb/p > /tmp/fb/log.txt 2>&1
