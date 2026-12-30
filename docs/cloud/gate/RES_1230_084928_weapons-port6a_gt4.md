# Result 1230_084928_weapons-port6a_gt4 (part, 09:21 UTC, 6 to come)
- branch: claude/prod-weapons-port-1229; run on a5859c32; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 6 pass, 2 not green; SCRIPT ERROR 1

**Red: test_place_fight PF12 and PF13**, three rows that belong together: "he sees the hero before the drop, and that is told", "his boot is meant to put him over", "driven over, he is hurt by the height" (nothing happened in the 420 steps). The bandit stops at (-47.23, 11.5, 137.09), 1.7 m from the hero, still in `chase`, and never comes near enough to strike. First suspect, not proved yet: d0a61c7775's new rule in place_danger.keeps, which refuses a step when the ground 0.75 m on is an edge's depth lower; the hero stands 0.25 m from the drop. Running to see: the suite once more, the same without those four lines, and on 185da893 (before the merge).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_vault_warden | - | PASS | 143 | 4.7 | 0 | - | a5859c32 |
| test_every_script_loads | - | PASS | 202 | 3.3 | 0 | - | a5859c32 |
| test_vault_warden_answers | - | PASS | 112 | 4.5 | 0 | - | a5859c32 |
| test_vault_fight | - | PASS | 103 | 5.0 | 0 | - | a5859c32 |
| test_combat_brains | - | PASS | 97 | 3.2 | 0 | - | a5859c32 |
| test_foe_temper | - | PASS | 202 | 3.3 | 0 | - | a5859c32 |
| test_place_fight | --fixed-fps 60 | RED (exit 1) | 358 | 4.4 | 0 | - | a5859c32 |
| test_net_flask | --fixed-fps 60 | RED (exit 1) | 461 | 4.8 | 1 | - | a5859c32 |

test_place_fight, the failing lines:
```
CHECK FAIL PF12 he sees the hero before the drop, and that is told 
CHECK FAIL PF12 his boot is meant to put him over 
CHECK FAIL PF13 driven over, he is hurt by the height [5.50359487533569, 0.0, {  }]
```

test_net_flask, the failing lines:
```
CHECK FAIL NF5 and it is his again 
CHECK FAIL NF6 a miss lies where it came down []
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
CHECK FAIL NF12 and it is hot there [[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], { &"actor": 1001, &"spell": "wpn.thrown.flask", &"point": (0.90625, 0.007812, 2.03125), &"hit": 0, &"slot": 1, &"cells": 731, &"tick": 0 }]
```

To come: test_shut_door, test_site_break, test_tree_felling, test_place_fight without the four new lines of place_danger.keeps, test_place_fight, once more, test_place_fight on 185da893, before the merge
