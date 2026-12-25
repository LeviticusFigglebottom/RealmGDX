# Request 1225_180732_perf-laps
- lane: perf-laps
- branch: claude/prod-perf-laps
- commit: c716768c4164b7222d4f149f2fed6b5a3978914c
- suites: none, only the note
- note: goes on from perf-who (thank you, GT5: very useful), before perf-four. The same ride with clocks inside living_valley's frame, best on GT5's machine, nothing beside it:
  mkdir -p /tmp/la/out /tmp/la/s /tmp/la/p
  REALM_REGION=1 timeout 1500 godot --headless --path game --script res://tools/perf/long_ride.gd -- normalprio out=/tmp/la/out --saves-root=/tmp/la/s --prefs-dir=/tmp/la/p minutes=7 tour=1 parts=1 long=60 > /tmp/la/log.txt 2>&1
  If the log shows a Parse Error in the first minute, stop and give me its lines. Else please all lines that begin with LAP and LEG, the first 12 WHO lines, and the first three SCRIPT ERROR lines.
