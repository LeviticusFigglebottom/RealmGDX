# Cloud DB: more kinds and sizes

Part "kinds" of lane DB (brief item 1). Twelve new site-dungeon kinds beside the thirteen of lane S, and size bands
from a one-chamber den to a deep delve of many levels, legible from outside. All theme data lives in
`data/themes/fantasy/dungeons/` (`kinds.json`, `site_text.json`, `entrances.json`, `moods.json`, `puzzles.json`,
`furnish_text.json`, `blueprints/<kind>.json`); core rules in `data/dungeons/site_rules.json` (`size_bands`); code in
`game/world/dungeons/db/` (`site_size.gd`, `site_entrance_kinds.gd`) with small hooks listed at the end.

## Sizes

| band | tiers | rooms | levels | a first visit | read from outside |
|---|---|---|---|---|---|
| den | 1 (a kind's `sizes.den` share of its tier-1 sites) | 2-3 (the mouth and one or two chambers) | 1, no stair, no lock, no secret | 3-8 min | narrower piece (width x0.85), no waymark |
| hold | 1-2 | 5-13 | 1-2 | 10-30 min | normal piece, one waymark cairn |
| delve | 3-4 | 16-40 | 3-4 | 30-90 min | width x1.06, two cairns |
| deep delve | 5-6 | 45-80 | 5-6 | 90-180 min | width x1.12, four cairns with lamps |

- Rules: `site_rules.json` `size_bands` (tiers, minutes, the den's own rule row and its layout: one short `den`-style
  trail, variant `chain`). A record may ask for a band (`size`), else the planner draws a den at tier 1 by the kind's
  share on its own SiteRng fork (`K_BAND`), so no other draw of a plan moves. The plan carries `size`.
- Dens: beast_nest 60%, oubliette 40%, insect_hive 35%, lair 35%, crypt / ice_cavern / fey_hollow / cult_shrine 30%,
  smugglers_cove 20%, cave 20% of their tier-1 sites. A den is lint clean (`DEN_TOO_BIG` if it is not).
- Live game: the region's default `dungeon.depth` [1, 3] draws tiers 1-3, so a New Journey shows dens, holds and
  delves; deep delves need `dungeon.depth` up to 5-6 (advanced knob).
- Words: `site_text.json` `sizes` (name and the mouth line per band), `size_line` (how kind and band join), and
  every kind's `a_name` ("an ice cavern"). At the mouth the prompt names the place by the dungeon's own title, and
  the reading under it (lane DB difficulty, `DelveDanger`) takes its size from the plan's band and its words from
  `SiteSize.mouth_line`: `[E] Go down into the Silent Halls of Eskby` / `Old bones scattered at the threshold: an ice
  cavern; a delve, three levels down: an hour and more; a stern test`. The entry room's banner carries `kind_label`
  ("An ice cavern, a delve") and the toast on the way in ends with it; the town's rumour says "an ice cavern, a delve".

Note: the entrance pieces (`SiteDungeonEntrance`) are not yet mounted at the region's mouths (those are RegionSites
prefabs); in the live world the size is read from the prompt and the way-in toast. See REACH.md.

## The twelve kinds

### Crypt and mausoleum (`crypt`)

*The house of a great family's dead: a bronze door, a processional way, and every generation in its own vault.*

