# Lane c-region: the region plan for the 2 x 2 km Living Valley

Branch `claude/cloud-c-region` (from `claude/overhaul-integration` @ `3dd7b6eb`). Milestone B1, lane L-REGION.
Linux container, Godot 4.8-beta5 headless. Nothing here is wired into the live game.

## State

Done: plan format version 1 (`PLAN_FORMAT.md`), planner, inputs builder, validator, PNG dump tool, test in the
core list, golden digests (Linux-measured). Gates: see "Gates" below.

## Files

| File | What |
|---|---|
| `docs/slice/region/PLAN_FORMAT.md` | The frozen format (version 1). The later lanes build to this |
| `game/world/region/region_plan.gd` | `FORMAT`, `VERSION`, pure sampling (`biome_weights_at`, `dominant_biome_at`, `elevation_at`, `river_at`), digest, JSON codec |
| `game/world/region/region_planner.gd` | `plan(inputs)`: pure, no scene tree, no files |
| `game/world/region/region_plan_inputs.gd` | `build(seed, settlements, focus_settlement_id, overrides)`: the only script that reads `data/` |
| `game/world/region/region_plan_validator.gd` | `validate(plan, inputs, opts)` |
| `game/world/region/tools/dump_region_plan.gd` | top-down PNG of a plan |
| `game/world/region/tests/test_region_plan.gd` | the suite (core list row `test_region_plan`) |
| `data/world/region_rules.json` | every tunable of the planner and every kind name it writes |
| `data/world/region_basin.json` | the Belorgard basin as the planner sees it (control points, bridge, exits) |
| `docs/slice/region/plan_*.png` | six 360 px dumps: seeds 1 and 7 at defaults, seed 5 as `tiny`, `cold` and dense (`settlement.density` 2, `world.dungeon_density` 2), and seed 1 from a real `old_empire` Chronicle |

None of the scripts has a `class_name` (a new global class needs an editor import before a headless `--script`
run can see it). Use `preload`.

## How to run

```bash
G=/home/user/.cache/realmgdx-cloud/godot/godot
# the suite
$G --headless --path game --script res://world/region/tests/test_region_plan.gd
# one PNG (demo settlements), or from a real Chronicle, or with New Journey overrides
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seed=7 out=/abs/plan.png
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seed=1 chronicle=old_empire out=/abs/p.png
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seed=5 world.size=tiny world.climate=cold out=/abs/p.png
# several in one process: writes <out>_s<seed>[_<variant>].png
$G --headless --path game --script res://world/region/tools/dump_region_plan.gd -- seeds=1,3,7 px=360 out=/abs/plan.png \
    "variants=cold:world.climate:cold;dense:settlement.density:2,world.dungeon_density:2"
```

In code:

```gdscript
const RegionPlan := preload("res://world/region/region_plan.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
var inputs := RegionPlanInputs.build(seed, chronicle.get_settlements(), hub_settlement_id, config_overrides)
var plan := RegionPlanner.plan(inputs)           # about 0.5 s for 2 km; {"error": ...} if data is missing
var w := RegionPlan.biome_weights_at(plan, x, z) # K floats, order of plan.biomes.ids
```

The PNG: biomes as colours (legend printed to stdout and drawn as swatches top left, in `plan.biomes.ids` order;
the colours are just distinct, they do not mean anything), relief as shading with a contour line every 10 m, river
blue to scale, highroads dark, lanes tan, trails dotted, bridges white, hamlet pads as ochre rings, the basin as
a grey square with its skirt dotted, dungeon sites as red diamonds.

## Decisions (one line each)

