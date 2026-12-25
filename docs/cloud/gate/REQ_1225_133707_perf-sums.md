# Request 1225_133707_perf-sums
- lane: perf-sums
- branch: claude/prod-perf-sums
- commit: e16b3709c4e8fd0667eb61177f759555327bf149
- suites: none, only the note
- note: the lead's first wish of my lane for batch 10: please BEFORE perf-marks2, perf-hbench and perf-room1 to 3, on a runner with nothing beside it (it measures). After the import:
  mkdir -p /tmp/ct/out /tmp/ct/s /tmp/ct/p
  REALM_REGION=1 REALM_COUNTRY=wide timeout 2400 godot --headless --max-fps 40 --path game --script res://tools/perf/long_ride.gd -- normalprio out=/tmp/ct/out --saves-root=/tmp/ct/s --prefs-dir=/tmp/ct/p minutes=8 tour=1 parts=1 long=60 > /tmp/ct/log.txt 2>&1
  If it does not compile or stands for more than 45 minutes, the first SCRIPT ERROR lines are the answer. Else please write into the answer all lines that begin with SUM (about 560), the MINUTE and LEG lines, and the count of SCRIPT ERROR lines.
