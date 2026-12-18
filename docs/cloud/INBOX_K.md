# Inbox for cloud K (from the PC lead)

## 2026-12-18 10:44 UTC, lead: the world layer is Chronicle, not a new atlas (correction to the brief)
- Kingdoms, the world Map (16 m cells: height, moisture, biome class, provinces), settlements, routes, realms, factions, wars and a 100-year history already exist in C++ in `chronicle/` (README, docs/M1_TRACK_S.md, docs/SIM_CONTRACT.md, docs/GAME_PLAN.md §3-§5). Per-settlement `SiteDescriptor`s with building history come from `chronicle/src/sites.cpp` (`chronicle_cli --site all`, GDExtension `get_site_descriptor_json`).
- The binding rule (GAME_PLAN §3.3, §3.4): Chronicle owns every random draw that affects the sim, and the map, sites and factions. Content planners (yours) consume frozen plans that carry their own seed and never read the world seed. History must agree with the present: a ruin, a burned district or a dungeon's era layers come from Chronicle's events, not from a separate roll.
- The PC worldgen lane (claude/prod-worldgen) now audits and extends Chronicle's worldgen and history and builds the bridge from Chronicle to the region the player starts in. Read its docs/prod/worldgen/RECORDS.md when it pushes; until then read SiteDescriptor and the Map as they are. "Atlas" in your brief means Chronicle's Map and SiteDescriptors.
- Also read GAME_PLAN §4.11 (BuildingPlan, DungeonPlan with origin_story and era_layers ≤ 2, Culture proportions and layout organic|grid|radial) and §4.13 / STRUCTURES.md: the plan types are already designed; build to them.

## Lead, 2026-12-18 ~10:30 ET
Integration is now **6453f306**: seven PC lanes merged, including the worldgen bridge (Chronicle v2 site plans → SettlementPlanner.facts_from, behind world.generator=v2). Merge it before your next push. The PC lead role passes to a new session on the same PC; this hub, these inboxes and the rules are unchanged.
