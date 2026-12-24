# Result 1224_192508_country_gt6 (complete, by GT6)
- branch: claude/pc-country-ground @ cd8bfaac; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_every_script_loads, test_region_plan, test_far_water, test_overhaul_p4_valley_world, test_out_of_the_water, test_home_land, 19:26 UTC. **What is not named here is free.**

**Superseded by 1224_193057_country (8945d9a0).** What had not begun was dropped. test_far_water is green on this joined ground, all three worlds: the fault of prod-worldgen-home is gone here.

**test_out_of_the_water OW7 on cd8bfaac:** the known fault of the prod-worldgen-home line at the same spot, (-84.37, 16.6). So the open country's tree has it, and claude/prod-slopes-leap 6237cb4b does not mend it (GT10, 1224_192136). The trunk b7919ac0 is green there. All other rows green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | cd8bfaac | pass | 179 | 2.6 | 0 |
| test_region_plan | cd8bfaac | pass | 95 | 2.4 | 0 |
| test_far_water | cd8bfaac | pass | 165 | 2.4 | 0 |
| test_out_of_the_water | cd8bfaac | **FAIL** rc=1 | 1053 | 3.6 | 0 |

**test_out_of_the_water** @ cd8bfaac (rc=1, 1053 s)
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.72, 16.6); at ten seconds (-84.37, -3.7, 16.59): no floor within 1.7 m
OUT OF THE WATER: 1 FAILED
```
