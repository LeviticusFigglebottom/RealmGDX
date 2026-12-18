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

**Live (2026-12-18)** `map_layers() -> Dictionary` (one call, all PackedArrays row-major `z * size + x`). The
full layers exist only when the world was made with `world.generator = v2` (`generator` says which; a classic
world has `water` 0/1 from the biome class, `biome` all 255, and a nominal `height_m` from the height byte):

| key | type | meaning |
|---|---|---|
| `size`, `cell_m`, `generator` | int, float, String | cells per side, metres per cell, `classic` or `v2` |
| `height_m` | PackedFloat32Array | ground height above sea in metres (negative under the sea; a lake cell holds its surface) |
| `water` | PackedByteArray | 0 land, 1 sea, 2 lake, 3 river |
| `river_flow` | PackedFloat32Array | v2: catchment of a river cell in rain-weighted cells (0 off rivers) |
| `temperature_c`, `rainfall` | PackedFloat32Array | v2: mean annual, after the altitude lapse; rainfall 0..1 |
| `biome` | PackedByteArray | index into `biome_ids` (255 = sea or lake) |
| `biome_ids` | PackedStringArray | the surface registry ids this world could use (`data/biomes/<id>.json`, sorted, `biomes.enabled` and zero weights applied); count what `biome` holds for the ones present |
| `biome_class` | PackedByteArray | the 6 classes the World-tier systems read (as `biome_raster()`) |
| `province`, `realm` | PackedInt32Array | province index; owning realm serial of the province (0 = none) at the current tick |
| `road` | - | not yet: comes with roads by caravan use (v2 step 4) |

`cell_at(x_vox, z_vox) -> Dictionary` returns the same fields for one cell (`biome` as an id string, empty on
water or classic). A check: `game/world/worldgen/tools/map_layers_check.gd`. Offline pictures from the CLI:
`chronicle_cli ... --set world.generator=v2 --map-dump f.json`, then `python -I tools/worldgen/map_sheet.py out.png f.json ...`
(tints in `tools/worldgen/biome_tints.json`).

How v2 decides (`chronicle/src/map_v2.cpp`, all draws `rng(seed, 0, WG_*, key)`): the landmass by
`world.landmass` (coastline: sea on a seeded side of 16; continent and island: a seeded ellipse; archipelago:
6-13 seeded islands; inland: no sea), warped relief with ridged ranges, the sea as the `world.sea_level` share of
the map (at least 35 / 55 / 62 percent for continent / island / archipelago), relief scaled to the world size
(a 4 km world peaks near 800 m), a priority-flood fill whose order carries rivers (`world.river_density`) and whose
basins deeper than about 3.5 percent of the relief become lakes (`world.lake_density`), temperature from
`world.climate` + `world.climate_axis` x `world.climate_spread` + a seeded lean of up to 2.5 C - 6.5 C per km,
rainfall from `world.rainfall` + sea air + uplift - rain shadow along a seeded wind, then the biome with the best
envelope fit (temperature, rainfall, elevation, slope, coast, river from `data/biomes`) mixed with patch noise by
`world.climate_fidelity`, cut to `biomes.target_count` and smoothed.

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

**Live (2026-12-18), v2 worlds only**: the descriptor gains one key, `plan` (schema `realm-site-plan/1`; the
descriptor schema stays `/1`). It is a pure view (`chronicle/src/site_plan.cpp`: no draws, no state, no hash
effect), computed from the settlement, its Site history, the Map and `data/structures/settlements.json`:

