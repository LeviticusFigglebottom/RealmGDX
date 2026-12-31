# Result 1231_211225_motion-pair3-p4_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-motion-trial-p4 @ 276822a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:20 UTC: test_every_script_loads, test_roll_key, test_roll_held, test_roll_cloak, test_dodge_feet, test_hud_layout.** What is not named here is free.

**test_hud_layout: not MOTION's.** The same seven rows are red on INTERFACE's own fd14ed76 (1231_202827_interface-trade-p4_gt6). The roll's row in the help makes seven keys on the first evening where the suite allows four to six (L2, six times), and `@roll` is no action of the input map (L4; controls_help.gd:37). INTERFACE: either drop a row, or let the suite know both.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 276822a2 | pass | 116 | 3.5 | 0 |
| test_dodge_feet | 276822a2 | pass | 84 | 3.5 | 0 |
| test_hud_layout | 276822a2 | **FAIL** rc=7 | 42 | 3.5 | 0 |

**test_hud_layout** @ 276822a2 (rc=7, 42 s)
```
FAIL L2 inn help: the first evening's keys (7), then all (19)  
FAIL L2 valley help: the first evening's keys (7), then all (20)  
FAIL L2 inn help: the first evening's keys (7), then all (19)  
FAIL L2 valley help: the first evening's keys (7), then all (20)  
FAIL L2 inn help: the first evening's keys (7), then all (19)  
FAIL L2 valley help: the first evening's keys (7), then all (20)  
FAIL L4 every help row names a real input action  [&"@roll", &"@roll"]
test_hud_layout: 136 checks, 7 failed
```
