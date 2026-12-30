# Region plan format (`realm-region-plan`, version 1)

The region plan is the frozen description of one Living Valley: where the river runs, where the hamlets,
roads, bridges and dungeon sites are, how high the ground is meant to be, and which biome owns which ground.
It is plain data. It says nothing about voxels, sections, tiles or meshes: every consumer (terrain paging,
hamlet site plans, biome palettes and flora, caravans) builds its own representation from it.

- Code: `game/world/region/region_plan.gd` (constants, pure sampling, digest, JSON codec),
  `region_planner.gd` (the planner), `region_plan_inputs.gd` (knobs and registries to planner inputs),
  `region_plan_validator.gd` (the rules below, as code).
- None of the scripts has a `class_name`. Use `const RegionPlan := preload("res://world/region/region_plan.gd")`.
- Version constant: `RegionPlan.VERSION` (int). `RegionPlan.FORMAT` is `"realm-region-plan"`.

## 1. Compatibility promise

- `version` goes up by one when a key is removed, renamed, changes type, unit or meaning. Adding a new optional key
  does not change the version. Consumers must ignore keys they do not know and must refuse a plan whose `version`
  they do not know.
- `planner_rev` (int, optional, added at planner revision 2) goes up by one when the planner's output for the same
  inputs changes while the layout stays the same (the goldens change with it). A plan without the key is revision 1.
  Consumers read every revision of a `version` the same way; a saved plan stays valid under a newer revision, it is
  only no longer what the planner would make today. `RegionPlan.PLANNER_REV` is the current one.
  (Until planner revision 2 this paragraph said `version` goes up for output changes too; that duty moved here so
  that consumers built to version 1 keep working.)

  | `planner_rev` | Commit | What changed in the output |
  |---|---|---|
  | 1 (no key) | `ad0d6ad7` | first plans |
  | 2 | `2d900ce6` | every dungeon site gets a trail (cells with a dry way to a road are preferred, a failed cell is refused and the next tried, last resort a trail with a bridge); roads never cross without a shared node; a road ending near a river crossing no longer overshoots its node and hooks back |
| 3 | fifth C session (README "Changes for consumers") | the river's `surface_y` covers Belorgard's own bed above its falls (input `basin_reach`, section 4): from the basin's north border to the falls each point is at least `RegionPlan.REACH_DEPTH_M` (0.95 m; a rules file may override it as `rules.river.reach_depth_m`) over the highest bed from there down to the falls, rounded up to 1/16 m, and the upstream river climbs from that level. The river's levels, and the elevation, hamlet `ground_y`, bridge levels and routes that follow them, move |
- A plan is never edited after `RegionPlanner.plan()` returns. Treat it as read-only; `duplicate(true)` before
  changing anything for an experiment.

## 2. Frame, units, types