| key | meaning |
|---|---|
| `kind_id` | settlements.json kind, chosen by role: `capital` (a realm's seat, city and up), `port` (within about 250 m of the sea, village and up), `mining_camp` (founded on a mine, up to town), `fortress_town` (frontier towns, some much-fought villages), `monastery_town` (under a holy see), `colony` (charter realms), else `hamlet` / `village` / `market_town` / `city` by tier |
| `tier_name` | `farmstead` (under 3 households), `hamlet`, `village`, `town`, `city`, `metropolis`, `capital` |
| `capital`, `coast`, `river`, `frontier` | bools (`frontier`: a road neighbour under another lord) |
| `captured` | years the place was taken |
| `layout` | the kind's layout id, by its weights and the plan seed |
| `walls` | `{type: none / palisade / curtain_wall, rings, gates}`; capitals 2 rings, fortress towns always walled, walled towns of prosperity 0.6+ and cities stone, taken or frontier places a palisade |
| `castle` | true when a keep, citadel, castle, fortified manor, palace or hillfort stands |
| `districts` | the kind's districts that apply (docks by water, garrison by walls, noble from town, slum from city) |
| `quarters` | `old_core` (founding year), `boom_quarter` (year and tier of the latest rise), one `burned_district` per sack |
| `structures` | `[{type, count, need (required/typical/optional), resolved, when?, since, fate [{year, change: burned/rebuilt}]}]`: the kind's lists with alternatives picked by tier ("market_cross|market_hall": a village has the cross, a town the hall), counts ("x2", "x3..6"), maybes, the seat by government (palace, council hall, temple citadel, clan hall), and walls-type structures only where the walls stand. `resolved` false marks a data token that is not a `structures/types.json` id (for example `craft` = the craft workshops of the district; the planner expands it) |

Dwelling rows (`buildings[]`) stay as before and still carry the per-house history; v2 hamlets are 6-15
households (28-70 people). Planners: build `required` first in the old core, `typical` from `since`, put
`burned_district` houses in the rebuilt style, and the walls and gates from `walls`.

## 3. Realms (kingdoms)

`get_realms()` gives `id, serial, name, color, alive, settlements, population, cohesion, legitimacy,
admin_capacity, admin_load, treasury, leader, leader_name, heir, capital, wars, origin`.
**Live (2026-12-18)** on every world: `government` (`monarchy`, `council`, `theocracy`, `free_city`, `chiefdom`,
`colony`; classic realms read `monarchy`), `founded_year` (negative = before the chronicle opens), `culture_index`,
`heraldry_seed` (feed it to `HeraldryGenerator.generate_arms(heraldry_seed, serial, culture_id)` in place of the
world seed; planners never read the seed), `claims`, `pacts`, `at_war_with` (PackedInt64Array of realm ids) and
`story` (one paragraph: founding or rising, seat, claims, marriage ties). Under v2 the governments come from
`politics.government_mix`, every realm has a founding year 20-380 years back, and neighbours start with claims
(30 percent of road-sharing pairs) or marriage pacts (20 percent). A town that rises (`EK_REVOLT` with a
one-settlement agent) founds what its leader stands for: a governor or noble a house of their own (styled
principality or duchy), a priest a holy see, the burghers a free city. On about a third of worlds the first and
greatest realm has a strong court and holds, weakened (old_empire seeds 1-12: holds on 1, 3, 8, 12). `culture_id` as a registry id comes with cultures from homeland
biomes (v2 step 4).

v2 politics in short (`sys_politics.cpp`, all behind `world.generator=v2`): townsfolk muster and man the walls,
wars end after a few towns (`War.kind` counts them), foreign holdings double the admin load, overstretch frays
cohesion, `politics.max_realm_share` holds in play, and towns rise (`OP_UPRISING`). Soak, realms at years
0/50/100 over 6 seeds: free_cities 4-5/3-5/2-6, shattered_provinces 11-15/6-9/7-10, old_empire 3-4/5-9/5-8.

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

**Live (2026-12-18).** A New Journey made with `world.generator=v2` and the region on (`REALM_REGION=1`) cuts its
region from the Chronicle at the jump-in tick: the region planner takes the Chronicle settlements nearest the chosen
one (as before), and `SettlementPlanner.facts_from` now also reads each one's plan
(`Chronicle.get_site_plan_json(settlement_id)`, the descriptor's `plan` alone, "null" on classic worlds). With a plan
the settlement planner:

- sizes the place by the plan: homes from its households inside its tier's range (`PLAN_HOMES`: hamlet 6-15,
  village 12-24, town 22-36, city 32-48, capital 40-56), its streets longer and crossing from 24 plots up;
- raises the plan's structures as plot work, required first (`plan_work`; walls, gates and houses are not plots),
  with the trade's own work after them; types the M7 / M8 builders make (halls, temples, market halls, inns, keeps,
  guildhalls ...) now build through `VoxelCraft.grow_structure` (`civic_builder`) with footprints from their lots;
