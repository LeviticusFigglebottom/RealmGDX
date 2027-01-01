# Result 0101_125902_interface-map1-p4_gt10 (part, 3 to come, by GT10)
- branch: claude/prod-interface-map-p4 @ a4b6bf9b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 1 red at the first run, 3 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 13:08 UTC: test_every_script_loads, test_map_truth, test_map_country, test_map_quarters, test_map_old_save, test_ui_strings.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | a4b6bf9b | pass | 155 | 3.7 | 0 |
| test_map_truth | a4b6bf9b | pass | 263 | 5.4 | 0 |
| test_map_old_save | a4b6bf9b | pass | 199 | 5.2 | 0 |
| test_ui_strings | a4b6bf9b | **FAIL** rc=1 | 48 | 3.7 | 0 |

**test_ui_strings** @ a4b6bf9b (rc=1, 48 s)
```
FAIL [en.audit.ok]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_errors]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_schema_errors]
FAIL [en.audit.zero_empty_entries]
```
