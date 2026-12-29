# Result 1229_223922_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-port-1229 @ ca251241; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_brace, test_foe_temper, test_item_loop, test_ws8_dungeon_occupants, test_combat_brains, test_swing_contact, test_weapon_fit, test_overhaul_p6b_live_combat, test_overhaul_p2_perf_and_viewmodel, test_journey_clash, test_first_rules, test_stamina_rules, test_orientation_yard, 22:43 UTC. **What is not named here is free.**

**Free for all again, 22:50 UTC (not begun here):** test_combat_brains; test_swing_contact; test_weapon_fit; test_overhaul_p6b_live_combat; test_overhaul_p2_perf_and_viewmodel; test_journey_clash; test_first_rules; test_stamina_rules; test_orientation_yard

- **test_brace BR5** is red twice (wild and valley): "past him, seen too late or at 6.4 m/s she is not stopped". Not run on an older build.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_brace | ca251241 | **FAIL** rc=1 | 54 | 3.2 | 0 |
| test_foe_temper | ca251241 | pass | 113 | 3.2 | 0 |
| test_item_loop | ca251241 | pass | 42 | 3.3 | 0 |
| test_ws8_dungeon_occupants | ca251241 | pass | 98 | 3.9 | 0 |

**test_brace** @ ca251241 (rc=1, 54 s)
```
  [FAIL] [BR5] wild: past him, seen too late or at 6.4 m/s she is not stopped
  [FAIL] [BR5] valley: past him, seen too late or at 6.4 m/s she is not stopped
```
