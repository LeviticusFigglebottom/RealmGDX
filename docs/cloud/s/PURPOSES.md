# Room purposes lane S adds (for the PC dungeons lane)

The plan's `Room.purpose` is unchanged (kinds.json ids; the plan digest stays). The furnish layer's purpose,
`SiteFurnish.level(plan, level)[room_id].purpose` (and `.use`, what the occupants made of it), is a superset: the
kinds.json ids plus the rows below. Dress by the furnish purpose to match the blueprints; every id has a name in
site_text.json or falls back to the id in words (`SiteFurnish.purpose_label`).

| kind | purposes beyond kinds.json |
|---|---|
| barrow | pyre_chamber, burial_chamber, antechamber |
| catacomb | priest_cell |
| cave | fungus_grotto, spring |
| mine | mine_head, smithy, winding_room, collapsed_face |
| ruin_hideout | kitchen, well_house |
| sunken_temple | cloister_walk, novice_dormitory, refectory, vestry, penitent_cell |
| delve_hold | armoury, feast_hall, kitchen, stores, well_room, smithy, cells |
| spire | guard_room, pantry |
| sewer | tool_store, keepers_bunkroom |
| warren | sentry_nook, crawl, dung_pit, wolf_kennel, war_drum_den |
| flooded_depth | causeway, overlook, boat_landing |
| lava_depth | fire_bridge, overlook, smelter, quench_cistern |
| lair | drinking_pool, rubbing_stone |

Shared blueprints' purposes: antechamber, armoury, barracks, bend, burnt_room, cache, cistern, collapsed_room, crossing, den, flooded_passage, gallery, gate_room, guard_post, infirmary, kitchen, latrine, lever_room, lore_room, mess_hall, nest_nook, pillar_hall, prison, puzzle_chamber, rest_room, secret_passage, shaft_bridge, shrine, stair_hall, store, trap_corridor, treasury, waymark_hall, well_room, workshop
