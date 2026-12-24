# Result 1224_030402_worldgen (final, 19:09 UTC, by GT3)
- branch: claude/prod-worldgen-shapes @ 9715e9a1b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Superseded by a54430f6a (QUEUE.md rule 3): what has no row here is not run; ask anew on the new commit if it is wanted.**

**test_settlement_placement is red, 6 faults, as on claude/prod-worldgen-home since cc6e5360 (RES_1224_015438_worldgen.md); that commit is in this branch, and the trunk 5db69a54 is green.** The kinds are the same (gate, way, wall) but not every place is: at seed 1, hamlet_1 as a hearthfolk town (gate 13.0 m off its road; none through (136, -657)) stands on both branches; hamlet_3 as a hedgefolk village (the gate's floor 0.23 m off its road at (-210, 459)) and hamlet_1 as a fenfolk city (wall gaps of 8.0 m at (164, -672) and (163, -680), no paving inside the gate at (-93, -662)) are not in the other list. Seed 2 has none here. So this is the older gate and wall matter meeting other towns; mending it for seeds one by one will not hold. **The home branch 8436e257 is green now (its 61923afd and f9c0508b mended the gates and walls); taking it into the shapes should end this row.**

**test_settlement_doors is red on 9715e9a1: at seed 2 only 29 of 53 houses of hamlet_1 have an open doorway and a clear way from the step to the street**, and the player's body walks in through the same 29; seed 1 is whole, 53 of 53. The home branch 50d05687 is green (RES_1224_015438_worldgen.md) and a second run here gives the same 29 of 53, so this looks like the village shapes' own; the home branch's newest commit 8436e257 (1224_180226_worldgen) is on its way.

**test_town_model TM21p is red here in both runs, and green on the home branch f9c0508b and on claude/one 37ceeb02: it is this branch's.** The planted check wants a village without own_people to stop at its cap of 8. town_model.gd now houses what a town may not be without (`duties_of`) first and lets those pass the cap (`out.size() >= cap and turn > 2`), so such a village can end above 8. From the source, not measured: either the duties should count within the cap, or the check should allow for them; the lane's choice.

**test_region_plan: only the three pinned digests RGN-D3 are red, the same new ones in both runs** (seed1 66a42f5a..., seed7 4f49933d..., seed424242 615be87f...). The branch changes region_planner.gd and region_rules.json (villages founded where their shape comes from), so other plans are to be expected; the lane pins them anew if it means them.

**The lines "the doorway is shut" in test_settlement_doors name nothing: do not go by them.** The `else` at line 226 belongs to `if kind == "inn"`, not to the ray through the doorway, so every home that is no inn is listed, open or not (seed 1 lists b7 to b12 and has 53 of 53 open), and only the first six lines are printed. It should hang on the ray; then the 24 that are shut would be named. The counts themselves are right.

9 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 144 | 2.1 | 3 |
| test_region_landforms | PASS | 168 | 2.8 | 3 |
| test_region_plan | **red** | 71 | 2.1 | 3 |
| test_region_plan.run2 | **red** | 100 | 2.1 | 3 |
| test_settlement_doors | **red** | 535 | 4.8 | 2 |
| test_settlement_doors.run2 | **red** | 494 | 4.8 | 2 |
| test_settlement_looks | PASS | 110 | 2.1 | 1 |
| test_settlement_placement | **red** | 219 | 2.1 | 3 |
| test_settlement_planner | PASS | 260 | 2.1 | 0 |
| test_settlement_tiers | PASS | 354 | 2.2 | 2 |
| test_street_net | PASS | 96 | 2.1 | 1 |
| test_town_duties | PASS | 106 | 2.1 | 2 |
| test_town_model | **red** | 52 | 2.0 | 3 |
| test_town_model.on_home_f9c0508b | PASS | 49 | 2.0 | 3 |
| test_town_model.on_one_37ceeb02 | PASS | 38 | 2.0 | 3 |
| test_town_model.run2 | **red** | 37 | 2.0 | 3 |

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a got 66a42f5a3d784958a8129852921d44969d17f7887c51dceadc2841a6ab875180
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1 got 4f49933dac92e3d6596e10547e5aa28730b06ad14cf5256a146c0acbeb899d77
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945 got 615be87f692770efef2e464c119947fbd7b8c91664dab0baa827902f20dcd3b4
```

test_region_plan.run2:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a got 66a42f5a3d784958a8129852921d44969d17f7887c51dceadc2841a6ab875180
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1 got 4f49933dac92e3d6596e10547e5aa28730b06ad14cf5256a146c0acbeb899d77
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945 got 615be87f692770efef2e464c119947fbd7b8c91664dab0baa827902f20dcd3b4
```

test_settlement_doors:
```
FAIL seed 2: 29 of 53 have a clear way at knee height from the step before the door to the street
FAIL seed 2: 29 of 53 doorways are open in the collision (step out to step in at 1 m)
FAIL seed 2: the player's body walks in through 29 of 53 doorways and stands on the floor inside, at least 0.92 m in (worst 0.01 m off the floor line, slowest 57 frames)
SETTLEMENT DOORS: 3 FAILED
```

test_settlement_doors.run2:
```
FAIL seed 2: 29 of 53 have a clear way at knee height from the step before the door to the street
FAIL seed 2: 29 of 53 doorways are open in the collision (step out to step in at 1 m)
FAIL seed 2: the player's body walks in through 29 of 53 doorways and stands on the floor inside, at least 0.92 m in (worst 0.01 m off the floor line, slowest 57 frames)
SETTLEMENT DOORS: 3 FAILED
```

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 6 faults { "gate": 1, "way": 3, "wall": 2 }
FAIL a road that meets a wall and no gate is caught
SUMMARY 2 FAILED
```

test_town_model:
```
FAIL TM21p planted: without the rule the same village stops at its cap
```

test_town_model.run2:
```
FAIL TM21p planted: without the rule the same village stops at its cap
```
