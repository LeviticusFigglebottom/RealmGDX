# Result 1223_155637_one-playtest3_c (part, 18:53 UTC)
- branch: claude/pc-playtest3 @ c6f5dee3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 20 pass, 1 red; SCRIPT ERROR 0

**The lead's share for GT4 (INBOX 13:22 ET): core rows 306 (test_wild_scenic_reach) to 343 (test_z_stations_purse) on claude/pc-playtest3 c6f5dee3.** Counted as in the list of b39e1a4d (457 rows, the five static checks first), where test_sk_might is 229. In the list of c6f5dee3 every row stands one lower (test_town_at_peace is new), so whoever counts there: GT4 has 307 to 344.

From 18:55 UTC on the rows run on **5ab9c11b**, the frozen playtest tree (lead, 13:47 ET); those before stay on c6f5dee3. Every row says its commit.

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
| test_story_play_war | - | RED (exit -9) | 715 | 4.7 | 0 | - | c6f5dee3 |

test_story_play_war, the failing lines:
```
  STEP 28 [d6 07:00 2283 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (the goal line says when: 'The War: Isolde of Fenilmere, the south road, after dark, in 3 days. The armies face each ') => HUD said '[@interact] Rest at the tavern'; clock +1440 min; The crier of Belorgard: the council of the Empire of Caeliabrook has passed 'Fund Town Watch' (4-0). The watch pays up t | goal 'The War:
  STEP 29 [d6 07:00 2290 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 170 -> 170; clock +0 min; The crier of Belorgard: the council of the Empire of Caeliabrook has passed 'Fund Town Watch' (4-0). | goal 'The War: Isolde of Fenilmere, the south road, after dark, in 2 days. The armies face each other…' | prompt '[@interact] Work at the forge'
```

To come: test_story_play_below, test_story_play_faith, test_story_play_guilds, test_story_play_wild, test_wayside_model, test_wayside_journey, test_rumours_model, test_rumours_journey, test_map_stall, test_z_belorgard_fit, test_z_first_hour, test_z_one_on_the_way, test_z_audit2, test_z_leftovers, test_z_stations_purse, test_story_anchor_reach, test_story_play_crown
