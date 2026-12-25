# Lane S sample: 200 site dungeons

Generated (2026-12-22, `claude/cloud-s-blueprints`, after the refit to the PC generator sizes) by `game/world/dungeons/tools/s_sampler.gd -- --n 200 --walk 60` (default `dungeon.*` knobs; kinds in turn, tiers 1-6, eight biomes). 194580 ms.

## Faults: 0

## Variety

| kind | dungeons | rooms | purposes used | blueprints used |
|---|---|---|---|---|
| barrow | 16 | 409 | 56 | 59 |
| catacomb | 16 | 483 | 39 | 43 |
| cave | 16 | 446 | 36 | 47 |
| delve_hold | 16 | 442 | 54 | 63 |
| flooded_depth | 16 | 437 | 55 | 59 |
| lair | 15 | 255 | 32 | 34 |
| lava_depth | 15 | 397 | 41 | 49 |
| mine | 15 | 423 | 51 | 56 |
| ruin_hideout | 15 | 475 | 42 | 56 |
| sewer | 15 | 413 | 49 | 56 |
| spire | 15 | 419 | 18 | 30 |
| sunken_temple | 15 | 392 | 39 | 47 |
| warren | 15 | 441 | 50 | 60 |

- One-line stories: 183 different over 200 dungeons.
- Blueprints used: 225 of 249 in the library; rooms by fit: { &"ok": 122, &"under": 5295, &"over": 15, &"none": 0 } (`under`: the generated room is smaller than the blueprint's smallest size, see item 3).
- Repeats: 263 of 5427 neighbouring room pairs share blueprint and variant (crossings left out).
- Programme pairs: near held 659/805, far held 117/140.
- Secrets: 406; puzzles: 494, by family { "star_dials": 29, "water_channels": 46, "brazier_ring": 32, "many_way_lock": 59, "lever_bank": 49, "history_seal": 31, "pressure_plates": 34, "ancestor_bones": 12, "mirror_beam": 47, "sluice_pools": 38, "statue_push": 44, "counterweight_scales": 44, "bell_chime": 29 }.
- Pacing beats missing: {  } (of 200 dungeons).
- Danger along the spine falls from the first half to the second in 37 dungeons (reported, not a fault: a guarded gate is a fair start).
- Walk lint on level 0 of the first 60: 60 clean.
- Most used blueprints: mine_drift_junction 203, catacomb_niche_crossing 131, shared_dead_end_cache 130, shared_stair_hall 130, cave_grotto 124, mine_ore_cache 115, sewer_junction 95, shared_treasury 92.
