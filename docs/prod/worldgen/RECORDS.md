# World atlas records (worldgen lane)

The atlas is the world layer above the region planner, SettlementPlanner, the dungeon grammar and the biome
builders. From the journey seed and the New Journey knobs it decides **what exists where** on the whole world:
terrain and climate at coarse scale, biomes, kingdoms, a settlement hierarchy, roads, POIs and dungeon sites.
Partner lanes build what it places. This file is the contract: read the record you need, ask the worldgen lane
(`realm_claude/requests/worldgen.md`) before relying on anything not written here.

Code: `game/world/atlas/` (`WorldAtlas.generate(inputs) -> Dictionary`, pure, every draw a `RealmRng` draw,
no trig, so Windows and Linux agree). Core rules (numbers, abstract ids): `data/world/atlas_rules.json`.
Theme text (names of kinds, history lines, map tints): `data/themes/fantasy/atlas/`. Core code holds no culture,
biome or fantasy noun: those come from the registries (`data/cultures`, `data/biomes`, `data/structures`).

Status: **v1 draft**. Field names below are fixed; new fields may be added (readers must ignore unknown keys).
A field is only removed or renamed with a version bump and a note here.

## Frames and units

- World frame: metres, origin at the world's **north-west corner**, `x` east, `z` south, `0..size_m` on both axes.
  `vox` fields are the same point in Chronicle voxels (`metres * 16`, integers).
- Positions are `[x, z]` arrays of floats (JSON-safe); heights are metres above sea level (`ground_y_m`).
- Ids are strings with a kind prefix: `k3` kingdom, `s17` settlement, `r42` road, `c5` crossing, `p88` POI,
  `d12` dungeon site, `v4` river. They are stable for a seed and knob set, and ordered by creation.
- Regions cut from the atlas (`WorldAtlas.cut_region(atlas, centre, size_m)`) use the region planner's frame:
  metres, origin at the region centre, `x` east, `z` south (docs/slice/region/PLAN_FORMAT.md).

## Top level

```
{
  "format": "realm-world-atlas", "version": 1,
  "seed": int, "knobs": {...resolved knobs the atlas read...},
  "size_m": float, "cell_m": float, "grid_n": int,          # grid_n * grid_n cells, cell (i, j) centre = ((i+0.5)*cell_m, (j+0.5)*cell_m)
  "grid": {...per-cell arrays, see Biome cell...},
  "biomes": [{"id", "cells", "share"}],                     # biome index -> registry id; only biomes present
  "kingdoms": [Kingdom], "settlements": [Settlement], "roads": [Road], "crossings": [Crossing],
  "rivers": [River], "lakes": [Lake], "pois": [PoiSite], "dungeons": [DungeonSite],
  "start": {"settlement": "s..", "pos": [x, z]},
  "stats": {...counts per tier, per kind, timings...}
}
```

## Biome cell

`WorldAtlas.cell_at(atlas, x, z) -> Dictionary` (nearest cell; bilinear for height):

| field | type | meaning |
|---|---|---|
| `biome` | String | registry id (`data/biomes/<id>.json`) |
| `height_m` | float | ground height above sea level (negative under the sea) |
| `water` | String | `""` land, `"sea"`, `"lake"`, `"river"` |
| `river_flow` | float | upstream catchment in cells (0 off rivers); rivers are cells with flow >= the river threshold |
| `temperature_c` | float | mean annual, after altitude lapse |
| `rainfall` | float | 0..1 |
| `kingdom` | String | `k..` or `""` (wild or unclaimed land) |
| `coast_m` | float | distance to the nearest sea cell |
| `slope` | float | rise over run, 0..~1.5 |

The raw arrays live in `grid`: `height` (PackedFloat32Array), `biome` (PackedByteArray, index into `biomes`),
`water` (PackedByteArray: 0 land, 1 sea, 2 lake, 3 river), `flow` (PackedFloat32Array), `temp`, `rain`
(PackedFloat32Array), `kingdom` (PackedByteArray: 0 none, k index + 1).

## Kingdom

| field | type | meaning |
|---|---|---|
| `id`, `name` | String | `name` from the ruling culture's name grammar |
| `culture` | String | ruling culture id (`data/cultures/<id>.json`), chosen by how well its `seeding.homeland_biomes` fit the territory |
| `major` | bool | from `politics.realm_count` (majors) and `politics.minor_realms` (minors) |
| `capital` | String | settlement id; tier `capital` |
| `colour` | `[r, g, b]` 0..1 | map colour |
| `heraldry` | Dictionary | `{"division", "field", "charge_tincture", "charge_family", "charge"}`: palette tincture ids and a charge from the theme's `heraldry.json`, drawn from the culture's `heraldry` block |
| `government` | String | abstract: `monarchy`, `council`, `theocracy`, `clan_moot`, `horde` (culture-weighted) |
| `relations` | `{kid: String}` | `allied`, `friendly`, `neutral`, `rival`, `war` (symmetric) |
| `founded_year` | int | years before the journey's year 0 (negative) |
| `history` | Array[String] | 3-6 short founding-history lines (theme text templates) |
| `territory_cells`, `biomes` | int, `{id: cells}` | land held |
| `settlements` | Array[String] | ids, capital first |

## Settlement