- **History (why it was made)**: A great house's own dead, kept together under one roof generation after generation, the founder last and greatest. Origin story `crypt`; builders imperial, hearthfolk, clanfolk, wellfolk.
- **Shape**: style `axial`, variants one_flank 2, court_cairn 2.5, twin_passage 1.5, dog_leg 1, long_barrow 0.5; links `stair`; room half-extent [74, 82], pitch 232.
- **Programme**: entrance: mausoleum_door; hall: processional_way; room: house_vault, loculi_gallery, mourning_chapel, embalmers_room, effigy_hall; side: child_vault; reward: grave_goods_vault; key: sextons_lodge; lever: bronze_gate_winch; boss: founders_tomb; secret: sealed_heir_vault; stair_up: upper_vault_stair; stair_down: lower_vault_stair; set_piece: ancestor_court.
- **Dwellers**: house_dead 5, restless_dead 2, grave_robbers 2, cult 1.
- **Hazards**: traps spirit_ward 3, dart_wall 2, gas 1, pit 1; mechanics seal 4, portcullis 2, collapse_floor 1.
- **Rewards**: relic 4, lore 2, hoard 2. **Reasons**: family_curse 4, lost_heir 2, grave_robbers 2, wight_rising 1.
- **Sizes**: dens at tier 1 (30% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `mausoleum_door` (style `mausoleum`): A small temple of stone stands over the stair, its bronze doors green with age and the family's arms over the lintel.
- **Where it appears**: region POIs ruined_tower, haunted_manor, buried_city; other POIs crypt, mausoleum_row; origin stories crypt.
- **Blueprints**: 15 (`tools/dungeon_blueprints/authoring/crypt.py`), new props `crypt_effigy_tomb`, `crypt_loculi_wall`, `crypt_bronze_gate`, `crypt_mourning_statue`, `crypt_funeral_urn`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): ancestor_bones 5, history_seal 4, bell_chime 2, brazier_ring 2, many_way_lock 2, statue_push 2, pressure_plates 1.
- **Look wanted (PC)**: Pale marble and green bronze; a processional hall lined with mourner statues; loculi walls of carved slabs (some broken from inside); gilt effigy on a high tomb in a domed boss room; candle light only, cool violet-grey air.

### Dragon's roost (`dragon_roost`)

*A fire-scoured cavern high in the rock where a dragon sleeps on everything it ever took.*

- **History (why it was made)**: Fire: an old lava chamber high in a crag, claimed by a dragon who filled it with everything it ever took. Origin story `cave`; builders none (formed).
- **Shape**: style `den`, variants fork 2, branching 2, chain 1.5, hub 0 (a small hub level lost a room: the plan test caught it); two floors; links `drop`; room half-extent [86, 94], pitch 256; room_scale 0.6. Boss bodies: `bone_dragon`, `prism_drake`, `hearth_drake`; by biome `frost_wyrm`, `magma_wyrm`, `sand_wyrm`, `river_drake` (the bosses part's roost dragon).
- **Programme**: entrance: scorched_ledge; room: slag_hall, bone_ledge, ember_vent_cave, servants_warren, tribute_hall; side: egg_hollow; reward: hoard_spill; key: tribute_keepers_niche; lever: chain_gate; boss: hoard_cavern; secret: dead_knights_cleft; stair_up: updraft_chimney; stair_down: lower_roost; set_piece: burnt_army.
- **Dwellers**: dragon_brood 6, goblins 1, cult 1.
- **Hazards**: traps fire_vent 3, rockfall 2, pit 1; mechanics collapse_floor 2, lever_bridge 1.
- **Rewards**: hoard 6, relic 2. **Reasons**: dragon_tribute 4, monster_bounty 2, ancestor_blade 1.
- **Sizes**: no dens: hold / delve / deep delve by tier.
- **Entrance**: `roost_ledge` (style `roost`): The rock round the opening is scorched glassy, and the slope below it glitters with dropped coin among the bones.
- **Where it appears**: region POIs lava_tube, monster_lair; other POIs dragon_skeleton; origin stories cave.
- **Blueprints**: 14 (`tools/dungeon_blueprints/authoring/dragon_roost.py`), new props `roost_hoard_slope`, `roost_scorch_mark`, `roost_slag_flow`, `roost_burnt_knight`, `roost_egg`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): statue_push 3, counterweight_scales 3, brazier_ring 2, many_way_lock 2, pressure_plates 1.
- **Look wanted (PC)**: Scorched, glassy black rock with heat shimmer; a hill of gold that catches every light in the boss dome; cooled slag in frozen waves; a field of burnt armour in rows; a real dragon body (missing: see below).

### Beast's nest (`beast_nest`)

*A den dug under roots and banks by a pack that hunts the country round about.*

