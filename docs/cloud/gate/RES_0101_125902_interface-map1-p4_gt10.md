# Result 0101_125902_interface-map1-p4_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-interface-map-p4 @ a4b6bf9b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 3 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT10, 13:08 UTC: test_every_script_loads, test_map_truth, test_map_country, test_map_quarters, test_map_old_save, test_ui_strings.** What is not named here is free.
test_map_quarters does not end: SCRIPT ERROR at test_map_quarters.gd:74 (_go) before its first row, "index 0" of an empty list; I ended it after 25 minutes (rc=-15 is that). test_ui_strings: the new keys `sheet.page.deed.*` have capitals ('Build', 'Escort', 'Extinguish' ...), and the audit wants lowercase.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | a4b6bf9b | pass | 155 | 3.7 | 0 |
| test_map_truth | a4b6bf9b | pass | 263 | 5.4 | 0 |
| test_map_country | a4b6bf9b | **FAIL** rc=1 | 393 | 5.8 | 0 |
| test_map_quarters | a4b6bf9b | **FAIL** rc=-15 | 1516 | 3.7 | 1 |
| test_map_old_save | a4b6bf9b | pass | 199 | 5.2 | 0 |
| test_ui_strings | a4b6bf9b | **FAIL** rc=1 | 48 | 3.7 | 0 |
| test_ui_strings (once more) | a4b6bf9b | **FAIL** rc=1 | 46 | 3.7 | 0 |

**test_map_country** @ a4b6bf9b (rc=1, 393 s)
```
CHECK FAIL CM15: the whole country fills its frame, its legend beside it [(778.0, 612.0), (594.1748, 594.1748), [P: (162.0, 141.0), S: (124.0, 0.0)], [P: (176.0, 151.0), S: (778.0, 612.0)]]
CHECK FAIL CM15: near, the legend stands beside the chart as well [(1008.0, 564.0), [P: (162.0, 189.0), S: (124.0, 0.0)]]
CHECK FAIL CM15 planted: under the chart it takes the paper's height [(1008.0, 564.0), (1008.0, 564.0)]
CHECK FAIL CM18: who waits has a sign of their own and a short name (local) []
CHECK FAIL CM18: who waits has a sign of their own and a short name (world) []
CHECK FAIL CM21: the whole country is as high as the window lets it, and has its own Close [0.71073538378665, [P: (60.0, 32.0), S: (1480.0, 836.0)]]
TEST map_country FAIL (73 checks, 6 failed)
```

**test_map_quarters** @ a4b6bf9b (rc=-15, 1516 s)
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
```

**test_ui_strings** @ a4b6bf9b (rc=1, 48 s)
```
FAIL [en.audit.ok]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_errors]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_schema_errors]
FAIL [en.audit.zero_empty_entries]
```

**test_ui_strings (once more)** @ a4b6bf9b (rc=1, 46 s)
```
FAIL [en.audit.ok]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_errors]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_schema_errors]
FAIL [en.audit.zero_empty_entries]
```
