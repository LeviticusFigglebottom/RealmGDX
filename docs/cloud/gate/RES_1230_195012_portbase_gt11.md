# Result 1230_195012_portbase_gt11 (final, 20:06 UTC, by GT11)
- branch: claude/prod-weapons-port-1229 @ 24f069f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:52 UTC: test_overhaul_p6b_live_combat.** What is not named here is free.

**P6B-08 is red here too, with the numbers of claude/prod-weapons-clash (473f990e): wolf1_hp 58.0 to 58.0, wolf2_hp 46.0 to 9.3.** So the bow's arrow that does not hurt the wolf came with this port branch or before it, not with the clash. P6B-03 is old.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6b_live_combat [--fixed-fps 60] | 24f069f1 | **FAIL** rc=1 | 130 | 6.4 | 0 | 1 | 1 |
| test_overhaul_p6b_live_combat [--fixed-fps 60] (again) | 24f069f1 | **FAIL** rc=1 | 131 | 6.3 | 0 | 1 | 1 |

**test_overhaul_p6b_live_combat [--fixed-fps 60]** @ 24f069f1 (rc=1, 130 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
  [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->58.0 wolf2_hp 46.0->9.3 stag_state=fleeing
```

**test_overhaul_p6b_live_combat [--fixed-fps 60] (again)** @ 24f069f1 (rc=1, 131 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
  [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->58.0 wolf2_hp 46.0->9.3 stag_state=fleeing
  [FAIL] [P6B-10] Full LivingValley + CombatEncounters + MainMenu 3D Vista teardown leaves 0 leaked orphan nodes -- vista_3d=false orphans_delta=0 combat_digest=b59eb08c1b2efdb4
```
