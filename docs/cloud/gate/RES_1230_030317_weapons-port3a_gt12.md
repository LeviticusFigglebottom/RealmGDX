# Result 1230_030317_weapons-port3a_gt12 (part, 16 to come, by GT12, 03:17 UTC)
- branch: claude/prod-weapons-port-1229 @ 9bdfbfcab7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **1 pass, 1 not, 16 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**GT12 holds: test_net_flask, test_place_fight, test_view_defence, test_foe_throws, test_combat_live_rules, test_caption_places, test_foe_temper, test_quarter, test_thrown_each, test_throwing, test_combat_brains, test_combat_profiles, test_combat_rules, test_combat_impact_feel, test_big_foe_camera, test_every_script_loads.again.** What is not named here or below is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_brace | 9bdfbfca | pass | 52 | 3.1 | 0 | 1 |
| test_every_script_loads | 9bdfbfca | **FAIL** rc=1 | 121 | 3.2 | 1 | 0 |

**test_every_script_loads** @ 9bdfbfca (rc=1, 121 s)
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool".
FAIL ES0 3685 scripts load  [res://tools/visual_audit/place_film.gd]
```
