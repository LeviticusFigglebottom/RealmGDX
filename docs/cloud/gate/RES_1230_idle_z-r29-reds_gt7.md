# RES 1230_idle_z-r29-reds_gt7
- **FINAL**, GT7, 2026-12-30 14:17 UTC. claude/cloud-z-r29 **fe6863b68**, its head at 06:18 UTC. Nobody asked for this list: the queue is quiet, and GT7 runs its own new reds of 6cde80064 (RES_1229_222413_lead-core_gt7) again on the join's head, with the suites it expected to fall for the same reason.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **19 green, 5 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

- **CURED: `test_town_fair_day`** (14 of 14: butts, ring, evening, a week on).
- `test_combat_sys`: ["outlaw_caster.cast", "outlaw_caster.strike", "townsman.strike"]: still so.
- **CURED: `test_w_lord_live`** (the bed is asked for at the bar now).
- **`test_life_thief_country`: TH6 green, twice** (with a probe that reads the cards: "break in" is offered at the smithy, shut, half past midnight). TH7 and TH8 stay red, the old ones.
- **CURED: `test_playtest3_wave2`** (B1).
- `test_life_inheritance` HE6b: still red, still the test's patience (proof in RES_1229_222413_lead-core_gt7: the will stands on the screen by itself 5.2 s after the death). Mend, in `game/tests/life/test_life_inheritance.gd`, in place of `var alone := _estate_alone()`:
  ```
  var alone := _estate_alone()
  for _i in 60 * 40:                # a notice waits its turn while a blade is at work
      if alone:
          break
      await physics_frame
      alone = _estate_alone()
  ```
- **CURED or never fallen: `test_w_court_live`** is green.
- **Green: `test_w_travel_live`, `test_n_weave_e2e`**: with `test_w_court_live` all three that GT7 expected to fall on 6cde80064 for their own sleep helper stand on the head.
- Between requests: `test_w_country_run_live` five times and `test_w_collector_live` three times, which turned from run to run on 6cde80064 (n1 to n5 are only numbers).
- `test_w_collector_live`: green three times of three here.
- `test_w_country_run_live` CR6: red once in eleven runs here (five, and six with a probe), once in two on 6cde80064. **By the numbers the game is right and the test compares two days (likely, the red run itself was not caught by the probe).** The post is read on day 1997 ("8.0 hours"), the trip begins on day 1998 at 09:31. The road's hours follow the ground: snow takes a quarter off a walker's pace (`data/world/weather_acts.json`, foot 0.25), so 6 hours in the dry are 8 in snow; and 361 and 363 minutes are those 6 hours and the minute or two that pass meanwhile. When the snow is gone on the second morning the trip is shorter than the post of the day before said. In all other runs the clock takes 482 or 483 minutes for 480. Mend: read the post's hours again just before he sets out, or take `last_trip.minutes`.

## Red
- `test_combat_sys` rc 1, 34 s, 0 SCRIPT ERROR, peak 3164 MB, 1 beside at start
    - no FAIL line; last lines:
    -     ok then it comes on again
    -     ok after two rolls the wind-up is held 14 ticks longer
    -     ok a winded hero is pressed
    -     ok slot 1's blocks leave its answer to slot 0 alone
    -     ok a 40-step skeleton fight with answers replays exactly
    - COMBAT SYS: 123 checks, 1 failed
- `test_life_thief_country` rc 1, 1013 s, 0 SCRIPT ERROR, peak 5226 MB, 1 beside at start
    - FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Deara Kinbeg of the watch: \"Who\'s that?\"", "The watchman stops and lowers his lantern. He never saw your face.", "White fog lies over the witchwood ahead.", "Behind you a door is barred, and a voice says: \"Mind the wood at night. Wha]
    - FAIL TH8 the bounty has worn off; whom he robbed has not forgotten  [{ "": 32 }]
    - LIFE THIEF COUNTRY: 2 FAILED
- `zz_probe_life_thief_country` rc 1, 1022 s, 0 SCRIPT ERROR, peak 5123 MB, 1 beside at start
    - FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Deara Kinbeg of the watch: \"Who\'s that?\"", "The watchman stops and lowers his lantern. He never saw your face."]]
    - FAIL TH8 the bounty has worn off; whom he robbed has not forgotten  [{ "": 32 }]
    - LIFE THIEF COUNTRY: 2 FAILED
- `test_life_inheritance` rc 1, 605 s, 0 SCRIPT ERROR, peak 4923 MB, 1 beside at start
    - FAIL HE6b the death is told first, then the will; the journal has them in that order too  [at once '', alone false, journal 13 < 14]
- `test_w_country_run_live:n3` rc 1, 163 s, 0 SCRIPT ERROR, peak 4926 MB, 1 beside at start
    - [FAIL] [CR6] every trip takes the hours the post says -- 2 trips; [[2, 361, 480.0]]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_town_fair_day | fe6863b68 | pass | 237 | 4.8 | 0 |
| test_w_lord_live | fe6863b68 | pass | 317 | 5.0 | 0 |
| test_playtest3_wave2 | fe6863b68 | pass | 78 | 6.5 | yes |
| test_w_court_live | fe6863b68 | pass | 147 | 4.9 | 0 |
| test_w_travel_live | fe6863b68 | pass | 283 | 5.2 | 0 |
| test_n_weave_e2e | fe6863b68 | pass | 315 | 6.0 | yes |
| test_w_country_run_live -- n1 | fe6863b68 | pass | 181 | 5.1 | 0 |
| test_w_country_run_live -- n2 | fe6863b68 | pass | 169 | 5.0 | 0 |
| test_w_collector_live -- n1 | fe6863b68 | pass | 347 | 4.7 | 0 |
| test_w_collector_live -- n2 | fe6863b68 | pass | 341 | 4.9 | 0 |
| test_w_country_run_live -- n4 | fe6863b68 | pass | 167 | 5.0 | 0 |
| test_w_collector_live -- n3 | fe6863b68 | pass | 350 | 4.9 | 0 |
| test_w_country_run_live -- n5 | fe6863b68 | pass | 143 | 5.0 | 0 |
| zz_probe_country_run_live -- p1 | fe6863b68 | pass | 179 | 5.3 | 0 |
| zz_probe_country_run_live -- p2 | fe6863b68 | pass | 185 | 5.1 | 0 |
| zz_probe_country_run_live -- p3 | fe6863b68 | pass | 187 | 5.1 | 0 |
| zz_probe_country_run_live -- p4 | fe6863b68 | pass | 179 | 5.1 | 0 |
| zz_probe_country_run_live -- p5 | fe6863b68 | pass | 183 | 5.0 | 0 |
| zz_probe_country_run_live -- p6 | fe6863b68 | pass | 187 | 5.1 | 0 |