- Metres. `x` is east, `z` is south (the basin's river enters at `z = -258` and leaves at `z = +258`), `y` is up.
  The origin is the centre of the Belorgard basin (its crossroads). Heights share the basin's vertical frame
  (basin lower river surface `y = -1.6`).
- A 2D position is a `Vector2(x, z)`. A polyline is a `PackedVector2Array` of `(x, z)`.
- In-memory types: `Dictionary`, `Array`, `int`, `float`, `String`, `bool`, `Vector2`, `PackedVector2Array`,
  `PackedFloat32Array`, `PackedByteArray`. Nothing else (no `StringName`, no objects, no nodes).
- `RegionPlan.to_json_text(plan)` / `RegionPlan.from_json_text(text)` convert to and from JSON text without loss
  (section 9). The round trip keeps the digest.

## 3. Determinism and the digest

- Same inputs (section 4) give the same plan on every machine. The planner reads no clock, no OS state, no
  scene tree and no global RNG. Every random choice is a `RealmRng` draw keyed by `(seed, entity, stream, key, n)`.
- The planner's arithmetic on doubles is limited to `+ - * /`, `sqrt`, `floor`/`round`, comparisons and integer
  hashing. These are exactly specified by IEEE 754, so Windows and Linux agree bit for bit. No `sin`, `cos`,
  `pow`, `exp`, `atan2` or any other C-library function whose last bit differs between libraries is used.
  Directions are unit vectors made by normalising (a `sqrt`), never angles.
- Every stored number is quantised before it is stored:

  | Quantity | Step | Stored as |
  |---|---|---|
  | positions, polyline points, lengths, radii, half widths | 1/16 m | float |
  | heights (`y`, elevation samples, water surfaces) | 1/16 m | float |
  | unit directions | 1/1024 | float |
  | biome weights | 1/255 | byte; the K bytes of one sample add up to exactly 255 |
  | shares and scores kept for information | 1/1024 | float |

- One exception: the basin's own river and road points are kept exactly as the basin's sampling makes them
  (32-bit floats from additions and multiplications only), not snapped, so that they stay equal to the live
  builder's splines.
- `digest` is the lower-case hex SHA-256 of `RegionPlan.canonical_text(plan)` with the `digest` key left out.
  Canonical text: dictionaries with keys sorted as strings; `int` in decimal; `float` as `f` followed by
  `round(value * 1024)` in decimal; `Vector2` as `v(x,z)` with both parts scaled the same way; strings
  JSON-quoted; `PackedVector2Array` and `PackedFloat32Array` as their length and the SHA-256 of their values
  scaled by 1024, rounded and written as little-endian signed 32-bit integers; `PackedByteArray` as its length
  and SHA-256. `RegionPlan.compute_digest(plan)` does this; `RegionPlan.verify_digest(plan)` checks it.
- Goldens in `game/world/region/tests/test_region_plan.gd` are these digests, measured on Linux.

## 4. Inputs

`RegionPlanner.plan(inputs)` takes one dictionary. `RegionPlanInputs.build(seed, settlements, focus_settlement_id,
overrides)` makes it from the journey's data and the registries under `data/`:

| Key | Meaning |
|---|---|
| `seed` | the journey's world seed (int) |
| `settlements` | the Chronicle's settlement records (`Chronicle.get_settlements()`): `id`, `name`, `x`, `z`, `population`, `tier`; other keys are ignored. Optional `culture` is passed through |
| `focus_settlement_id` | the Chronicle settlement that is the hub (Belorgard). 0 = the lowest id |
| `knobs` | resolved values of the knobs in section 10 (numbers and strings, never enum labels that need the schema) |
| `biomes` | the surface biomes of `data/biomes/` reduced to `id`, `default_weight`, `habitability`, `placement` ranges, `river`, POI table |
| `pois` | `data/biomes/_pois.json` reduced to `id`, `tags` |
| `rules` | `data/world/region_rules.json`: every tunable of the planner, and the kind names it writes, except the three reach constants of revision 3 (`RegionPlan.REACH_*`): every `data/world/*.json` is part of the shipped world caches' key, so they stay in code and the file stays as it was |
| `basin` | `data/world/region_basin.json`: the Belorgard basin's extent, river and road control points, bridge, exits |
| `basin_reach` | (planner revision 3; optional, absent = no lift) Belorgard's river bed above its falls for this `seed`: `{z, bed}` (`PackedFloat64Array`s, `z` rising downstream), stations every `RegionPlan.REACH_STEP_M` (0.5 m; override `rules.river.reach_step_m`) along the basin's river from its north border to the first `surface_steps` boundary, `bed` the highest ground within `RegionPlan.REACH_PROBE_M` (1.5 m; override `rules.river.reach_probe_m`) of the river's middle, rounded to 0.25 m, from the live `ValleyLandscapeBuilder.sample_height` (Belorgard's ground depends on the seed). It stops early where the channel is already under the basin's upper water. Not echoed into the plan and not in `data_digest` |

