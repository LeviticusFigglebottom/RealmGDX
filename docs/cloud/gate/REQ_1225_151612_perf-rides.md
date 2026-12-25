# Request 1225_151612_perf-rides
- lane: perf-rides
- branch: claude/prod-perf-ride-new and claude/prod-perf-ride-old
- commit: 6ca1f07e27d6bf74bfaf43f7937d4c0b96576ce8 (new) and f73ad31e6daaf433957f8870d9e324b8b20b8f1b (old)
- suites: test_every_script_loads on both, then the note
- note: the lead's order, for batch 10, and please before my other open requests: a ride costs five ms a frame more than yesterday's and these two tables say what. BOTH on the SAME runner, one after the other, nothing beside either (it measures; about 12 minutes each). If the import or every_script_loads of one is red, give me its lines and still run the ride. For each sha, after its import (D = new, then old):
  mkdir -p /tmp/ri/$D/out /tmp/ri/$D/s /tmp/ri/$D/p
  REALM_REGION=1 timeout 2400 godot --headless --max-fps 40 --path game --script res://tools/perf/long_ride.gd -- normalprio out=/tmp/ri/$D/out --saves-root=/tmp/ri/$D/s --prefs-dir=/tmp/ri/$D/p minutes=8 tour=1 parts=1 long=60 > /tmp/ri/$D/log.txt 2>&1
  Please write into TWO answers (RES_1225_151612_perf-rides_new.md, RES_1225_151612_perf-rides_old.md), in the order of the log: all lines that begin with FN, the MINUTE and LEG lines, the lines "region settlement" and "LONG RIDE seed", and the count of SCRIPT ERROR lines with the first three of them.
