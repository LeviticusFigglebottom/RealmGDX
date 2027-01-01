# Result 0101_104246_people-noble-print-everything-please_gt4 (part, 10:53 UTC, 1 to come)
- branch: claude/prod-people-noble-try; run on 737577ed; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 0 not green; SCRIPT ERROR 0

**test_talks_as_another stops in its own line 60: `v.atmosphere_rig.hour` does not exist, it is `get_hour()`.** Every talk was broken off there (eight times) and nothing of it printed. I mended that one word in my copy and it runs again; all it prints comes here. As it began: he is Delia of Corilwyn, noble, 43, in Pellaemund; "Godric of Ashomar wants a word with you."


To come: test_talks_as_another (the hour read by get_hour)
