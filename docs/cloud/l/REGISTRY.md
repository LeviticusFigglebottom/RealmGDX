# Cloud L, registry lane: climate gaps in the biome registry

*2026-12-18, branch `claude/cloud-l-registry` (base `claude/cloud-l-lands`). Data: `data/biomes/`. Pictures and the
coverage script: `docs/cloud/l/registry/`.*

## 1. What changed

**Three new biomes** (`rollout: catalogue`, full `realm-biome/1` files, in `_index.json` after `karst`):

| id | name | family | placement T C / rain / elev m, slope_max | top (turf) ramp `roles.top` | distinct_from |
|---|---|---|---|---|---|
| `olive_terraces` | Olive Terraces | temperate | 15..21 / 0.3..0.62 / 10..800, 1.2, coast prefer | `terraceturf` #8a8a46 #9a9852 #7a7c3c #a6a05e #6e7236 | the only biome built from terrace steps (terrain `terrace_m` 1.5) and the only Mediterranean summer land |
| `laurel_forest` | Laurel Cloudwood | temperate | 14..22 / 0.62..1.0 / 0..1400, 1.2 | `laurelfloor` #36502e #405c34 #2e4628 #4a663a #3a4a2a | the only forest that is warm and evergreen outside the tropics, wrapped in cloud (fog drip) |
| `cactus_scrub` | Cactus Scrub | arid | 20..38 / 0.1..0.3 / 0..1400, 0.9 | `caliche` #d6c39c #c8b38a #e2d2ae #bca57e #ccbc96 | the only land whose trees are succulents, between the bare dunes and the grass savanna |

Each has: placement with adjacency, terrain with strata, a palette of 7-8 hand-picked local groups plus inherited
reference groups (art rules BIOMES.md section 5: 3-5 shades, semantic sway, no glow), water, flora with `planned:`
ops and fill-operation recipes, ground cover, fauna, monsters (families from `monsters.species_set`), weather,
matter, POIs with at least two dark ones, settlement materials, 3 quirks each with globally unique ids on
registered systems / knob `biomes.quirk_intensity` / stream `biome.quirks`, ambience and distinct_from.

- **olive_terraces.** Flora: `planned:olive_tree` (leaning twisted olivebark taper, 3-5 sparse oliveleaf blobs,
  planted in rows along the terrace contour), `planned:cypress` (one tall pinched fill_cone of `cypress`),
  `planned:maquis_scrub` (low maquis thickets on every slope too steep to terrace, maquisbloom flecks), holm oak
  (`oak` op re-paletted), `planned:vine_rows`, limestone outcrops (`boulder`, `drystone`). Settlement walls
  `whitewash` + `drystone`, roof `terracotta` (both shared groups), `layout_bias: terraced_slope`, roof style
  `tile_terracotta`. Dark POIs `crypt`, `sacrificial_altar`, `execution_block`. Quirks `olive_harvest`,
  `terrace_steps`, `cicada_noon`.
  Other local groups: `redearth` (sub), `drystone` (deep/cliff), `oliveleaf`, `olivebark`, `cypress`, `maquis`,
  `maquisbloom` (accent).
- **laurel_forest.** Flora `planned:laurel_tree` (closed glossy canopy), `planned:tree_fern`, camellia (`bush`),
  beard moss (`planned:hang_curtain`), fallen laurels. Dark POIs `witch_hut`, `hanging_tree`. Quirks `cloud_drip`,
  `laurel_crowns`, `bearded_branches`. Local groups `laurelleaf`, `laurelbark`, `treefern`, `beardmoss` (HANG),
  `camellia` (accent), `cloudstone`.
- **cactus_scrub.** Flora `planned:column_cactus`, `planned:agave_rosette`, `planned:paddle_cactus`, creosote
  (`bush`), mesquite (`planned:flat_crown`), bleached snags, varnished boulders. Dark POIs `bone_pit`,
  `gibbet_cage`. Quirks `spine_ground`, `succulent_water`, `flash_bloom`. Local groups `varnish`, `rustrock`,
  `saguaro`, `agave`, `creosote`, `mesquitebark`, `cactusbloom` (accent).

**Envelopes widened** where a neighbour plausibly owns the band (no new biome needed):