| field | type | meaning |
|---|---|---|
| `id`, `name` | String | name from the settlement culture's grammar |
| `tier` | String | `farmstead` (1-3 buildings), `hamlet` (6-15), `village` (20-40), `town` (60-120), `city` (150-400), `capital` (seat of a kingdom: city-sized, larger when `settlement.max_tier` = metropolis) |
| `tier_rank` | int | 0 farmstead .. 5 capital |
| `kind` | String | key of `data/structures/settlements.json` `kinds`: `hamlet`, `village`, `market_town`, `city`, `capital`, `port`, `mining_camp`, `fortress_town`, `monastery_town` (farmsteads use `hamlet`) |
| `buildings` | int | target building count for the planner (inside the tier range) |
| `population` | int | people |
| `pos`, `vox` | `[x, z]` | centre (metres / voxels) |
| `radius_m` | float | footprint radius the planner may use (grows with `buildings`) |
| `ground_y_m` | float | mean ground height over the footprint |
| `biome`, `culture`, `kingdom` | String | `kingdom` `""` for free holds |
| `wealth` | float | 0..1 (resources, trade, tier, kingdom) |
| `walls` | String | `none`, `hedge`, `palisade`, `curtain`, `double` (curtain plus inner ring) |
| `gates` | int | gatehouses when walled (one per arriving road of rank `lane` or better, min 1) |
| `districts` | Array[String] | district ids from `settlements.json` `districts` (towns and up) |
| `layout` | String | layout id (`organic`, `grid`, `radial`, `linear`, `scattered`, ...) from the culture and kind |
| `square` | bool | has a market square (towns and up, and some villages) |
| `castle` | String | `""`, `motte`, `keep`, `castle`, `citadel` |
| `founding` | String | `found.ford`, `found.crossroads`, `found.harbour`, `found.resource`, `found.shrine`, `found.mine`, `found.pass`, `found.border`, `realm seat` |
| `needs` | `{"required": [..], "typical": [..], "optional": [..]}` | structure type ids (`data/structures/types/*.json`) the place must / should / may have; counts are repeated ids (`["temple", "temple"]`). Alternatives (`a|b`) and culture variants are resolved already. |
| `river`, `coast` | bool | on a river / on the coast |
| `roads` | Array[String] | road ids that end here |
| `chronicle_tier` | int | 0..4, the Chronicle's `tier_for_pop` of `population` |

## Road

| field | type | meaning |
|---|---|---|
| `id` | String | |
| `rank` | String | `royal` (capital to capital and to its cities), `highroad` (towns and cities), `lane` (villages, hamlets), `track` (farmsteads, POIs), `sea_lane` (ferry or ship link between land masses) |
| `from`, `to` | String | settlement ids (or a POI / dungeon id for tracks) |
| `points` | `[[x, z], ...]` | polyline in metres, simplified, along the routed ground |
| `length_m` | float | |
| `crossings` | Array[String] | crossing ids on this road |

## Crossing

`{"id", "kind": "bridge" | "ford" | "ferry", "pos": [x, z], "road", "river_flow", "span_m"}`. Bridges where a
road of rank `lane` or better crosses a river above the ford limit; fords on small rivers and tracks; ferries on
wide rivers when no bridge is allowed, and at each end of a `sea_lane`.

## River, Lake

River `{"id", "points": [[x, z]...], "flow": [..per point], "mouth": "sea" | "lake" | "edge"}` (source to mouth).
Lake `{"id", "cells", "centre": [x, z], "level_m"}`.

## POI site

| field | type | meaning |
|---|---|---|
| `id` | String | |
| `kind` | String | category: `ruin`, `shrine`, `watchtower`, `bandit_camp`, `mine`, `standing_stones`, `battlefield`, `lair`, `landmark`, `camp`, `grave` |
| `poi` | String | registry id from `data/biomes/_pois.json` (or a structure type id for `watchtower`) |
| `pos`, `ground_y_m`, `biome`, `kingdom` | | never in water |
| `near` | String | nearest settlement id |
| `road` | String | track id to it, or `""` |
| `story` | String | one line (theme template), e.g. why the battlefield is there |
| `tags` | Array[String] | the registry tags |

## Dungeon site

| field | type | meaning |
|---|---|---|
| `id` | String | |
| `origin` | String | `data/dungeons/site_kinds.json` origin: `ruin_keep`, `mine`, `cave`, `crypt` |
| `poi` | String | entrance POI id (`ruined_tower`, `cave_mouth`, `sunken_temple`, ...) |
| `depth_tier` | int | 1..6 inside `dungeon.depth`; deeper further from capitals and roads, and in harsh biomes |
| `danger` | float | 0..1 |
| `pos`, `ground_y_m`, `biome`, `kingdom`, `near`, `road` | | as POI |
| `seed` | int | per-site seed for the dungeon grammar |

## Knobs the atlas obeys

`world.seed`, `world.size` / `world.size_km`, `world.aspect` (square only in v1), `world.landmass`, `world.sea_level`,
`world.mountainousness`, `world.river_density`, `world.lake_density`, `world.climate`, `world.climate_spread`,
`world.climate_axis`, `world.rainfall`, `world.wilderness_share`, `world.dungeon_density`, `world.poi_density`,
`biomes.enabled`, `biomes.weights`, `biomes.target_count`, `biomes.patch_scale_km`, `biomes.climate_fidelity`,
`settlement.density`, `settlement.size_distribution`, `settlement.max_tier`, `settlement.walls_threshold`,
`politics.realm_count`, `politics.minor_realms`, `politics.war_frequency`, `politics.independents`,
`culture.count`, `culture.enabled`, `culture.weights`, `culture.border_blend`, `factions.bandits`,
`monsters.pressure`, `content.ruin_frequency`, `dungeon.depth`. The atlas test suite plants a fault per knob.