- **History (why it was made)**: A pack's own digging under a bank of roots, widened litter by litter, the kills dragged in along one trail. Origin story `cave`; builders none (formed).
- **Shape**: style `den`, variants branching 2, fork 2, chain 1; links `drop`; room half-extent [74, 84], pitch 236; room_scale 0.45.
- **Programme**: entrance: scratched_hole; room: sleeping_hollow, gnawed_bone_cave, scent_post, drag_trail, puddle_cave; side: cub_den; reward: dead_travellers_kit; key: poachers_camp; lever: root_choke; boss: alpha_den; secret: old_sett; stair_up: bank_climb; stair_down: root_drop; set_piece: killing_ring.
- **Dwellers**: wild_pack 6, beasts 2.
- **Hazards**: traps snare 2, pit 2, rockfall 1; mechanics collapse_floor 2.
- **Rewards**: cache 3, hoard 2. **Reasons**: beast_raids 3, stolen_livestock 2, lost_child 2, monster_bounty 1.
- **Sizes**: dens at tier 1 (60% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `nest_hole` (style `nest_burrow`): A hole dug under a bank of roots, the earth before it scratched bare and stinking of the pack.
- **Where it appears**: region POIs cave_mouth, monster_lair; other POIs wolf_den, hunting_lodge; origin stories cave.
- **Blueprints**: 14 (`tools/dungeon_blueprints/authoring/beast_nest.py`), new props `nest_scrape`, `nest_scent_post`, `nest_drag_marks`, `nest_snare_line`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): statue_push 3, pressure_plates 2, many_way_lock 1.
- **Look wanted (PC)**: Low, earthy, root-ceilinged hollows; claw-gouged scent post; drag-groove in the floor; bones in drifts; small and close, daylight at the mouth.

### Insect hive (`insect_hive`)

*Galleries chewed out of clay and wood-pulp by things with too many legs, humming in the dark.*

- **History (why it was made)**: Chewed out of clay grain by grain and built back with wood-pulp, cell on cell, round a queen who has not moved in years. Origin story `cave`; builders none (formed).
- **Shape**: style `burrow`; links `drop`; room half-extent [72, 80], pitch 228.
- **Programme**: entrance: hive_mouth; room: brood_cells, fungus_garden, waxen_gallery, nectar_store, husk_heap; side: drone_cell; reward: cocooned_victims; key: dead_beekeepers_post; lever: wax_plug; boss: queens_chamber; secret: dry_old_comb; stair_up: vent_shaft_up; stair_down: deep_cells; set_piece: great_comb.
- **Dwellers**: swarm 6, beasts 1, vermin 1.
- **Hazards**: traps gas 3, pit 2, snare 1; mechanics collapse_floor 3, water_level 1.
- **Rewards**: cache 3, hoard 2, relic 1. **Reasons**: hive_swarm 4, missing_party 2, lost_child 1.
- **Sizes**: dens at tier 1 (35% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `hive_mound` (style `hive`): A tall mound of chewed clay, holed like a sponge; the air around it hums.
- **Where it appears**: region POIs cave_mouth, sinkhole, monster_lair; other POIs termite_cathedral; origin stories cave.
- **Blueprints**: 14 (`tools/dungeon_blueprints/authoring/insect_hive.py`), new props `hive_cell_wall`, `hive_paper_curtain`, `hive_husk`, `hive_cocoon`, `hive_wax_drip`, `hive_queen_mass`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): water_channels 3, sluice_pools 2, statue_push 2, pressure_plates 2, brazier_ring 1.
- **Look wanted (PC)**: Amber and ochre clay walls pocked with six-sided cells; wax sheen on floors; paper curtains; a bloated queen filling the back of the boss room; spore motes in the air; a constant hum (audio).

### Gaol and oubliette (`oubliette`)

*A lord's gaol under the ground: cell blocks, a questioning room, and at the bottom the pit where people were forgotten.*

- **History (why it was made)**: A lord's gaol, to keep his enemies under his feet: cells off a grid of passages, and at the bottom the pit of forgetting. Origin story `ruin_keep`; builders imperial, clanfolk, hearthfolk.
- **Shape**: style `lattice`, variants long 3, block 2, nave 1; links `shaft`; room half-extent [72, 78], pitch 224.
- **Programme**: entrance: gatehouse_stair; junction: cell_crossing; room: cell_block, question_room, guard_room, debtors_hall, condemned_row; side: solitary_cell; reward: confiscated_goods; key: turnkeys_room; lever: cell_lever_bank; boss: the_oubliette; secret: escape_tunnel; stair_up: warders_stair; stair_down: lower_cells; set_piece: gallows_yard.
- **Dwellers**: gaolers 4, forgotten 4, vermin 1, bandits 1.
- **Hazards**: traps alarm_bell 2, pit 2, dart_wall 1, tripwire 1; mechanics portcullis 4, seal 1, collapse_floor 1.
- **Rewards**: cache 3, lore 2, hoard 2, relic 1. **Reasons**: forgotten_prisoner 4, ransom 2, lost_heir 2.
- **Sizes**: dens at tier 1 (40% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `gaol_hatch` (style `gaol`): An iron-bound hatch in the floor of a fallen gatehouse, with a winch and a rusted chain going down.
- **Where it appears**: region POIs ruined_tower, haunted_manor, buried_city; other POIs gallows_hill; origin stories ruin_keep.
- **Blueprints**: 15 (`tools/dungeon_blueprints/authoring/oubliette.py`), new props `gaol_cell_door`, `gaol_scratched_tally`, `gaol_shackle_wall`, `gaol_rack`, `gaol_pit_grate`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): lever_bank 5, many_way_lock 4, pressure_plates 3, counterweight_scales 2, history_seal 1.
- **Look wanted (PC)**: Grey stone grid of cell passages, iron bars, a drain at each crossing; a round boss vault with a grate over a black shaft; one shaft of grey daylight in the gallows yard.

