# Result 1230_094908_perf-quality_gt11b (whole, 10:11 UTC, by GT11's second session)
- branch: claude/prod-perf-quality @ 3a80c1f2bd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **10 pass, 6 not**; SCRIPT ERROR lines, all runs: 3

Taken by GT11b, 09:49 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_config_validator_and_calendar_hud | 3a80c1f2bd | pass | 38 | 3.1 | 0 | 1 | 2 |
| test_controls_remap_page | 3a80c1f2bd | pass | 103 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | 3a80c1f2bd | pass | 110 | 3.1 | 0 | 0 | 2 |
| test_list_guard | 3a80c1f2bd | no such suite on this commit |  |  |  |  |  |
| test_l10n_string_table | 3a80c1f2bd | pass | 32 | 3.1 | 0 | 2 | 2 |
| test_m6_integrated | 3a80c1f2bd | pass | 40 | 3.1 | 0 | 1 | 2 |
| test_l10n_pseudo_screens | 3a80c1f2bd | RED | 115 | 4.2 | 0 | 1 | 2 |
| test_l10n_pseudo_screens (run 2, alone) | 3a80c1f2bd | RED | 119 | 4.3 | 0 | 1 | 0 |
| test_overhaul_p1_ui_detox | 3a80c1f2bd | pass | 37 | 3.1 | 0 | 2 | 2 |
| test_overhaul_p2_perf_and_viewmodel | 3a80c1f2bd | RED | 33 | 3.1 | 0 | 0 | 2 |
| test_text_fit_largest | 3a80c1f2bd | pass | 82 | 3.2 | 0 | 1 | 2 |
| test_pad_reach_all_screens | 3a80c1f2bd | RED (exit 0, but SCRIPT ERROR) | 105 | 3.2 | 1 | 1 | 2 |
| test_pad_reach_all_screens (run 2, alone) | 3a80c1f2bd | RED (exit 0, but SCRIPT ERROR) | 112 | 3.2 | 1 | 1 | 0 |
| test_leaving_asks | 3a80c1f2bd | pass | 231 | 5.6 | 0 | 1 | 2 |
| test_quality_chosen | 3a80c1f2bd | pass | 34 | 3.1 | 0 | 0 | 2 |
| test_l10n_pseudo_screens~parent_820c11a0 | 820c11a057 | RED | 106 | 4.3 | 0 | 1 | 2 |
| test_pad_reach_all_screens~parent_820c11a0 | 820c11a057 | RED (exit 0, but SCRIPT ERROR) | 105 | 3.2 | 1 | 1 | 2 |
| test_press_every_button | 3a80c1f2bd | pass | 277 | 5.1 | 0 | 1 | 1 |

### test_l10n_pseudo_screens, run 1: RED (exit 5)
```
FAIL: new journey, your realm: 20 lines out of the tables, 46 plain (allowed 44)
FAIL: new journey, advanced: 51 lines out of the tables, 78 plain (allowed 71)
FAIL: new journey, where you begin: 21 lines out of the tables, 34 plain (allowed 32)
FAIL: settings, controls: 250 lines out of the tables, 169 plain (allowed 164)
FAIL: talk: 1 lines out of the tables, 18 plain (allowed 17)
--- last lines
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

### test_l10n_pseudo_screens, run 2: RED (exit 5)
```
FAIL: new journey, your realm: 20 lines out of the tables, 46 plain (allowed 44)
FAIL: new journey, advanced: 51 lines out of the tables, 78 plain (allowed 71)
FAIL: new journey, where you begin: 21 lines out of the tables, 34 plain (allowed 32)
FAIL: settings, controls: 250 lines out of the tables, 169 plain (allowed 164)
FAIL: talk: 1 lines out of the tables, 18 plain (allowed 17)
--- last lines
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

### test_overhaul_p2_perf_and_viewmodel, run 1: RED (exit 1)
```
FAIL [dll.realm_voxel_bin_mirror_identical]
--- last lines

FAIL [dll.realm_voxel_bin_mirror_identical]
OVERHAUL_P2_DIGEST: 2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
OVERHAUL_P2_TESTS: passed=165 failed=1 digest=2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
```

### test_pad_reach_all_screens, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
at: _audit (res://tests/ui/test_pad_reach_all_screens.gd:74)
--- last lines
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

### test_pad_reach_all_screens, run 2: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
at: _audit (res://tests/ui/test_pad_reach_all_screens.gd:74)
--- last lines
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

### test_l10n_pseudo_screens~parent_820c11a0, run 1: RED (exit 5)
```
FAIL: new journey, your realm: 20 lines out of the tables, 46 plain (allowed 44)
FAIL: new journey, advanced: 51 lines out of the tables, 78 plain (allowed 71)
FAIL: new journey, where you begin: 21 lines out of the tables, 34 plain (allowed 32)
FAIL: settings, controls: 250 lines out of the tables, 169 plain (allowed 164)
FAIL: talk: 1 lines out of the tables, 18 plain (allowed 17)
--- last lines
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

### test_pad_reach_all_screens~parent_820c11a0, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
at: _audit (res://tests/ui/test_pad_reach_all_screens.gd:74)
--- last lines
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

- test_overhaul_p2_perf_and_viewmodel: only the row dll.realm_voxel_bin_mirror_identical, old on every branch: the committed game_bin copy of the DLL is of 18 December, the one in game/bin of the 23rd. Not repeated.
- test_pad_reach_all_screens: its rows pass; the SCRIPT ERROR is in the test itself (line 74, a freed node is put into a variable).
- test_player_words is GT9's.
- **On the parent 820c11a0** (cloud-z-r29, rows parent_820c11a0): test_l10n_pseudo_screens is red there with the very same lines, and test_pad_reach_all_screens has the same SCRIPT ERROR. **So no red here is this commit's.** The plain lines on five screens (New Journey 46 of 44, advanced 78 of 71, where you begin 34 of 32, controls 169 of 164, talk 18 of 17) belong to the join: on 2410e237 the suite was still green (GT10).
