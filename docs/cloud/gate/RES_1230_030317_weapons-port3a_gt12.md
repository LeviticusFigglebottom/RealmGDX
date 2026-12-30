# Result 1230_030317_weapons-port3a_gt12 (part, 14 to come, by GT12, 03:18 UTC)
- branch: claude/prod-weapons-port-1229 @ 9bdfbfcab7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 3 not, 14 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 2

**GT12 holds: test_big_foe_camera, test_foe_throws, test_combat_live_rules, test_caption_places, test_foe_temper, test_quarter, test_thrown_each, test_throwing, test_combat_brains, test_combat_profiles, test_combat_rules, test_combat_impact_feel, test_net_flask.again, test_place_fight.again.** What is not named here or below is free.

**The game compiles again.** test_every_script_loads names one file only, a film tool: `tools/visual_audit/place_film.gd`, whose `_set(foe, me)` has the name of an engine method with another signature. Another name for that function should make the suite green. Not repeated: a parse error does not change by running it again.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_brace | 9bdfbfca | pass | 52 | 3.1 | 0 | 1 |
| test_every_script_loads | 9bdfbfca | **FAIL** rc=1 | 121 | 3.2 | 1 | 0 |
| test_net_flask | 9bdfbfca | **FAIL** rc=1 | 207 | 4.8 | 0 | 2 |
| test_place_fight | 9bdfbfca | **FAIL** rc=1 | 171 | 4.5 | 0 | 2 |
| test_view_defence | 9bdfbfca | pass | 72 | 3.3 | 0 | 2 |

**test_every_script_loads** @ 9bdfbfca (rc=1, 121 s)
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool".
FAIL ES0 3685 scripts load  [res://tools/visual_audit/place_film.gd]
```

**test_net_flask** @ 9bdfbfca (rc=1, 207 s)
```
CHECK FAIL NF12 and it is hot there 0
TEST net_flask FAIL (71 checks, 1 failed)
```

**test_place_fight** @ 9bdfbfca (rc=1, 171 s)
```
CHECK FAIL PF12 he does not walk off it [(-47.23384, 11.25, 135.2521), (-51.05878, 5.737162, 133.4563)]
CHECK FAIL PF12 he sees the hero before the drop, and that is told 
CHECK FAIL PF12 his boot is meant to put him over 
CHECK FAIL PF13 driven over, he is hurt by the height [5.50359487533569, 0.0, {  }]
TEST place_fight FAIL (63 checks, 4 failed)
```
