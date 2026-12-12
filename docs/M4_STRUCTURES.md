# M4 Structures Lite — Architecture, Ops, Gates & Visual Audit

The **M4 Structures Lite** kit (`spikes/m4_structures/`) delivers all **13 M4 structure types** assembled from **12 reusable voxel builder ops** and adapted across all **6 M4 biomes** using real `data/biomes/*.json` and `data/cultures/*.json` definitions.

- **Scale & Walkability:** 1 voxel = `1/16 m` (`6.25 cm`), human capsule radius `4.5 vox` / height `26 vox` (`docs/SCALE.md`, `docs/WALKABILITY.md`). All multi-storey stairs are `16 vox` wide (`1.0 m`) with stepped waist-high balustrades, `<= 4 vox` risers, and `>= 32 vox` stair headroom.
- **Multiplayer-Ready & Deterministic:** Zero player singletons (`Player`, `get_tree().get_first_node_in_group("player")`, etc.) and zero raw RNG (`randf()`, `randi()`) across all M4 ops, builders, and biome adapters (`docs/MULTIPLAYER_READY.md`). Every structure returns a deterministic SHA-256 hash over its full lot voxel volume + canonical anchor/slot metadata.
- **Verification:** `82 passed, 0 failed` across all 7 automated gates and 8 negative controls (`spikes/m4_structures/results/gate_report.json`), with all 3 windowed contact sheets rendered and visually inspected.

---

## 1. Spike Layout & Reproducible Commands

```text
spikes/m4_structures/
├── project.godot                     # Standalone Godot 4.8 project (CRLF)
├── realm_voxel.gdextension           # Prebuilt voxel GDExtension manifest
├── bin/realm_voxel.windows.template_debug.x86_64.dll
├── ops/m4_ops.gd                     # 12 reusable voxel builder ops (M4Ops)
├── builders/
│   ├── m4_biome_data.gd              # 6-biome JSON loader + palette/material adapter
│   └── m4_structure_builder.gd       # 13-type SiteDescriptor-compatible builder
├── shaders/
│   ├── m4_voxel.gdshader             # Sky-openness AO + diffuse/spec voxel shader
│   └── m4_glow.gdshader              # Unshaded emissive lamp/fire/fungus shader
├── tools/
│   ├── walk_rule.gd                  # Capsule walkability & stair/headroom checker
│   └── render_sheets.gd              # Windowed 3-sheet PNG renderer
├── tests/test_m4_structures.gd       # 7 gates + 8 negative controls -> gate_report.json
├── world/                            # Isolated copies of world/ voxel/cottage/kit builders
└── results/
    ├── gate_report.json              # Machine-readable gate & control report
    ├── sheet1_types_exterior.png     # 4x4: all 13 exteriors + 3 hero details
    ├── sheet2_interiors_ops.png      # 4x4: cutaway interiors + 12-op studio panels
    └── sheet3_biome_signatures.png   # 4x3: 6 biomes x 2 signature types (12 panels)
```

### Running Gates & Renders (Windows PowerShell 5.1)

```powershell
# 1. Automated gate suite + negative controls (headless, exit 0 on PASS)
& 'C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --fixed-fps 60 --path spikes/m4_structures `
  --script res://tests/test_m4_structures.gd

# 2. Render all 3 windowed contact sheets (requires real GPU window, NOT --headless)
& 'C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --path spikes/m4_structures --fixed-fps 30 `
  --script res://tools/render_sheets.gd
