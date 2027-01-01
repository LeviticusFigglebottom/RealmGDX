# Result 0101_130549_interface-pack1-p4_gt8 (FINAL, 13:22 UTC, by GT8)
- branch: claude/prod-interface-pack-p4@70737cf8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 188 | 0 | 0 |
| test_item_loop | PASS | 0 | 46 | 0 | 0 |
| test_items_valley_live | PASS | 0 | 145 | 0 | 0 |
| test_keys_after_the_pack | PASS | 0 | 168 | 0 | 0 |
| test_player_screens | PASS | 0 | 50 | 0 | 0 |
| test_trade_window | PASS | 0 | 59 | 0 | 0 |
| test_ui_strings | **FAIL** | 1 | 48 | 0 | 0 |

All 1 rows whole: `RES_0101_130549_interface-pack1-p4_gt8_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**test_every_script_loads** (rc=0, 188 s)
```
```

**test_item_loop** (rc=0, 46 s)
```
```

**test_items_valley_live** (rc=0, 145 s)
```
```

**test_keys_after_the_pack** (rc=0, 168 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 15 passed, 0 failed ===
```

**test_player_screens** (rc=0, 50 s)
```
PLAYER SCREENS SUITE: PASS (35/35 passed, failed=0, 6760 ms)
1 rows
```

**test_trade_window** (rc=0, 59 s)
```
```

**test_ui_strings** (rc=1, 48 s)
```
FAIL [en.audit.ok]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_errors]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_schema_errors]
FAIL [en.audit.zero_empty_entries]
UI_STRINGS_TESTS: passed=168 failed=4 master_digest=85ab7479acf6f1212785f3074b601a545e59391f667912ad34f58233d94db26b
```

**Taken by GT8, 13:06 UTC: test_every_script_loads, test_item_loop, test_player_screens, test_trade_window, test_keys_after_the_pack, test_items_valley_live, test_ui_strings.** What is not named here is free.

**Six of seven green on 70737cf8; test_ui_strings red (below).**

**test_ui_strings: 168 of 172; the four red rows are one thing, eleven keys of the new hero page in en_ui.json.** Ten keys carry a capital: `sheet.page.deed.Build, .Escort, .Extinguish, .Free, .Gift, .Heal, .Mediate, .Repair, .Rescue, .Spared` (lower case is wanted; where the page makes the key from the deed's kind, let it ask with `.to_lower()`). One is empty: `sheet.page.note.horse_none`.

