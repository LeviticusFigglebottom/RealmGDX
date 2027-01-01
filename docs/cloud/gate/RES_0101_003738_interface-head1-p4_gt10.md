# Result 0101_003738_interface-head1-p4_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-interface-p4 @ f1b8d51e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 2 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 10

**Taken by GT10, 00:48 UTC: test_m7_screens, test_valley_polish, test_hub_window_rule, test_every_script_loads, test_realm_ledger, test_pad_first_hour, test_pad_pages.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_m7_screens [--fixed-fps 30] | f1b8d51e | pass | 50 | 3.3 | 0 |
| test_valley_polish [--fixed-fps 60] | f1b8d51e | **FAIL** rc=1 | 281 | 4.9 | 0 |
| test_hub_window_rule | f1b8d51e | **FAIL** rc=1 | 46 | 3.5 | 0 |
| test_every_script_loads | f1b8d51e | pass | 136 | 3.3 | 0 |
| test_realm_ledger | f1b8d51e | pass | 50 | 3.4 | 0 |

**test_valley_polish [--fixed-fps 60]** @ f1b8d51e (rc=1, 281 s)
```
  [FAIL] AUDIO :: cove_swim_splash_submerge_dip_and_surface_clear — dip_under=false dip_surf=false cats=[&"water_enter", &"swim_stroke"]
VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
```

**test_hub_window_rule** @ f1b8d51e (rc=1, 46 s)
```
  [FAIL] 1280x720: the header and the tab row do not move between tabs -- tabs on journal: [P: (618.0, 96.0), S: (683.0, 36.0)], on chronicle: [P: (312.0, 100.0), S: (870.0, 36.0)]
```