### Smugglers' cove (`smugglers_cove`)

*Sea caves the tide cut and free-traders improved: quays, stores, and a stair that comes up somewhere respectable.*

- **History (why it was made)**: The tide's caves, improved by free-traders with a quay, stores cut into the rock and a stair up to somewhere respectable. Origin story `cave`; builders none (formed), fjordfolk, hearthfolk.
- **Shape**: style `terraced`, variants offset 3, long 2, lake 0.5; links `stair`; room half-extent [76, 86], pitch 240.
- **Programme**: entrance: cliff_stair; hall: tidal_quay; room: contraband_store, rum_cellar, lookout_gallery, net_loft, counting_room; side: hidey_hole; reward: excise_cache; key: captains_cabin; lever: boom_chain_winch; boss: captains_landing; secret: false_wall_store; stair_up: rope_stair; stair_down: sea_tunnel; set_piece: wreck_berth.
- **Dwellers**: smugglers 5, sea_raiders 2, drowned 1.
- **Hazards**: traps tripwire 2, alarm_bell 2, flood 2, pit 1; mechanics water_level 3, lever_bridge 2, portcullis 1.
- **Rewards**: hoard 4, cache 3. **Reasons**: smugglers 4, sunken_hoard 2, ransom 1, missing_party 1.
- **Sizes**: dens at tier 1 (20% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `sea_cave_mouth` (style `sea_cave`): A cave at the foot of the cliff with a good dry ledge, a ring bolt sunk in the rock, and a stair cut where no fisherman would need one.
- **Where it appears**: region POIs cave_mouth, sinkhole; other POIs smugglers_cove, wreckers_light; origin stories cave, sewer.
- **Blueprints**: 15 (`tools/dungeon_blueprints/authoring/smugglers_cove.py`), new props `cove_cask_stack`, `cove_net_rack`, `cove_mooring_post`, `cove_wreck_hull`, `cove_quay_edge`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): sluice_pools 4, water_channels 3, counterweight_scales 3, many_way_lock 3, lever_bank 2, star_dials 1.
- **Look wanted (PC)**: Wet sea-cave rock, a quay along black tide water, casks and bales under tarps, lantern light, a wreck in a side cave; blue-green fill light from the sea.

### Haunted manor (`haunted_manor`)

*A great house where something went wrong one night and never went right again; the family is still at home.*

