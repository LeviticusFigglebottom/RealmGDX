# Result 0101_130825_interface-journal1-p4_gt8 (FINAL, 14:55 UTC, by GT8)
- branch: claude/prod-interface-journal-p4@678d0fa8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_collector_absent | PASS | 0 | 632 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 195 | 0 | 0 |
| test_heard_and_read | PASS | 0 | 153 | 0 | 0 |
| test_m_realm_watch | PASS | 0 | 73 | 0 | 1 |
| test_realm_law_book | PASS | 0 | 54 | 0 | 0 |
| test_ui_strings | **FAIL** | 1 | 49 | 0 | 0 |
| test_war_presets | **FAIL** | 1 | 1603 | 0 | 1 |

All 1 rows whole: `RES_0101_130825_interface-journal1-p4_gt8_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**test_collector_absent** (rc=0, 632 s)
```
```

**test_every_script_loads** (rc=0, 195 s)
```
```

**test_heard_and_read** (rc=0, 153 s)
```
HEARD_AND_READ_SUMMARY: passed=28 failed=0 cut=0
```

**test_m_realm_watch** (rc=0, 73 s)
```
REALM WATCH: 48 passed, 0 failed
1 rows
```

**test_realm_law_book** (rc=0, 54 s)
```
```

**test_ui_strings** (rc=1, 49 s)
```
FAIL [en.audit.ok]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_errors]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Repair\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Rescue\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Spared\' (expected lowercase dotted key)", "empty string entry \'sheet.page.note.horse_none\'"]
FAIL [en.audit.zero_schema_errors]
FAIL [en.audit.zero_empty_entries]
UI_STRINGS_TESTS: passed=168 failed=4 master_digest=4eb847d5086171fa2c7aee952d78d0bb913a15686f58c30528ec74a83f732ccd
```

**test_war_presets** (rc=1, 1603 s)
```
FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Holy See of Rosilias, under Wynn of Elamund / 6 towns, 1,675 people, 1,194 in the treasury. / Your strongest neighbour, the Chiefdom of Evaford, can call out 120 men to your 120. A war between you could go either way.)
(tail)
   villains:board:                              life         at (10,-22)  [@interact] Read the wanted notices
   wayside:v:deepwood_glade_trail#1:woodcutters life         at (71,115)  [@interact] Ask the woodcutter
PASS [BOUND] a realm bound to every neighbour is offered as a crown, and the player rules  (A Great Crown / The Holy See of Rosilias, under Wynn of Elamund / 6 towns, 1,675 people, 1,194 in the treasury. / Your strongest neighbour, the Chiefdom of Evaford, can call out 120 men to your 120. A war bet
FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Holy See of Rosilias, under Wynn of Elamund / 6 towns, 1,675 people, 1,194 in the treasury. / Your strongest neighbour, the Chiefdom of Evaford, can call out 120 men to your 120. A war between you could go 
PASS [BOUND] the decrees page names every bound neighbour, not enabled, with the reason  (The War Council Table / Belorgard, the village green / Leave /  / Your word goes out under the seal. Each decree holds for its season at its price; several may hold together, one of each kind. / The treasury / 
war_campaign_journey: 51/52 checks pass
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 13:36 UTC: test_every_script_loads, test_heard_and_read, test_war_presets, test_m_realm_watch, test_ui_strings, test_realm_law_book, test_collector_absent.** What is not named here is free.

**test_ui_strings on 678d0fa8: 168 of 172, the same eleven keys as on 70737cf8** (ten `sheet.page.deed.*` with a capital: Build, Escort, Extinguish, Free, Gift, Heal, Mediate, Repair, Rescue, Spared; `sheet.page.note.horse_none` is empty). Nothing of the journal's own is red in it.

**test_war_presets on 678d0fa8 (1603 s, the first time GT8 ran it whole): one row red, BOUND, "the card says before the start that no war can be declared", and it is an old one:** GT3 had the same row red on 30 December (RES_1230_idle_z-r29-reds_gt3), there with another realm on the card. The card offered is the Holy See of Rosilias, "A war between you could go either way", while the decrees page shuts every bound neighbour with its reason. Either the search finds no seed whose card says it any more and takes its first, or card and decrees disagree; not looked into. The rows this lane's commit touches (battles won and lost in words) are green, as are FRONTIER and CALL, red on that day.

**test_collector_absent on 678d0fa8: green (632 s). All seven have run: five green, ui_strings and war_presets each red by rows that are not new.**

