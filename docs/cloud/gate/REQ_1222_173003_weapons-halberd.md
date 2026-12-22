# Request 1222_173003_weapons-halberd
- lane: weapons-halberd
- branch: claude/prod-weapons
- commit: 2e18254d5b763abaa7f4738eb950d50087d33cc0
- suites: none (a measurement, see below)

A short measurement: the halberd was made slower (frame_mult 1.20 to 1.35) because it led both kinds of fight. Same command and rules as 1222_132550_weapons-table2:

    godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=E policy=skilled runs=30 arm=halberd,wpn.polearm.glaive wall=14000 out=<your log folder>

1. E=bandits
2. E=aldric

Every `SUMMARY {` line into the answer, please, and whether any process died.
