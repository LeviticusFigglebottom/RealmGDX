# Result 1223_053618_one-trial (final, by GT6)
- branch: claude/pc-one-trial @ 6578bc11; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **31 pass, 11 red, 0 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_leaving_asks, test_barrow_end, test_two_journeys, test_barrow_no_standstill --fixed-fps 60, test_ws8b_valley_barrow, test_barrow_mouth, test_ws5c_one_purse, test_w_ledger_law, test_flagon_door, test_key_as_told, test_valley_site_dungeon_mount, test_vault_journey, test_z_first_hour, test_press_every_button, test_flagon_night_counts, test_z_belorgard_fit, test_flagon_night_counts (changed copy: presses ValleyRest card), test_flagon_night_counts (changed copy, prints the hour and the purse), test_wave9_realm_travel, test_flagon_night_counts (changed copy, sits until night, then takes the room), test_town_life_journey, test_road_life_journey, test_road_life_journey (run 3), test_road_life_journey (run 2)

**In short: the join is sound. Of the suites asked for these are red, each explained below:** barrow prompts and three data_tools causes (all mended on b6d58511 but for test lines, see 1223_060123_one-trial2), test_dungeon_puzzles_integrated (two old test lines), test_flagon_night (rooms by night only; FN4 perhaps a fault of the game), test_wave7_dungeon_reliquary and test_db_boss_duels (old, same on ad69750d). test_road_life_journey RJ5 (one body popped up in plain view) was not asked for; green on ad69750d and in 2 of 2 more runs on b6d58511, so red 1 time in 3: it comes by chance. No SCRIPT ERROR anywhere.

Names that are not on the branch, and what was run for them: test_released_formats = test_save_released_formats; test_flagon_night = test_flagon_night_counts; test_realm_travel = test_wave9_realm_travel; **test_wide_bodies is not on this branch (claude/prod-wide-bodies is not merged)**: on that branch it is green (1223_045124). op_lint runs alone and inside data_tools.
test_life_journey does not exist either (life_journey.gd is a helper): test_town_life_journey and test_road_life_journey run in its place.
op_lint, overhaul (report only: rig_scale and road_vignettes PASS; gear_clearance, ground_confetti, perf_budget and ui_layout say NEEDS_PC, so no verdict on them) and caches (rebaked bytes equal the shipped ones) are green.
Reds run on ad69750d too: RES_1223_053618_one-trial_base.md.
**Two reds with one cause, read in the code: the join turned the playtest's `[E]` words into the one tree's `[@interact]` token, and two tests still compare the old way. The words themselves are right.**
- test_barrow_mouth BM1: line 96 wants `"[E] " + ...`, the tree gives `[@interact] Go down into Hollowbone Barrow` at the same six places.
- test_ws8b_valley_barrow L0 (green on ad69750d). **Correction (06:16): GT6 first wrote here that the HUD text has the key filled in. It has not:** `hud.prompt_text()` keeps the raw token; the `[E]` came from `barrow_end.gd:128`. With that line mended the test's old line 91 is right as it was.

**data_tools: 92 of 99 gates pass; the 7 reds are four causes:**
1. `game/scenes/valley/barrow_end.gd:128` writes `[E] %s`: key_text_lint check, input_lint tests and voice_lint check (V06). Write `[@interact] %s`. Green on ad69750d. Same prompt as the BM1 red below: mend both together.
2. `tools/release_pkg/HOW_TO_PLAY.txt` lacks the line `1 2 3 4             Weapon slots` that actions.json now gives: release_pkg tests. Green on ad69750d, red on trial-s4b 427dbe9d already.
3. `themes/fantasy/dungeons/hollowbone.json` is not in mod_lint's spec: mod_lint tests. Green on ad69750d.
4. `game/world/settlement/tests/test_street_net.gd:176` appends through a cast (`as`), so the write is lost: copy_write_lint check. **Old: red on ad69750d too.**
   Also copy_write_lint tests (`test_the_game_is_clean`): the same line as 4.
Both barrow suites are green on trial-s4b 427dbe9d (RES_1223_053618_one-trial_s4b.md); so the join made these two reds.

