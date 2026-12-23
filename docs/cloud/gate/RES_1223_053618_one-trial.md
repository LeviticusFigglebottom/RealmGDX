# Result 1223_053618_one-trial (part, 25 to come, by GT6)
- branch: claude/pc-one-trial @ 6578bc11; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **10 pass, 2 red, 25 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_leaving_asks, test_barrow_end, test_two_journeys, test_barrow_no_standstill --fixed-fps 60, test_ws8b_valley_barrow, test_barrow_mouth

Names that are not on the branch, and what was run for them: test_released_formats = test_save_released_formats; test_flagon_night = test_flagon_night_counts; test_realm_travel = test_wave9_realm_travel; **test_wide_bodies is not on this branch (claude/prod-wide-bodies is not merged)**: on that branch it is green (1223_045124). op_lint runs alone and inside data_tools.
test_life_journey does not exist either (life_journey.gd is a helper): test_town_life_journey and test_road_life_journey run in its place.
op_lint, overhaul (report only: rig_scale and road_vignettes PASS; gear_clearance, ground_confetti, perf_budget and ui_layout say NEEDS_PC, so no verdict on them) and caches (rebaked bytes equal the shipped ones) are green.
Reds run on ad69750d too: RES_1223_053618_one-trial_base.md.
**Two reds with one cause, read in the code: the join turned the playtest's `[E]` words into the one tree's `[@interact]` token, and two tests still compare the old way. The words themselves are right.**
- test_barrow_mouth BM1: line 96 wants `"[E] " + ...`, the tree gives `[@interact] Go down into Hollowbone Barrow` at the same six places.
- test_ws8b_valley_barrow L0 (green on ad69750d): line 91 compares `hud.prompt_text()`, where the token is already shown as `[E] Climb back up`, with the raw `LivingValley.WAY_OUT_WORDS` = `[@interact] Climb back up`. `HUD` text and constant need the same form.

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

**test_ws8b_valley_barrow** (rc=1, 88 s)
```
  [FAIL] [L0] A prompt from above ground does not follow him into the barrow: at its foot the word is the way out -- prompt '[E] Climb back up'
```

**test_barrow_mouth** (rc=1, 172 s)
```
  [FAIL] BM1 its words from before the arch to the foot of the stair and nowhere else ["5.5 m: \'[@interact] Go down into Hollowbone Barrow\'", "3.5 m: \'[@interact] Go down into Hollowbone Barrow\'", "1.0 m: \'[@interact] Go down into Hollowbone Barrow\'", "-1.0 m: \'[@interact] Go down into Hollowbone Barrow\'", "-3.0 m: \'[@interact] Go down into Hollowbone Barrow\'", "-4.5 m: \'[@interact] Go down into Hollowbone Barrow\'"]
SUMMARY test_barrow_mouth: 4 passed, 1 failed
```

