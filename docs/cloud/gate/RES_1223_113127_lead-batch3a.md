# Result 1223_113127_lead-batch3a (final)
- branch: claude/pc-one-batch3 @ 31a91c20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 9 pass, 4 red; SCRIPT ERROR 0

**Final on 31a91c20: nine of twelve green. Red: test_home_land, test_z_belorgard_fit (FIT7), data_tools (seven gates). The first two come from the natural slopes, 9037f89c.**

**The one that matters for the batch: test_home_land is red on 31a91c20, six rows. An old journey (home_land_seed7) does not keep the ground and the 35 houses it was played on.**
- "the old save: its own ground but for the places repaired since": besides the 10 named squares about 240 others have changed; "its own 35 houses" is red as well; both again after saving and loading.
- "a journey looks only at what moved after it" and "who stands on the ground of today is left there (1678 of 1792 places)": revision 2 of `ValleySitePlan.MOVED_GROUND` names five squares (all "eebbc7618", the natural slopes).
- **It came with 9037f89c, the merge of claude/look-slopes-wip (natural slopes):** its first parent is batch 1, 5bd352fb, where GT7 has the suite green; on 9037f89c the same six rows are red here, word for word (row home_land_on_9037f89c). The merge changes the ground's own code (game/world/grammar and gdx/src, region_kernel and voxel_volume), so an old journey's ground is made by the new rules. It wants the old rules kept for a journey begun before (by `ground_rev` or `home_land_seed`), or a wide list of moved ground.
- New journeys (seeds 1, 7 and a rolled one) and the barrow's rows are green.

**Second for the batch: the ferry landing and three waystones are gone from Belorgard's valley.** Each valley log here has these warnings on 31a91c20 and on 9037f89c (the natural slopes), and none of this session's logs of the branches without that merge has them (press11, values, brace, arms):
```
ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
```
**Added 13:22 UTC: two more are missing, `flagon_kitchen` near (-16.5, -22.0) and `wandering_minstrel` near (-36.0, 9.5) (ValleyGroundedProps), and in the old save of test_home_land `hunters_blind` too.** 5bd352fb (batch 1) has none of these warnings, batch 4 (aaf29368, cef96a0f) still has all six.
What is not placed cannot be used: no ferry, and those three stones are missing for travel. **test_z_belorgard_fit is red for this reason, in FIT7 only:** its planted row wants the spot at the ferry (-56.5, 27.5), where the ferry and the water compete for the key; on press11 `w_travel` still has `ferry_landing (-57.3, 28.9)`, here only the counting house. The rule that turns the spots down was not looked into beyond that; the ground there is the slopes' new one.

**data_tools 92 of 99 gates on 31a91c20. The seven red gates have four causes, all small:**

| red gates | cause | mend |
|---|---|---|
| save_audit tests, save_audit mapping | `UNMAPPED entry point: game/tools/perf/slow_frames.gd::_pass (line 114, write, json-text)`: the new frame tool (a90f04da) writes a file and has no row | a row in docs/SAVES.md |
| l10n_lint tests, l10n key_usage | 14 x K002, `hud.*` "allow-listed key is used (dynamic)". `slow_frames.gd:44` builds `"hud." + String(piece[0])`, and the lint takes it for a use of every hud text (tried: with another word there, 0 errors) | another prefix there; do not drop the 14 keys from the list for it |
| theme_lint tests, theme_lint check | game/world/grammar/valley_site_plan.gd, 16 nouns for a baseline of 15: line 419 (9037f89c), `"... the shoulders of the barrow road"` is the newer of the two lines named | other words, or `# theme-lint: ok (<reason>)` |
| fork_drift doc check | docs/FORK_DRIFT.md is not fresh: 2071 files for 2060, 181 for 180 names with more than one version, 174 for 173 real drift | write the doc anew after the batch |

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_fix_forge | - | PASS | 123 | 2.9 | 0 | 122 | 31a91c20 |
| test_horse_ride | - | PASS | 28 | 2.0 | 0 | - | 31a91c20 |
| test_key_as_told | - | PASS | 83 | 3.1 | 0 | 122 | 31a91c20 |
| test_shots_fly_through | - | PASS | 59 | 3.0 | 0 | - | 31a91c20 |
| data_tools | - | RED (exit 1) | 785 | 2.2 | 0 | - | 31a91c20 |
| test_two_journeys | - | PASS | 383 | 3.3 | 0 | 610 | 31a91c20 |
| test_valley_life | - | PASS | 117 | 3.1 | 0 | 122 | 31a91c20 |
| test_wild_keep_out | - | PASS | 26 | 2.0 | 0 | - | 31a91c20 |
| test_valley_site_dungeon_mount | - | PASS | 174 | 4.2 | 0 | 244 | 31a91c20 |
| test_z_e_rule | - | PASS | 248 | 2.9 | 0 | 122 | 31a91c20 |
| test_home_land | - | RED (exit 1) | 1132 | 3.8 | 0 | 2562 | 31a91c20 |
| test_z_belorgard_fit | - | RED (exit 1) | 557 | 3.0 | 0 | 122 | 31a91c20 |
| home_land_on_9037f89c | - | RED (exit 1) | 1138 | 3.9 | 0 | 2562 | 9037f89c |

data_tools, the failing lines:
```
15 passed in 0.87s
28 passed in 0.50s
321 passed in 2.06s
39 passed in 0.37s
19 passed in 0.23s
25 passed in 0.14s
21 passed in 0.15s
3 passed in 0.04s
FAILED tools/save_audit/tests/test_save_audit.py::test_real_repo_mapping_is_complete
1 failed, 47 passed, 1 skipped in 6.36s
17 passed in 0.09s
23 passed, 1 skipped in 3.49s
50 passed in 18.24s
18 passed in 0.15s
19 passed in 0.14s
20 passed in 0.28s
10 passed in 0.05s
30 passed in 55.22s
11 passed in 0.55s
19 passed in 0.06s
5 passed in 0.02s
14 passed in 0.18s
18 passed in 66.09s (0:01:06)
22 passed in 0.16s
27 passed in 5.52s
15 passed in 0.10s
14 passed in 0.30s
14 passed in 0.42s
12 passed in 4.68s
407 passed in 30.38s
```

test_home_land, the failing lines:
```
FAIL the old save: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -192), (-32, 
FAIL the old save: its own 35 houses
FAIL saved again and loaded: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -19
FAIL saved again and loaded: its own 35 houses
FAIL a journey looks only at what moved after it
FAIL who stands on the ground of today is left there (1678 of 1792 places)
SUMMARY 6 FAILED
```

test_z_belorgard_fit, the failing lines:
```
FAIL FIT7 planted fault: the gate off, a key reader takes the key from the nearer pick  [{  }]
Z BELORGARD FIT: 8/9 passed
```

home_land_on_9037f89c, the failing lines:
```
FAIL the old save: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -192), (-32, 
FAIL the old save: its own 35 houses
FAIL saved again and loaded: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -19
FAIL saved again and loaded: its own 35 houses
FAIL a journey looks only at what moved after it
FAIL who stands on the ground of today is left there (1678 of 1792 places)
SUMMARY 6 FAILED
```