| biome | was | now | band it closes |
|---|---|---|---|
| `desert_dunes` | T 22..34 | T 22..40 | hot worlds reach 38-40 C |
| `savanna` | T 20..30, R 0.3..0.6 | T 20..36, R 0.3..0.66 | hot band; seasonal-rain gap below jungle |
| `jungle` | T 22..32, R 0.75..1.0 | T 22..38, R 0.66..1.0 | the 0.6-0.75 rain gap on hot land (monsoon forest) |
| `mangrove` | T 22..32 | T 22..36 | hot coasts |
| `tundra` | T -15..-5, R 0.15..0.5 | T -22..-5, R 0.1..0.85 | wet cold lowland (tussock tundra) and polar desert, 19 % of cold-world land had no envelope |
| `fen` | T 2..12 | T -2..12 | cold mires on wet worlds |
| `steppe` | E 50..800 | E 0..800 | dry plains down to the coast |

Also: `data/world/region_country.json` rows for the three new biomes (how they read as country in a region
plan), `data/dungeons/site_kinds.json` `grammar_biome` mapping (olive_terraces and cactus_scrub to
temperate_meadow, laurel_forest to deepwood; the dungeon roster test requires every registry biome mapped),
`data/world/region_names.json` banner names for the three, `docs/BIOMES.md` section 10 catalogue regenerated from
the data and the counts (40 biomes, 35 surface, catalogue 20).

Map tints are not on this branch (`data/themes/fantasy/maps/biome_tints.json` lives on `claude/prod-worldgen`).
The pictures used `olive_terraces #a3a05a`, `laurel_forest #2f6a3a`, `cactus_scrub #cdb487`; the worldgen lane
should add those (until then `map_sheet.py` draws them in its default tint).

## 2. How the gaps were found

`origin/claude/prod-worldgen` (0ba2b352) checked out read-only at `/home/user/wt-worldgen-ro`; `make` in
`chronicle/` builds the CLI in about 30 s. `chronicle_cli --preset old_empire --years 0 --set world.generator=v2
--map-dump` on seeds 1-6 x six climates: cold, temperate, warm, hot (world.climate), dry (warm, world.rainfall
0.5), wet (temperate, world.rainfall 1.6). 36 maps of 250 x 250 cells, 1.82 M land cells. The registry was
swapped in by pointing `--schema` at a copy of the data folder.

`docs/cloud/l/registry/coverage.py BIOMES_DIR OUT_PREFIX [DUMP_DIR] --tints biome_tints.json` scores every
surface, non-overlay biome with Map v2's own fit (`map_v2.cpp fit`: linear falloff of 4 C, 0.12 rain,
max(60, range/20+40) m) and with the region planner's (`1 / (1 + 3 (d/f)^2)`, f = 15 % of the range, BIOMES.md
section 3), over T -26..42 C x rain 0..1 in four elevation bands, leaving out coast- and river-required biomes and
counting the exotic families (volcanic, arcane, dark; Map v2 halves them) apart. With the dumps it also reports,
per land cell, the Map v2 envelope fit of the biome the cell got.

Land cells of the 36 maps by the fit of the biome they were given:

| climate | inside before | inside after | falloff only before / after | nothing fits before / after |
|---|---|---|---|---|
| all | 40.7 % | 64.0 % | 50.0 / 34.3 % | 9.3 / 1.7 % |
| cold | 43.2 | 65.3 | 37.6 / 32.7 | 19.2 / 1.9 |
| temperate | 46.8 | 58.0 | 52.4 / 41.5 | 0.8 / 0.5 |
| warm | 48.1 | 66.7 | 51.4 / 33.2 | 0.6 / 0.1 |
| hot | 27.9 | 66.4 | 48.7 / 32.3 | 23.4 / 1.2 |
| dry | 33.4 | 63.0 | 64.6 / 36.9 | 1.9 / 0.1 |
| wet | 44.8 | 64.5 | 45.2 / 29.3 | 10.0 / 6.2 |

The empty bands before, by area on real maps:
1. **15-21 C, rain 0.3-0.75** (the band the lead named): temperate_meadow and savanna won only by falloff, karst
   took 15 % of warm worlds. Now olive_terraces (dry side) and laurel_forest (wet side); karst is down to 2 %.
2. **14-22 C, rain 0.62-1.0**: deepwood, jungle and fungal_forest (arcane) by falloff. laurel_forest.
3. **Hot 30-40 C at any rain**: no envelope above 32-34 C; 23 % of hot-world land had nothing. Widened desert,
   savanna, jungle, mangrove.
4. **Hot 0.6-0.75 rain**: the gap between savanna (0.6) and jungle (0.75). Both moved to meet at 0.66.
5. **Hot 20-36 C, rain 0.1-0.3**: between desert_dunes (0.12) and savanna (0.3) on low land (badlands and
   redrock need 100-300 m). cactus_scrub.
6. **Cold -22..-6 C, rain 0.5-0.9, low land**: tundra stopped at rain 0.5, glacier needs 300 m. Tundra widened.
7. **Dry lowland below 50 m, 6-16 C**: steppe started at 50 m. Steppe widened.