- **History (why it was made)**: A family's house, to live in: a long gallery for its portraits, a nursery, servants below stairs, until one night went wrong. Origin story `ruin_keep`; builders hearthfolk, imperial, clanfolk, fjordfolk.
- **Shape**: style `great_halls`, variants quarter 3, cross_hall 2, stepped 0.5; links `stair`; room half-extent [74, 84], pitch 236.
- **Programme**: entrance: entrance_hall; hall: long_gallery; room: drawing_room, dining_hall, nursery, servants_hall, manor_library, wine_cellar; side: maids_room; reward: family_strongroom; key: stewards_office; lever: dumbwaiter; boss: master_bedchamber; secret: priest_hole; stair_up: grand_stair; stair_down: cellar_stair; set_piece: ballroom.
- **Dwellers**: haunting 5, restless_dead 1, grave_robbers 1, cult 1.
- **Hazards**: traps spirit_ward 4, falling_stone 1, pit 1, tripwire 1; mechanics seal 2, collapse_floor 2, portcullis 1.
- **Rewards**: relic 3, lore 3, hoard 2. **Reasons**: haunting 4, manor_inheritance 3, missing_party 1.
- **Sizes**: no dens: hold / delve / deep delve by tier.
- **Entrance**: `manor_steps` (style `manor`): Steps go down beside a shuttered house to a cellar door that someone has lately left open.
- **Where it appears**: region POIs haunted_manor; other POIs hunting_lodge; origin stories ruin_keep.
- **Blueprints**: 16 (`tools/dungeon_blueprints/authoring/haunted_manor.py`), new props `manor_portrait`, `manor_dust_sheet`, `manor_harpsichord`, `manor_cradle`, `manor_grand_bed`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): history_seal 4, bell_chime 4, many_way_lock 3, ancestor_bones 3, mirror_beam 2, star_dials 1.
- **Look wanted (PC)**: A furnished house frozen in one night: dust sheets, portraits turned to the wall, a rotted feast, a rocking cradle; cold blue candle flames (flame #c8d0ff); moonlight.

### Ice cavern (`ice_cavern`)

*Meltwater halls under a glacier, blue and groaning, where whatever falls in is kept forever.*

- **History (why it was made)**: Meltwater under a glacier, running for a thousand winters: blue halls that groan as the ice moves, and keep what falls in. Origin story `cave`; builders none (formed).
- **Shape**: style `terraced`, variants long 3, lake 2, offset 1; links `drop`; room half-extent [78, 88], pitch 240.
- **Programme**: entrance: glacier_snout; hall: frozen_lake; room: blue_ice_hall, icicle_gallery, frozen_fall, crevasse_cave, meltwater_pool; side: frost_pocket; reward: frozen_cache; key: expedition_camp; lever: ice_dam; boss: glacier_heart; secret: ice_tomb; stair_up: ice_ramp; stair_down: crevasse_drop; set_piece: ice_bound_ship.
- **Dwellers**: frost_folk 5, beasts 2, restless_dead 1.
- **Hazards**: traps falling_stone 3, pit 3, rockfall 1; mechanics collapse_floor 3, water_level 2, lever_bridge 2.
- **Rewards**: cache 3, relic 2, hoard 2, lore 1. **Reasons**: frozen_expedition 4, monster_bounty 2, beast_raids 1.
- **Sizes**: dens at tier 1 (30% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `ice_mouth` (style `ice_arch`): The glacier's snout is split by a blue arch, and cold breath comes out of it.
- **Where it appears**: region POIs cave_mouth, ice_cave; other POIs frozen_ship, ice_shrine; origin stories cave.
- **Blueprints**: 15 (`tools/dungeon_blueprints/authoring/ice_cavern.py`), new props `ice_icicle_curtain`, `ice_rubble`, `ice_frozen_figure`, `ice_frozen_lake`, `ice_ship_hull`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): mirror_beam 4, water_channels 3, sluice_pools 2, statue_push 2, counterweight_scales 1.
- **Look wanted (PC)**: Translucent blue ice walls with stones frozen inside, icicle curtains, a black frozen lake with a shape beneath, a ship in the ice; bright cold fill, snow motes.

### Fey hollow (`fey_hollow`)

*Halls the roots of an old tree drew back to make for the folk under the hill. Mind your manners and your name.*

- **History (why it was made)**: Grown, not built: the roots of an old tree drew back to make halls for the folk under the hill. Origin story `cave`; builders none (formed).
- **Shape**: style `organic`; links `drop`; room half-extent [74, 86], pitch 240.
- **Programme**: entrance: root_gate; room: toadstool_court, glowworm_grotto, dancing_ring, dew_pool, thorn_maze; side: changeling_crib; reward: trinket_trove; key: hob_pantry; lever: root_curtain; boss: throne_under_the_hill; secret: mortal_bower; stair_up: root_ladder; stair_down: deep_root_way; set_piece: midnight_banquet.
- **Dwellers**: fey_court 6, beasts 1.
- **Hazards**: traps snare 3, gas 2, spirit_ward 1, pit 1; mechanics seal 3, collapse_floor 1, water_level 1.
- **Rewards**: relic 3, cache 3, lore 1. **Reasons**: fey_bargain 3, lost_child 4, missing_party 1.
- **Sizes**: dens at tier 1 (30% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `root_door` (style `root_door`): Roots as thick as a man close over a round door in the hillside. There are no tracks, but the grass before it is flattened in a ring.
- **Where it appears**: region POIs cave_mouth, sinkhole; other POIs mushroom_hollow, fairy_ring, giant_tree, witch_hut, spore_shrine; origin stories cave.
- **Blueprints**: 14 (`tools/dungeon_blueprints/authoring/fey_hollow.py`), new props `fey_toadstool`, `fey_glowworm_drape`, `fey_thorn_hedge`, `fey_root_throne`, `fey_banquet_board`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): bell_chime 4, star_dials 3, mirror_beam 3, brazier_ring 2, pressure_plates 2, history_seal 1.
- **Look wanted (PC)**: Living-root vaults, man-high glowing toadstools, glowworm ceilings like stars, a root throne; green-white wisps; a banquet board laid and untouched.

### Cult shrine (`cult_shrine`)

*An honest shrine once, until a cult moved in under it and found a different god in the dark.*

- **History (why it was made)**: A saint's shrine with a cloister for pilgrims, built honestly, until a cult moved in beneath it and found another god. Origin story `cult_den`; builders imperial, hearthfolk, wellfolk, fenfolk.
- **Shape**: style `concentric`, variants court 3, off_centre 2, cloister 1, cruciform 1; links `stair`; room half-extent [74, 82], pitch 232.
- **Programme**: entrance: shrine_door; hall: processional_cloister; room: initiates_dormitory, rite_scriptorium, votive_hall, penitents_cells, robing_room; side: votive_niche; reward: tithe_coffer; key: hierophants_cell; lever: veil_rope; boss: blood_altar; secret: true_shrine; stair_up: bell_stair; stair_down: undercroft_stair; set_piece: sacrifice_pit.
- **Dwellers**: cult 6, restless_dead 1, bandits 1.
- **Hazards**: traps rune_ward 2, gas 2, dart_wall 1, spirit_ward 1, alarm_bell 1; mechanics seal 3, portcullis 2, water_level 1.
- **Rewards**: relic 3, lore 3, hoard 1. **Reasons**: cult_rite 3, taken_pilgrims 3, plague_source 1.
- **Sizes**: dens at tier 1 (30% of its tier-1 sites), then hold / delve / deep delve by tier.
- **Entrance**: `shrine_porch` (style `shrine`): A wayside shrine, its saint's face chiselled off, and behind the altar a stair that was never in the plan.
- **Where it appears**: region POIs ruined_tower, sunken_temple; other POIs witch_hut, sacrificial_altar, spore_shrine; origin stories cult_den.
- **Blueprints**: 15 (`tools/dungeon_blueprints/authoring/cult_shrine.py`), new props `shrine_veil`, `shrine_defaced_saint`, `shrine_blood_basin`, `shrine_penitent_cage`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): brazier_ring 4, bell_chime 3, history_seal 3, mirror_beam 2, star_dials 2, pressure_plates 1.
- **Look wanted (PC)**: An honest saint's shrine defaced: chiselled faces, whitewashed frescoes over-painted; red braziers, hooded robes on pegs, a ritual circle round a blood basin in the sunken altar.