A newer commit came (b6d58511, 1223_060123_one-trial2). **Rows from here on run on b6d58511, not on 6578bc11:** test_key_as_told, test_valley_site_dungeon_mount, test_wave7_dungeon_reliquary, test_wave10_dungeon_alcove, test_dungeon_puzzles_integrated, test_vault_journey, test_vault_fight, test_z_first_hour, test_z_belorgard_fit, test_combat_rules, test_rig --fixed-fps 60, test_hud_layout, test_press_every_button, test_data_packs, test_db_boss_duels, test_quests_integrated, test_save_released_formats, test_flagon_night_counts, test_wave9_realm_travel, test_town_life_journey, test_road_life_journey.
test_wave7_dungeon_reliquary 4B 4C 6D is the old red (also in 1222_202523_dungeons); it runs on ad69750d again.
**test_dungeon_puzzles_integrated, 2 reds, a fault of the test after the join (read in the code):** lines 222 and 229 still want `[` and `RESET` in the caption, while the game says it in a player's words ("... rings out of turn; the stones fall silent and the order starts again."). The runs on both parents are in the two other RES files.
They are old on ad69750d (4 red there: these two, the frieze and the ledger's pence) and green on trial-s4b 427dbe9d: the join mended two of four; the test's own playtest version of lines 222 and 229 is the right one.
test_flagon_night_counts is green on trial-s4b 427dbe9d (it does not exist on ad69750d). Its card reader looks at the HUD's own interaction card, but in the joined tree the bed is asked for on ValleyRest's card, which it never presses: FN1, FN2 and FN3 follow from that. A changed copy that presses that card runs here.
**The reason, measured: a New Journey stands at 15:00 and the joined tree lets a room by night only** (ValleyRest; may_sleep false, purse 130, rate 12): the card at the door offers "Sit an hour", "until dusk" and "Not now", no "sleep". The playtest let him sleep at once. Whether the first evening should let him lie down at 15:00 is a decision for the lead; the test follows it. A copy that sits until night and then takes the room runs here.
**The copy that sits until 18:00 and then takes the room: FN1, FN2, FN3 and FN5 green, so her welcome and the night count as they should. FN4 stays red by itself and looks like a fault of the game, not of the clock:** after a night in another inn (rest_count 0 to 1, `after_rest` called) arrival and welcome are set aside, but the card stays at the step `rest` ("Rest the night at the Sunken Flagon") where the playtest line goes on to `errand`. Cause not found; `after_rest` and `_poll_evening` (valley_orientation.gd) both send `rested`.
**test_db_boss_duels DD1 is old:** ad69750d loses the same bosses (barrow_king by dodge, house_founder by guard, grey_lady by dodge and guard); the joined tree adds barrow_king by guard (boss at 21 %). The test does not exist on trial-s4b.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| op_lint | pass | 72 | 0 |
| overhaul | pass | 10 | 0 |
| caches | pass | 84 | 0 |
| test_launcher --fixed-fps 60 | pass | 174 | 0 |
| test_leaving_asks | pass | 244 | 0 |
| test_barrow_end | pass | 114 | 0 |
| test_two_journeys | pass | 355 | 0 |
| test_barrow_no_standstill --fixed-fps 60 | pass | 62 | 0 |
| test_ws8b_valley_barrow | **FAIL** rc=1 | 88 | 0 |
| test_ws8b_species_hooks | pass | 66 | 0 |
| test_barrow_mouth | **FAIL** rc=1 | 172 | 0 |
| test_ws8c_lurk_lock | pass | 54 | 0 |
| data_tools | **FAIL** rc=1 | 871 | 0 |
| test_ws5c_one_purse | pass | 56 | 0 |
| test_w_ledger_law | pass | 294 | 0 |
| test_flagon_door | pass | 66 | 0 |
| test_key_as_told | pass | 74 | 0 |
| test_wave7_dungeon_reliquary | **FAIL** rc=1 | 40 | 0 |
| test_wave10_dungeon_alcove | pass | 40 | 0 |
| test_valley_site_dungeon_mount | pass | 118 | 0 |
| test_dungeon_puzzles_integrated | **FAIL** rc=1 | 2 | 0 |
| test_vault_fight | pass | 38 | 0 |
| test_combat_rules | pass | 4 | 0 |
| test_rig --fixed-fps 60 | pass | 16 | 0 |
| test_vault_journey | pass | 219 | 0 |
| test_hud_layout | pass | 24 | 0 |
| test_z_first_hour | pass | 140 | 0 |
| test_data_packs | pass | 74 | 0 |
| test_press_every_button | pass | 120 | 0 |
| test_quests_integrated | pass | 52 | 0 |
| test_save_released_formats | pass | 36 | 0 |
| test_flagon_night_counts | **FAIL** rc=1 | 149 | 0 |
| test_z_belorgard_fit | pass | 490 | 0 |
| test_db_boss_duels | **FAIL** rc=1 | 468 | 0 |
| test_flagon_night_counts (changed copy: presses ValleyRest card) | **FAIL** rc=1 | 200 | 0 |
| test_flagon_night_counts (changed copy, prints the hour and the purse) | **FAIL** rc=1 | 204 | 0 |
| test_wave9_realm_travel | pass | 335 | 0 |
| test_flagon_night_counts (changed copy, sits until night, then takes the room) | **FAIL** rc=1 | 193 | 0 |
| test_town_life_journey | pass | 118 | 0 |
| test_road_life_journey | **FAIL** rc=1 | 368 | 0 |
| test_road_life_journey (run 3) | pass | 370 | 0 |
| test_road_life_journey (run 2) | pass | 372 | 0 |

**test_ws8b_valley_barrow** (rc=1, 88 s)
```
  [FAIL] [L0] A prompt from above ground does not follow him into the barrow: at its foot the word is the way out -- prompt '[E] Climb back up'
```

**test_barrow_mouth** (rc=1, 172 s)
```
  [FAIL] BM1 its words from before the arch to the foot of the stair and nowhere else ["5.5 m: \'[@interact] Go down into Hollowbone Barrow\'", "3.5 m: \'[@interact] Go down into Hollowbone Barrow\'", "1.0 m: \'[@interact] Go down into Hollowbone Barrow\'", "-1.0 m: \'[@interact] Go down into Hollowbone Barrow\'", "-3.0 m: \'[@interact] Go down into Hollowbone Barrow\'", "-4.5 m: \'[@interact] Go down into Hollowbone Barrow\'"]
SUMMARY test_barrow_mouth: 4 passed, 1 failed
```

**data_tools** (rc=1, 871 s)
```
FAILED tools/input_lint/tests/test_key_text_lint.py::test_real_tree_baseline_is_zero
-- FAIL: input_lint tests (24 s)
FAILED tools/release_pkg/tests/test_release_pkg.py::test_how_to_play_keys_match_default_bindings
-- FAIL: release_pkg tests (0 s)
-- FAIL: key_text_lint check (no key name in a player sentence: [@action]) (5 s)
-- FAIL: voice_lint check (VOICE.md 7: no new findings per file) (7 s)
copy_write_lint: FAIL, 1
FAILED tools/copy_write_lint/tests/test_copy_write_lint.py::test_the_game_is_clean
-- FAIL: copy_write_lint tests (2 s)
copy_write_lint: FAIL, 1
-- FAIL: copy_write_lint check (no write lost in a cast) (2 s)
FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
-- FAIL: mod_lint tests (152 s)
FAILED: input_lint tests
FAILED: release_pkg tests
FAILED: key_text_lint check (no key name in a player sentence: [@action])
FAILED: voice_lint check (VOICE.md 7: no new findings per file)
FAILED: copy_write_lint tests
FAILED: copy_write_lint check (no write lost in a cast)
FAILED: mod_lint tests
```

**test_wave7_dungeon_reliquary** (rc=1, 40 s)
```
  [FAIL] 4B. Slot 0 solo inspection routes exclusively to Slot 0 CaptionStrip & log (0 bleed to Slot 1) (c0=1 c1=0)
  [FAIL] 4C. Slot 1 solo frieze inspection routes exclusively to Slot 1 CaptionStrip & log (0 bleed to Slot 0) (c0=1 c1=1)
  [FAIL] 6D. Canonical SHA-256 WAVE7_DUNGEON_DIGEST computed cleanly
```

**test_dungeon_puzzles_integrated** (rc=1, 2 s)
```
  [FAIL] Correct first flagstone advances harmonic progress (1/4) with explicit G-33 visual glyph cue
  [FAIL] Wrong acoustic flagstone resets sequence to 0/4, emits warning rumble & G-33 visual reset cue :: { "ok": true, "slot_id": 0, "stone_id": "MID_CHIME", "matched": false, "reset_triggered": true, "visual_glyph": "◇ II", "visual_cue": "◇ II rings out of turn; the stones fall silent and the order starts again.", "sfx_cue": "spell_earth_cast", "progress_index": 0, "reset_count": 1, "solved": false, "newly_solved": false }
=== SUMMARY: 45 passed, 2 failed ===
```

**test_flagon_night_counts** (rc=1, 149 s)
```
  [FAIL] FN1 :: a night taken at the door: in the morning the market, her welcome done -- ["[@interact] Rest at the tavern", true, false, [false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"]]
  [FAIL] FN3 :: she speaks of the night, once, and knows him after a load -- [["Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect.", "Plenty for all this season.", "*Hums a little tune*", "Come in off the road. A sword, is it? Hang it by the door. Nobody draws steel under my roof but me, and I only draw ale."], "Friend. What now? *Fidgets*", "There you are again. The twelve crowns are where they were: on my slate."]
  [FAIL] FN2 :: the same after F9 and after Continue -- [[false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"], [false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"]]
  [FAIL] FN4 :: a bed elsewhere is a night, not her welcome -- [[], ["arrival", "welcome"], "Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect."]
FLAGON NIGHT COUNTS: FAIL (5 checks, 4 failed)
```

**test_db_boss_duels** (rc=1, 468 s)
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 32%", "barrow_king/guard:fell boss 21%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
```

**test_flagon_night_counts (changed copy: presses ValleyRest card)** (rc=1, 200 s)
```
  [FAIL] FN1 :: a night taken at the door: in the morning the market, her welcome done -- ["[@interact] Rest at the tavern", true, false, [false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"]]
  [FAIL] FN3 :: she speaks of the night, once, and knows him after a load -- [["Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect.", "Plenty for all this season.", "*Hums a little tune*", "Come in off the road. A sword, is it? Hang it by the door. Nobody draws steel under my roof but me, and I only draw ale."], "Friend. What now? *Fidgets*", "There you are again. The twelve crowns are where they were: on my slate."]
  [FAIL] FN2 :: the same after F9 and after Continue -- [[false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"], [false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"]]
  [FAIL] FN4 :: a bed elsewhere is a night, not her welcome -- [[], ["arrival", "welcome"], "Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect."]
FLAGON NIGHT COUNTS: FAIL (5 checks, 4 failed)
```

**test_flagon_night_counts (changed copy, prints the hour and the purse)** (rc=1, 204 s)
```
  [FAIL] FN1 :: a night taken at the door: in the morning the market, her welcome done -- ["[@interact] Rest at the tavern", true, false, [false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"]]
  [FAIL] FN3 :: she speaks of the night, once, and knows him after a load -- [["Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect.", "Plenty for all this season.", "*Hums a little tune*", "Come in off the road. A sword, is it? Hang it by the door. Nobody draws steel under my roof but me, and I only draw ale."], "Friend. What now? *Fidgets*", "There you are again. The twelve crowns are where they were: on my slate."]
  [FAIL] FN2 :: the same after F9 and after Continue -- [[false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"], [false, "welcome", ["arrival"], [], "A Cup at the Sunken Flagon"]]
  [FAIL] FN4 :: a bed elsewhere is a night, not her welcome -- [[], ["arrival", "welcome"], "Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect."]
FLAGON NIGHT COUNTS: FAIL (5 checks, 4 failed)
```

**test_flagon_night_counts (changed copy, sits until night, then takes the room)** (rc=1, 193 s)
```
  [FAIL] FN4 :: a bed elsewhere is a night, not her welcome -- [[], ["arrival", "welcome"], "Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect."]
FLAGON NIGHT COUNTS: FAIL (5 checks, 1 failed)
```

**test_road_life_journey** (rc=1, 368 s)
```
FAIL RJ5 no body appeared in plain view near the player  [popped 1, deferred 2]
```

