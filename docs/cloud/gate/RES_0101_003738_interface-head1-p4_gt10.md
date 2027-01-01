# Result 0101_003738_interface-head1-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ f1b8d51e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 20

**Taken by GT10, 00:48 UTC: test_m7_screens, test_valley_polish, test_hub_window_rule, test_every_script_loads, test_realm_ledger, test_pad_first_hour, test_pad_pages.** What is not named here is free.
test_hub_window_rule (the tab row stands at x 618 on the journal and 312 on the chronicle at 1280x720) and test_valley_polish (AUDIO cove_swim: no dip under) are red twice, the same row each time. Not run on a base here.
Red once, not repeated, because the branch has moved on since: test_pad_first_hour.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_m7_screens [--fixed-fps 30] | f1b8d51e | pass | 50 | 3.3 | 0 |
| test_valley_polish [--fixed-fps 60] | f1b8d51e | **FAIL** rc=1 | 281 | 4.9 | 0 |
| test_hub_window_rule | f1b8d51e | **FAIL** rc=1 | 46 | 3.5 | 0 |
| test_every_script_loads | f1b8d51e | pass | 136 | 3.3 | 0 |
| test_realm_ledger | f1b8d51e | pass | 50 | 3.4 | 0 |
| test_pad_first_hour | f1b8d51e | **FAIL** rc=6 | 243 | 5.4 | 0 |
| test_pad_pages | f1b8d51e | pass | 149 | 4.7 | 0 |
| test_valley_polish (once more) [--fixed-fps 60] | f1b8d51e | **FAIL** rc=1 | 283 | 5.1 | 0 |
| test_hub_window_rule (once more) | f1b8d51e | **FAIL** rc=1 | 46 | 3.5 | 0 |

**test_valley_polish [--fixed-fps 60]** @ f1b8d51e (rc=1, 281 s)
```
  [FAIL] AUDIO :: cove_swim_splash_submerge_dip_and_surface_clear — dip_under=false dip_surf=false cats=[&"water_enter", &"swim_stroke"]
VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
```

**test_hub_window_rule** @ f1b8d51e (rc=1, 46 s)
```
  [FAIL] 1280x720: the header and the tab row do not move between tabs -- tabs on journal: [P: (618.0, 96.0), S: (683.0, 36.0)], on chronicle: [P: (312.0, 100.0), S: (870.0, 36.0)]
```

**test_pad_first_hour** @ f1b8d51e (rc=6, 243 s)
```
  FAIL [H09] X mounts -- 
  FAIL [H10] View + D-Pad ↑ opens the map -- atlas false page ''
  FAIL [H10] B closes the map -- 
  FAIL [H10] B closes the satchel -- 
  FAIL [H10] View + D-Pad ↓ opens the journal -- 
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 0.0 m on, 0.0 m off after the load; 'Two people from Bramilholt are on the road to Belorgard. They have had trouble there, and are glad of anyone who listens.') -- 
```

**test_valley_polish (once more) [--fixed-fps 60]** @ f1b8d51e (rc=1, 283 s)
```
  [FAIL] AUDIO :: cove_swim_splash_submerge_dip_and_surface_clear — dip_under=false dip_surf=false cats=[&"water_enter", &"swim_stroke"]
VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
```

**test_hub_window_rule (once more)** @ f1b8d51e (rc=1, 46 s)
```
  [FAIL] 1280x720: the header and the tab row do not move between tabs -- tabs on journal: [P: (618.0, 96.0), S: (683.0, 36.0)], on chronicle: [P: (312.0, 100.0), S: (870.0, 36.0)]
```
