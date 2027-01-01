# RES 0101_140722_interface-brief2-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 14:52 UTC. claude/prod-interface-p4 fd8365127. **Taken by GT7, 14:14 UTC: test_card_to_read, test_task_card_live, test_map_truth, test_map_country, test_every_script_loads, test_pad_layout_routes.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_map_country: 78 of 79, CM25 alone, known:** the two houses of trade stand on a stand-in roof of 10 by 10 pixels, not their own; the cause is in GT9's pages (RES_0101_140452, RES_0101_134307 and RES_0101_133915). Nothing new in it here.

## Red
- `test_map_country` rc 1, 363 s, 0 SCRIPT ERROR, peak 5507 MB, 1 beside at start
    - CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs [0, [["General shop", (10.0, 10.0), (85.0, 20.0), { "off": 0, "taken": 4, "house": 3, "road": 1, "free": 0 }], ["Smithy", (10.0, 10.0), (46.0, 20.0), { "off": 0, "taken": 4, "house": 3, "road": 1, "free": 0 }]]]
    - TEST map_country FAIL (79 checks, 1 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_pad_layout_routes | fd8365127 | pass | 40 | 3.6 | 0 |
| test_every_script_loads | fd8365127 | pass | 149 | 3.6 | 0 |
| test_card_to_read | fd8365127 | pass | 40 | 3.6 | 0 |
| test_task_card_live | fd8365127 | pass | 101 | 4.8 | 0 |
| test_map_truth | fd8365127 | pass | 248 | 5.3 | 0 |