Every name the planner writes into a plan (biome ids, POI ids, road kinds, site kinds, node kinds) comes from
these inputs. The planner has no theme branch and no built-in noun.

## 5. Top-level keys

| Key | Type | Meaning |
|---|---|---|
| `format` | String | `"realm-region-plan"` |
| `version` | int | 1 |
| `planner_rev` | int | optional; planner revision (section 1). 3 today; absent means 1 |
| `seed` | int | the world seed |
| `inputs` | Dictionary | echo: `knobs` (resolved), `focus_settlement_id`, `settlement_ids` (Chronicle ids used, hub first), `data_digest` (SHA-256 of the canonical text of `biomes`, `pois`, `rules`, `basin` as given) |
| `bounds` | Dictionary | `size_m`, `half_m`. The valley is the square `[-half_m, +half_m]` on both axes |
| `basin` | Dictionary | section 6 |
| `elevation` | Dictionary | section 7 |
| `biomes` | Dictionary | section 7 |
| `river` | Dictionary | section 8 |
| `hamlets` | Array of Dictionary | section 8 |
| `nodes` | Array of Dictionary | road graph nodes, section 8 |
| `roads` | Array of Dictionary | section 8 |
| `bridges` | Array of Dictionary | section 8 |
| `sites` | Array of Dictionary | dungeon sites (and later kinds), section 8 |
| `stats` | Dictionary | counts and timings-free summary for people; not a contract |
| `digest` | String | section 3 |

## 6. The basin

`basin`: `id` (String), `half_m` (256), `skirt_m` (64), `biome` (the biome id the basin's hand-made look stands
for), `exits` (Array).

- Inside `|x| <= half_m and |z| <= half_m` the existing Belorgard design is the truth: its height function, its
  river, its six roads, its bridge, its site plan. The plan repeats the basin's river and roads **unchanged**
  (same Catmull-Rom control points, same sampling, so the points equal `ValleyLandscapeBuilder.river_spline` and
  `road_splines`) and marks them `basin: true`. The plan's `elevation` and `biomes` samples inside the basin are
  planning approximations only.
- From `half_m` to `half_m + skirt_m` a consumer blends from the basin's own border value to the plan's value.
- `exits`: where the region joins the basin. Each: `id`, `kind` (`"road"`, `"river_in"` or `"river_out"`),
  `pos` (the basin spline's own end point), `dir` (unit vector pointing out of the basin), `ref` (road id or
  river id). A region road that starts at a road exit has that exit's `pos` as its first point and leaves along
  `dir`. The region river's upstream part ends on the `river_in` point; the downstream part starts on the
  `river_out` point.

## 7. Sampled fields

Both fields are square lattices of samples (not cells): sample `(i, j)` is at
`x = origin + i * cell_m`, `z = origin + j * cell_m`, `i` and `j` in `0 .. n - 1`, and `origin = -half_m`.
`(n - 1) * cell_m = size_m`. Index: `j * n + i`.

`elevation`: `cell_m`, `n`, `origin`, `min_y`, `max_y`, `data` (`PackedFloat32Array`, `n * n` heights in metres).
- It is the design ground: the macro relief the terrain lane should build outside the basin, with hamlet pads
  levelled. The river channel is **not** cut into it (a 20 m lattice cannot hold a 10 m channel): beside the
  river the samples are bank level, and the consumer carves the channel from the `river` record
  (bed = `surface_y - depth_m` inside `half_width`). Detail below `cell_m` is the terrain lane's own.
- `RegionPlan.elevation_at(plan, x, z)` is the bilinear sample (clamped to the bounds).

`biomes`: `ids` (Array of K biome ids from the registry, sorted by id), `cell_m`, `n`, `origin`, `data`
(`PackedByteArray`, `n * n * K`; the K weights of sample `(i, j)` start at `(j * n + i) * K`), `share` (Array of
K floats: the fraction of samples where that biome has the largest weight).
- `RegionPlan.biome_weights_at(plan, x, z)` returns K floats that add up to 1: the bilinear blend of the four
  surrounding samples' bytes, divided by 255. This is the **pure sampling function**; it reads only the plan.
