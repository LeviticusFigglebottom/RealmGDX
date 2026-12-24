# Result 1224_214914_chart-survey_gt8 (final, 23:18 UTC, by GT8)
- branch: claude/prod-ui-chart-survey@5469db97; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| again_quiet_test_told_spell_keys | **FAIL** | 1 | 149 | 0 | 1 |
| test_compass_goal | PASS | 0 | 105 | 0 | 1 |
| test_hud_layout | PASS | 0 | 39 | 0 | 0 |
| test_pad_reach_all_screens | PASS | 0 | 95 | 0 | 0 |
| test_playable_wave4_wiring | PASS | 0 | 117 | 0 | 4 |
| test_player_words | **FAIL** | 1 | 104 | 0 | 1 |
| test_text_fit_largest | PASS | 0 | 51 | 0 | 0 |
| test_told_spell_keys | **FAIL** | 1 | 159 | 0 | 1 |
| test_ui_safe_zone | PASS | 0 | 55 | 0 | 0 |
| test_whole_notices | **FAIL** | 1 | 40 | 0 | 0 |

**again_quiet_test_told_spell_keys** (rc=1, 149 s)
```
CHECK FAIL TK2 staff: that key brings all three ["Tide"]
CHECK FAIL TK4 staff: an empty cell tells of the next spell's key Tide is ready.
CHECK FAIL TK3 staff: Storm is cast [{ &"ok": true, &"matter": false, &"spell": "water_jet", &"element": "water", &"school": "water", &"site": "", &"why": "still waking", "will_over": 0.0, "will": 72.0 }]
CHECK FAIL TK2 hybrid: that key brings all three ["Flame"]
CHECK FAIL TK4 hybrid: an empty cell tells of the next spell's key Flame is ready.
CHECK FAIL TK3 hybrid: Storm is cast []
TEST told_spell_keys FAIL (16 checks, 6 failed)
```

**test_compass_goal** (rc=0, 105 s)
```
```

**test_hud_layout** (rc=0, 39 s)
```
```

**test_pad_reach_all_screens** (rc=0, 95 s)
```
PAD_REACH_ALL_SCREENS_SUMMARY: passed=76 failed=0
```

**test_playable_wave4_wiring** (rc=0, 117 s)
```
=== Wave 4 Summary: 29 passed, 0 failed (orphan_delta=0) ===
```

**test_player_words** (rc=1, 104 s)
```
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
PLAYER WORDS SUMMARY: passed=10 failed=1
(tail)
    ["settings controls", "ActionName", "QuickBar", "Quick bar cell 4 (QuickBar, PlayerGear.press): whatever the player put there. A weapon com"]
    ["settings controls", "ActionName", "Slot 5", "Quick Slot 5"]
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
  [PASS] [PW4] the valley's pages are in plain words -- 24 pages, 0 words
  [PASS] [PW5] one year on every page -- the Chronicle 5, the almanac YEAR 5, the pause menu Ciderfall, Year 5 · Afternoon
PLAYER WORDS SUMMARY: passed=10 failed=1
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_text_fit_largest** (rc=0, 51 s)
```
TEXT_FIT_LARGEST_SUMMARY: passed=33 failed=0 cut=0
```

**test_told_spell_keys** (rc=1, 159 s)
```
CHECK FAIL TK2 staff: that key brings all three ["Tide"]
CHECK FAIL TK4 staff: an empty cell tells of the next spell's key Tide is ready.
CHECK FAIL TK3 staff: Storm is cast [{ &"ok": true, &"matter": false, &"spell": "water_jet", &"element": "water", &"school": "water", &"site": "", &"why": "still waking", "will_over": 0.0, "will": 72.0 }]
CHECK FAIL TK2 hybrid: that key brings all three ["Flame"]
CHECK FAIL TK4 hybrid: an empty cell tells of the next spell's key Flame is ready.
CHECK FAIL TK3 hybrid: Storm is cast []
TEST told_spell_keys FAIL (16 checks, 6 failed)
```

**test_ui_safe_zone** (rc=0, 55 s)
```
SUMMARY 382/382
```

**test_whole_notices** (rc=1, 40 s)
```
CHECK FAIL WN1 1.0: every word of a long notice [3, 3]
TEST whole_notices FAIL (10 checks, 1 failed)
(tail)
CHECK ok   WN1 1.5: every word of a long notice [5, 5]
CHECK ok   WN1 1.5: and time to read it 12.4833333333333
CHECK ok   WN2 1.5: of three long ones the newest is whole and the oldest gone whole [1, 5]
CHECK ok   WN2 1.5: and no more lines than there is room for 5
CHECK ok   WN3 1.5: three short ones all stand Rain by evening.
A cart comes in.
The bell rings.
TEST whole_notices FAIL (10 checks, 1 failed)
```

**Taken by GT8, 22:18 UTC: test_map_truth, test_whole_notices, test_compass_goal, test_told_spell_keys, test_playable_wave4_wiring, test_player_screens, test_text_fit_largest, test_pad_reach_all_screens, test_ui_safe_zone, test_player_words, test_hud_layout.** What is not named here is not mine.

| suite | |
|---|---|
| test_map_truth | not run: green on 5469db97, the same commit |
| test_player_screens | not run: green on 5469db97, the same commit |

**test_player_words PW3** (20 pages, 81 words) is the known one of the controls page. **test_whole_notices WN1** at text size 1.0 is red at GT3 and GT10 too, on this same commit; at 1.5 the same row is green.

**test_told_spell_keys is red for certain:** the same six rows in both runs, the second with almost nothing beside it. For the staff and for the hybrid kit the key told in the notice brings one spell only (Tide, Flame) where all three are wanted (TK2); the empty cell then says "Tide is ready." and names no key (TK4); and Storm is not cast (TK3). The base was not run.

