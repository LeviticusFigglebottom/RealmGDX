# Result 1225_073853_worldgen_gt3 (part, 2 to come, 07:55 UTC, by GT3)
- branch: claude/prod-worldgen-kept-nine @ 83d5fa033; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_dungeon_roster, test_wild_country_nests.** Whoever takes one of these: name it in your RES file, and it leaves this list.

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_kept | **killed (memory?)** | 739 | 4.6 | 1 |
| test_db_mouths | PASS | 275 | 3.1 | 2 |
| test_every_script_loads | PASS | 178 | 3.0 | 2 |
| test_region_lay | PASS | 150 | 3.0 | 2 |
| test_region_plan | PASS | 117 | 2.9 | 2 |

test_country_kept:
```
ok   travelled, seed 1, saved by today's game and opened again: no body has come where he was: ["wp:hermit_cottage", "wp:windmill", "wp:witch_hut", "wp:gallows_hill", "wp:fairy_ring", "wp:battlefield", "wc:hunting_lodge:225_-474", "wc:hanging_tree:-384_-328"] []
ok   travelled, seed 1, saved by today's game and opened again: comp_alden is with him
ok   travelled, seed 1, saved by today's game and opened again: what he laid down lies where he laid it []
ok   travelled, seed 1, saved by today's game and opened again: wp:hermit_cottage is still emptied
ok   travelled, seed 1, saved by today's game and opened again: the country's 3 dungeons are what they were, begun: site_1; other: {  }
ok   travelled, seed 1, saved by today's game and opened again: he, his horse and what he dropped stand on the ground { "hero": 0.0, "horse": 0.0, "heap ground.1": -0.13, "heap ground.2": 0.04, "heap ground.3": 0.01, "heap ground.4": 0.0, "heap ground.5": -0.14, "heap ground.6": 0.05 }
ok   travelled, seed 1, saved by today's game and opened again: and he and she have a way to go []
ok   travelled, seed 1, saved by today's game and opened again: its plan and its places are written down (41 and 13 KB)
ok   travelled, seed 1, saved by today's game and opened again: saves
region settlement hamlet_1 "Bramunstead" at (520, -120): timber, green round timber_yard, 23 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Halarven" at (-560, 200): stone, street round shrine_close, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Osemar" at (-280, -580): fish, strand round well_square, 7 buildings, hearthfolk, fen
```
