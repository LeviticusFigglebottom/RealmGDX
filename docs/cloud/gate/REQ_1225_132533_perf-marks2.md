# Request 1225_132533_perf-marks2
- lane: perf-marks2
- branch: claude/prod-perf-marks
- commit: 2170aed53ff2baa6e9569776ad4359976eeafedf
- suites: none, only the note
- note: for batch 10, INSTEAD OF 1225_122502_perf-marks: that commit does not compile (my mistake), please do not run it; if it was run, its result says nothing. One ride of twelve minutes with clocks in it; a runner with nothing beside it if possible. After the import:
  mkdir -p /tmp/mr/out /tmp/mr/s /tmp/mr/p
  REALM_REGION=1 timeout 2400 godot --headless --path game --script res://tools/perf/long_ride.gd -- normalprio out=/tmp/mr/out --saves-root=/tmp/mr/s --prefs-dir=/tmp/mr/p minutes=12 tour=1 parts=1 long=60 > /tmp/mr/log.txt 2>&1
  Please write into the answer: every line that begins with ZZ and says 25 ms or more (up to 150 lines, in the order of the log), every LONG line of 120 ms or more, the LEG lines, and the count of SCRIPT ERROR lines.
