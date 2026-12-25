# Request 1225_173425_dungeons
- lane: dungeons
- branch: claude/prod-spire
- commit: 5866c2668dc877ce32a4ebf780148dd03c31df34
- suites: URGENT, two short runs (3 minutes), whoever is free first, before the long ones: (1) godot --headless --path game --script res://world/dungeons/tools/lock_look.gd : every line that begins with S2, whole. (2) test_site_puzzles_by_hand with REALM_PZ_QUICK=1 REALM_PZ_ONLY=s1_site_12 REALM_BOTS_VERBOSE=1 : of its log the last 250 lines whole (the bot's steps, tasks, and the 'ended stuck' lines). It is known to be red; the log is what I need.
