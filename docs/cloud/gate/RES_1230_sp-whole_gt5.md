# Result 1230_sp-whole_gt5 (partial, 22:04 UTC, by GT5; 14 of 38)
- SP's part 1 of 6 (INBOX_GT5, 18:05 UTC): the whole measure's key suites on the named sha. Requests and batch 11 go before it.
- branch: claude/lead-r29-build @ e7710a3ffb (d972e8f90c with baked caches); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sk_magic_core | PASS | 377 | 5.2 | 0 | 0 |
| test_life_thief_country | **red** (exit 1) | 1093 | 5.2 | 0 | 0 |
| test_mouths_walked | **red** (exit 1) | 555 | 5.5 | 0 | 1 |
| test_trade_met | PASS | 181 | 4.6 | 0 | 1 |
| test_z_long_play | **red** (exit 1) | 1055 | 4.8 | 0 | 0 |
| test_enlist_journey | PASS | 1644 | 5.2 | 0 | 1 |
| test_war_brought | PASS | 628 | 4.9 | 0 | 0 |
| test_town_trade_rooms | PASS | 208 | 4.8 | 0 | 0 |
| test_n_mixed_week_e2e | PASS | 1760 | 5.0 | 0 | 1 |
| test_controls_remap_journey | PASS | 125 | 4.6 | 0 | 0 |
| test_life_wanted | PASS | 203 | 4.5 | 0 | 1 |
| test_town_council_hall | PASS | 219 | 4.6 | 0 | 0 |
| test_small_crown | PASS | 653 | 4.8 | 0 | 0 |
| test_dg_bot_e2e | PASS | 254 | 5.8 | 0 | 1 |

Still to come: test_z_long_play_on_86ae5988, test_errands_walked, test_life_dungeon_defeat, test_n_time_e2e, test_plot_expose, test_sk_magic_places, test_take_over_lord, test_two_journeys, test_w_haggle_live, test_we_camp_journey, test_horse_river_country, test_life_captive, test_n_land_e2e, test_vault_journey, test_dg_works_e2e, test_life_sentence, test_n_share_e2e, test_sk_magic_foes, test_w_craft_live, test_war_is_named, test_life_bond, test_ws9_census_valley, test_db_history, test_w_brew_pays


### test_life_thief_country: failing lines
```
FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Deara Kinbeg of the watch: \"Who\'s that?\"", "The watchman stops and lowers his lantern. He never saw your face.", "White fog lies over the witchwood ahead.", "Behind you a door is barred, and a voice says: \"Mind the wood at night. Wha]
FAIL TH8 the bounty has worn off; whom he robbed has not forgotten  [{ "": 32 }]
LIFE THIEF COUNTRY: 2 FAILED
```

### test_mouths_walked: failing lines
```
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_3: in: 2.25 m short of point 2 of 3, at (-823.5, 35.8, 300.0); before him: nothing; ground ahead: -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
MOUTHS WALKED: FAILED (4 checks, 3 failed)
```

### test_z_long_play: failing lines
```
FAIL LP4 the P soak's bands hold over 30 days (14 bands)  [["S16"]]
```

## Notes
- test_mouths_walked: stopped by me after 37 s at 18:45 UTC to make room for the owner's build (1230_183800_preview-first); no verdict, it runs again from the start.
- test_mouths_walked was stopped or killed for memory four times by 19:24 UTC, each time by my own work beside it (preview, dungeon walks, probes). No verdict; it runs again.
- **test_life_thief_country: TH7 and TH8 are OLD,** the same words on 86ae59887d (RES_1229_222413_lead-core_gt7, and others since), red in every run seen; TH6 is green here. Not run again.
- **test_mouths_walked: OLD, but a fault of the GAME that still stands:** at cave_mouth entrance_site_3 (seed 2) he stops 2.25 m short, at (-823.5, 35.8, 300.0), with nothing before him; the other 11 mouths are walked in and out. The same mouth and place on 86ae59887d (RES_1229_222413_lead-core_gt8), and he was held there on 9ea60e94 already (RES_1225_182733_z-b10-gate_gt6), though he then went on. Not run again.
- **test_z_long_play LP4, band S16: known, but GROWING.** Static memory late in the 30 days: 1,607 KB a day here (2,881.4 to 2,903.3 MB), 128 allowed. Earlier on the hub: 362 and 777 KB a day, the latter with 1,563 MB in all. The other 13 bands and 10 rows are green. It is no matter of a full machine; one run on 86ae59887d is put at the end of the list, to see how much of it came with this round.
