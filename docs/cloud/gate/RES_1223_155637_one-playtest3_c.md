# Result 1223_155637_one-playtest3_c (final)
- branch: claude/pc-playtest3 (asked at 5ab9c11b); run on a95f9e4d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_story_play_wild | - | PASS | 1117 | 4.7 | 0 | 122 | a95f9e4d |

## Rows of the session before (23 and 24 Dec)
- branch: claude/pc-playtest3 @ c6f5dee3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 36 pass, 3 red; SCRIPT ERROR 0

**The lead's share for GT4 (INBOX 13:22 ET): core rows 306 (test_wild_scenic_reach) to 343 (test_z_stations_purse) on claude/pc-playtest3 c6f5dee3.** Counted as in the list of b39e1a4d (457 rows, the five static checks first), where test_sk_might is 229. In the list of c6f5dee3 every row stands one lower (test_town_at_peace is new), so whoever counts there: GT4 has 307 to 344.

From 18:55 UTC on the rows run on **5ab9c11b**, the frozen playtest tree (lead, 13:47 ET); those before stay on c6f5dee3. Every row says its commit.

**test_rumours_journey, RJ7: RED on claude/one 818bd4e47 too, word for word; an old red of the trunk, not the playtest tree's.** 11 of 12 on 5ab9c11b, twice alike (the repeat had other suites beside; it is no timing). The signpost the test reads names two roads (deepwood_glade_trail, south_watchtower_switchback) where the row wants three; everything around it works. Either the row's 3 is out of date, or a road has moved more than 14 m from that post; I have not looked which.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_onward_data | - | PASS | 2 | 0.0 | 0 | - | c6f5dee3 |
| test_villain_roll | - | PASS | 35 | 2.2 | 0 | - | c6f5dee3 |
| test_wild_scenic_reach | - | PASS | 307 | 3.5 | 0 | 122 | c6f5dee3 |
| test_z_e_rule | - | PASS | 234 | 3.2 | 0 | 122 | c6f5dee3 |
| test_villains_journey | - | PASS | 289 | 3.3 | 0 | 122 | c6f5dee3 |
| test_story_fight_fall | - | PASS | 30 | 2.2 | 0 | - | c6f5dee3 |
| test_story_lines | - | PASS | 2 | 0.0 | 0 | - | c6f5dee3 |
| test_story_theme_words | - | PASS | 2 | 0.0 | 0 | - | c6f5dee3 |
| test_town_matters | - | PASS | 34 | 2.0 | 0 | - | c6f5dee3 |
| test_onward_journey | - | PASS | 572 | 3.7 | 0 | 122 | c6f5dee3 |
| test_valley_matters | - | PASS | 172 | 3.8 | 0 | 122 | c6f5dee3 |
| test_valley_matters_2 | - | PASS | 125 | 3.3 | 0 | 122 | c6f5dee3 |
| test_story_engine | - | PASS | 34 | 2.2 | 0 | - | c6f5dee3 |
| test_story_fight | - | PASS | 91 | 3.1 | 0 | 122 | c6f5dee3 |
| test_onward_villages | - | PASS | 465 | 3.6 | 0 | 122 | c6f5dee3 |
| test_story_hours | - | PASS | 36 | 2.2 | 0 | - | c6f5dee3 |
| test_story_claim | - | PASS | 45 | 2.2 | 0 | - | c6f5dee3 |
| test_stories_journey | - | PASS | 191 | 3.3 | 0 | 122 | c6f5dee3 |
| test_story_play_past | - | PASS | 304 | 3.5 | 0 | 122 | c6f5dee3 |
| test_story_bots | - | PASS | 544 | 2.2 | 0 | - | c6f5dee3 |
| test_wayside_model | - | PASS | 2 | 0.0 | 0 | - | 5ab9c11b |
| test_story_anchor_reach | - | PASS | 907 | 3.1 | 0 | 122 | c6f5dee3 |
| test_rumours_model | - | PASS | 2 | 0.0 | 0 | - | 5ab9c11b |
| test_story_play_crown | - | PASS | 688 | 4.7 | 0 | 122 | c6f5dee3 |
| test_wayside_journey | - | PASS | 446 | 3.3 | 0 | 122 | 5ab9c11b |
| test_rumours_journey | - | RED (exit 1) | 219 | 3.3 | 0 | 122 | 5ab9c11b |
| test_map_stall | - | PASS | 173 | 3.3 | 0 | 122 | 5ab9c11b |
| test_z_first_hour | - | PASS | 187 | 3.2 | 0 | 122 | 5ab9c11b |
| test_z_audit2 | - | PASS | 261 | 4.3 | 0 | 366 | 5ab9c11b |
| rumours_journey_again | - | RED (exit 1) | 210 | 3.4 | 0 | 122 | 5ab9c11b |
| rumours_journey_on_one_818bd4e4 | - | RED (exit 1) | 200 | 3.3 | 0 | 122 | 818bd4e4 |
| test_z_one_on_the_way | - | PASS | 129 | 3.6 | 0 | 122 | 5ab9c11b |
| test_z_belorgard_fit | - | PASS | 858 | 3.3 | 0 | 122 | 5ab9c11b |
| test_z_leftovers | - | PASS | 81 | 3.4 | 0 | 122 | 5ab9c11b |
| test_z_stations_purse | - | PASS | 74 | 3.3 | 0 | 122 | 5ab9c11b |
| test_story_play_war | - | PASS | 900 | 4.9 | 0 | 122 | 5ab9c11b |
| test_story_play_below | - | PASS | 494 | 5.0 | 0 | 122 | 5ab9c11b |
| test_story_play_guilds | - | PASS | 543 | 4.6 | 0 | 122 | 5ab9c11b |
| test_story_play_faith | - | PASS | 619 | 4.9 | 0 | 122 | 5ab9c11b |

test_rumours_journey, the failing lines:
```
FAIL RJ7 reading the signpost puts its roads and their places on the map  [[@interact] Read the signpost | posts 2 | roads ["deepwood_glade_trail", "south_watchtower_switchback"] | marks 3]
RUMOURS JOURNEY: 11/12 passed
```

rumours_journey_again, the failing lines:
```
FAIL RJ7 reading the signpost puts its roads and their places on the map  [[@interact] Read the signpost | posts 2 | roads ["deepwood_glade_trail", "south_watchtower_switchback"] | marks 3]
RUMOURS JOURNEY: 11/12 passed
```

rumours_journey_on_one_818bd4e4, the failing lines:
```
FAIL RJ7 reading the signpost puts its roads and their places on the map  [[@interact] Read the signpost | posts 2 | roads ["deepwood_glade_trail", "south_watchtower_switchback"] | marks 3]
RUMOURS JOURNEY: 11/12 passed
```

