# M4 Structures Lite — Architecture, Ops, Gates & Visual Audit

The **M4 Structures Lite** kit (`spikes/m4_structures/`) delivers all **13 M4 structure types** assembled from **12 reusable voxel builder ops** and adapted across all **6 M4 biomes** directly from `data/biomes/*.json` and `data/cultures/*.json`.

- **Scale & Walkability:** 1 voxel = `1/16 m` (`6.25 cm`), human capsule radius `4.5 vox` / height `26 vox` (`docs/SCALE.md`, `docs/WALKABILITY.md`). All 13 structures satisfy strict `H1/H4 >= 32 vox` headroom, `R1 >= 192` reachable indoor cells, and exact `can_stand_exact` capsule standability on all `37/37` room slots (`0` blocked slots). All 4 multi-storey stairs are `17 vox` wide (`1.06 m`, flush against the north wall) with open stepped timber balusters, `<= 4 vox` risers, `>= 32 vox` stair headroom, and `10/10` (`0` mantles) UP & DOWN physics traversal across `[-3.5, -2.0, 0.0, +2.0, +3.5]` lateral offsets.
- **Multiplayer-Ready & Deterministic:** Zero player singletons (`Player`, `get_tree().get_first_node_in_group("player")`, etc.) and zero bare global RNG (`randf()`, `randi()`, `randf_range()`, `randi_range()`, `randomize()`, `randfn()`) across all **23** spike `.gd` files (`ops/`, `builders/`, `tools/`, `world/` — `docs/MULTIPLAYER_READY.md`). Every structure returns a deterministic SHA-256 hash over its full lot voxel volume + canonical anchor/slot metadata, verified byte-identical across independent headless runs.
- **Verification:** `106 passed, 0 failed` across all 7 automated gates, 17 targeted regressions, and 10 negative controls (`spikes/m4_structures/results/gate_report.json`), with all 3 windowed Forward+ contact sheets freshly rendered and visually verified (full sheets + zoomed panel crops).

---

## 1. Spike Layout & Reproducible Commands

```text
spikes/m4_structures/
├── project.godot                     # Standalone Godot 4.8 project (CRLF)
├── realm_voxel.gdextension           # Prebuilt voxel GDExtension manifest
├── bin/realm_voxel.windows.template_debug.x86_64.dll
├── ops/m4_ops.gd                     # 12 reusable voxel builder ops (M4Ops)
├── builders/
│   ├── m4_biome_data.gd              # JSON-driven 6-biome loader + palette/material adapter
│   └── m4_structure_builder.gd       # 13-type SiteDescriptor-compatible builder
├── shaders/
│   ├── m4_voxel.gdshader             # Sky-openness AO + diffuse/spec voxel shader
│   └── m4_glow.gdshader              # Unshaded emissive lamp/fire/fungus shader
├── tools/
│   ├── walk_rule.gd                  # Capsule walkability & stair/headroom checker (WalkRule)
│   └── render_sheets.gd              # Windowed 3-sheet PNG renderer + cutaway floater pruner
├── tests/test_m4_structures.gd       # 7 gates + 17 regressions + 10 negative controls
├── world/                            # Isolated spike copies of voxel/cottage/kit/masonry builders
└── results/
    ├── gate_report.json              # Machine-readable gate, regression & control report
    ├── sheet1_types_exterior.png     # 4x4: all 13 exteriors + 3 hero details
    ├── sheet2_interiors_ops.png      # 4x4: cutaway interiors + 12-op studio panels
    └── sheet3_biome_signatures.png   # 4x3: 6 biomes x 2 signature types (12 panels)
```

### Running Gates & Renders (Windows PowerShell 5.1)

```powershell
# 0. Fresh checkout only (registers GDExtension / class_name cache when .godot/ is absent):
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --import --path spikes/m4_structures

# 1. Automated gate suite + regressions + negative controls (headless, exit 0 on PASS)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --path spikes/m4_structures `
  --script res://tests/test_m4_structures.gd

# 2. Render all 3 windowed contact sheets (requires real GPU window, NOT --headless)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --path spikes/m4_structures `
  --script res://tools/render_sheets.gd
