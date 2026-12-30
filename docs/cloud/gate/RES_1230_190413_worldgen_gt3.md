# Result 1230_190413_worldgen_gt3 (part, 1 to come, 19:38 UTC, by GT3)
- branch: claude/prod-worldgen-five-try7 @ 3e76960ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_house_room.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**3e76960ece loads: 3757 scripts, SCRIPT ERROR lines: 0.** (No new import was needed for it: no new class or resource came in; test_every_script_loads ran on the tree itself, in about three minutes.) The rest follows in the order asked.

**The four forms:** `docs/cloud/gate/files/forms_1230_190413.jpg` on `claude/cloud-gt3-plans` (dump_forms without a SCRIPT ERROR; a drawn sheet of the voxels by form_sheet.py, no picture of the game). The harbour crane is only its stone base in all three seeds: see the next lines.

**The nine other journeys do not run here:** the lane asks for them again in 1230_191700.

**zz_plan_dump: 2 plans, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_190413.tar.gz`. Every line with DUMP, "  A ", misses and TIME, uncut (the audit's lines and the misses stand before the DUMP of their town):

```
  A prop hamlet_4: washing_line at (-498.1, 1298.0) stands loose, 4.1 m from settlement_hamlet_4_b124
  A prop hamlet_4: beehive_garden at (-504.4, 1296.8) stands loose, 8.5 m from settlement_hamlet_4_b124
  A prop hamlet_4: garden at (-463.5, 1311.4) stands loose, 3.7 m from settlement_hamlet_4_b125
  A prop hamlet_4: garden at (-458.6, 1312.1) stands loose, 8.5 m from settlement_hamlet_4_b125
  A prop hamlet_4: garden at (-499.8, 1426.0) stands loose, 8.5 m from settlement_hamlet_4_b95
  A prop hamlet_4: washing_line at (-492.8, 1442.9) stands loose, 4.0 m from settlement_hamlet_4_b98
  A prop hamlet_4: garden at (-498.8, 1445.8) stands loose, 8.5 m from settlement_hamlet_4_b98
  misses { "street": 318, "taken": 3235, "outline": 127, "door": 6, "wet": 98, "row": 127, "wall_wet": 1 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 127 houses, 11 quarters, ruled by realm, river 102 m, water 999 m, walls 98, wealth 3
  A prop hamlet_5: washing_line at (1249.0, -2524.0) stands loose, 8.9 m from settlement_hamlet_5_b40
  misses { "taken": 2532, "street": 209, "outline": 119, "door": 9, "row": 89 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 66 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 100712 ms
```

**test_quarter_things: 7 rows red, all of harbour_crane and net_loft. test_culture_forms: green.**
- **harbour_crane: the whole upper half is taken away as loose, about 49,570 voxels** (house, wheels, jib, load). By reading, not tried: `_harbour_crane` builds the foot out to x = 24 and z0..z1, and above it (y 34 on) only the rim of the house at x = 26, z0 - 2 and z1 + 2. Nothing joins 24 to 26, so nothing of the house touches its foot. A floor of beams at y = 34 across the whole house would do it.
- **net_loft: 1052 voxels trimmed**; the sheet shows no nets, so it is probably those.
- "nothing in reach", "dark" and "1 plans" are red for both besides.

```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (1.5625, 4.25)
  [FAIL] harbour_crane: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 49570 trimmed, 101: nothing in reach at crane, 101: dark, 202: 49566 trimmed, 202: nothing in reach at crane, 202: dark, 303: 49554 trimmed, 303: nothing in reach at crane, 303: dark, 404: 49591 trimmed, 404: nothing in reach at crane, 404: dark, 505: 49588 trimmed, 505: nothing in reach at crane, 505: dark, 606: 49569 trimmed, 606: nothing in reach at crane, 606: dark, 707: 49560 trimmed, 707: nothing in reach at crane, 707: dark, 808: 49592 trimmed, 808: nothing in reach at crane, 808: dark
  [FAIL] harbour_crane: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] net_loft: the rules know the ground it covers (holds false, with the fault false) (2.625, 3.125)
  [FAIL] net_loft: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 1052 trimmed, 101: nothing in reach at nets, 101: dark, 202: 1052 trimmed, 202: nothing in reach at nets, 202: dark, 303: 1052 trimmed, 303: nothing in reach at nets, 303: dark, 404: 1052 trimmed, 404: nothing in reach at nets, 404: dark, 505: 1052 trimmed, 505: nothing in reach at nets, 505: dark, 606: 1052 trimmed, 606: nothing in reach at nets, 606: dark, 707: 1052 trimmed, 707: nothing in reach at nets, 707: dark, 808: 1052 trimmed, 808: nothing in reach at nets, 808: dark
  [FAIL] net_loft: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] all of them are there (holds false, with the fault false) 
```

5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| dump_forms | PASS | 61 | 3.0 | 2 |
| test_culture_forms | PASS | 130 | 3.0 | 2 |
| test_every_script_loads | PASS | 180 | 3.1 | 2 |
| test_quarter_things | **red** | 115 | 3.1 | 2 |
| test_towns_on_river | PASS | 934 | 3.9 | 2 |
| zz_plan_dump.part1 | PASS | 150 | 3.2 | 1 |

test_quarter_things:
```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (1.5625, 4.25)
  [FAIL] harbour_crane: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 49570 trimmed, 101: nothing in reach at crane, 101: dark, 202: 49566 trimmed, 202: nothing in reach at crane, 202: dark, 303: 49554 trimmed, 303: nothing in reach at crane, 303: dark, 404: 49591 trimmed, 404: nothing in reach at crane, 404: dark, 505: 49588 trimmed, 505: nothing in reach at cran
  [FAIL] harbour_crane: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] net_loft: the rules know the ground it covers (holds false, with the fault false) (2.625, 3.125)
  [FAIL] net_loft: worked at, lit and kept on eight seeds (holds false, with the fault false) 101: 1052 trimmed, 101: nothing in reach at nets, 101: dark, 202: 1052 trimmed, 202: nothing in reach at nets, 202: dark, 303: 1052 trimmed, 303: nothing in reach at nets, 303: dark, 404: 1052 trimmed, 404: nothing in reach at nets, 404: dark, 505: 1052 trimmed, 505: nothing in reach at nets, 505: dark, 6
  [FAIL] net_loft: eight builds, not one (holds false, with the fault false) 1 plans
  [FAIL] all of them are there (holds false, with the fault false) 
```