1. Valley extent from `world.size`: `1200 m + 200 m per km`, so the default `medium` is the 2 x 2 km of B1, `tiny` 1600 m, `huge` 2800 m (the schema's own km are the Chronicle's abstract map, where medium is 4 km).
2. Frame: metres, origin at the Belorgard crossroads, `x` east, `z` south, heights in the basin's own vertical frame.
3. Hamlets: 3 or 4 outlying plus the hub (4 or 5 in all), which satisfies "3 to 5 hamlets" whether or not the hub is counted.
4. Which settlements: the hub is `focus_settlement_id` (0 = lowest id, as `ValleySession` picks today); the others are the Chronicle settlements nearest to it on the Chronicle map, each placed in the direction it lies from the hub.
5. Too few Chronicle settlements: the missing hamlets are still planned and marked `synthetic` with `settlement_id` 0 and no name.
6. The river runs north to south through the whole valley and `z` increases along it (the basin fixes both ends); no tributaries or lakes in version 1.
7. The `elevation` lattice (20 m) is bank-level design ground; the consumer carves the channel from the `river` record.
8. Inside the basin square the existing builder is the truth; the plan repeats its river and six roads point for point and marks them `basin`; its own `elevation` and `biomes` samples there are approximations.
9. Only two basin roads reach the basin's edge (west and east), so every region road leaves through those two gates; each gate also gets a highroad on to the valley's edge.
10. Biome count: automatic is 6 (the schema's formula gives 5 for 4 km2, under the B1 target); an explicit `biomes.target_count` is obeyed even below 6.
11. A biome that would lead on under 6 % of the valley gets one coherent patch where it fits best, so every listed biome has real ground.
12. Climate is compressed ("storybook"): 1 m of valley relief counts as 6 m of altitude for the biome envelopes, so 6 biomes fit in 2 km.
13. Coast-required biomes are left out (an inland valley); the basin's own biome is always in.
14. Dungeon sites: `0.75 per km2 x world.dungeon_density` (3 on the default valley); the schema's 3.75 per km2 counts every lair of a world map and would put 15 in 2 km.
15. Dungeon site kinds are POI ids from the local biome's POI table that carry the tag `dungeon_entry` (rules file), never names in code.
16. Numbers are snapped to 1/16 m (heights too) before storing; the digest is SHA-256 over a canonical text with floats as `round(v * 1024)`.
17. No `sin`/`cos`/`pow`/`exp` anywhere in the planner (only `+ - * /`, `sqrt`, `floor`, `round`), so Windows and Linux agree bit for bit.
18. Plans hold `Vector2` and packed arrays in memory; `to_json_text` / `from_json_text` are the lossless JSON form (every int tagged, since a seed can pass 2^53).
19. `scenes/valley/valley_map.gd` is left alone (the audit gave it to this lane, the lane brief says do not wire).

## Knobs honoured

| Knob | How |
|---|---|
| `world.size`, `world.size_km` | extent, decision 1 |
| `world.mountainousness` | relief amplitude (`0.3 + 0.7 x value`) and the upstream river's fall |
| `world.climate` | mean temperature from the schema's `values` table: which biomes fit |
| `world.climate_spread` | size of the temperature and rainfall variation |
| `world.climate_axis` | `north_south` (north colder), `radial` (edges colder), `noise` |
| `world.rainfall` | mean rainfall multiplier |
| `world.dungeon_density` | number of dungeon sites, decision 14 (0 gives none; cap 12) |
| `settlement.density` | 4 outlying hamlets when `density x (size / 2000)^2 >= 1.25`, else 3 |
| `biomes.target_count` | number of biomes (0 = 6) |
| `biomes.enabled`, `biomes.weights` | eligibility and weight per biome |
| `biomes.patch_scale_km` | wavelength of the patchwork noise |
| `biomes.climate_fidelity` | lerp between patchwork noise and climate fit |
| `biomes.edge_blend_m` | blur radius of the weight field |

Not read: `world.river_density`, `world.lake_density` (one river, no lakes), `biomes.overlay_rate`,
`world.poi_density`, `world.aspect`, `world.landmass`.

## Audit claims checked

- "Six roads" of the basin (audit section 4): true, but only `west_bridge_mill` (ends at (-254, 56)) and
  `east_caravan_highroad` (ends at (254, -18)) reach the edge. `north_quarry_road` ends at the quarry (18, -206),
  the switchback at the watchtower, the two lanes inside. So the basin has two road exits, not six.
- `biomes.target_count` automatic (audit appendix, schema doc): `clamp(area / (patch^2 x 1.5), 5, enabled)` is 5 for
  the valley, one short of the B1 target. Not wrong, but it cannot be used as is (decision 10).
- 37 registry biomes (audit section 2): confirmed (4 overlays, 1 underground, 5 coast-required, 27 eligible here).
- `world.size` resizes only the Chronicle map (audit 1a): confirmed; the valley builder's constants are fixed.
- Chronicle settlement records carry `id, name, x, z, population, tier` but no culture or biome
  (`chronicle/gdx/src/chronicle_gd.cpp:115`), so the plan's `culture` is `""` unless the caller adds one.

## Known limits

- Two roads can cross on the 20 m grid without sharing a node (an X of two diagonals). Not seen in the dumps;
  the validator does not look for it.
- A road that starts within about 30 m of a river crossing gets a kinked bridge approach.
- Roads must go round the basin square, so a hamlet south or north of it reaches a gate by a lane that passes
  the basin's corner.
- Trails never cross the river; a site with no dry way to a road within 420 m has `node: ""`.
- The upstream river is drawn from the basin's falls level upward; the basin's own falls and millpond are not
  described beyond nominal widths and two surface levels.

## Shared files edited

- `tools/ci/run_godot_headless_ci.ps1`: one core row, `test_region_plan`.
- `docs/FORK_DRIFT.md`: the generated "GDScript files scanned" count, 1450 to 1455 (five new scripts); the
  `fork_drift doc check` gate fails without it. Other lanes that add scripts will touch the same line.

## Frames owed

None: no visuals change. The PNGs here are the tool's own output, not game frames.