```

---

## 2. `SiteDescriptor`-Compatible Contract

`M4StructureBuilder` (`spikes/m4_structures/builders/m4_structure_builder.gd`) splits planning from voxel placement so Chronicle / world-gen can query lot bounds, facing, wealth/condition, and slots before carving terrain:

### `M4StructureBuilder.plan_for(b: Dictionary, ctx: Dictionary) -> Dictionary`

- **Inputs:**
  - `b`: `{ type: StringName, seed? / plan_seed?: int, variant?: StringName, facing?: Vector3i (±X/±Z), lot? / lot_size?: Vector3i, wealth?: StringName ("poor"|"common"|"wealthy"), condition?: int (0..100) }`
  - `ctx`: `{ biome?: StringName, culture?: StringName | int (Chronicle CultureId), prices?: Dictionary, wealth?: StringName, condition?: int }`
- **Aliases:** Canonicalizes `&"mill"` -> `&"watermill"`, `&"general_store"` -> `&"trading_post"`, and `&"sacred_grove"` -> `&"grove_sanctuary"`.
- **Culture & Cache Safety:** Safely maps Chronicle integer `CultureId` values (e.g. `culture = 0`) to canonical culture names via `M4BiomeData.resolve_culture_id()`, and returns isolated profile copies from `M4BiomeData.profile()` so caller mutations cannot corrupt the static cache.
- **Returns:** `{ type, requested_type, variant, seed, biome, culture, facing, wealth, condition, lot_size: Vector3i, ground_pad_depth: int (12), prices, meta }`

### `M4StructureBuilder.build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary`

Clears any pre-existing dirty above-ground terrain inside the destination lot, non-destructively binds the biome's `< 255`-entry `VoxelPalette` via `M4BiomeData.bind_palette_to_volume()` (preserving earlier biomes' palette indices when multiple biomes share a single `VoxelVolume`), stages/rotates/clips strictly inside `[origin.x .. origin.x + lot.x - 1] × [origin.y - 12 .. origin.y + lot.y - 1] × [origin.z .. origin.z + lot.z - 1]` for all 4 cardinal facings (`+Z`, `-Z`, `+X`, `-X`) and custom smaller lots, applies `wealth`/`condition` variation, and returns:

| Field | Type | Description |
|---|---|---|
| `type`, `requested_type`, `variant`, `biome`, `culture`, `seed`, `wealth`, `condition` | metadata | Canonical resolved structure identity, biome/culture profile, and state |
| `lot_origin`, `lot_size` | `Vector3i` | Lot ground origin (`origin.y` = first air voxel above ground) and `(w, h, d)` |
| `footprint` | `Rect2i` | 2D world voxel footprint `Rect2i(origin.x, origin.z, lot_size.x, lot_size.z)` |
| `door_world_pos` | `Vector3i` | Primary walkable doorway / entry threshold in world voxels |
| `door_facing` | `Vector3i` | Cardinal outward doorway normal (rotates cleanly with `plan.facing`) |
| `floors` | `Array[Dictionary]` | Walkable floor levels `{ id, name, y, rect: Rect2i, rooms: Array[StringName] }` |
| `stair_links` | `Array[Dictionary]` | Multi-storey stair records `{ from_floor, to_floor, foot, top, width (17), riser, going, steps, dir, well, path }` |
| `room_slots` | `Dictionary` | Categorized anchor lists keyed by `&"work"`, `&"sleep"`, `&"bar"`, `&"shop"`, `&"price_board"`, `&"shrine"` — each `{ id, pos, floor, room, facing, op }` |
| `anchors` | `Dictionary` | Extra structural points (e.g. `bridge_north`, `bridge_south`, `stair`) |
| `ops_placed` | `Array[Dictionary]` | Return records from every `M4Ops.place(...)` invocation |
| `lights` | `Array[Dictionary]` | Deterministic OmniLight emitters `{ pos: Vector3, kind, energy, range }` |
| `cutaway_y` | `int` | Suggested default cutaway plane for inspection / debug tools |
| `hash` | `String` | Full SHA-256 hex digest over lot voxels + `door_world_pos`, `door_facing`, `floors`, `stair_links`, and `room_slots` |

---

## 3. The 12 Reusable Voxel Builder Ops (`M4Ops`)

All 12 ops live in `spikes/m4_structures/ops/m4_ops.gd` and share a single invocation signature:

```gdscript
M4Ops.place(op_name: StringName, vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, opts: Dictionary = {}) -> Dictionary
# Returns: { op, origin, facing, bounds: AABB, min_p, max_p, use_points: Array, anchors: Dictionary, voxels: int }
```

Common `opts` keys: `facing: Vector3i` (cardinal unit vector, default `(0,0,1)`), `materials: Dictionary` (role -> palette group overrides), `seed: int` (deterministic hash variation). Every op uses `line6(...)` (axis-stepped 6-connected strokes) and grounded bases so **0 floating voxels** exist in both `+Z` and `+X` orientations, and all `12/12` ops produce distinct rotated volume hashes (`rot_diff=true`).

| # | Op Name | Bounds `(W×H×D vox)` | Voxels | Specific `opts` (defaults) | Exported Anchors / `use_points` | Primary Structures |
|---|---|---:|---:|---|---|---|
| 1 | `anvil` | `14 × 14 × 9` | 789 | `hot` (`true`) — 12-vox waist face (`13` w/ billet) | `use_points: [(0,0,+7)]` | `smithy` |
| 2 | `carved_post` | `9 × 40 × 9` | 838 | `height` (`36`) — matte non-swaying `ribbon` cloth | `anchors.shrine`, `use_points: [(0,0,+8)]` | `grove_sanctuary` |
| 3 | `charcoal_clamp` | `33 × 22 × 33` | 11,479 | `radius` (`15`), `height` (`19`) | `anchors.smoke`, `anchors.hearth`, `use_points: [(0,0,r+6)]` | `charcoal_camp` |
| 4 | `forge_hearth` | `24 × 43 × 12` | 7,139 | `hood_top` (`40`) | `anchors.hearth`, `anchors.light (FIRE)`, `use_points: [(0,0,+10)]` | `smithy` |
| 5 | `headframe` | `25 × 64 × 23` | 5,283 | `height` (`56`) — walkable sump `y=-3`, curb rail | `use_points: [(0,0,+15)]` | `mine_head` |
| 6 | `market_cross` | `29 × 63 × 29` | 6,953 | `underdeep` (`false`) | `anchors.lamp`, `use_points: [(0,0,+18)]` | `market_cross` |
| 7 | `millstones` | `19 × 26 × 23` | 3,794 | — | `use_points: [(0,0,+17)]` | `watermill` |
| 8 | `net_rack` | `25 × 27 × 10` | 699 | `half_w` (`10`), `height` (`24`) | `use_points: [(0,0,+7)]` | `fishery` |
| 9 | `price_board` | `27 × 43 × 9` | 2,049 | `prices: Dictionary` (`{}`) — clean roof, H4 `>=32` | `anchors.price_board`, `anchors.lamp`, `use_points: [(0,0,+8)]` | `market_cross` |
| 10 | `saw_frame` | `27 × 32 × 15` | 2,880 | Twin X-straddling portals, exposed iron rip-saw | `use_points: [(0,0,+11)]` | `sawmill` |
| 11 | `stone_arch_bridge` | `57 × 48 × 77` | 57,076 | `half_span` (`34`), `half_w` (`14`), `arch_radius` (`14.0`), `crown_rise` (`7`), `timber_piles` (`false`) — H4 `32` lantern | `anchors.lamp`, `anchors.bridge_north`, `anchors.bridge_south`, `use_points` (both ends) | `bridge` |
| 12 | `waterwheel` | `49 × 45 × 16` | 7,900 | `radius` (`20`), `width` (`8`), `overshot` (`false`), `standalone` (`false`) — clears `y=-1..+1` open water mill-race | `use_points: [(0,0,w+8)]` | `watermill`, `sawmill` (`water_sawmill`) |

---

## 4. All 13 M4 Lite Structures — Verified Automated Gate Table

Metrics below are taken verbatim from the final dual-verified headless gate runs (`spikes/m4_structures/results/gate_report.json`, **106 passed, 0 failed**, cross-process byte-identical across Run A and Run B):

| # | Type (Aliases) | Lot `(W×H×D)` | Floors Reachable (cells) | Stairs (Width) | Min Headroom | Room Slots (`ok/tot`) | Physics Coverage (`miss=0`) | Drops (`err=0`) / Arrived / Stairs (`mantles=0`) / Falls | Float / Out | Gate 2/3 Hash (prefix) |
|---|---|---|---|:---:|---:|---:|---:|---:|:---:|---|
| 1 | `granary` | `112×148×108` | `ground`: 870, `upper`: 1732 | 1 (`17 vox`) | 33 | 2/2 (`2 work`) | 702/702 | 3 / `true` / **10/10** / **0** | 0 / 0 | `f900508d3890` |
| 2 | `watermill` (`mill`) | `144×152×108` | `ground`: 805, `upper`: 964 | 1 (`17 vox`) | 33 | 3/3 (`2 work`, `1 sleep`) | 910/910 | 4 / `true` / **10/10** / **0** | 0 / 0 | `fcacdbe831a9` |
| 3 | `smithy` | `116×128×108` | `ground`: 1004 | 0 | 40 | 3/3 (`2 work`, `1 shop`) | 728/728 | 4 / `true` / `—` / **0** | 0 / 0 | `bb7888c4b62e` |
| 4 | `market_cross` | `112×92×112` | `ground`: 6543 | 0 | 33 | 5/5 (`2 work`, `2 shop`, `1 price_board`) | 729/729 | 6 / `true` / `—` / **0** | 0 / 0 | `0de5b7077f84` |
| 5 | `trading_post` (`general_store`) | `116×156×108` | `ground`: 1296, `upper`: 1206 | 1 (`17 vox`) | 33 | 3/3 (`1 work`, `1 shop`, `1 sleep`) | 728/728 | 4 / `true` / **10/10** / **0** | 0 / 0 | `56bc8bc66941` |
| 6 | `tavern` | `132×168×116` | `ground`: 2134, `upper`: 1813 | 1 (`17 vox`) | 32 | 5/5 (`2 work`, `1 bar`, `2 sleep`) | 896/896 | 6 / `true` / **10/10** / **0** | 0 / 0 | `9ee82beffa9d` |
| 7 | `chapel` | `120×140×104` | `ground`: 1266 | 0 | 34 | 2/2 (`1 work`, `1 shrine`) | 725/725 | 3 / `true` / `—` / **0** | 0 / 0 | `f219cabd4c85` |
| 8 | `grove_sanctuary` (`sacred_grove`) | `116×128×116` | `ground`: 5591 | 0 | 50 | 3/3 (`1 work`, `2 shrine`) | 784/784 | 4 / `true` / `—` / **0** | 0 / 0 | `f5bbcd5d0e37` |
| 9 | `charcoal_camp` | `116×120×108` | `ground`: 525, `yard`: 1669 | 0 | 33 | 3/3 (`2 work`, `1 sleep`) | 728/728 | 4 / `true` / `—` / **0** | 0 / 0 | `5fe190f43a8d` |
| 10 | `sawmill` | `148×124×112` | `ground`: 1856, `yard`: 2860 | 0 | 33 | 2/2 (`2 work`) | 972/972 | 3 / `true` / `—` / **0** | 0 / 0 | `325df5dfc732` |
| 11 | `fishery` | `128×116×116` | `ground`: 746, `pier`: 988 | 0 | 33 | 3/3 (`2 work`, `1 shop`) | 868/868 | 4 / `true` / `—` / **0** | 0 / 0 | `0d3743ca0029` |
| 12 | `mine_head` | `132×124×116` | `ground`: 494, `yard`: 2134 | 0 | 33 | 3/3 (`2 work`, `1 sleep`) | 896/896 | 4 / `true` / `—` / **0** | 0 / 0 | `738a6cc07f73` |
| 13 | `bridge` | `104×80×104` | `ground`: 2084 | 0 | 64 | 0/0 (civic span; `WalkRule` verified) | 625/625 | 2 / `true` / `—` / **0** | 0 / 0 | `105ac9ef73f4` |

### Additional Multi-Biome Physics Coverage (Gate 5)
All 5 non-meadow biomes also pass full physics coverage, exact drop landing (`err=0`), doorway/crossing arrival, and `0` falls:
- `mixed_forest/charcoal_camp`: `728/728` cols, `4` drops (`err=0`), `arrived=true`, `falls=0`
- `pine_upland/sawmill`: `972/972` cols, `3` drops (`err=0`), `arrived=true`, `falls=0`
- `lakeland/fishery`: `868/868` cols, `4` drops (`err=0`), `arrived=true`, `falls=0`
- `deepwood/grove_sanctuary`: `784/784` cols, `4` drops (`err=0`), `arrived=true`, `falls=0`
- `underdeep/mine_head`: `896/896` cols, `4` drops (`err=0`), `arrived=true`, `falls=0`

### Alias Verification (Gate 1)
- `&"mill"` -> `&"watermill"`: identical SHA-256 hash (`PASS`)
- `&"general_store"` -> `&"trading_post"`: identical SHA-256 hash (`PASS`)
- `&"sacred_grove"` -> `&"grove_sanctuary"`: identical SHA-256 hash (`PASS`)

---

## 5. Negative-Control & Regression Proof Tables (10 Controls + 17 Regressions)

Every automated gate ships with deliberate negative controls proving the detector catches real regressions (failing-before / passing-after):

| Gate | Negative Control | Fault Injected | Measured Failure Signal | Result |
|---|---|---|---|---|
| Gate 1 (Determinism) | `seed_flip` | Change seed (`1000+i*17` vs `99999+i*17`) | Different SHA-256 across all 13/13 types | **PASS** |
| Gate 2a (Doorway) | `blocked_door` | Seal `smithy` doorway with solid stone | `floor_ground_low_reach:0<192` + 3 unreachable slots | **PASS** |
| Gate 2b (Stairs) | `blocked_stair` | Seal `tavern` stairwell mid-flight | `floor_upper_low_reach:0<192`, `stair_foot_blocked`, `stair_top_blocked`, `stair_headroom:0<32`, 2 sleep slots unreachable | **PASS** |
| Gate 2c (H1/H4) | `low_headroom` | Hang ceiling obstruction at `y + 28` inside `smithy` | `min_headroom=28` caught by strict `< 32` check | **PASS** |
| Gate 2d (Exact Slot) | `blocked_slot` | Place solid block on `granary_official_desk` slot | `slot_blocked_or_unreached:work/granary_official_desk` | **PASS** |
| Gate 3 (Room Slots) | `dropped_slots` | Drop `tavern.sleep`, `market_cross.price_board`, `chapel.work` | `3/3` required slot violations detected | **PASS** |
| Gate 4 (Biomes) | `duplicate_biome` | Run shared `_check_biome_set_distinct()` on duplicate 6-biome list | `unique=5/6` (`< 6`) detected | **PASS** |
| Gate 5 (Collision/0-Fall) | `no_collision` | Build `tavern` physics sweep with collision disabled | `missing_cols=896`, `falls=7` | **PASS** |
| Gate 6a (Zero Floaters) | `floating_voxel` | Inject 1 detached voxel in air above `anvil` | `floating=1` detected by 6-connected BFS | **PASS** |
| Gate 6b (Lot Containment) | `lot_overflow` | Inject 1 voxel outside `bridge` lot bounds | `outside=1` detected | **PASS** |

Additionally:
- **17 Targeted Regressions (`17/17 PASS`):** `waterwheel_mill_race` (`open_water_cols=24`), `anvil_scale` (`height=13 vox`, face `y=11`), `carved_post_ribbons` (`bad=0` non-swaying/non-glowing across 6/6 biomes), `price_board_roof_and_h4` (`roof_clean=true`, `clear_32=true`), `bridge_lantern_h4` (`clear=32 vox`), `chronicle_site_descriptor` (`culture=0 -> hearthfolk`, `plan_seed`, contract keys), `cardinal_facing_4way` (`4/4` distinct rotated hashes), `wealth_and_condition` (`4/4` distinct builds), `custom_small_lot_containment` (`64×80×64`, `outside=0`), `dirty_volume_clear` (`4/4` pre-filled terrain lots cleared & walkable), `multi_biome_shared_volume` (`buttercup=202`, `flowstone=221`, `225/255`), `biome_cache_immutability`, `smithy_shield_no_poke` (`poking=0`), `fishery_barrel_and_stilts` (`barrel_poke=0`, `water_under=60`), `grove_no_overhang` (`overhang=0`), `biome_json_fidelity`, and `underdeep_grove_headroom` (`min_headroom=36`).
- **Gate 7 (Full-Spike Static Lint):** Scans all **23** `.gd` files across `ops/`, `builders/`, `tools/`, and `world/` (`0 hits` for player singletons or bare global RNG).

---

## 6. Biome Adaptation Across All 6 M4 Biomes

`M4BiomeData` (`spikes/m4_structures/builders/m4_biome_data.gd`) reads `data/biomes/<id>.json` and `data/cultures/<culture>.json` directly from the repository root, binds palettes non-destructively under the 255-entry 8-bit voxel cap (`215..225 / 255`), swaps wall infill modes (`plaster`, `plank`, `log`, `stone`), roof styles (`thatch`, `shingle`, `turf`, `none`), masonry (`ashlar`, `brick`, `flint`, `rubble`), window styles (`leaded` vs `slit` iron-barred apertures for Underdeep), canopy daylight multiplier (`0.45` `green_twilight` for Deepwood) and tree scale (`1.67×` from Deepwood `ancient_oak` + `hmoss`), and builds **2 signature structures per biome** (`12/12` pass walkability `H1>=32`, exact slots, `float=0`, `out=0`):

| Biome | Culture | Palette Entries | Wall / Roof / Masonry / Material Signature | Granary Hash | Signature 1 (`type:variant`) | Signature 2 (`type:variant`) |
|---|---|---:|---|---|---|---|
| `temperate_meadow` | `hearthfolk` | `219/255` | `plaster \| thatch \| ashlar \| oak \| plast \| straw` | `d44b67aa5384` | `watermill:undershot` (`24d7057f6e3c`) | `granary:tithe` (`36b7933adfbf`) |
| `mixed_forest` | `hearthfolk` | `225/255` | `plank \| shingle \| ashlar \| oak \| plank \| shingle` | `0062c35e9ecb` | `charcoal_camp` (`049c997d2a3f`) | `sawmill:sawpit` (`35ae764a785f`) |
| `pine_upland` | `fjordfolk` | `215/255` | `log \| shingle \| ashlar \| pinebark \| logwall \| shingle` | `f98eeba6a28e` | `sawmill:water_sawmill` (`0e1341b4ab56`) | `mine_head` (`a707669afdcb`) |
| `lakeland` | `fenfolk` | `221/255` | `plank \| thatch \| brick \| goak \| plank \| reedthatch` | `709e66a7fcdc` | `fishery:boathouse` (`1845364a419c`) | `bridge:lakeland` (`a98a90267ff3`) |
| `deepwood` | `hedgefolk` | `222/255` | `plank \| turf \| flint \| oldbark \| doak \| turf` | `0172521dfbee` | `grove_sanctuary:druid_grove` (`bcb758dad91a`) | `charcoal_camp:deepwood` (`54454e1f6ea3`) |
| `underdeep` | `goblin_warren` | `217/255` | `stone \| none \| rubble \| dtimber \| dstone \| drock` | `18f776900142` | `mine_head:mine_hall` (`3a82c93ffd57`) | `market_cross:loot_market` (`077939a45982`) |

All `6/6` biomes produce pairwise-distinct material signatures and pairwise-distinct voxel hashes for the same base structure and seed.

---

## 7. Honest Visual Inspection of All 3 Rendered Contact Sheets

All three PNGs under `spikes/m4_structures/results/` were freshly rendered on GPU (Vulkan Forward+, windowed) and inspected directly via `read_file` both at full sheet resolution and via zoomed panel crops.

### Sheet 1 — All 13 Exterior Types + 3 Details (`spikes/m4_structures/results/sheet1_types_exterior.png`)
- **What reads strongly:** Every structure type reads immediately at thumbnail and close-up scale: `granary` features a real timber 2F loft loading door with strap hinges, hoist beam, and slatted vent slits; `watermill` shows its spoked east gable wheel dipping directly into an open turquoise stone-lined mill-race; `smithy` has a single brick forge chimney and clean bay-0 iron sign with zero lantern collision; `trading_post` carries a close-studded jettied 2F, twin dormers, and striped shop awning; `tavern` shows twin dormers, twin clay chimney pots, gabled porch, and crimson/gold hanging sign; `chapel` features lowered stone-hooded arched stained glass lancets (matte non-glowing quarry glass) and stone bell-cote; `fishery` sits on open timber pilings over visible shimmering water alongside its pier, net rack, and moored skiff; `sawmill` presents a single unified timber entrance staircase; `bridge` spans a recessed stream with H4-clear lantern; and `Detail: Market & Price Board` frames the entire unpunctured hooded price board (all 4 goods rows + wax-sealed parchment) alongside the full stepped market cross finial with generous top and bottom margins.

### Sheet 2 — Cutaway Interiors & All 12 Ops (`spikes/m4_structures/results/sheet2_interiors_ops.png`)
- **What reads strongly:** Automatic 6-connected cutaway floater pruning (`_prune_cutaway_floaters()`) removes all severed rafter tips and dangling sliced lantern shards, while low front-wall drops open clear sightlines into every room. All 4 two-storey interiors (`granary`, `watermill`, `trading_post`, `tavern`) show open stepped dark-oak balusters + mid-rail + handrail along their 17-vox stairs; `watermill` aligns millstones directly with the exterior waterwheel via an interior pit-wheel and lay-shaft; `smithy` pairs the fiery `forge_hearth` with a human-scale 12-vox `anvil` and an interior-only wall shield (`0` exterior bleed); `tavern` 1F features 2 full dining tables, bar + shelves, NE kitchen counter with wide NW stair clearance, Chronicle desk, and flush hearth/chimney, while 2F shows 2 partitioned guest rooms with quilts, bedside nightstand candle, washstands, and banners; `chapel` displays 4 symmetric pews flanking a crimson-gold runner, baptismal font, pulpit, non-overhanging priest desk, and raised chancel altar; `grove_sanctuary` displays 3 antlered totem posts with matte non-swaying cloth ribbons and zero overhanging bottles; `charcoal_camp` has an enlarged `3×3` burner hut with hearth and bed; `sawmill` cutaway keeps the full `saw_frame` gantry and unobstructed toothed iron rip-saw blade un-sliced above the log; `fishery` shows the boathouse smoke-hearth flush with its chimney and salt barrel neatly inside the NW corner; and Ops Studio A & B showcase all hero craft/civic ops clearly.

### Sheet 3 — 6 Biomes × 2 Signature Types (`spikes/m4_structures/results/sheet3_biome_signatures.png`)
- **What reads strongly:** Every biome matches its real JSON material palette and atmosphere unmistakably — **Temperate Meadow** (cream plaster, golden thatch, ashlar), **Mixed Forest** (oak planks, wood shingles, warm forest litter), **Pine Upland** (horizontal spruce logs, warm wood shingles matching `fjordfolk.json`, russet needle floor, overshot `water_sawmill` with open mill-race), **Lakeland & River Shore** (plank walls, reed thatch, red brick masonry on `bridge` with substantial braced timber fender pilings and clumped varied-height reeds + lily pads), **Old-Growth Deepwood** (cathedral-scale `1.67×` hanging-moss `ancient_oak` crowns, flint masonry, mossy turf roof, glowing cyan sanctuary bollards under atmospheric `green_twilight` canopy lighting), and **Underdeep Caverns** (rough mismatched `rubble` masonry, dark iron-barred narrow slit windows, jagged goblin rubble parapet + corner horn-spikes, cold cavern lighting, and glowing cyan fungus brazier on `loot_market`).

---

## 8. Known M4-Lite Limitations (Out of Scope for Lite Spike)

- **Cardinal facing only:** Ops and structures quantize facing to the 4 cardinal axes (`±X`, `±Z`), matching grid-aligned voxel masonry (`CottageBuilder`).
- **Flat lot ground pads:** Each structure builds its own 12-vox-deep flat lot pad for standalone verification and contact-sheet inspection; integration into hilly world terrain will blend foundations/skirts via the settlement grader.
- **Static voxel water/fire/smoke:** Mill-races, fishery basins, forge embers, and charcoal clamps emit light anchors and voxel water/glow cells without runtime particle or fluid simulation.
- **Copied `world/` dependencies:** `spikes/m4_structures/world/` holds isolated spike copies of `CottageBuilder`, `BedroomKit`, `DungeonKit`, `Masonry`, and `VoxelPalette` (extended with `Masonry.rubble()`, `stilt_foundation`, `window_slit_mode`, `loading_door`, `vent_slit`, and connected lamp brackets) so `game/**` remains untouched until Director integration.