Pictures (`docs/cloud/l/registry/`): `coverage_before.png`, `coverage_after.png` (temperature x rain per
elevation band; bright = inside an envelope, dark = falloff only, black = nothing; white dots = sampled land cells
of the 36 maps); `v2_maps_before.jpg`, `v2_maps_after.jpg` (map_sheet.py panels: warm s1, warm s2, hot s1, dry s1,
cold s1, wet s1).

## 3. What is still open

- **Wet cold uplands** (wet worlds, -2..8 C, rain 1.0, 300 m and up): 6 % of wet-world land still has no
  envelope. The natural owner is `highland_moor` (blanket bog) with rain up to 1.0, but highland_moor is in both
  default region plans and widening it changes their content, so it is left for a decision. A `fen` elevation
  widening (to 600 m) was tried and dropped: fen then entered the default `biomes.target_count 8` plan.
- **Above 900 m** the registry is thin except alpine and glacier (the mid-elevation warm band 900-2000 m at
  8-20 C falls back to karst/savanna/jungle by falloff). Real v2 maps rarely go there (4 km worlds peak near 800 m);
  matters for big worlds.
- Map v2 halves exotic families; the planner does not. On warm region plans the planner used to take ashlands and
  fungal_forest; with the new biomes it takes olive_terraces and laurel_forest instead.
- Rain above 0.38 dominates every map (median 0.67 at rainfall 1.0), so dry-band biomes only show on dry worlds.

## 4. Region planner and byte-equality

The planner (`game/world/region/region_planner.gd`) reads every surface biome's envelope, weight, habitability and
POIs, and the plan's `inputs.data_digest` is a hash of that whole list, so **any registry change moves every plan
digest**, by design (the plan records the data it was made from; the test says to re-measure). What matters is
the plan content:

| plan | biomes before | after | content (plan without `data_digest`) |
|---|---|---|---|
| seed 1 default | birch_hills, deepwood, highland_moor, mixed_forest, pine_upland, temperate_meadow | same | **identical** |
| seed 7 default | birch_hills, highland_moor, mixed_forest, pine_upland, temperate_meadow, witchwood | same | **identical** |
| seed 1 `biomes.target_count 8` | + lakeland, witchwood | same | **identical** |
| seed 424242 tiny cold (golden) | glacier, lakeland, mixed_forest, pine_upland, taiga, temperate_meadow | lakeland -> tundra | changed |
| seed 1 cold | glacier, lakeland, mixed_forest, pine_upland, taiga, temperate_meadow | pine_upland -> tundra | changed |
| seed 1 warm | ashlands, deepwood, fungal_forest, karst, mixed_forest, temperate_meadow | fungal_forest, karst, laurel_forest, mixed_forest, olive_terraces, temperate_meadow | changed |
| seed 1 hot | ashlands, jungle, karst, mixed_forest, savanna, temperate_meadow | ashlands -> laurel_forest | changed |

So default plans keep their content; no rollout tag or exclusion was needed. The three goldens in
`test_region_plan.gd` were re-measured (comment in the test says what moved). With the region off (the default)
nothing reads these fields, and Belorgard's field digest is unchanged (f37e314f55ec0a2d). One catch: the
shipped caches are named by a hash of all JSON under `data/biomes`, `data/world` and four other folders
(`game/core/shipped_cache.gd` `data_key`), so any registry edit makes `shipped_cache_check.sh` report STALE and
`test_region_pages` see the cache unused. The caches were rebaked with `--write`: all 14 files have the same
sha256 as before, only the names moved (git records renames). Every lane that edits those folders hits this;
rebake once after merging.

Gates on this branch: config_lint 0 errors, 0 biome warnings (the 2 warnings are the known
`custom_massive.json` example); doccounts 0 stale; data_tools_ci 55/55; biome_sheets audit 0 flagged pairs,
0 contradicted claims, 0 unused groups, 0 ramp duplicates; test_region_plan 71/71; test_region_pages PASS;
test_region_readers PASS; shipped_cache_check PASS; test_dungeon_roster 48/48; test_world_codex_integrated 22/22.
test_terrain_streamer_integrated: the registry-count checks pass, 5-6 walk/settle checks fail on this 4-core
runner with the base registry too (time-budget settling, 108/113 on base data, 107/113 here; the extra one,
`walk.settled_at_end`, flips between runs).

Tests that pinned the registry size were updated: `test_terrain_streamer_integrated.gd` (37/36/32 -> 40/39/35)
and `test_world_codex_integrated.gd` (37 -> 40).