- keeps a market square where the plan has a market (market towns, cities, capitals, ports, or a market cross/hall);
- writes `since` and `fate` on each building raised from a plan structure, and `rec.plan` (kind, tier name, realm,
  year, walls, districts, quarters, captured years, layout, castle) on the settlement record.

Classic worlds and the region off are unchanged (no plan, the old path). The codex's realm entries add the realm's
government, founding year and story (`get_realms`), with `heraldry_seed` in their meta.

Tools: `game/world/worldgen/tools/bridge_plans.gd` (headless plan pictures of the region at two years of one seed),
`game/world/worldgen/tools/bridge_frames.gd` (GPU frames from the road into each settlement of a v2 journey).

Still to come: the wall ring and gates from `walls`, district placement, burned-district houses in a rebuilt style,
and the hub. The hub stays Belorgard, built by hand, whatever the chosen settlement.

## Where the worldgen lane stopped (keep current; newest first)

**2026-12-18, run "playability first" (commit 6bae2ff2 and later on claude/prod-worldgen, integration eaaf71f4 merged).**
Done in code, pushed, gates NOT yet run unless listed:
1. `start.place` knob: player scope (never in KNOB; goldens 6/6 + long 18/18 unchanged, rules 315/315), DLLs rebuilt
   in WSL `hymn` private dir `~/realm_worldgen/chronicle_gdx` (script: copy the steps of `chronicle/gdx/build.sh` with
   W set there, `NO_SPIKE_COPY`, then copy the debug DLL to chronicle/build/gdx, game/bin, spikes/{chronicle_view,
   m4_quests,m6_new_game}/bin and the release DLL to game/bin). Count pins 277 (test_m6_integrated, schema_config,
   test_live_play_fixes_b token). `journey_starts.json` `country.open: true`; JourneyPlaces names the kind by tier.
   Arrival + inn: valley_world.start_place / living_valley (cloud F's) put the player on the road; the inn bed
   (SettlementServices) is now an InteractPick candidate `settlement_service` with a prompt.
2. Homes: `SettlementPlanner.back_lanes` (v2 plan places only). Seed 4 y100 before: Halilbrook 9 homes, Osumar 15.
   Measure again with `bridge_plans.gd seed=4 years=40,100` (prints streets, back lanes, misses, ring).
3. `wall_ring` (TownWallBuilder runs `town_wall_palisade` / `town_wall_stone`, gates M5 palisade / M8 gatehouse,
   corner towers) and districts (settlement_rules.json `districts`; burned-district homes take `rebuilt_look`).
   First run (before gap reasons were added): Zanenwick y40 palisade 36 runs, 5 gates, 3 towers, **34 gaps**: too
   many; the misses now say why (`wall_wet`, `wall_steep`, `wall_taken`, `wall_pad`). Fix the dominant one.
4. Step 4: descriptors only (`fixtures/poi_sites_example.json`, requests/cloud-k.md and cloud-l.md). `get_sites()`
   in Chronicle is NOT written: next Chronicle step (a pure view like site_plan.cpp: ruins from sacked/abandoned
   settlements, battlefields and mass graves from battle events, plague pits, mines, lairs from wild cells; hash of
   ids, no world-seed reads in GDScript), then roads by caravan use (`road` layer), cultures from homeland biomes,
   map notes (biome stripes, island shapes).
Next steps in order: run bridge_plans seed 4 (and free_cities s3) pictures, fix wall gaps; GPU frames
`REALM_REGION=1 bridge_frames.gd seed=4 years=100 start=hamlet_1` (spawn, inn door prompt, inn card, morning) and
the wall/district frames; gates: lint (datalint, input_lint --strict-raw, raw_rng_lint), map_layers_check,
test_settlement_* (planner, reasons, start, services, places), test_m6_integrated, test_player_words,
shipped_cache_check with GDRUN_KEEP_APPDATA=1; then step 4.
