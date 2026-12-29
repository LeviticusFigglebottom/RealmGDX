# Result 1229_181704_weapons_gt4 (part, 18:35 UTC, 1 to come)
- branch: claude/prod-weapons-r29; run on e642390a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 4

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6a_weapons | --fixed-fps 60 | PASS | 122 | 3.2 | 0 | - | e642390a |
| test_saddle_fight | --fixed-fps 60 | PASS | 162 | 3.2 | 0 | - | e642390a |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | RED (exit 1) | 221 | 6.2 | 4 | - | e642390a |

test_overhaul_p6b_live_combat, the failing lines:
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  [FAIL] [P6B-05] Armor-piercing differential verified live: Lucerne Warhammer outperforms Arming Sword vs Plate Dummy -- ratios timber=0.000 mail=0.000 plate_sword=0.000(0.0) plate_warhammer=0.000(0.0)
PHASE6B_LIVE_COMBAT_SUMMARY: passed=8 failed=2 total=10
```

To come: test_orientation_live