### Ziggurat (`ziggurat`), added later than the twelve

*A stepped mount under a forest, raised to keep the count of days. It is dry inside, and cold, and swept.*

- **Why it is there**: the place "overgrown ziggurat" led mostly into the sunken temple's dungeon, so two places felt like one. Now it leads here and nowhere else (`poi_kind`), with its own mouth `ziggurat_door`.
- **Shape**: style `stepped_mount`, five floors half a metre apart; variants processional 3 (one great stair, terraces to both sides), switchback 2 (each terrace walked to its end), well 2 (terrace round terrace, down to the floor under the light shaft); links `stair`.
- **Dry in any land**: a kind's row may say `ambience`, laid over that of the land's family; this one has little moisture, no water and roots for growth.
- **Programme**: entrance: upper_doorway; hall: great_stair; room: calendar_hall, offering_terrace, jaguar_hall, day_keepers_cells, rooted_hall, ball_court; side: incense_cell; reward: jade_store; key: regalia_room; lever: shutter_winch; boss: sun_shrine; secret: first_shrine; stair_up: terrace_flight; stair_down: under_stair; set_piece: star_shaft.
- **Dwellers**: day_keepers 6, beasts 1, grave_robbers 1. **Lord**: `day_keeper`, a were-jaguar behind a sun mask.
- **Hazards**: traps falling_stone 3, snare 2, tripwire 2, pit 1; mechanics lift 3, seal 2, collapse_floor 1.
- **Puzzles**: star_dials 5, statue_push 4, pressure_plates 4, counterweight_scales 2, mirror_beam 1.
- **Blueprints**: 16 (`tools/dungeon_blueprints/authoring/ziggurat.py`).

