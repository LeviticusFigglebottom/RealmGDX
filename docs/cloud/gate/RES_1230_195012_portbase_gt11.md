# Result 1230_195012_portbase_gt11 (part, 1 to come, 19:57 UTC, by GT11)
- branch: claude/prod-weapons-port-1229 @ 24f069f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:52 UTC: test_overhaul_p6b_live_combat.** What is not named here is free.

Still to come: test_overhaul_p6b_live_combat (again)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6b_live_combat [--fixed-fps 60] | 24f069f1 | **FAIL** rc=1 | 130 | 6.4 | 0 | 1 | 1 |

**test_overhaul_p6b_live_combat [--fixed-fps 60]** @ 24f069f1 (rc=1, 130 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
  [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->58.0 wolf2_hp 46.0->9.3 stag_state=fleeing
```
