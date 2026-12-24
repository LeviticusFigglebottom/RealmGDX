# Result 1224_190919_dungeons (part, 1 to come, 23:03 UTC, by GT8)
- branch: claude/prod-words-whole@5f76546d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| BASE_147930b4_test_text_fit_in_world | **FAIL** | 1 | 120 | 0 | 1 |
| BASE_147930b4_test_valley_player_words | **FAIL** | 1 | 122 | 0 | 1 |
| op_and_lambda_lint | PASS | 0 | 192 | 0 | 0 |
| test_input_prompt_words | PASS | 0 | 139 | 0 | 1 |
| test_room_blueprints | PASS | 0 | 212 | 0 | 0 |
| test_s_site_dungeon_reach | PASS | 0 | 187 | 0 | 1 |
| test_site_dungeon_story | PASS | 0 | 87 | 0 | 0 |
| test_site_presets | PASS | 0 | 313 | 0 | 0 |
| test_site_puzzles_alone | PASS | 0 | 111 | 0 | 0 |
| test_site_secrets | PASS | 0 | 56 | 0 | 0 |
| test_text_fit_in_world | **FAIL** | 1 | 159 | 0 | 1 |
| test_toast_whole | PASS | 0 | 51 | 0 | 0 |
| test_valley_player_words | **FAIL** | 1 | 148 | 0 | 1 |
| test_z_long_play | **FAIL** | 1 | 1143 | 0 | 1 |

**BASE_147930b4_test_text_fit_in_world** (rc=1, 120 s)
```
  FAIL: TW2 hub / map: cut words at text 1.75x on (1280, 720) within the measured baseline (8 of 5) offscreen_bottom Window/Column/Content/PageGround/ScreenStack/MapScreen/MapFrame/MapColumn/MapSplit/ChartColumn/LegendBox/@HBoxContainer@1306/@Label@1305 'Not yet seen' (82 > 0); offscreen_bottom Window/Column/Content/PageGround/ScreenStack/MapScreen/MapFrame/MapColumn/MapSplit/ChartColumn/LegendBox/@HBoxContainer@1303/@Label@1302 'Place of note' (82 > 0); offscreen_bottom Window/Column/Content/PageGround/ScreenStack/MapScreen/MapFrame/MapColumn/MapSplit/ChartColumn/LegendBox/@HBoxContainer@1300/@Label@1299 'Town' (82 > 0); ... 5 more
TEXT_FIT_IN_WORLD_SUMMARY: passed=12 failed=1 cut=68
(tail)
    CUT TW3 Chronicle Book | offscreen_right | Window/Column/Content/@Control@1889/BookLeaf/@VBoxContainer@1890/@HBoxContainer@1891/@VBoxContainer@1892/@Label@1894 'The Empire of Norunric · 2 Firstthaw, Year 2 · 93 souls The ' need 66 have 0
    CUT TW3 Chronicle Book | offscreen_right | Window/Column/Content/@Control@1889/BookLeaf/@VBoxContainer@1890/@HBoxContainer@1891/@VBoxContainer@1892/@Label@1893 'The Chronicle of Queniathas' need 66 have 0
  PASS: TW3 Chronicle Book: cut words at text 1.75x on (1280, 720) within the measured baseline (21 of 21)
    CUT TW3 Worldline | offscreen_right | Window/Column/Header/Close 'Close' need 36 have 0
  PASS: TW3 Worldline: cut words at text 1.75x on (1280, 720) within the measured baseline (1 of 1)
TEXT_FIT_IN_WORLD_SUMMARY: passed=12 failed=1 cut=68
WARNING: 300 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE_147930b4_test_valley_player_words** (rc=1, 122 s)
```
  [FAIL] W2 live toasts read as player words [["rest", "You take a room for the night and sleep. You wake warm, dry and rested. By the Shared Bough of the Empire of Zanilstead, a stranger pays 7 copper for the bed."], ["smithy", ""], ["spell", "Tide is ready.\nYou take a room for the night and sleep. You wake warm, dry and rested. By the Shared Bough of the Empire of Zanilstead, a stranger pays 7 copper for the bed."]]