### Siege tunnel (`siege_tunnel`)

*Galleries an army's sappers dug under a wall, met in the dark by the defenders' countermines. Both sides are still down there.*

- **History (why it was made)**: An army's sappers, digging under a wall they could not climb, and the defenders' countermines coming to meet them. Origin story `mine`; builders imperial, clanfolk, forgefolk, steppe_riders.
- **Shape**: style `drift`, variants twin 3, bent 2, straight 1, incline 1; links `shaft`; room half-extent [74, 82], pitch 236.
- **Programme**: entrance: sap_head; junction: gallery_crossing; room: mine_gallery, siege_powder_store, sappers_billet, listening_post, countermine_breach; side: spoil_pocket; reward: paymasters_chest; key: engineers_post; lever: prop_release; boss: chamber_under_the_wall; secret: sally_tunnel; stair_up: sap_ramp; stair_down: deep_countermine; set_piece: camouflet.
- **Dwellers**: siege_dead 5, goblins 2, bandits 1.
- **Hazards**: traps rockfall 3, tripwire 2, pit 1, gas 1; mechanics collapse_floor 4, portcullis 1, lever_bridge 1.
- **Rewards**: hoard 3, cache 3, relic 1, lore 1. **Reasons**: siege_gold 4, miners_trapped 1, ancestor_blade 1.
- **Sizes**: no dens: hold / delve / deep delve by tier.
- **Entrance**: `sap_head` (style `sap_trench`): A timbered trench runs to a black mouth under the old wall, half-choked with spoil and rusted gabions.
- **Where it appears**: region POIs abandoned_mine, buried_city; other POIs hillfort, battlefield; origin stories mine.
- **Blueprints**: 15 (`tools/dungeon_blueprints/authoring/siege_tunnel.py`), new props `sap_gabion`, `sap_powder_keg`, `sap_listening_drum`, `sap_fallen_sapper`, `sap_prop_bank`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): counterweight_scales 4, lever_bank 4, statue_push 3, water_channels 2, many_way_lock 2, pressure_plates 1.
- **Look wanted (PC)**: Timber-propped galleries with spoil banked along the walls, powder kegs, a listening drum, a blown-out camouflet chamber with a cracked roof; dusty brown air.

### Vault library (`vault_library`)

*A learned order put its books under the ground to keep them from fire and kings. The books are still there; so is what guards them.*

- **History (why it was made)**: A learned order's books, kept under the ground away from fire and kings, the dangerous ones at the bottom behind wards. Origin story `ruin_keep`; builders imperial, wellfolk, hedgefolk.
- **Shape**: style `lattice`, variants nave 3, ring 2, block 1; links `stair`; room half-extent [74, 80], pitch 228.
- **Programme**: entrance: readers_gate; junction: stack_crossing; room: reading_room, map_room, bindery, chained_library, catalogue_hall; side: carrel; reward: rare_book_press; key: archivists_office; lever: index_wheel; boss: forbidden_stacks; secret: censored_shelf; stair_up: librarians_stair; stair_down: lower_stacks; set_piece: reading_dome.
- **Dwellers**: wardens 5, constructs 2, cult 1, grave_robbers 1.
- **Hazards**: traps rune_ward 4, dart_wall 1, gas 1, alarm_bell 1; mechanics seal 3, portcullis 2, lift 1.
- **Rewards**: lore 5, relic 2. **Reasons**: forbidden_book 4, lost_apprentice 2, stolen_relic 1.
- **Sizes**: no dens: hold / delve / deep delve by tier.
- **Entrance**: `library_door` (style `library_porch`): A carved door in a sunken court, its stone books open on the lintel and a reader's bell beside it.
- **Where it appears**: region POIs ruined_tower, buried_city; other POIs necromancer_tower; origin stories ruin_keep.
- **Blueprints**: 15 (`tools/dungeon_blueprints/authoring/vault_library.py`), new props `lib_chained_book`, `lib_fallen_stack`, `lib_reading_lamp`, `lib_globe`, `lib_book_press`.
- **Puzzles** (lane S families, weights in `puzzles.json` `kind_weights`): star_dials 4, history_seal 4, mirror_beam 3, many_way_lock 3, lever_bank 2, bell_chime 1.
- **Look wanted (PC)**: Grid of book stacks, green-shaded reading lamps, chained books on lecterns, a domed reading room under a painted star sky with an orrery; warm lamp light, glyph wards glowing violet.

