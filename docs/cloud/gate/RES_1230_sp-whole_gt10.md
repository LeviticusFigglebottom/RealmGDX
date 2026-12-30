# Result 1230_sp-whole_gt10 (part, 1 to come, by GT10)
- branch: claude/lead-r29-build @ e7710a3f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **32 suites green, 3 red at the first run, 1 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 9

**Taken by GT10, 18:02 UTC, whole: SP's part 5 of 6** (inbox, 18:05 UTC), 36 suites on claude/lead-r29-build e7710a3ffb (d972e8f90c with baked caches), in SP's order, each once; a red once more. Requests go before it. None of the 36 was found green on d972e8f90c on the hub, so all run.

**Reds, for the ledger**
- **test_siege_own_town, two FALL rows, OLD** (Z's list of known reds before round two); the same to the letter in both runs: the town was stormed after 576 hours and did not fall, so "a week under its new lord" has no new lord.
- **test_sk_magic_knobs_live KL3, OLD, the TEST's** (GT5, 25 December: line 97 compares the refusal with the key `NO_MAGIC`; the game says "no magic here", as it should). KL2 red once, green the second time: the writing took 29 minutes on the sky where the row wants 29.5 to 45, a matter of rounding.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_rig [--fixed-fps 60] | e7710a3f | pass | 56 | 3.2 | 0 |
| test_hungry_night | e7710a3f | pass | 388 | 5.1 | 0 |
| test_siege_own_town | e7710a3f | **FAIL** rc=1 | 552 | 5.0 | 0 |
| test_we_fire_journey | e7710a3f | pass | 229 | 4.8 | 0 |
| test_sk_magic_knobs_live | e7710a3f | **FAIL** rc=1 | 195 | 4.8 | 0 |
| test_release_dev_gate | e7710a3f | pass | 185 | 5.0 | 0 |
| test_n_home_inside_e2e [--fixed-fps 60] | e7710a3f | pass | 299 | 5.3 | 0 |
| test_n_angling_e2e [--fixed-fps 60] | e7710a3f | pass | 223 | 5.2 | 0 |
| test_w_grain_run_live | e7710a3f | pass | 311 | 5.0 | 0 |
| test_life_friends | e7710a3f | pass | 237 | 4.7 | 0 |
| test_sk_magic_bodies | e7710a3f | pass | 257 | 5.3 | 0 |
| test_plot_crown | e7710a3f | pass | 309 | 5.0 | 0 |
| test_awareness_eye | e7710a3f | pass | 104 | 4.6 | 0 |
| test_enlist_field | e7710a3f | pass | 271 | 5.0 | 0 |
| test_journey_forecast | e7710a3f | pass | 180 | 6.8 | 0 |
| test_n_fast_road_e2e | e7710a3f | pass | 377 | 9.2 | 0 |
| test_place_worth | e7710a3f | pass | 191 | 5.0 | 0 |
| test_road_life_journey | e7710a3f | pass | 457 | 5.3 | 0 |
| test_stop_and_ask_toll | e7710a3f | pass | 221 | 4.9 | 0 |
| test_town_market_day | e7710a3f | pass | 197 | 4.8 | 0 |
| test_w_far_haggle_live | e7710a3f | pass | 136 | 4.8 | 0 |
| test_w_trade_felt | e7710a3f | pass | 291 | 4.8 | 0 |
| test_door_parking | e7710a3f | pass | 476 | 6.2 | 0 |
| test_cards_keep_their_word | e7710a3f | pass | 211 | 5.0 | 0 |
| test_n_horse_e2e [--fixed-fps 60] | e7710a3f | pass | 215 | 5.1 | 0 |
| test_story_play_war | e7710a3f | pass | 477 | 6.6 | 0 |
| test_crime_seen | e7710a3f | pass | 229 | 4.7 | 0 |
| test_life_betrayal | e7710a3f | pass | 883 | 5.0 | 0 |
| test_n_band_e2e | e7710a3f | pass | 343 | 4.7 | 0 |
| test_quickload_lets_go | e7710a3f | pass | 267 | 5.1 | 0 |
| test_town_penance | e7710a3f | pass | 215 | 4.9 | 0 |
| test_z_one_on_the_way | e7710a3f | pass | 150 | 4.7 | 0 |
| test_journey_rules_page | e7710a3f | pass | 165 | 4.8 | 0 |
| test_valley_town_voices | e7710a3f | **FAIL** rc=1 | 60 | 3.2 | 0 |
| test_config_live_people | e7710a3f | pass | 40 | 3.3 | 0 |
| test_siege_own_town (once more) | e7710a3f | **FAIL** rc=1 | 470 | 5.0 | 0 |
| test_sk_magic_knobs_live (once more) | e7710a3f | **FAIL** rc=1 | 195 | 4.8 | 0 |
| test_valley_town_voices (once more) | e7710a3f | **FAIL** rc=1 | 64 | 3.2 | 0 |

**test_siege_own_town** @ e7710a3f (rc=1, 552 s)
```
FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 576 hours, owner 360287970189639681)
FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 11 of 13 know, 11 think ill, opinions -140 -> -736, said ''; charges [], bounty 0, warrant {  })
```

**test_sk_magic_knobs_live** @ e7710a3f (rc=1, 195 s)
```
FAIL KL2 beside the teacher it is written, for ink and time  [met true book 1 coin 205 -> 199, 29 minutes, said 'Flame Palm is written. Ready it with Tab.']
FAIL KL3 where there is no magic nothing teaches it and nothing answers  [[] { "ok": false, "matter": false, "substance": "heat", "form": "touch", "display_name": "Pyre Palm", "site": "", "why": "no magic here" }]
sk_magic_knobs_live: 4 checks, 2 failed
```

**test_valley_town_voices** @ e7710a3f (rc=1, 60 s)
```
CHECK FAIL TV3 passers-by bark about the fire (4 of 4 barks in 6 hours) [["town.bark.fire.here", "Buckets! Quick!"], ["town.bark.fire.here", "Wet the roofs!"], ["town.bark.fire.here", "It\'s spreading!"], ["town.bark.fire.here", "Fire! Buckets!"]]
TEST valley_town_voices FAIL (18 checks, 1 failed)
```

**test_siege_own_town (once more)** @ e7710a3f (rc=1, 470 s)
```
FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 576 hours, owner 360287970189639681)
FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 11 of 13 know, 11 think ill, opinions -140 -> -736, said ''; charges [], bounty 0, warrant {  })
```

**test_sk_magic_knobs_live (once more)** @ e7710a3f (rc=1, 195 s)
```
FAIL KL3 where there is no magic nothing teaches it and nothing answers  [[] { "ok": false, "matter": false, "substance": "heat", "form": "touch", "display_name": "Pyre Palm", "site": "", "why": "no magic here" }]
sk_magic_knobs_live: 4 checks, 1 failed
```

**test_valley_town_voices (once more)** @ e7710a3f (rc=1, 64 s)
```
CHECK FAIL TV3 passers-by bark about the fire (4 of 4 barks in 6 hours) [["town.bark.fire.here", "Buckets! Quick!"], ["town.bark.fire.here", "Wet the roofs!"], ["town.bark.fire.here", "It\'s spreading!"], ["town.bark.fire.here", "Fire! Buckets!"]]
TEST valley_town_voices FAIL (18 checks, 1 failed)
```
