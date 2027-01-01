# Result 0101_013040_weapons-heavy-older-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-weapons-older-heavy @ 1dead36c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_gear_heavy, test_gear_through_play, 01:32 UTC. **What is not named here is free.**

**probe_gear_heavy cannot end:** its second man wears "gambeson", a name that stand_sheet.gd's WORN does not have (it has mail, plate, cloak), so the script dies there inside an await and waits for ever. I stop it; the first man's 52 lines stand. The lane's probe_gear_armed (0101_014607, 0101_014558) has the right name and is done on both.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|


