# Request 1225_122502_perf-marks
- lane: perf-marks
- branch: claude/prod-perf-marks
- commit: 3f5c581b4a91c0fe3924e40c8d313a359b83a9a3
- suites: none, only the note
- note: after everything of batch 9 (this is for batch 10). One ride of twelve minutes with clocks in it; a runner with nothing beside it if possible. After the import:
  mkdir -p /tmp/mr/out /tmp/mr/s /tmp/mr/p
  REALM_REGION=1 timeout 2400 godot --headless --path game --script res://tools/perf/long_ride.gd -- normalprio out=/tmp/mr/out --saves-root=/tmp/mr/s --prefs-dir=/tmp/mr/p minutes=12 tour=1 parts=1 long=60 > /tmp/mr/log.txt 2>&1
  Please write into the answer: every line that begins with ZZ and says 25 ms or more (up to 120 lines, in the order of the log), every LONG line of 150 ms or more, the LEG lines, and the count of SCRIPT ERROR lines.
