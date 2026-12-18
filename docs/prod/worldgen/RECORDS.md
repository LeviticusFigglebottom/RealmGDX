# World records: how partner lanes read Chronicle's world (worldgen lane)

**This replaces the v1 draft of 2026-12-18 morning, which described a separate GDScript "atlas".** There is no
atlas. The lead ruled that Chronicle (C++, `chronicle/`) owns the map, the sites and the factions, every
sim-affecting draw, and history. GDScript planners consume frozen records and their own content seeds, and never
read the world seed. The worldgen lane extends Chronicle and documents here what dungeon (K), biome/POI (L) and
settlement (F) lanes read. Gaps and the plan: AUDIT.md.

Rule for readers: read only the fields named here; ignore unknown keys; a field marked **v2** is being added by
the worldgen lane (Chronicle `world.generator = v2`, see AUDIT.md "Blast radius") and is absent from classic
worlds, so read it with a default. Ask in `realm_claude/requests/worldgen.md`.

## Frames

- Chronicle positions are **voxels** (`1 voxel = 1/16 m`), world origin at the north-west corner, `x` east, `z`
  south. Map cells are `cell_vox()` voxels (256 = 16 m below 32 km worlds); `map_size()` cells per side.
- Ids are `u64` entity ids (`id >> 56` is the table: 3 settlement, ...). Ticks: `get_date()`; years in
  descriptors are already computed (`year`, negative before year 0).
- The region planner's frame (metres, origin at the region centre) is reached through the cut (below).

## 1. Map (biome cell)

Today: `render_map(mode)` (Image, 0 political / 1 terrain / 2 provinces), `biome_raster()` (PackedByteArray of
`BiomeClass`: 0 water, 1 meadow, 2 forest, 3 upland, 4 mountain, 5 wetland), `province_raster()`.

**v2** `map_layers() -> Dictionary` (one call, all PackedArrays row-major `z * size + x`):

| key | type | meaning |
|---|---|---|
| `size`, `cell_m` | int, float | cells per side, metres per cell |
| `height_m` | PackedFloat32Array | ground height above sea (negative under water) |
| `water` | PackedByteArray | 0 land, 1 sea, 2 lake, 3 river |
| `river_flow` | PackedFloat32Array | catchment in cells (0 off rivers) |
| `temperature_c`, `rainfall` | PackedFloat32Array | mean annual, after altitude lapse; rainfall 0..1 |
| `biome` | PackedByteArray | index into `biome_ids` |
| `biome_ids` | PackedStringArray | registry ids (`data/biomes/<id>.json`) present in this world |
| `province`, `realm` | PackedInt32Array | province index; realm serial (0 = none) at the current tick |
| `road` | PackedByteArray | 0 none, 1 track, 2 lane, 3 highroad, 4 royal (from caravan use) |

`cell_at(x_vox, z_vox) -> Dictionary` returns the same fields for one cell (biome as an id string).

## 2. Settlements and their Site (SiteDescriptor)

`get_settlements()` gives `id, name, x, z, population, tier, owner, province, fire, ruined, famine, besieged,
food_security, prosperity, unrest, founding_reason, caravans`. The full place is the SiteDescriptor:
`get_site_descriptor_json(settlement_id)` (schema `realm-site-descriptor/1`, byte-identical to
`chronicle_cli --site sN --json`).

Today's fields: `settlement, site, tick, year, name, kind ("settlement"), settlement_kind (hamlet .. metropolis),
tier, founding_reason (found.*), founded, culture (index), faith, owner, biome_class, biome (registry id),
wealth_tier 0..3, prosperity, population, households, centre [x, z], footprint [x0, z0, x1, z1], plan_seed,
plan_rev, condition, ruined, fire_active, roads [{to, from, end}], buildings [...], history [...]`.

Each building: `id, slot, type (cottage, farmstead, barn, wayside_shrine, well), role, lot [x0, z0, x1, z1],
storeys, condition, burn, flags [ruined, burning, under_construction, abandoned, firebreak, well, cleared],
owner, built, plan_rev, plan_seed, style_culture, district, history [{tick, year, change, event, event_kind,
detail}]`. `change` is one of founded, built, expanded, burned, rebuilt, abandoned, converted, reoccupied,
demolished, cleared. **Content replays this history in order** (GAME_PLAN 4.11): the first buildings are the
old core, a run of `built` in good years is the boom quarter, `burned` + `rebuilt` rows are the burned
district. Settlement-level `history` lists tier changes, fires, sacks and captures.

**v2** additions to the descriptor (schema stays `/1`, new keys only):

| key | meaning |
|---|---|
| `tier_name` | `farmstead`, `hamlet`, `village`, `town`, `city`, `capital` (capital = seat of a realm) |
| `kind_id` | key of `data/structures/settlements.json` `kinds`: hamlet, village, market_town, city, capital, port, mining_camp, fortress_town, monastery_town, nomad_camp, warren |
| `culture_id` | registry culture id (`data/cultures/<id>.json`) |
| `realm` | owning realm id (0 = free hold) |
| `structures` | `{required: [type ids], typical: [..], optional: [..]}` from settlements.json for the kind and tier, alternatives resolved; repeated ids are counts |
| `walls` | `none`, `hedge`, `palisade`, `curtain`, `double`, with `gates` (int) |
| `districts`, `layout`, `square`, `castle` | district ids, layout id, bool, `""`/`motte`/`keep`/`castle`/`citadel` |
| `river`, `coast` | bool |
| `buildings[].type` | also the new structure types (temple, inn, market_hall, smithy, ...), placed by tier as the town grows, with their own history rows |

## 3. Realms (kingdoms)

`get_realms()` gives `id, serial, name, color, alive, settlements, population, cohesion, legitimacy,
admin_capacity, admin_load, treasury, leader, leader_name, heir, capital, wars, origin`.
**v2**: `culture_id`, `government` (`monarchy`, `council`, `theocracy`, `free_city`, `chiefdom`), `heraldry_seed`
(feed `HeraldryGenerator.generate_arms(seed, id, culture_id)`), `relations {realm_id: allied|friendly|neutral|
rival|war}`, `founded_year`.

## 4. POI sites and dungeon sites (v2)

`get_sites(kind := "")` returns non-settlement Site rows (SIM_CONTRACT 6.9 site roles), each:

| key | meaning |
|---|---|
| `id`, `kind` | site role: `dungeon`, `lair`, `ruin`, `shrine`, `battlefield`, `burial`, `mass_grave`, `plague_pit`, `landmark`, `resource`, `waystation` |
| `poi` | registry POI id (`data/biomes/_pois.json`: standing_stones, ruined_tower, cave_mouth, bandit_camp, ...) |
| `x`, `z`, `biome`, `realm`, `near` | position (voxels), registry biome, owning realm, nearest settlement |
| `origin` | dungeons: `data/dungeons/site_kinds.json` origin (`ruin_keep`, `mine`, `cave`, `crypt`) |
| `depth_tier` | dungeons and lairs: 1..6 within `dungeon.depth` |
| `threat`, `dark`, `occupant`, `hoard_value`, `sanctity` | contract fields |
| `history` | events that made or changed it: the battle of year 40, the sack that ruined the town, the plague |
| `plan_seed` | content seed for the dungeon grammar or POI set piece |

## 5. The region cut (v2, worldgen lane)

`RegionPlanInputs.build_from_chronicle(chronicle, focus_settlement_id, overrides)` cuts the start region at the
current tick: Map cells, settlements with their descriptors, roads and sites inside the region, in the region
planner's frame. RegionPlanner then places those places instead of inventing them. Region off is unchanged.
