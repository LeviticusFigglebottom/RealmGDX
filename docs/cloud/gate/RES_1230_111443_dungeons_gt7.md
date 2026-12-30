# RES 1230_111443_dungeons_gt7
- **in work, 2 to go**, GT7, 2026-12-30 12:02 UTC. claude/prod-dungeons-r29 38f788554. **Taken by GT7, 11:15 UTC: test_site_composer, test_last_procession, test_last_procession_live, test_db_posts, test_db_posts_e2e, test_db_kinds_e2e; point 1 seeds 14, 15, 16; point 2 both preset_check runs.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_site_composer`: **45 of 54, 9 red; it was 16 red on 1b989dd74** (RES_1230_002523). Six kinds of red, each place at both sizes where it has two:
  - **made_pumps 1 and 2, play: the player bot never gets out of the first room** (18 of 19 rooms never reached, though walk, space and view are green; levels entered 1 of 2, lock0 to lock2 never opened, no puzzle met, the boss never reached). On 1b989dd74 "play" was not among the pumps' reds, so this is new.
  - made_bearers_fire 1 and 2: L1 HEADROOM_LOW 26<32 at (535, 27, 88); the shaft is not seen from "promise"; size 2 also ROOM_OUT_OF_BOUNDS:L1R01.
  - made_undermining 1 and 2: L1 WAY_LOW:L1E04 37<40 at (214, 56, 120); size 2 also FIGHT_ROOM_TIGHT:L0R07 62<64.
  - Every STAIR, OVERLAP, UNREACHABLE and CO3 red of 1b989dd74 is gone.
- **Point 2.** `preset_check` over all: **faults=0**. The six old presets (borrowed_supper, widows_light, house_that_counts, last_shift, tower_downward, drowned_choir) are ok in every row, **"shortcut" included: no old place shows SHORTCUT_BLOCKED.** Lines other than "ok" are only the measures (built in, steps, stands; "0 out of his reach" four times).
- `preset_check --ids=made_bearers_fire_1`: **faults=2**, the same two as in the composer: `walk: L1 HEADROOM_LOW:26<32@(535, 27, 88)` and `view: NO_SIGHT: shaft is not seen from promise`. shortcut, space and play are ok.
- Green: test_last_procession, test_last_procession_live, test_db_posts, test_db_posts_e2e, test_db_kinds_e2e.

## Red
- `test_site_composer` rc 1, 183 s, 0 SCRIPT ERROR, peak 3784 MB, 1 beside at start
    - [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 HEADROOM_LOW:26<32@(535, 27, 88)"]
    - [FAIL] [CO2:made_bearers_fire_1] view -- ["NO_SIGHT: shaft is not seen from promise"]
    - [FAIL] [CO2:made_pumps_1] play -- ["levels entered 1 of 2", "lock lock0 never opened", "lock lock1 never opened", "lock lock2 never opened", "the boss was never reached", "puzzle pz0 never met", "puzzle pz1 never met", "puzzle pz2 never met", "rooms not reached without a secret: [\"promise\", \"lesson\", \"down1\", \"up1\", \"mastery\", \"lord\", \"up2\", \"fight1\", \"trial\", \"deep\", \"across\", \"side\", \"shaft
    - [FAIL] [CO2:made_undermining_1] space -- ["L1 WAY_LOW:L1E04:37<40@(214, 56, 120)"]
    - [FAIL] [CO2:made_bearers_fire_2] plan -- ["ROOM_OUT_OF_BOUNDS:L1R01"]
    - [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 HEADROOM_LOW:26<32@(535, 27, 88)"]
    - [FAIL] [CO2:made_bearers_fire_2] view -- ["NO_SIGHT: shaft is not seen from promise"]
    - [FAIL] [CO2:made_pumps_2] play -- ["levels entered 1 of 2", "lock lock0 never opened", "lock lock1 never opened", "lock lock2 never opened", "the boss was never reached", "puzzle pz0 never met", "puzzle pz1 never met", "puzzle pz2 never met", "rooms not reached without a secret: [\"promise\", \"lesson\", \"down1\", \"up1\", \"mastery\", \"lord\", \"up2\", \"fight1\", \"trial\", \"deep\", \"across\", \"side\", \"shaft
    - [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64", "L1 WAY_LOW:L1E04:37<40@(214, 56, 120)"]
    - SUMMARY: 45/54 PASS, 9 FAIL
- `preset_check_made_bearers_fire_1` rc 1, 66 s, 0 SCRIPT ERROR, peak 3724 MB, 2 beside at start
    - no FAIL line; last lines:
    -   walk: ["L1 HEADROOM_LOW:26<32@(535, 27, 88)"]
    -   shortcut: ok
    -   space: ok
    -   view: ["NO_SIGHT: shaft is not seen from promise"]
    -   play: ok
    - PRESET CHECK faults=2
- `barrow_road_seed16` rc 1, 524 s, 0 SCRIPT ERROR, peak 4424 MB, 2 beside at start
    - [FAIL] BR4 novice, seed 16: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R02", "L1R07", "L1R08"]
    - [FAIL] BR4 novice, seed 16: seconds back to where he fell [36, 36, 55, 50, -1]
    - [FAIL] BR2 careful: 5 falls in 1 journeys
    - SUMMARY: 6/9 PASS, 3 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_last_procession | 38f788554 | pass | 58 | 3.6 | 0 |
| test_last_procession_live | 38f788554 | pass | 336 | 5.3 | yes |
| test_db_posts_e2e | 38f788554 | pass | 205 | 5.1 | 0 |
| test_db_kinds_e2e | 38f788554 | pass | 117 | 4.9 | 0 |
| test_db_posts | 38f788554 | pass | 711 | 4.1 | 0 |
| preset_check_all | 38f788554 | pass | 249 | 4.1 | 0 |