SUMMARY: 4/5 PASS, 1 FAIL
(tail)
  [PASS] W1 28 toast literals in the valley's scripts read as player words []
  [FAIL] W2 live toasts read as player words [["rest", "You take a room for the night and sleep. You wake warm, dry and rested. By the Shared Bough of the Empire of Zanilstead, a stranger pays 7 copper for the bed."], ["smithy", ""], ["spell", "Tide is ready.\nYou take a room for the night and sleep
  [PASS] W3 the pause menu's Realm Ledger entry opens the ledger
  [PASS] W4 release Controls list 94 cards, no developer keys (debug build: 37), photo mode under Camera; no frame-time readout key
  [PASS] W5 the frame-time key brings up nothing in a release build (release: false, debug: true)
SUMMARY: 4/5 PASS, 1 FAIL
WARNING: 300 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**op_and_lambda_lint** (rc=0, 192 s)
```
78 passed in 34.40s
```

**test_input_prompt_words** (rc=0, 139 s)
```
```

**test_room_blueprints** (rc=0, 212 s)
```
=== ROOM BLUEPRINTS: 197 passed, 0 failed (151848 ms) ===
```

**test_s_site_dungeon_reach** (rc=0, 187 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**test_site_dungeon_story** (rc=0, 87 s)
```
  [PASS] [T1] every id of kinds.json has text -- []
SUMMARY: 112/112 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 313 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 277.6 s
```

**test_site_puzzles_alone** (rc=0, 111 s)
```
  [PASS] [T1] runtime under 90 s -- 56679 ms: the plans 16029, their riddles 15824, the proofs 9061
=== 25 passed, 0 failed ===
```

**test_site_secrets** (rc=0, 56 s)
```
=== SITE SECRETS: 84 passed, 0 failed (19675 ms) ===
```

**test_text_fit_in_world** (rc=1, 159 s)
```
  FAIL: TW2 hub / map: cut words at text 1.75x on (1280, 720) within the measured baseline (8 of 5) offscreen_bottom Window/Column/Content/PageGround/ScreenStack/MapScreen/MapFrame/MapColumn/MapSplit/ChartColumn/LegendBox/@HBoxContainer@1306/@Label@1305 'Not yet seen' (82 > 0); offscreen_bottom Window/Column/Content/PageGround/ScreenStack/MapScreen/MapFrame/MapColumn/MapSplit/ChartColumn/LegendBox/@HBoxContainer@1303/@Label@1302 'Place of note' (82 > 0); offscreen_bottom Window/Column/Content/PageGround/ScreenStack/MapScreen/MapFrame/MapColumn/MapSplit/ChartColumn/LegendBox/@HBoxContainer@1300/@Label@1299 'Town' (82 > 0); ... 5 more
TEXT_FIT_IN_WORLD_SUMMARY: passed=12 failed=1 cut=68
(tail)
    CUT TW3 Chronicle Book | offscreen_right | Window/Column/Content/@Control@1889/BookLeaf/@VBoxContainer@1890/@HBoxContainer@1891/@VBoxContainer@1892/@Label@1894 'The Empire of Norunric · 2 Firstthaw, Year 2 · 93 souls The ' need 66 have 0
    CUT TW3 Chronicle Book | offscreen_right | Window/Column/Content/@Control@1889/BookLeaf/@VBoxContainer@1890/@HBoxContainer@1891/@VBoxContainer@1892/@Label@1893 'The Chronicle of Queniathas' need 66 have 0
  PASS: TW3 Chronicle Book: cut words at text 1.75x on (1280, 720) within the measured baseline (21 of 21)
    CUT TW3 Worldline | offscreen_right | Window/Column/Header/Close 'Close' need 36 have 0
  PASS: TW3 Worldline: cut words at text 1.75x on (1280, 720) within the measured baseline (1 of 1)
TEXT_FIT_IN_WORLD_SUMMARY: passed=12 failed=1 cut=68
WARNING: 300 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_toast_whole** (rc=0, 51 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

**test_valley_player_words** (rc=1, 148 s)
```
  [FAIL] W2 live toasts read as player words [["rest", "You take a room for the night and sleep. You wake warm, dry and rested. By the Shared Bough of the Empire of Zanilstead, a stranger pays 7 copper for the bed."], ["smithy", ""], ["spell", "Tide is ready."]]
SUMMARY: 4/5 PASS, 1 FAIL
(tail)
  [PASS] W1 28 toast literals in the valley's scripts read as player words []
  [FAIL] W2 live toasts read as player words [["rest", "You take a room for the night and sleep. You wake warm, dry and rested. By the Shared Bough of the Empire of Zanilstead, a stranger pays 7 copper for the bed."], ["smithy", ""], ["spell", "Tide is ready."]]
  [PASS] W3 the pause menu's Realm Ledger entry opens the ledger
  [PASS] W4 release Controls list 94 cards, no developer keys (debug build: 37), photo mode under Camera; no frame-time readout key
  [PASS] W5 the frame-time key brings up nothing in a release build (release: false, debug: true)
SUMMARY: 4/5 PASS, 1 FAIL
WARNING: 300 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_z_long_play** (rc=1, 1143 s)
```
FAIL LP4 the P soak's bands hold over 30 days (14 bands)  [["S16"]]
Z LONG PLAY: 10/11 passed
(tail)
PASS LP10 the save's lists are capped (journal 93, deeds 30, rumours 70); 250 more journal lines stay at 200
PASS LP5 toasts do not pile up: 0 of 228 replaced before they could be read (max 6), 57 stacked; notices pending at most 0
PASS LP6 a frame's logic does not grow: days 1-5 46.93 ms, days 26-30 53.28 ms
PASS LP7 planted faults: a copper lost in a save, a town stuck in bliss, a frame cost that doubles, a card left open, a toast erased unread  [save=true s1=true growth=true open card seen=true toast cut=true]
   frame ms by day: 56.48, 41.57, 53.02, 41.39, 42.20, 40.68, 47.24, 118.72, 88.77, 52.75, 52.22, 39.26, 44.19, 46.52, 53.73, 113.69, 93.39, 40.71, 49.79, 50.80, 37.96, 50.67, 45.31, 47.43, 50.27, 55.00, 48.67, 48.87, 59.61, 54.26
Z LONG PLAY: 10/11 passed
WARNING: 300 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_site_puzzles_alone ran with every other game on the box suspended: **T1 green, 56679 ms** (the plans 16029, their riddles 15824, the proofs 9061).

**Red: test_text_fit_in_world TW2 (the map, text at 1.75 on 1280x720: 8 cut words where 5 are allowed, all of the legend) and test_valley_player_words W2 (the smithy gives an empty toast).** **Neither is this branch's: 147930b4, the commit it stands on, has the same two rows red** (BASE_147930b4_*: 8 cut words of 5; the smithy's empty toast).

**test_z_long_play LP4: one band of 14 is missed, S16, memory over 30 days:** static memory 1563.1 -> 1568.1 MB, 777 KB a day late in the run. All other rows are green. It runs once more on the base commit 147930b4 when there is room (19 minutes).