```

---

## 2. `SiteDescriptor`-Compatible Contract

`M4StructureBuilder` (`spikes/m4_structures/builders/m4_structure_builder.gd`) splits planning from voxel placement so settlement layout / world-gen can query lot bounds and slots before carving terrain:

### `M4StructureBuilder.plan_for(b: Dictionary, ctx: Dictionary) -> Dictionary`

- **Inputs:**
  - `b`: `{ type: StringName, seed?: int, variant?: StringName, facing?: Vector3i }`
  - `ctx`: `{ biome?: StringName, culture?: StringName, prices?: Dictionary }`
- **Aliases:** Canonicalizes `&"mill"` -> `&"watermill"`, `&"general_store"` -> `&"trading_post"`, and `&"sacred_grove"` -> `&"grove_sanctuary"`.
- **Returns:** `{ type, requested_type, variant, seed, biome, culture, facing, lot_size: Vector3i, ground_pad_depth: int (12), prices, meta }`

### `M4StructureBuilder.build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary`

Applies the biome's `< 255`-entry `VoxelPalette` to `world`, builds the lot strictly inside `[origin.x .. origin.x + lot.x - 1] × [origin.y - 12 .. origin.y + lot.y - 1] × [origin.z .. origin.z + lot.z - 1]`, and returns:

| Field | Type | Description |
|---|---|---|
| `type`, `variant`, `biome`, `culture`, `seed` | metadata | Canonical resolved structure identity and biome/culture profile |
| `lot_origin`, `lot_size` | `Vector3i` | Lot ground origin (`origin.y` = first air voxel above ground) and `(w, h, d)` |
| `footprint` | `Rect2i` | 2D world voxel footprint `Rect2i(origin.x, origin.z, lot_size.x, lot_size.z)` |
| `door_world_pos` | `Vector3i` | Primary walkable doorway / entry threshold in world voxels |
| `door_facing` | `Vector3i` | Cardinal outward doorway normal (e.g. `(0, 0, 1)` = south) |
| `floors` | `Array[Dictionary]` | Walkable floor levels `{ id, name, y, rect: Rect2i, rooms: Array[StringName] }` |
| `stair_links` | `Array[Dictionary]` | Multi-storey stair records `{ from_floor, to_floor, foot, top, width (>=16), riser, going, steps, dir, well, path }` |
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

Common `opts` keys: `facing: Vector3i` (cardinal unit vector, default `(0,0,1)`), `materials: Dictionary` (role -> palette group overrides), `seed: int` (deterministic hash variation). Every op uses `line6(...)` (axis-stepped 6-connected strokes) and grounded bases so **0 floating voxels** exist in both `+Z` and `+X` orientations.

| # | Op Name | Bounds `(W×H×D vox)` | Voxels | Specific `opts` (defaults) | Exported Anchors / `use_points` | Primary Structures |
|---|---|---:|---:|---|---|---|
| 1 | `anvil` | `14 × 18 × 9` | 1,017 | `hot` (`true`) | `use_points: [(0,0,+7)]` | `smithy` |
| 2 | `carved_post` | `9 × 40 × 9` | 838 | `height` (`36`) | `anchors.shrine`, `use_points: [(0,0,+8)]` | `grove_sanctuary` |
| 3 | `charcoal_clamp` | `33 × 22 × 33` | 11,479 | `radius` (`15`), `height` (`19`) | `anchors.smoke`, `anchors.hearth`, `use_points: [(0,0,r+6)]` | `charcoal_camp` |
| 4 | `forge_hearth` | `24 × 43 × 12` | 7,139 | `hood_top` (`40`) | `anchors.hearth`, `anchors.light (FIRE)`, `use_points: [(0,0,+10)]` | `smithy` |
| 5 | `headframe` | `25 × 65 × 23` | 5,583 | `height` (`56`) | `use_points: [(0,0,+15)]` | `mine_head` |
| 6 | `market_cross` | `29 × 63 × 29` | 6,953 | `underdeep` (`false`) | `anchors.lamp`, `use_points: [(0,0,+18)]` | `market_cross` |
| 7 | `millstones` | `19 × 26 × 23` | 3,794 | — | `use_points: [(0,0,+17)]` | `watermill` |
| 8 | `net_rack` | `25 × 27 × 10` | 699 | `half_w` (`10`), `height` (`24`) | `use_points: [(0,0,+7)]` | `fishery` |
| 9 | `price_board` | `27 × 33 × 9` | 1,867 | `prices: Dictionary` (`{}`) | `anchors.price_board`, `anchors.lamp`, `use_points: [(0,0,+8)]` | `market_cross` |
| 10 | `saw_frame` | `27 × 32 × 15` | 2,427 | — | `use_points: [(0,0,+11)]` | `sawmill` |
| 11 | `stone_arch_bridge` | `57 × 39 × 77` | 57,069 | `half_span` (`34`), `half_w` (`14`), `arch_radius` (`14.0`), `crown_rise` (`7`), `timber_piles` (`false`) | `anchors.lamp`, `anchors.bridge_north`, `anchors.bridge_south`, `use_points` (both ends) | `bridge` |
| 12 | `waterwheel` | `49 × 45 × 16` | 7,900 | `radius` (`20`), `width` (`8`), `overshot` (`false`), `standalone` (`false`) | `use_points: [(0,0,w+8)]` | `watermill`, `sawmill` (`water_sawmill`) |

---

## 4. All 13 M4 Lite Structures — Verified Automated Gate Table

Metrics below are taken directly from the final headless gate run (`spikes/m4_structures/results/gate_report.json`, **82 passed, 0 failed**, `175,879 ms`):

| # | Type (Aliases) | Lot `(W×H×D)` | Floors Reachable (cells) | Stairs (Width) | Min Headroom | Room Slots (`ok/tot`) | Physics Coverage (`miss=0`) | Drops / Walks / Falls | Float / Out | Gate 2/3 Hash (prefix) |
|---|---|---|---|:---:|---:|---:|---:|---:|:---:|---|
| 1 | `granary` | `104×144×108` | `ground`: 1113, `upper`: 1714 | 1 (`16 vox`) | 26 | 2/2 (`2 work`) | 702/702 | 4 / 50 / **0** | 0 / 0 | `001c484decb2` |
| 2 | `watermill` (`mill`) | `140×148×104` | `ground`: 940, `upper`: 947 | 1 (`16 vox`) | 26 | 3/3 (`2 work`, `1 shop`) | 910/910 | 5 / 50 / **0** | 0 / 0 | `4b906815d6c5` |
| 3 | `smithy` | `112×108×104` | `ground`: 1008 | 0 | 40 | 3/3 (`2 work`, `1 shop`) | 728/728 | 5 / 50 / **0** | 0 / 0 | `6c77eea2bd23` |
| 4 | `market_cross` | `112×96×112` | `ground`: 6340 | 0 | 28 | 5/5 (`2 work`, `2 shop`, `1 price_board`) | 729/729 | 7 / 50 / **0** | 0 / 0 | `fb26b97f24a1` |
| 5 | `trading_post` (`general_store`) | `104×148×112` | `ground`: 1355, `upper`: 1229 | 1 (`16 vox`) | 26 | 3/3 (`1 work`, `1 shop`, `1 sleep`) | 728/728 | 5 / 50 / **0** | 0 / 0 | `5c941aaecf88` |
| 6 | `tavern` | `128×156×112` | `ground`: 2459, `upper`: 1974 | 1 (`16 vox`) | 28 | 5/5 (`1 work`, `2 bar`, `2 sleep`) | 896/896 | 7 / 50 / **0** | 0 / 0 | `cecf24a45261` |
| 7 | `chapel` | `116×140×100` | `ground`: 1767 | 0 | 30 | 2/2 (`1 work`, `1 shrine`) | 725/725 | 4 / 50 / **0** | 0 / 0 | `4b1dc1bdfdbc` |
| 8 | `grove_sanctuary` (`sacred_grove`) | `112×104×112` | `ground`: 5683 | 0 | 50 | 3/3 (`1 work`, `2 shrine`) | 784/784 | 5 / 50 / **0** | 0 / 0 | `a59aea854989` |
| 9 | `charcoal_camp` | `112×96×104` | `ground`: 133, `yard`: 1552 | 0 | 36 | 3/3 (`2 work`, `1 sleep`) | 728/728 | 5 / 50 / **0** | 0 / 0 | `54d99980cb70` |
| 10 | `sawmill` | `144×104×108` | `ground`: 1994, `yard`: 2862 | 0 | 28 | 2/2 (`2 work`) | 972/972 | 4 / 50 / **0** | 0 / 0 | `e8d7db2bdf78` |
| 11 | `fishery` | `124×104×112` | `ground`: 771, `pier`: 988 | 0 | 26 | 3/3 (`2 work`, `1 shop`) | 868/868 | 5 / 50 / **0** | 0 / 0 | `890e41b900be` |
| 12 | `mine_head` | `128×104×112` | `ground`: 494, `yard`: 2174 | 0 | 26 | 3/3 (`2 work`, `1 sleep`) | 896/896 | 5 / 50 / **0** | 0 / 0 | `9f4ba9ebbf2f` |
| 13 | `bridge` | `104×80×104` | `ground`: 2028 | 0 | 64 | 0/0 (civic span) | 625/625 | 3 / 50 / **0** | 0 / 0 | `de799de5b165` |

### Alias Verification (Gate 1)
- `&"mill"` -> `&"watermill"`: identical SHA-256 hash (`95107a20b2a6`, PASS)
- `&"general_store"` -> `&"trading_post"`: identical SHA-256 hash (`a81f0435655f`, PASS)
- `&"sacred_grove"` -> `&"grove_sanctuary"`: identical SHA-256 hash (`919943fb45ef`, PASS)

---

## 5. Negative-Control Proof Table (All 8 Controls)

Every automated gate ships with a deliberate negative control proving the detector catches real regressions (failing-before / passing-after):

| Gate | Negative Control | Fault Injected | Measured Failure Signal | Result |
|---|---|---|---|---|
| Gate 1 (Determinism) | `seed_flip` | Change seed (`1000+i*17` vs `99999+i*17`) | Different SHA-256 across all 13/13 types | **PASS** |
| Gate 2 (Walkability) | `blocked_door` | Seal `smithy` doorway with solid stone | `floor_ground_low_reach:0` + 3 unreachable slots | **PASS** |
| Gate 2 (Stairs) | `blocked_stair` | Seal `tavern` stairwell mid-flight | `floor_upper_low_reach:0`, `stair_top_unreachable`, `stair_headroom:0<32`, 2 sleep slots unreachable | **PASS** |
| Gate 3 (Room Slots) | `dropped_slots` | Drop `tavern.sleep`, `market_cross.price_board`, `chapel.work` | `3/3` required slot violations detected | **PASS** |
| Gate 4 (Biomes) | `duplicate_biome` | Substitute duplicate `temperate_meadow` in 6-biome set | Identical hash collision detected | **PASS** |
| Gate 5 (Collision/0-Fall) | `no_collision` | Build `tavern` physics sweep with collision disabled | `missing_cols=896`, `falls=8` | **PASS** |
| Gate 6a (Zero Floaters) | `floating_voxel` | Inject 1 detached voxel in air above `anvil` | `floating=1` detected by 6-connected BFS | **PASS** |
| Gate 6b (Lot Containment) | `lot_overflow` | Inject 1 voxel outside `bridge` lot bounds | `outside=1` detected | **PASS** |

Additionally, **Gate 7 (Static Lint)** scans `m4_ops.gd`, `m4_biome_data.gd`, and `m4_structure_builder.gd` and confirms `0` player singleton references and `0` raw `randf()`/`randi()` calls.

---

## 6. Biome Adaptation Across All 6 M4 Biomes

`M4BiomeData` (`spikes/m4_structures/builders/m4_biome_data.gd`) reads `data/biomes/<id>.json` and `data/cultures/<culture>.json` directly from the repository root, adapts `VoxelPalette` (staying under the 255-entry 8-bit voxel cap for every biome), swaps wall infill modes (`plaster`, `plank`, `log`, `stone`), roof styles (`thatch`, `shingle`, `turf`, `none`), timber/stone/ground/light ramps, and builds **2 signature structures per biome** (`12/12` pass walkability, slots, `float=0`, `out=0`):

| Biome | Culture | Palette Entries | Wall / Roof / Material Signature | Granary Hash | Signature 1 (`type:variant`) | Signature 2 (`type:variant`) |
|---|---|---:|---|---|---|---|
| `temperate_meadow` | `hearthfolk` | `233/255` | `plaster \| thatch \| oak \| plast \| straw` | `3d9fe38748f3` | `watermill:undershot` (`4cf00e8bee3c`) | `granary:tithe` (`186258eea1ba`) |
| `mixed_forest` | `hearthfolk` | `240/255` | `plank \| shingle \| oak \| plank \| shingle` | `888957e863f4` | `charcoal_camp` (`cb921f15c61b`) | `sawmill:sawpit` (`19ee2be95d2d`) |
| `pine_upland` | `fjordfolk` | `227/255` | `log \| shingle \| pinebark \| logwall \| slate` | `be4c4461d391` | `sawmill:water_sawmill` (`418cfa52886c`) | `mine_head` (`6ff7abdd8e31`) |
| `lakeland` | `fenfolk` | `234/255` | `plaster \| thatch \| goak \| whitewash \| reedthatch` | `595131a64dad` | `fishery:boathouse` (`78ddd9bd1433`) | `bridge:lakeland` (`e10c1d23e4b4`) |
| `deepwood` | `hedgefolk` | `235/255` | `plank \| turf \| oldbark \| doak \| turf` | `b60747a798c4` | `grove_sanctuary:druid_grove` (`6c8ea88cef80`) | `charcoal_camp:deepwood` (`efb117b16a42`) |
| `underdeep` | `goblin_warren` | `229/255` | `stone \| none \| dtimber \| dstone \| drock` | `11af75a100d8` | `mine_head:mine_hall` (`90b841513db8`) | `market_cross:loot_market` (`71bda768c234`) |

All `6/6` biomes produce pairwise-distinct material signatures and pairwise-distinct voxel hashes for the same base structure and seed.

---

## 7. Honest Visual Inspection of All 3 Rendered Contact Sheets

All three PNGs under `spikes/m4_structures/results/` were rendered on GPU (Vulkan Forward+, windowed) and inspected directly via `read_file`.

### Sheet 1 — All 13 Exterior Types + 3 Details (`spikes/m4_structures/results/sheet1_types_exterior.png`)
- **What reads strongly:** Every structure type has a distinct silhouette at thumbnail scale: 2-storey jettied `tavern` and `trading_post` with hanging guild/inn signs and gabled porches, tall `granary` with 2F loading door and hoist beam, `watermill` with its spoked east gable waterwheel and stone mill-race, `chapel` with tall multi-color stained glass and stone ashlar nave + bell-cote, `market_cross` stepped square with hooded price board and striped stalls, `grove_sanctuary` tree ring with carved posts and mossy altar, `charcoal_camp` domed smoldering clamp beside the burner hut, `sawmill` open-bay timber shed and stacked logs, `fishery` stilt pier + net rack + boathouse + red-trimmed moored skiff, `mine_head` tall A-frame headframe + ore cart on iron rails + assay house, and `bridge` voussoir stone arch over a recessed blue stream.
- **Defects caught & fixed in polish pass:** The first render cropped the roofs of all four 2-storey buildings (`granary`, `watermill`, `trading_post`, `tavern`), hid the `mine_head` headframe behind the assay house from a SE camera, and clipped the `fishery` skiff edge. Pulling the 2-storey camera back/up, flipping `mine_head` to SW 3/4, widening `fishery`, and reframing `grove_sanctuary` and the 3 detail close-ups resolved all of those cleanly.
- **Remaining minor notes:** In Panel 16 (`Detail: Market & Price Board`), the top roof lip of the price board sits close to the bottom HUD bar; in Panel 8 (`Grove Sanctuary`), the front-left oak crown still softly overlaps one rear carved post from the exterior 3/4 angle (all 3 posts are unobstructed in Sheet 2 Panel 8).

### Sheet 2 — Cutaway Interiors & All 12 Ops (`spikes/m4_structures/results/sheet2_interiors_ops.png`)
- **What reads strongly:** Furnished interiors have clear purpose and soul — glowing brick `forge_hearth` and iron `anvil` on its oak stump in `smithy`, paired `millstones` + flour sack + waterwheel in `watermill`, golden balance scales + open ledger + shelves in `trading_post`, taproom bar + kegs + hearth + cat + Chronicle lectern + **2 partitioned rented upstairs bedrooms with quilts and washstands** in `tavern`, nave pews + red runner + altar candles + priest desk in `chapel`, all 3 carved spirit posts with glowing eyes in `grove_sanctuary`, full `saw_frame` (trestle, half-split log, iron saw blade, sawdust pile) in `sawmill`, and the two dedicated Ops Studio panels (`15` & `16`) showing 8 craft/civic ops cleanly framed alongside the 4 macro ops in Panels `9`, `10`, `13`, and `14`.
- **Defects caught & fixed in polish pass:**
  1. Initial `_build_boxed_stair` drew a full floor-to-ceiling brown wall along the room-facing side, hiding the stair profile in Panels `1`, `2`, `4`, and `5`. Replacing that solid wall with a **stepped waist-high timber parapet & dark oak handrail** (`+9 vox` above each tread) preserved `SCALE.md` S7 safety and `float=0` while making the ascending 16-vox stair profile readable in every 2-storey cutaway.
  2. Initial cutaways hid the lower half of the `smithy` anvil, the `sawmill` saw frame, and the `charcoal_camp` bed behind front walls, and failed to slice the `mine_head` assay house roof (then left a 4-voxel west roof-eave strip on the second attempt). Lowering the cutaway planes, dropping the front sill in `smithy`/`sawmill`, and slicing `mine_head` cleanly at `lx >= 58` resolved all of them.
  3. Initial Ops Studio B clipped `net_rack` on the right edge; re-spacing the 4 ops (`x = 28, 52, 76, 104`) framed all 4 with clean side margins.
- **Remaining minor notes:** Because `granary`, `watermill`, `trading_post`, and `tavern` stairs run along the north wall facing south, viewing from SE still looks across the stepped timber stringer rather than directly down the treads (treads and stair well balustrade are most clearly visible from above in `Tavern 2F`, Panel 6).

### Sheet 3 — 6 Biomes × 2 Signature Types (`spikes/m4_structures/results/sheet3_biome_signatures.png`)
- **What reads strongly:** Every single biome pair reads unmistakably at a glance — **Temperate Meadow** (warm cream plaster, golden thatch, oak timber, green grass), **Mixed Forest** (warm plank walls, brown wood shingles, autumn forest floor), **Pine Upland** (dark horizontal spruce log walls, blue-grey slate roof, russet pine needles, overshot waterwheel on `water_sawmill`), **Lakeland & River Shore** (cool whitewash, reed thatch, bog-oak piers, reeds, moored skiff), **Old-Growth Deepwood** (aged dark oak planks, lush green mossy turf roof, emerald tree crowns), and **Underdeep Caverns** (flat-roofed dark basalt/slate masonry, cool cavern lighting, glowing cyan fungus brazier on `loot_market`).
- **Defects caught & fixed in polish pass:** Fixed 2-storey roof cropping on `Temperate Meadow` (`watermill`, `granary`), switched `Pine Upland` and `Underdeep` `mine_head` to SW 3/4 so the headframe and ore cart lead the composition, and widened `Lakeland` `fishery` to frame the full skiff.

---

## 8. Known M4-Lite Limitations (Out of Scope for Lite Spike)

- **Cardinal facing only:** Ops and structures quantize facing to the 4 cardinal axes (`±X`, `±Z`), matching grid-aligned voxel masonry (`CottageBuilder`).
- **Flat lot ground pads:** Each structure builds its own 12-vox-deep flat lot pad for standalone verification and contact-sheet inspection; integration into hilly world terrain will blend foundations/skirts via the settlement grader.
- **Static voxel water/fire/smoke:** Mill-races, fishery basins, forge embers, and charcoal clamps emit light anchors and voxel water/glow cells without runtime particle or fluid simulation.
- **Copied `world/` dependencies:** `spikes/m4_structures/world/` holds isolated spike copies of `CottageBuilder`, `BedroomKit`, `DungeonKit`, `Masonry`, and `VoxelPalette` (with safety clamps for short biome palette ramps and 6-connected kit tweaks) so `game/**` remains untouched until Director integration.
