# Result 1230_sp-whole_gt5 (partial, 19:24 UTC, by GT5; 1 of 37)
- SP's part 1 of 6 (INBOX_GT5, 18:05 UTC): the whole measure's key suites on the named sha. Requests and batch 11 go before it.
- branch: claude/lead-r29-build @ e7710a3ffb (d972e8f90c with baked caches); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_mouths_walked | **red** (exit -9) | 196 | 4.7 | 0 | 0 |

Still to come: test_sk_magic_core, test_life_thief_country, test_trade_met, test_z_long_play, test_enlist_journey, test_war_brought, test_town_trade_rooms, test_n_mixed_week_e2e, test_controls_remap_journey, test_life_wanted, test_town_council_hall, test_small_crown, test_dg_bot_e2e, test_errands_walked, test_life_dungeon_defeat, test_n_time_e2e, test_plot_expose, test_sk_magic_places, test_take_over_lord, test_two_journeys, test_w_haggle_live, test_we_camp_journey, test_horse_river_country, test_life_captive, test_n_land_e2e, test_vault_journey, test_dg_works_e2e, test_life_sentence, test_n_share_e2e, test_sk_magic_foes, test_w_craft_live, test_war_is_named, test_life_bond, test_ws9_census_valley, test_db_history, test_w_brew_pays

### test_mouths_walked: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Bramunstead" at (520, -120): timber, green round timber_yard, 24 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Halarven" at (-560, 200): stone, street round shrine_close, 22 buildings, clanfolk, karst
region settlement hamlet_3 "Osemar" at (-280, -580): fish, strand round well_square, 7 buildings, hearthfolk, fen
--- seed 2, the country of number 2, 12 mouths
ValleyWorld arrival: Actor1001 held at (-841.66, 52.89, -202.31) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-841.66, 52.89, -202.31) after 1.8 s
ValleyWorld arrival: Actor1001 held at (-845.50, 53.30, -202.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-845.50, 53.30, -202.00) after 1.4 s
     haunted_manor entrance_site_1: walked; longest held up 0.10 s
ValleyWorld arrival: Actor1001 held at (861.40, 65.74, -159.47) until the ground there is live
```

## Notes
- test_mouths_walked: stopped by me after 37 s at 18:45 UTC to make room for the owner's build (1230_183800_preview-first); no verdict, it runs again from the start.