- `RegionPlan.dominant_biome_at(plan, x, z)` returns the id with the largest weight there (ties: the earlier id).
- K is `biomes.target_count` (0 = automatic, which is 6 for a valley) limited to the eligible biomes.

## 8. Features

`river`: `id`, `points` (north to south: a later index is downstream, and in version 1 every point has a larger
`z` than the one before), `half_width` and `surface_y` (`PackedFloat32Array`, one per point; `surface_y` never
rises going downstream; from planner revision 3 it also covers Belorgard's own bed above its falls by
`RegionPlan.REACH_DEPTH_M`, so in-basin `surface_y` above the falls can stand over the basin's `surface_steps` level),
`basin_range` (`[first, last]` indices of the basin's own points), `depth_m` (water
depth at the centre line outside the basin).
- `RegionPlan.river_at(plan, x, z)` returns `{edge_m, half_width, surface_y, index}`; `edge_m` is negative in the
  water. In-basin widths and surfaces are nominal (the basin's builder knows the millpond and the falls).

`hamlets` (hub first): `id` (`"hub"`, `"hamlet_1"`...), `kind` (from rules), `hub` (bool), `settlement_id` (the
Chronicle id, 0 if none was available), `name` (the Chronicle's name, `""` if none), `synthetic` (bool: true when
the Chronicle had too few settlements), `pos`, `radius_m` (the levelled pad a site plan may fill), `ground_y`,
`biome` (dominant biome at `pos`), `culture` (passed through or `""`), `population`, `tier`, `node` (its road
node id). The hub has `pos = (0, 0)` and the basin as its ground (its `radius_m` and `ground_y` are nominal: the
basin's own design is the truth there). There are 3 or 4 other hamlets.
- Which settlements: the hub is `focus_settlement_id` (0 = the lowest id); the others are the Chronicle settlements
  nearest to it on the Chronicle's map. This is not the rule `ValleyMap.build_from_chronicle` uses
  today (focus, then the lowest ids), so a plan hamlet and the session roster's hamlet at the same index are in
  general different settlements. Match them by `settlement_id`, never by order; `inputs.settlement_ids` lists the
  plan's, hub first.
- `synthetic` is true exactly when `settlement_id` is 0: such a hamlet stands for no Chronicle settlement and must
  not be matched to a roster entry.

`nodes`: `id`, `kind` (`hub`, `gate`, `hamlet`, `junction`, `edge`, `site`; names from rules), `pos`, `ref` (hamlet,
exit or site id, or `""`). Ids: the hub's node is `hub`; a gate node has its basin exit's id; a hamlet's or site's
node has the hamlet's or site's id; the rest are `junction_N` (roads meet or end) and `edge_N` (a highroad
leaves the valley there, on the bounds). A node's `kind` is the rules' edge kind exactly when its id starts with
`edge_`; there are as many edge nodes as road exits.

`roads`: `id`, `kind` (from rules; the basin's own roads keep the kind the basin file gives them), `half_width`,
`points`, `length_m`, `from` and `to` (node ids, `""` where a basin lane ends at no node), `basin` (bool),
`bridges` (ids of the bridges on it). Region roads run node to node and never enter the basin square. The graph
of roads with both ends named connects every hamlet to the hub. Three kinds are written outside the basin
(names from `rules.kinds.road`): a highroad from each basin gate on to the valley's edge, lanes from hamlets to
the nearest road and between hamlets where the way round is long, trails to dungeon sites. Points are about 10 m
apart; on a bridge the road is straight and square to the river.
- `from` and `to` carry no direction: a road may be written either way round (a highroad's `from` can be the
  junction and its `to` the gate).
- Walking the highroads: a highroad is cut into several roads wherever another road joins it (at a `junction_N`
  node). Every region road with a basin road exit's id at an end is a highroad, and following region highroads from
  that gate through the junctions ends on an `edge` node; each gate reaches an edge node of its own (rule 6c). The
  paged world relies on this (`RegionDesign.highroad_from`). The walk takes, at each node, the first unused region
  highroad in `roads` order that ends there; rule 6c walks the same way. An edge node lies exactly on the bounds
  (`|x|` or `|z|` equals `bounds.half_m`); the paged world runs the highroad on outward from it (test RGN-I1).
- Lanes join a highroad only at a node, never at a gate. A trail (planner revision 2) may carry a bridge (a
  footbridge: `half_width` is the trail's plus 0.5 m).

`bridges`: `id`, `road` (road id), `pos` (on the river centre line), `dir` (unit vector along the deck),
`length_m` (bank to bank plus abutments), `half_width`, `water_y`, `deck_y`, `basin` (bool). Every place a road
crosses the river has one, and a road is over water only on a bridge.

`sites`: `id`, `kind` (from rules), `poi` (a POI id from `data/biomes/_pois.json` taken from the local biome's
POI table), `pos`, `ground_y`, `biome`, `seed` (int, for the site's generator), `node` (road node id, `""` if the
site has no trail), `basin` (false in version 1). From planner revision 2 every site has a trail in every plan the
test sweeps (`""` stays legal and is counted in `stats.sites_untrailed`); a trail may cross the river on a bridge.

### great_water (only in a country that has one)

A sea, or a lake too wide to see over, to the south; the river runs into it. Laid by `GreatWater.lay` when the knob
`world.great_water` is `always`, or `auto` and the world's own draw says so (`region_rules.json` great_water.p, four in ten).

| key | meaning |
|---|---|
| `level` | the height of its still surface; the river is level with it from `mouth` on |
| `kind`, `salt`, `hot` | `sea` or `lake`; salt or sweet; a hot land's (mangrove for reeds) |
| `mouth`, `ux`, `uz`, `v0` | where the river meets it; the way out to open water; the shore line's first station |
| `land` | how far the land reaches at each station, 8 m apart along the shore |
| `kinds`, `highs` | the kind of shore there (0 beach, 1 cliff, 2 marsh, 3 fjord) and how high it stands |
| `arms` | a fjord's arms: x, z, half width, every 12 m inland |
| `isles` | islands: x, z, radius, how round, height |

Nobody computes with these but `GreatWater.field`, which makes the grid of true distances to the shoreline that the planner, the
design and the kernel read. Ask the design: `great_edge(x, z)` (metres, negative on the water) and `shore_at(x, z)`.

## 9. JSON form

`to_json_text` writes the same tree with: `Vector2` as `{"_t":"v2","v":[x,z]}`; `PackedVector2Array` as
`{"_t":"v2a","v":[x0,z0,x1,z1,...]}`; `PackedFloat32Array` as `{"_t":"f32","v":[...]}`; `PackedByteArray` as
`{"_t":"u8","hex":"..."}`; every `int` as `{"_t":"i","v":"<decimal>"}` (JSON has one number type and a seed can
be above 2^53); every bare JSON number is a float. Floats are multiples of 1/1024 at most, so their decimal text
is exact.

## 10. Knobs honoured

Values are the resolved numbers (`RegionPlanInputs` reads enum values from `data/config/schema.json`).

| Knob | Effect on the plan |
|---|---|
| `world.size`, `world.size_km` | `bounds.size_m` = `rules.size.base_m + rules.size.per_km_m * km`, clamped and snapped (medium, the default, is 2000 m; tiny 1600; huge 2800) |
| `world.mountainousness` | relief amplitude and the river's fall |
| `world.climate` | mean temperature: which biomes fit |
| `world.climate_spread` | size of the temperature and rainfall variation across the valley |
| `world.climate_axis` | direction of the temperature gradient (`north_south`, `radial`, `noise`) |
| `world.rainfall` | mean rainfall |
| `world.dungeon_density` | number of dungeon sites (`rules.dungeons.per_km2 * area * density`, rounded, capped) |
| `settlement.density` | 3 outlying hamlets, or 4 when `density * (size_m / 2000)^2 >= rules.hamlets.density_for_max` |
| `biomes.target_count` | K (0 = automatic) |
| `biomes.enabled`, `biomes.weights` | which biomes may appear and how strongly |
| `biomes.patch_scale_km` | size of biome regions |
| `biomes.climate_fidelity` | 1 = strict climate envelopes, 0 = patchwork |
| `biomes.edge_blend_m` | width of the blend between neighbouring biomes |

## 11. Validity (what `RegionPlanValidator.validate(plan)` checks)

`validate(plan, inputs, opts)` returns `{ok, errors: Array[String]}`. `inputs` (the planner's inputs) may be
`{}`: then the checks that need the rules or the basin file (spacing, site count, the basin copy) are skipped.

1. Shape: every key of sections 5 to 8 is present with the right type; `format` and `version` match; the digest
   verifies; all numbers are on their quantisation step.
2. Bounds: every point, hamlet, node, bridge and site is inside the bounds.
3. Basin: no region road point, hamlet pad or site lies inside the basin square (road points at an exit are
   allowed); the river's basin points and the basin roads equal the basin input.
4. River: `z` increases along the points; `surface_y` never rises; it spans the valley from the north edge to the
   south edge; the upstream and downstream parts meet the basin's points exactly.
5. Hamlets: 3 or 4 outlying hamlets (4 or 5 with the hub); centres at least three quarters of
   `rules.hamlets.min_spacing_m` apart (scaled down for valleys under 2 km); the whole pad clear of the river, the
   basin and the edge; the design ground within the pad within 1.5 m of `ground_y`; `biome` is the dominant biome
   at the centre.
6. Roads: each has at least 2 points; the first and last point are its nodes' positions; every hamlet is
   reachable from the hub; every river crossing has a bridge and no road vertex is in the water off a bridge.
   6b. (planner revision 2) No two roads cross except at a shared point, i.e. a node; at least one of the pair
   must be a region road (the basin's own lanes are the basin's business).
   6c. (added after planner revision 2; no output change, every plan the planner made already met it) Every region
   road with a basin road exit at an end is a highroad (`rules.kinds.road.trunk`), and following region highroads
   from each such exit ends on an edge node of its own. Needs `inputs.rules`; skipped with `opts.minimal`.
7. Sites: count as the knob asks (fewer only if the valley has no room, which is reported in `stats`); at least
   `rules.dungeons.min_spacing_m` apart; clear of hamlet pads, river and basin; `poi` is in the registry input.
   7b. (planner revision 2) A site whose `node` is set is reachable from the hub by road.
8. Biomes: `ids` has K entries; every sample adds up to 255; with K of 6 or more every biome's `share` is at
   least `rules.biomes.min_share_valid`.
9. (planner revision 2) `planner_rev`, when present, is an int from 1 to `RegionPlan.PLANNER_REV`.
3b. (planner revision 3; with `inputs.basin_reach` and `planner_rev` 3 or more) every river point down to the last
   reach station has `surface_y` at least the highest `bed` from its latitude down to the falls plus
   `RegionPlan.REACH_DEPTH_M` or its rules override (1/32 m tolerance).

`opts.minimal = true` skips rules 5 (count), 6c, 7 (count) and 8 (share) for skeleton plans.

## 12. Who reads what

| Consumer | Reads |
|---|---|
| Terrain (paging the valley's field) | `bounds`, `basin` (truth inside, blend over the skirt), `elevation`, `river` (carve the channel, water surface), `roads` and `bridges` (cut and deck), hamlet `pos` / `radius_m` / `ground_y` (level pads) |
| Hamlet site plans | `hamlets` (settlement id, pad, biome, culture), the roads that end at the hamlet's node (which way the street runs), `RegionPlan.elevation_at` |
| Biome palettes, flora, weather | `biomes.ids`, `RegionPlan.biome_weights_at`, `RegionPlan.dominant_biome_at` |
| Caravans, map, consequences | `nodes` and `roads` as a graph (`from`, `to`, `length_m`), `bridges`, `sites` (`poi`, `seed`, `node`), hamlet `settlement_id` |

## 13. The wide country (journeys begun from 24 December 2026)

A plan with the key `wide` is of the wide country: home's own hamlets as ever, and beyond them a real town, a real and far city of the
Chronicle, villages, and ways between them. Everything above holds for it but what this section says. `version` and `planner_rev` are
unchanged: a reader that ignores keys it does not know reads a wide plan rightly.

- **Which journeys.** `ValleySession.country_rev` (save chunk `TRVL`), set when a journey is begun (`RegionSwitch.WIDE`, 1) and kept
  for its life. 2 (`RegionSwitch.MOUTHS`, what new journeys get) is the near country by `data/world/region_rules.json` alone. 0, or a save
  without it, is the first country (0e1889845): the same with what those rules and `_pois.json` have changed since put back
  (`RegionPlanInputs.FIRST_RULES`, `FIRST_MOUTHS`), its barrow arches and its own finder of wild places; `test_country_kept` holds it. For 1,
  `RegionPlanInputs.build(..., country_rev)` lays `rules` of `data/themes/fantasy/lands/wide_country.json` over those rules. That file is
  not under `data/world`, whose files are the key of the shipped caches.
- **Where the plan is kept.** With the journey (`RegionLay.plan`, about 200 KB; a near one the same way, about 40 KB), so a planner that changes later does not move a journey
  begun before; and on disk by a hash of its inputs and of the planner (`region_plan_shelf.gd`, `user://cache/plan_*.bin`), so the menu
  can make it while the player makes his character.
- **`bounds`:** as small as holds town and city with `far.edge_m` behind them. Home stays in the middle; `half_m` is at most 3920.
- **`hamlets`:** more than four. New optional key `part`: `"town"`, `"city"` or `"village"`; absent on the hub and home's own. Exactly one
  town and one city. `tier` is the Chronicle's own: where a world has no city its greatest place has the part `city` with the tier it
  has, and `stats.far_stands_in` names it. **Ask `tier` whether a place is a city, and `part` where it stands.**
- **Distances:** of the two, the one nearer in the Chronicle stands within `far.bands_m[0]` of home and the other within `bands_m[1]`. A
  village stands between those it lies between. Bearings are the Chronicle's, within some 10 degrees as the ground allows.
- **Roads:** a gate's highroad runs through the town, the city or both (rule 6c holds: it still ends on an edge of its own). Lanes make
  a second way, so that home, town and city lie on a ring. Trails run to ground with no way near it, each to a dungeon's mouth.
- **`wide`:** `rev` (1), and what the lanes that fill the country read: `places` (WildCountry's rules), `dens` (WildCountryNests'),
  `pois` (PoiSetpiecePlan's).
- **`biomes`:** fewer, wider lands. No piece under `scrap_km2` but the largest of its kind; lands side by side agree in heat and rain
  (`RegionPlanner.lands_agree`), or a third lies between them. `stats.lands_at_odds` counts what could not be helped.
- **Validity:** rule 5 counts home's own hamlets apart from the others and wants one town and one city; rule 7 counts the dungeons at the
  trails' ends (`stats.wild_sites`) as well.

Tests: `test_wide_country` (many seeds and climates), `test_wide_places` (nowhere empty), `test_wide_far` (far ground),
`test_wide_journey` (by keys, with a save in the city), `test_far_words`.
