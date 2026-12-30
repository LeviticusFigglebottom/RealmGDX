# Result 1230_085504_worldgen_gt13 (finished, 09:14 UTC, by GT13)
- branch: claude/prod-country-b11 @ a304b32025; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 08:56 UTC: test_place_works, test_settlement_dress, test_settlement_planner, test_quarters, test_region_plan, test_house_room, test_region_plan on A a73f4df054.** What is not named here is free.
- **6 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 3

**Replaced by 1230_090204_worldgen (7d0542febb, one commit more).** test_region_switch, test_two_countries and test_dungeon_roster were not begun here; others have them there. What stands below was run on a304b32025; **test_region_plan's cause holds for 7d0542febb too, unless its test has changed.**
From section 4 the second half. Sections 1, 2, 3 and the first half of 4, and 5 are free as far as I am concerned.
- **test_region_plan, 6 red rows (RGN-D3, countries 2 and 3): the TEST's, proved. No old country has moved by it.** The join lays the river bed of the plan by the home land's ground number (`RegionPlanInputs.build(..., home_rev)`, new, default the newest = 4, SPRAY_REV); the test never says which, and its six digests were measured on ground 3. A copy that hands over `home_rev = 3` gives all six old digests to the letter. (The copy's one red row, RGN-D4, is my copy's: its shuffled plan on line 330 still took ground 4.) No data file of the plan has changed.
  **Cure:** let the test's `_plan` and the calls on lines 330, 420, 434, 439 and 440 pass ground 3 for countries 2 and 3, and add new rows for what a new journey gets (ground 4). Do not simply renew the six.
  In the game a journey hands over its own number (region_design.gd:2811 to 2813), so old journeys plan as before; read, and GT12's comparison of the old countries is the proof of it on the whole land.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_settlement_dress | a304b32025 | PASS | 137 | 3.1 | 1 | 0 |
| test_place_works | a304b32025 | PASS | 161 | 3.1 | 0 | 0 |
| test_settlement_planner | a304b32025 | PASS | 317 | 3.1 | 2 | 0 |
| test_quarters | a304b32025 | PASS | 236 | 3.2 | 2 | 0 |
| test_region_plan | a304b32025 | **red** | 78 | 3.1 | 2 | 0 |
| test_zz_probe13_plan | a304b32025 | **red** | 74 | 3.1 | 1 | 0 |
| test_region_plan on A a73f4df054 | a73f4df054 | PASS | 72 | 3.1 | 2 | 0 |
| test_house_room | a304b32025 | PASS | 591 | 3.1 | 2 | 0 |

### test_region_plan
```
  [FAIL] [RGN-D3] golden digest of country number 2, seed1_default (Linux-measured) -- expected 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0 got 2649d49ef27a4b6c42baf3b079fdfc8b279593446943f622186bc4270dccd4b4
  [FAIL] [RGN-D3] golden digest of country number 2, seed7_default (Linux-measured) -- expected d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17 got f9f84a33b266b9c79af5bb4493d24d16617c742477104567c2c0fd86aaa61166
  [FAIL] [RGN-D3] golden digest of country number 2, seed424242_tiny_cold (Linux-measured) -- expected b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2 got 68029ec755ace6d89512c2d1f6c602ebe22340cfc86f71b8250f9d13b7b890d3
  [FAIL] [RGN-D3] golden digest of country number 3, seed1_default (Linux-measured) -- expected 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf got 701496ec5aba3991811da1ea5060f41d1484f9cbd33a92df6d9be4b98752b1fe
  [FAIL] [RGN-D3] golden digest of country number 3, seed7_default (Linux-measured) -- expected 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9 got c6b595b70833d40017fd0ec278efb2490cb1a1fafdb97bff49aa7e54ff104848
  [FAIL] [RGN-D3] golden digest of country number 3, seed424242_tiny_cold (Linux-measured) -- expected 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a got 689b0f31ce15e8a69636f88b560b559071b72177229f78c495e2216285ab7cd0
```

### test_zz_probe13_plan
```
  [PASS] [RGN-D3] golden digest of country number 2, seed1_default (Linux-measured) -- expected 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0 got 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0
  [PASS] [RGN-D3] golden digest of country number 2, seed7_default (Linux-measured) -- expected d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17 got d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17
  [PASS] [RGN-D3] golden digest of country number 2, seed424242_tiny_cold (Linux-measured) -- expected b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2 got b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2
  [PASS] [RGN-D3] golden digest of country number 3, seed1_default (Linux-measured) -- expected 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf got 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf
  [PASS] [RGN-D3] golden digest of country number 3, seed7_default (Linux-measured) -- expected 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9 got 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9
  [PASS] [RGN-D3] golden digest of country number 3, seed424242_tiny_cold (Linux-measured) -- expected 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a got 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a
  [FAIL] [RGN-D4] the order of the settlement records does not matter
REGION_PLAN: 78 passed, 1 failed, 33880 ms
```