## Boss bodies

Every faction's boss list names bodies a boss of `data/dungeons/db/bosses.json` takes for that kind (`test_db_bosses_unit`
BU2): wild pack cave_bear / werewolf (cold), giant_serpent / crocodile (tropical), lion (arid, hot); sea raiders
pirates / wreckers; wardens lich / obsidian_golem / crystal_golem; the haunting restless_ghost / echo_spirit /
revenant_soldier (the grey lady).

## Bodies the monsters lane does not have yet (nearest stands in)

| wanted | stands in now | where |
|---|---|---|
| a true adult dragon (the roost's boss, a region event) | `prism_drake`, `bone_dragon`; `frost_wyrm`, `magma_wyrm`, `sand_wyrm`, `river_drake` by biome | dragon_brood boss |
| dragon's small servants (kobold-like) | `goblin_tribe` (goblins faction in the roost) | dragon_roost |
| hive worker / soldier insect (ant or wasp drone) | `giant_termite` | swarm guard |
| a gaoler with keys, a torturer | `tyrant_guard`, `deserters`, `bandit` | gaolers |
| the lady of the house (a named household ghost) | `restless_ghost`, `hag` | haunting boss |
| animated books / a library guardian construct | `mimic`, `crystal_golem`, `shard_wraith` | wardens |

## Hooks outside `game/world/dungeons/db/` (function-scoped)

- `site/site_dungeon_planner.gd` `plan()`: the size band (`SiteSize.band_of`), a den's own row, rooms and layout;
  `size` in the plan. New const `K_BAND`.
- `site/site_dungeon_lint.gd` `lint()`: a den's own counts and `DEN_TOO_BIG`.
- `site/site_dungeon_entrance.gd` `styles()`, `build()`, `_B._init()`, `_B.rr()`, `_B.result()`: the twelve new
  styles (SiteEntranceKinds), the band's width scale, the waymark cairns; result carries `size_band`, `marks`, `scale`.
- `game/scenes/valley/valley_site_dungeons.gd` `banner()`: `kind_label`, `size_band`; `_on_site_hit()` (+ new
  `_is_boss_pack()`): a body counts toward its own pack first, and a fallen boss slays its pack though its held
  escort stands (found when a new kind moved a bandit captain among bandits to a slot the bosses e2e fights in).
- `game/scenes/valley/living_valley.gd` `interact_prompt()` (the mouth: the dungeon's title, after merging the difficulty
  and life-after parts' prompt), `site_dungeon_room_tick()` (entry toast).
- `game/world/dungeons/db/delve_danger.gd` `reading()`: size band and size words from SiteSize (one source).
- `game/world/region/tests/test_region_entrances.gd` N1: the prompt names the dungeon's title (one place, one name).
- `game/world/dungeons/tests/test_site_dungeon_plan.gd` T: room growth over holds and delves (dens are below tier 1, checked by `test_db_kinds` K2).
- `game/world/dungeons/tools/s_sampler.gd`: `--dens N` (every N-th sample a den) and the size bands in the report.
- Tests: `test_site_dungeon_entrance.gd` E0 now pins 25 kinds and P1 builds every kind's den mouth;
  `test_room_blueprints.gd` P0 pins 25 programmes.

## What the PC must photograph

1. The twelve entrance pieces, each as a den and as a deep delve (width, waymark cairns, the cairn lamps at dusk):
   `game/world/dungeons/tools/site_entrance_frames.gd` (lane S's picture tool) over the new entrance ids
   (`mausoleum_door` ... `library_door`), families temperate, cold and volcanic.
2. With `REALM_REGION=1`, seed 1: the mouth of the first new-kind site that `test_db_kinds_e2e` prints (its prompt,
   noon), then its entry room and boss room (moods, dressing features, banners; the furniture lands when the builder
   realizes blueprints).
llvmpipe here is not a look.
