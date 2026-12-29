# Result 1229_181704_weapons_gt4 (part, 18:37 UTC, 3 to come)
- branch: claude/prod-weapons-r29; run on e642390a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 4

**test_overhaul_p6b_live_combat, 8 of 10. P6B-05 is the game's fault and new on this branch: a blow at a training dummy does nothing.** `_apply_damage_to_target` asks `String(target["state"]) == "floored"` (valley_combat_encounters.gd:1425, blame: e642390ab2), and the straw men have no "state": a SCRIPT ERROR at each blow (4 of 4: timber, mail, plate, plate with the hammer), no hit and no damage. Cure by reading, not tried: `String(target.get("state", ""))`, as other lines of the file do. The line where the chosen foe's reach is lengthened (`tgt["state"]`) reads the same way: worth the same change if a dummy can be that foe.

**P6B-03: one SubViewport in the tree where the row wants none**; archetypes and stances are right. Whose it is, is not known yet: the suite runs on fed5ee5cde and 86ae59887d now (rows below).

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

To come: test_orientation_live, test_overhaul_p6b_live_combat on 86ae5988, test_overhaul_p6b_live_combat on fed5ee5c
