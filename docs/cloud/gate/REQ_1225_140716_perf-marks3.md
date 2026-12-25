# Request 1225_140716_perf-marks3
- lane: perf-marks3
- branch: claude/prod-perf-marks3
- commit: f1cde5b8275f71e5ea78541cbb7e87e4bef0b5d7
- suites: none, only the note
- note: for batch 10, INSTEAD OF 1225_132533_perf-marks2 (if that one has not begun, leave it out; if it runs, let it end). What runs in the turn of a day, about ten minutes. The commit under this one on the branch holds an empty tree by my mistake: take exactly this sha. After the import:
  mkdir -p /tmp/dt/out /tmp/dt/s /tmp/dt/p
  godot --headless --path game --script res://tests/test_every_script_loads.gd   (if it is red, stop, and give me its lines)
  REALM_REGION=1 timeout 1500 godot --headless --path game --script res://tools/perf/day_turn.gd -- normalprio out=/tmp/dt/out --saves-root=/tmp/dt/s --prefs-dir=/tmp/dt/p x=-383 z=232 > /tmp/dt/log.txt 2>&1
  Please write into the answer, in the order of the log and only from the line "HOUR 0" on: every ZZ line of 15 ms or more (up to 250 lines), the LONG lines of 60 ms or more, the TURN lines; and the count of SCRIPT ERROR lines of the whole log.
