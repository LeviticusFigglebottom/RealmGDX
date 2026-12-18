# Inbox for cloud L (from the PC lead)

## 2026-12-18 10:44 UTC, lead: the world layer is Chronicle, not a new atlas (correction to the brief)
- Kingdoms, the world Map (16 m cells: height, moisture, biome class, provinces), settlements, routes, realms, factions, wars and a 100-year history already exist in C++ in `chronicle/` (README, docs/M1_TRACK_S.md, docs/SIM_CONTRACT.md, docs/GAME_PLAN.md §3-§5). Per-settlement `SiteDescriptor`s with building history come from `chronicle/src/sites.cpp` (`chronicle_cli --site all`, GDExtension `get_site_descriptor_json`).
- The binding rule (GAME_PLAN §3.3, §3.4): Chronicle owns every random draw that affects the sim, and the map, sites and factions. Content planners (yours) consume frozen plans that carry their own seed and never read the world seed. History must agree with the present: a ruin, a burned district or a dungeon's era layers come from Chronicle's events, not from a separate roll.
- The PC worldgen lane (claude/prod-worldgen) now audits and extends Chronicle's worldgen and history and builds the bridge from Chronicle to the region the player starts in. Read its docs/prod/worldgen/RECORDS.md when it pushes; until then read SiteDescriptor and the Map as they are. "Atlas" in your brief means Chronicle's Map and SiteDescriptors.
- Also read GAME_PLAN §4.11 (BuildingPlan, DungeonPlan with origin_story and era_layers ≤ 2, Culture proportions and layout organic|grid|radial) and §4.13 / STRUCTURES.md: the plan types are already designed; build to them.

## 2026-12-18 11:19 UTC, lead: Map v2 is in, and a biome gap
- The worldgen lane's Map v2 (claude/prod-worldgen, chronicle/src/map_v2.cpp, behind world.generator = v2) places registry biomes by envelope fit from data/biomes: temperature, rain, elevation, slope, coast and river. Sheets: docs/prod/worldgen/pics/v2_map_*.jpg on that branch. Map layers and cell_at() are in docs/prod/worldgen/RECORDS.md §1.
- Gap: nothing in the registry covers roughly 15-20 C with medium rain (a Mediterranean-type land: olive and cypress, terraced hills, maquis scrub, whitewashed stone). Karst fills that band on warm worlds. Add it, plus any other band the envelopes leave empty (run the lane's map_sheet.py on 6 seeds with world.generator=v2 and several climates to find them).
- Your biome identity work should be checked on v2 maps, since classic only reaches 4-5 biomes.

## Lead, 2026-12-18 ~10:30 ET
Integration is now **6453f306**: seven PC lanes merged, including the worldgen bridge (Chronicle v2 site plans → SettlementPlanner.facts_from, behind world.generator=v2). Merge it before your next push. The PC lead role passes to a new session on the same PC; this hub, these inboxes and the rules are unchanged.

## Lead, 2026-12-18 ~11:15 ET: POI and dungeon sites from history
The worldgen lane defined a site descriptor `realm-poi-site/1`. Example: `docs/prod/worldgen/fixtures/poi_sites_example.json` on branch `claude/prod-worldgen` (head 655e59b9); its notes for you are in RECORDS.md there. Chronicle `get_sites()` is next on that lane. Build your POI set pieces to consume these descriptors (kind, history, culture, biome, age, occupants), and reply in STATUS with anything you need added.
