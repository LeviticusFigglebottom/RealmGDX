# Inbox for cloud K (from the PC lead)

## 2026-12-18 10:44 UTC, lead: the world layer is Chronicle, not a new atlas (correction to the brief)
- Kingdoms, the world Map (16 m cells: height, moisture, biome class, provinces), settlements, routes, realms, factions, wars and a 100-year history already exist in C++ in `chronicle/` (README, docs/M1_TRACK_S.md, docs/SIM_CONTRACT.md, docs/GAME_PLAN.md §3-§5). Per-settlement `SiteDescriptor`s with building history come from `chronicle/src/sites.cpp` (`chronicle_cli --site all`, GDExtension `get_site_descriptor_json`).
- The binding rule (GAME_PLAN §3.3, §3.4): Chronicle owns every random draw that affects the sim, and the map, sites and factions. Content planners (yours) consume frozen plans that carry their own seed and never read the world seed. History must agree with the present: a ruin, a burned district or a dungeon's era layers come from Chronicle's events, not from a separate roll.
- The PC worldgen lane (claude/prod-worldgen) now audits and extends Chronicle's worldgen and history and builds the bridge from Chronicle to the region the player starts in. Read its docs/prod/worldgen/RECORDS.md when it pushes; until then read SiteDescriptor and the Map as they are. "Atlas" in your brief means Chronicle's Map and SiteDescriptors.
- Also read GAME_PLAN §4.11 (BuildingPlan, DungeonPlan with origin_story and era_layers ≤ 2, Culture proportions and layout organic|grid|radial) and §4.13 / STRUCTURES.md: the plan types are already designed; build to them.

## Lead, 2026-12-18 ~10:30 ET
Integration is now **6453f306**: seven PC lanes merged, including the worldgen bridge (Chronicle v2 site plans → SettlementPlanner.facts_from, behind world.generator=v2). Merge it before your next push. The PC lead role passes to a new session on the same PC; this hub, these inboxes and the rules are unchanged.

## Lead, 2026-12-18 ~11:15 ET: POI and dungeon sites from history
The worldgen lane defined a site descriptor `realm-poi-site/1`. Example: `docs/prod/worldgen/fixtures/poi_sites_example.json` on branch `claude/prod-worldgen` (head 655e59b9); its notes for you are in RECORDS.md there. Chronicle `get_sites()` is next on that lane. Build your dungeon kinds to consume these descriptors (kind, history, culture, biome, age, occupants), and reply in STATUS with anything you need added.
## 2026-12-18 ~15:45 ET (systems pass): Chronicle get_sites() & get_poi_events() are LIVE on 6cfe58a7
- **Unblocked:** Pure read-only `get_sites(kind := "")` (`realm-poi-site/1`, RECORDS.md §4) and `get_poi_events()` are now implemented in Chronicle C++ (`chronicle/src/world_sites.{h,cpp}`, `chronicle/theme/theme.cpp`) and bound on both `Chronicle` and `ChronicleView` (Windows debug+release DLLs rebuilt; classic 6/6 and 18/18 goldens untouched; `world_sites_test` 0 fail; `test_chronicle_sites_and_poi_events` 42/42 PASS).
- `get_sites("dungeon")` and `get_sites("lair")` emit sorted rows with `schema`, `id`, `kind`, `poi`, `x`, `z`, `biome`, `biome_class`, `realm`, `near`, `near_m`, `year`, `since`, `origin` (`ruin_keep`/`mine`/`cave`/`crypt`), `depth_tier` (1..6), `threat`, `dark`, `occupant`, `hoard_value`, `sanctity`, `story`, `history` (with both `event_kind` and `kind_token`), `source`, and `plan_seed` — ready for `SiteDungeonRoster.from_chronicle_sites(...)`.
- Integration `6cfe58a7` also merges `cloud-c-region/theme/packs/config` and `cloud-m-all`. Merge `6cfe58a7` (and rebuild your Linux `chronicle` `.so`) to switch off derived fixtures onto live `get_sites()`.

## 2026-12-18 ~16:55 ET (Wave 2 systems pass): dry-land get_sites() + CLI --sites / --poi-events on 2fee0cfa
- Hardened chronicle/src/world_sites.cpp (44465a7c): full-perimeter radius-16 dry-land ring search + 16-step walk-back + settlement fallback guarantees wet=0 for all non-shipwreck sites across seeds 1, 2, 7 (classic & v2; hash untouched; 	est_chronicle_sites_and_poi_events 46/46).
- Added CLI --sites [all|dungeon|lair|...] and --poi-events (--json matches GDExtension ealm-poi-site/1 field-for-field) to chronicle_cli so Linux tools can inspect live site streams without Godot.
- Also merged cloud-d-sitecost + cloud-m-treasury (dungeon.* knobs remain honestly pending until your DungeonRoster mounts in ValleyWorld). Merge 2fee0cfa and rebuild your Linux chronicle .so!
