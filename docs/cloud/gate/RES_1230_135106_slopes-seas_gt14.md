# Result 1230_135106_slopes-seas_gt14 (complete, 14:31 UTC, by GT14)
- branch: claude/prod-slopes-seas @ 33856ec33; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **8 pass, 4 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 5

- **`test_region_plan` RED here, six rows RGN-D3 (the plans of country numbers 2 and 3 have other digests), and it came with 33856ec33d, the seas:** the parent 3918ab2173 is green. **Cured by the lane in 07c25abcc1** (GT7, 1230_140158). **On the newest commit, 87e4b1161d, the old journeys are the same bit for bit:** country_sums.gd, seed 1, numbers 0, 1 and 2, ground=3, against 3918ab2173: 10,384 sums on each, 0 differ. (33856ec33d itself was not summed.)
- **`test_great_water` RED, 16 rows, in 8 of the 9 countries.** Three matters: (1) medium seed 1 in all three climates: one place of five stands in the water, and with it the plan is not sound ('hamlet_5' has no node, no road to it; the highroad from gate_west stops at hamlet_4); (2) small seed 3, frozen, temperate, hot: the highroad from gate_east stops at hamlet_4, not on the valley's edge; (3) landings that cannot be walked: 4 of 317 (frozen medium 1), 1 of 92 (temperate and hot medium 1), 1 of 86 (large 2), 2 of 64, both shut in above (small 3). Not repeated: nothing in it is chance, and GT7 has it on the newer commit.
- every_script_loads, great_water_word, shore_landings, wide_country, country_kept are green.
- **`test_region_pages` RED, two rows, both OLD:** the same on the parent 3918ab2173, to the figure. Belorgard's field cache is not among the shipped ones (the bake), and "the rise is a slope" (steepest 2 m climb 4.3 m in seed 4's country, 5.4 in seed 7's).

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_region_plan | 33856ec3 | **red** | 1 | 80 | 3127 | 0 | 1 | 1 |
| test_every_script_loads | 33856ec3 | pass | 0 | 138 | 3077 | 0 | 0 | 0 |
| test_shore_landings | 33856ec3 | pass | 0 | 162 | 3195 | 0 | 0 | 2 |
| test_region_plan (on 3918ab2173, the commit before) | 3918ab21 | pass | 0 | 80 | 3168 | 0 | 1 | 2 |
| test_great_water_word | 33856ec3 | pass | 0 | 318 | 4790 | 0 | 0 | 2 |
| world/region/tools/country_sums.gd (A, seed 1) | 3918ab21 | pass | 0 | 288 | 3329 | 0 | 0 | 2 |
| test_wide_country | 33856ec3 | pass | 0 | 184 | 3217 | 0 | 0 | 1 |
| test_country_kept | 33856ec3 | pass | 0 | 572 | 4978 | 0 | 1 | 1 |
| test_great_water | 33856ec3 | **red** | 1 | 1516 | 3318 | 0 | 0 | 2 |
| test_region_pages | 33856ec3 | **red** | 1 | 374 | 4776 | 0 | 1 | 1 |
| world/region/tools/country_sums.gd (B = 87e4b1161d, seed 1) | 87e4b116 | pass | 0 | 272 | 3345 | 0 | 0 | 1 |
| test_region_pages (on 3918ab2173, the commit before) | 3918ab21 | **red** | 1 | 366 | 4746 | 0 | 1 | 1 |

test_region_plan  (33856ec3):
```
[FAIL] [RGN-D3] golden digest of country number 2, seed1_default (Linux-measured) -- expected 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0 got c736e9b47b8173f0641cdbc0c785f56264ca6ee86bd48923078cd3ddcb3601cc
[FAIL] [RGN-D3] golden digest of country number 2, seed7_default (Linux-measured) -- expected d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17 got 8cc286684f6d10b4ca2e13277a3f77549ca3968b606a8d27a740f91ec6223714
[FAIL] [RGN-D3] golden digest of country number 2, seed424242_tiny_cold (Linux-measured) -- expected b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2 got dfbc08ada26144d2cb043ee5093dbf44d8643f6463708c992546b42896f39057
[FAIL] [RGN-D3] golden digest of country number 3, seed1_default (Linux-measured) -- expected 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf got 1fd7a477120bb388be33df26bc5fed7c35441bb2f0fea56a0f6bf868ab94990b
[FAIL] [RGN-D3] golden digest of country number 3, seed7_default (Linux-measured) -- expected 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9 got c017cfcb62af690384baf0190e77a7862ce1c36e9cfcd2beabce944a4bb515bf
[FAIL] [RGN-D3] golden digest of country number 3, seed424242_tiny_cold (Linux-measured) -- expected 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a got 0833d1ee7b847c2c2ea931a9cb0c3562388b47feda12c0610576537af155520d
```

test_great_water  (33856ec3):
```
FAIL frozen medium seed 1: 317 landings, all of them walkable from the water and on into the land (4 not, 0 of them shut in above)
FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (1)
FAIL frozen medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]
FAIL frozen small seed 3: the plan is sound ["the highroad from gate \'gate_east\' stops at \'hamlet_4\', not on the valley\'s edge"]
FAIL temperate medium seed 1: 92 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL temperate medium seed 1: 5 places, no town, road, site or house in the water (1)
FAIL temperate medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]
FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL temperate small seed 3: 64 landings, all of them walkable from the water and on into the land (2 not, 2 of them shut in above)
FAIL temperate small seed 3: the plan is sound ["the highroad from gate \'gate_east\' stops at \'hamlet_4\', not on the valley\'s edge"]
FAIL hot medium seed 1: 92 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL hot medium seed 1: 5 places, no town, road, site or house in the water (1)
FAIL hot medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]
FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
```

test_region_pages  (33856ec3):
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_007882eac281945e7f1f1ee7.bin and user:voxel_field_007882eac281945e7f1f1ee7.bin)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [11.6, 4.3, 14.3, 18.4, 5.4, 18.0] m; shoulders that end sheer are found (7.4 m)
REGION PAGES: 2 FAILED
```

test_region_pages on 3918ab2173, the commit before (3918ab21):
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_007882eac281945e7f1f1ee7.bin and user:voxel_field_007882eac281945e7f1f1ee7.bin)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [11.6, 4.3, 14.3, 18.4, 5.4, 18.0] m; shoulders that end sheer are found (7.4 m)
REGION PAGES: 2 FAILED
```
