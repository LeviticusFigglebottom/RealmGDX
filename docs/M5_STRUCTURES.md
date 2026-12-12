# M5 Dark, Burial & Defence Structures — Architecture, Ops, Gore Isolation, Gates & Visual Audit

The **M5 Dark & Defence Structures** spike (`spikes/m5_structures/`) delivers all **15 M5 structure types** defined in `data/structures/types/*.json` (`rollout == "M5"`) and `docs/STRUCTURES.md` §11, assembled from **18 reusable voxel builder ops** (`M5Ops`) and adapted across all **6 M4/M5 biomes** directly from `data/biomes/*.json` and `data/cultures/*.json`.

- **Exact 15 M5 Types:** 4 Defence & Security (`watchtower`, `lockup`, `palisade`, `earthwork`), 4 Burial & Dungeon Entrances (`churchyard`, `crypt`, `barrow`, `ossuary`), 5 Dark Places (`gallows`, `gibbet`, `plague_house`, `hex_hut`, `cult_lodge`), and 2 Monster & Outlaw Lairs (`bandit_hideout`, `boss_hall`) — comprising **10 `dark: true`** structures and **5 `dark: false`** structures (including **3 `dungeon_entrance`** portals: `crypt`, `barrow`, `ossuary`).
- **Scale, Walkability & Live Physics:** 1 voxel = `1/16 m` (`6.25 cm`), human capsule radius `4.5 vox` / height `26 vox` (`docs/SCALE.md`, `docs/WALKABILITY.md`). All 15 structures pass strict `H1/H4 >= 32 vox` headroom (`33..64 vox`), `D1 >= 12 × 32` doorways/gates, exact `can_stand_exact` standability on **42/42** NPC/guard/prisoner/lair slots (`0` blocked), **0 floating voxels** across all `15 × 4 = 60` cardinal-facing builds, and **30/30** (`0` mantles) UP & DOWN live physics stair sweeps across all 3 multi-storey stair structures (`watchtower`, `palisade`, `cult_lodge`).
- **Strict Gore Isolation (`STYLE_RULES.md` §7.2):** Every `dark: true` structure declares explicit inclusive 3D `dark_anchors` bounds (`floor_stain`, `gallows_drop`, `gibbet_cage`, `ritual_altar`, `trophy_stake`). Across all **10/10** dark types, `gore_level` (`off` / `low` / `full`) produces 3 distinct deterministic hashes with **0 changed voxels outside `dark_anchors`**, `0` stain/gore voxels at `off`, `0` gore voxels at `low`, non-swaying / non-glowing deep crimson `gore` strictly inside `dark_anchors` at `full`, and **0 floating voxels** at both `off` and `full`. All **5/5** non-dark types are byte-identical across `off` and `full`.
- **Multiplayer-Ready & Deterministic:** Zero player singletons and zero bare global RNG across all **24** spike `.gd` files (`docs/MULTIPLAYER_READY.md`). Full automated gate suite passes **117 passed, 0 failed** (`spikes/m5_structures/results/m5_gate_report.json`), verified **100% bit-exact** across two independent headless processes (Run A vs Run B).

---

## 1. Spike Layout & Reproducible Commands

```text
spikes/m5_structures/
├── project.godot                        # Standalone Godot 4.8 project
├── realm_voxel.gdextension              # Prebuilt voxel GDExtension manifest
├── bin/realm_voxel.windows.template_debug.x86_64.dll
├── ops/m5_ops.gd                        # 18 reusable grounded M5 voxel ops (M5Ops)
├── builders/
│   ├── m4_biome_data.gd                 # JSON-driven 6-biome loader + M5 dark/gore ramps (<= 225/255)
│   ├── m5_structure_builder.gd          # SiteDescriptor API, gore engine & 8 Defence/Burial builders
│   └── m5_dark_builders.gd              # 7 Dark Place & Monster/Outlaw Lair builders
├── shaders/
│   ├── m5_voxel.gdshader                # Sky-openness AO + matte diffuse/spec voxel shader
│   └── m5_glow.gdshader                 # Unshaded emissive lamp/fire/coldlamp/fungus shader
├── tools/
│   ├── walk_rule.gd                     # Capsule walkability, stair & headroom checker (WalkRule)
│   └── render_m5_sheets.gd              # Windowed Forward+ 2-sheet PNG renderer + cutaway pruner
├── tests/test_m5_structures.gd          # Automated Gates S1-S6 + 7 negative controls (117 checks)
├── world/                               # Isolated spike copies of voxel/cottage/kit/masonry builders
└── results/
    ├── m5_gate_report.json              # Machine-readable gate, ops, gore, physics & biome report
    ├── m5_sheet1_exterior_15.png        # 4x4: all 15 M5 exteriors + underdeep Boss Hall biome hero
    └── m5_sheet2_interiors_dark.png     # 4x4: cutaways, interiors & gore_level off vs full contrast
```

### Running Gates & Renders (Windows PowerShell 5.1)

```powershell
# 0. Fresh checkout only (registers GDExtension / class_name cache when .godot/ is absent):
& 'C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --import --path spikes\m5_structures

# 1. Automated headless gate suite S1-S6 + 7 negative controls (exit 0 on PASS)
& 'C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --path spikes\m5_structures `
  --script res://tests/test_m5_structures.gd

# 2. Render both windowed Vulkan Forward+ contact sheets (requires real GPU window, NOT --headless)
& 'C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --path spikes\m5_structures --fixed-fps 30 `
  --script res://tools/render_m5_sheets.gd
```

---

## 2. `SiteDescriptor`-Compatible Contract & Gore Isolation

`M5StructureBuilder` (`spikes/m5_structures/builders/m5_structure_builder.gd`) keeps the same planning/build split established in M4, extended with `gore_level` and `dark_anchors`:

### `M5StructureBuilder.plan_for(b: Dictionary, ctx: Dictionary) -> Dictionary`

- **Inputs:**
  - `b`: `{ type: StringName, seed? / plan_seed?: int, variant?: StringName, facing?: Vector3i (±X/±Z), lot? / lot_size?: Vector3i, wealth?: StringName ("poor"|"common"|"wealthy"), condition?: int (0..100), gore_level?: StringName ("off"|"low"|"full") }`
  - `ctx`: `{ biome?: StringName, culture?: StringName | int (Chronicle CultureId), wealth?: StringName, condition?: int, gore_level?: StringName }`
- **Aliases:** Canonicalizes `&"watch_tower"` -> `&"watchtower"`, `&"gaol"` / `&"jail"` -> `&"lockup"`, and `&"witch_hut"` -> `&"hex_hut"`.
- **Returns:** `{ type, requested_type, variant, seed, biome, culture, facing, wealth, condition, gore_level, dark: bool, lot_size: Vector3i, ground_pad_depth: int (12), meta }`.

### `M5StructureBuilder.build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary`

Clears dirty above-ground voxels inside the destination lot, binds the biome palette non-destructively (`M4BiomeData.bind_palette_to_volume()`), builds in canonical `+Z` local space, applies `_apply_gore_dressing()` **strictly through `put_dark(da, p, id)`** (clamped to each registered `dark_anchor` inclusive box), rotates/clips cleanly into all 4 cardinal facings (`+Z`, `-Z`, `+X`, `-X`) and custom smaller lots, applies deterministic `wealth`/`condition` weathering (`condition < 60` patches masonry/wall courses outside `dark_anchors`), and returns:

- Standard M4 metadata: `type`, `requested_type`, `variant`, `biome`, `culture`, `seed`, `wealth`, `condition`, `lot_origin`, `lot_size`, `footprint`, `door_world_pos`, `door_facing`, `floors`, `stair_links`, `room_slots`, `anchors`, `ops_placed`, `lights`, `cutaway_y`, `hash` (full SHA-256 hex digest).
- M5 dark/gore metadata: `dark: bool`, `gore_level: StringName`, `dark_anchors: Array[Dictionary]` (each `{ id, kind, min: Vector3i, max: Vector3i, pos: Vector3i }`, transformed into final world coordinates matching `plan.facing`).

---

## 3. The 18 Reusable M5 Voxel Builder Ops (`M5Ops`)

All 18 ops live in `spikes/m5_structures/ops/m5_ops.gd` and share `M5Ops.place(op_name, vol, pal, origin, opts)`. Every op uses 6-connected grounded geometry (`0` floating voxels in both `+Z` and `+X`), matte non-swaying cloth (`STYLE_RULES.md` §3.4), and deterministic seeded variation (`18/18 rot_diff=true`):

| # | Op Name | Voxels | Float (`+Z`/`+X`) | `rot_diff` | Key Features & Exported Anchors | Primary Structures |
|---|---|---:|:---:|:---:|---|---|
| 1 | `gallows` | 9,348 | `0 / 0` | `true` | `STYLE_RULES` §7.3 timber scaffold, 18-vox steps, railings, crossbeam & coiled noose (`anchors.noose_anchor`, `platform_top`) | `gallows` |
| 2 | `gibbet` | 3,044 | `0 / 0` | `true` | Crossroads braced mast, chain, wrought-iron gibbet cage & stone cairn (`anchors.cage_center`, `cairn_base`) | `gibbet` |
| 3 | `stocks` | 1,700 | `0 / 0` | `true` | Heavy hinged oak pillory frame with head/wrist cutouts & bench | `lockup` |
| 4 | `notice_board` | 1,744 | `0 / 0` | `true` | Hooded timber bounty/decree board with parchment bills & wax seals (`anchors.notice_board`) | `lockup`, `gallows`, `bandit_hideout` |
| 5 | `crenel` | 3,750 | `0 / 0` | `true` | Perimeter stone merlon & embrasure battlement crown (`width`, `depth`, `merlon_h`) | `watchtower` |
| 6 | `beacon_cage` | 1,468 | `0 / 0` | `true` | Braced timber tripod, iron fire-basket & glowing ember coal bed (`anchors.light`) | `watchtower`, `palisade`, `earthwork` |
| 7 | `palisade_wall` | 5,227 | `0 / 0` | `true` | Pointed vertical log defensive wall with horizontal rail braces & sharpened tips | `palisade`, `bandit_hideout` |
| 8 | `rampart` | 21,635 | `0 / 0` | `true` | Sloped grass-turf earthwork bank, timber log front revetment & outward stakes | `earthwork` |
| 9 | `lychgate` | 5,519 | `0 / 0` | `true` | Covered timber churchyard gatehouse (`>= 32 vox` archway clearance) with gable cross | `churchyard` |
| 10 | `grave_rows` | 1,179 | `0 / 0` | `true` | Rows of mossy earthen grave mounds & weathered stone headstones | `churchyard` |
| 11 | `sarcophagus` | 2,002 | `0 / 0` | `true` | Carved stone plinth, hollow tomb chest & slightly ajar slab lid | `crypt`, `barrow` |
| 12 | `skull_grid` | 4,313 | `0 / 0` | `true` | `STYLE_RULES` C6 `6×6` bone-recess skull wall matrix on dark recess backing | `ossuary` |
| 13 | `bone_fence` | 411 | `0 / 0` | `true` | Gnarled fence posts laced with pale bone cross-bars & hanging herb charms | `hex_hut` |
| 14 | `alchemy_bench` | 1,064 | `0 / 0` | `true` | Timber apothecary workbench with glowing elixir flasks, herbs, alembic & shelf (`anchors.light`) | `hex_hut` |
| 15 | `altar_stone` | 3,916 | `0 / 0` | `true` | Stepped monolithic altar block, matte crimson runner & brass taper candles (`anchors.altar_top`, `light`) | `ossuary`, `cult_lodge` |
| 16 | `junk_totem` | 1,231 | `0 / 0` | `true` | Trophy stake mast stacked with skulls, mismatched shields & tattered war rags | `boss_hall` |
| 17 | `boss_throne` | 4,809 | `0 / 0` | `true` | Raised dais, heavy dark-timber & iron seat, matte crimson cushion & twin bone horns (`anchors.seat`) | `boss_hall` |
| 18 | `fire_ring` | 660 | `0 / 0` | `true` | Ringed fieldstone campfire pit, glowing ember bed & tripod iron boiling cauldron (`anchors.light`) | `bandit_hideout`, `boss_hall` |

---

## 4. All 15 M5 Structure Types — Verified Automated Gate Table

All metrics below are taken verbatim from `spikes/m5_structures/results/m5_gate_report.json` (**117 passed, 0 failed**, bit-exact across independent Run A and Run B):

| # | Type (Aliases) | Category | `dark` | Lot `(W×H×D)` | Reachable Floors (cells) | Stairs | Min Headroom | Slots (`ok/tot`) | Physics Cov (`miss=0`) | Drops (`err=0`) / Arrived / Stairs (`m=0`) / Falls | 4-Way Float / Out | Gate S1 Hash (prefix) |
|---|---|---|:---:|---|---|---:|---:|---:|---:|---:|:---:|---|
| 1 | `watchtower` (`watch_tower`) | Defence | `false` | `116×140×116` | `ground`: 1982, `upper`: 2692 | 1 (`17 vox`) | 33 | 3/3 | 784/784 | 4 / `true` / **10/10** / **0** | 0 / 0 | `206e8b45a0fc` |
| 2 | `lockup` (`gaol`, `jail`) | Defence | `false` | `112×116×108` | `ground`: 1336 | 0 | 34 | 3/3 | 702/702 | 4 / `true` / `—` / **0** | 0 / 0 | `c6c76b02a5fa` |
| 3 | `palisade` | Defence | `false` | `124×112×108` | `ground`: 2842, `wall_walk`: 647 | 1 (`17 vox`) | 38 | 2/2 | 780/780 | 3 / `true` / **10/10** / **0** | 0 / 0 | `ac3c3686f7b5` |
| 4 | `earthwork` | Defence | `false` | `124×84×112` | `ground`: 2275, `rampart`: 306 | 0 | 64 | 2/2 | 810/810 | 3 / `true` / `—` / **0** | 0 / 0 | `52b9ceb9220d` |
| 5 | `churchyard` | Burial | `false` | `120×112×120` | `ground`: 4811 | 0 | 34 | 2/2 | 841/841 | 3 / `true` / `—` / **0** | 0 / 0 | `c26236c02091` |
| 6 | `crypt` | Dungeon Ent. | `true` | `116×116×116` | `ground`: 1408, `descent`: 197 | 0 | 34 | 3/3 | 784/784 | 4 / `true` / `—` / **0** | 0 / 0 | `be3a14573930` |
| 7 | `barrow` | Dungeon Ent. | `true` | `120×92×116` | `ground`: 772 | 0 | 38 | 3/3 | 812/812 | 4 / `true` / `—` / **0** | 0 / 0 | `14fa76d0611e` |
| 8 | `ossuary` | Dark / Dungeon | `true` | `116×116×112` | `ground`: 1890 | 0 | 34 | 3/3 | 756/756 | 4 / `true` / `—` / **0** | 0 / 0 | `edcf77ec7188` |
| 9 | `gallows` | Dark Place | `true` | `104×96×108` | `ground`: 1128, `platform`: 550 | 0 | 34 | 2/2 | 650/650 | 3 / `true` / `—` / **0** | 0 / 0 | `baf16baafc11` |
| 10 | `gibbet` | Dark Place | `true` | `96×88×96` | `ground`: 2310 | 0 | 35 | 2/2 | 529/529 | 3 / `true` / `—` / **0** | 0 / 0 | `c7bf57e46206` |
| 11 | `plague_house` | Dark Place | `true` | `116×120×108` | `ground`: 2327 | 0 | 34 | 3/3 | 728/728 | 4 / `true` / `—` / **0** | 0 / 0 | `0c0f8501bcc4` |
| 12 | `hex_hut` (`witch_hut`) | Dark Place | `true` | `112×128×112` | `ground`: 1672 | 0 | 43 | 3/3 | 729/729 | 4 / `true` / `—` / **0** | 0 / 0 | `a10a82efcb0b` |
| 13 | `cult_lodge` | Dark Place | `true` | `124×160×120` | `ground`: 2356, `upper`: 3908 | 1 (`17 vox`) | 34 | 3/3 | 870/870 | 4 / `true` / **10/10** / **0** | 0 / 0 | `a1a639532f85` |
| 14 | `bandit_hideout` | Outlaw Lair | `true` | `124×92×120` | `ground`: 3299 | 0 | 33 | 5/5 | 870/870 | 6 / `true` / `—` / **0** | 0 / 0 | `225f028f80c4` |
| 15 | `boss_hall` | Monster Lair | `true` | `132×124×120` | `ground`: 3294 | 0 | 34 | 3/3 | 928/928 | 4 / `true` / `—` / **0** | 0 / 0 | `60c893a25f50` |

Totals: **15/15** types match `data/structures/types/*.json` & `docs/STRUCTURES.md` §11 (`15/15` pairwise-distinct hashes), **42/42** exact capsule slots pass, **60/60** 4-way facing builds have `0` floaters & `0` out-of-lot voxels, **30/30** stair sweeps pass with `0` mantles, and **0** falls across all 15 live physics sweeps.

---

## 5. Gate S4 — Gore Isolation Table (All 10 `dark: true` Types)

Every dark structure enforces `off != low != full` strictly inside its declared `dark_anchors` with `0` leaked voxels outside:

| Structure | `dark_anchors` | Diffs Inside (`off→low` / `low→full`) | Diffs Outside | `gore` Voxels (`off` / `low` / `full`) | `off` Stain | Float (`off`/`full`) | Walkable (`full`) |
|---|---:|---:|---:|---:|---:|:---:|:---:|
| `crypt` | 2 | `81 / 144` | **0** | `0 / 0 / 97` | **0** | `0 / 0` | `true` |
| `barrow` | 2 | `84 / 150` | **0** | `0 / 0 / 99` | **0** | `0 / 0` | `true` |
| `ossuary` | 2 | `198 / 297` | **0** | `0 / 0 / 238` | **0** | `0 / 0` | `true` |
| `gallows` | 2 | `278 / 336` | **0** | `0 / 0 / 81` | **0** | `0 / 0` | `true` |
| `gibbet` | 2 | `111 / 87` | **0** | `0 / 0 / 63` | **0** | `0 / 0` | `true` |
| `plague_house` | 2 | `141 / 180` | **0** | `0 / 0 / 150` | **0** | `0 / 0` | `true` |
| `hex_hut` | 1 | `101 / 125` | **0** | `0 / 0 / 114` | **0** | `0 / 0` | `true` |
| `cult_lodge` | 2 | `168 / 292` | **0** | `0 / 0 / 199` | **0** | `0 / 0` | `true` |
| `bandit_hideout` | 2 | `101 / 85` | **0** | `0 / 0 / 71` | **0** | `0 / 0` | `true` |
| `boss_hall` | 2 | `89 / 91` | **0** | `0 / 0 / 55` | **0** | `0 / 0` | `true` |

All **5/5** non-dark structures (`watchtower`, `lockup`, `palisade`, `earthwork`, `churchyard`) are verified byte-identical across `off` vs `full`, and both `gore` and `stain` palette groups are verified matte non-swaying / non-glowing (`STYLE_RULES.md` §7.2).

---

## 6. Gate Summary & Negative-Control Proofs (117/117 PASS)

| Gate | Checks | Key Verified Assertions | Negative Controls Caught |
|---|---:|---|---|
| **S1 — Data Contract & Determinism** | 20 | `15/15` types vs JSON & `STRUCTURES.md` §11, `10/10` `dark:true`, `15/15` repeat-identical & seed-flip distinct hashes, `4` aliases, `4/4` wealth/condition variants | `seed_flip` (`15/15` distinct hashes) |
| **S2 — Walkability, H1/H4 & Exact Slots** | 18 | `15/15` `WalkRule` pass (`H1/H4 >= 33`), `42/42` `can_stand_exact` slots, `3` multi-storey stairs (`width=17`, `riser=4`, `going=5`) | `low_headroom` (`min=28<32`), `blocked_slot` (`crypt_descent_threshold`), `blocked_stair` (`watchtower` upper reach `0`) |
| **S3 — Geometry, 18 Ops & 4-Way Facings** | 38 | `18/18` ops (`0` floaters, `rot_diff=true`), `15/15 × 4` facings (`60` builds, `0` floaters, `0` out-of-lot, `4/4` distinct), custom `64×80×64` clip (`out=0`), `5/5` `dirty_volume_clear`, `0` swaying cloth | `floating_voxel` (`floating=1`), `lot_overflow` (`outside=1`) |
| **S4 — Gore Isolation** | 13 | `10/10` dark structures strictly bounded to `dark_anchors` (`out=0`), `5/5` non-dark immutable, `gore`/`stain` matte non-swaying | `gore_leak` (`outside=1` caught immediately) |
| **S5 — Live Physics & Walkthrough** | 16 | `15/15` collision coverage (`0` missing columns), all slot drops (`err=0`), doorway/gate/cell/dungeon threshold arrivals, `30/30` stair sweeps (`0` mantles), `0` falls | `no_collision` (`missing_cols=784`, `falls=5`) |
| **S6 — Biomes, Chronicle & Static Lint** | 12 | `6/6` biomes (`206..216/255 <= 225/255`, `6/6` distinct hashes & material sigs), 4-biome shared `VoxelVolume` (`231/255 < 255`), Chronicle `SiteDescriptor` (`culture=0 -> hearthfolk`, `plan_seed`, `gore_level`), cache immutability, `0` singletons / `0` unseeded RNG across `24` `.gd` files | — |
| **Total** | **117** | **117 passed, 0 failed** (bit-exact across Run A & Run B) | **7 explicit negative controls PASS** |

### Biome Adaptation Table (Gate S6 — `watchtower` Reference)

| Biome | Culture | Palette Entries (`<= 225`) | Material Signature (`wall\|roof\|timber\|infill\|thatch`) | Watchtower Hash | Walkable |
|---|---|---:|---|---|---|
| `temperate_meadow` | `hearthfolk` | `210 / 255` | `plaster \| thatch \| oak \| plast \| straw` | `ebeab690a219` | `true` |
| `mixed_forest` | `hearthfolk` | `216 / 255` | `plank \| shingle \| oak \| plank \| shingle` | `016a16e34bcb` | `true` |
| `pine_upland` | `fjordfolk` | `206 / 255` | `log \| shingle \| pinebark \| logwall \| shingle` | `be59fc315113` | `true` |
| `lakeland` | `fenfolk` | `212 / 255` | `plank \| thatch \| goak \| plank \| reedthatch` | `990b070e8400` | `true` |
| `deepwood` | `hedgefolk` | `213 / 255` | `plank \| turf \| oldbark \| doak \| turf` | `1b74aef31aa2` | `true` |
| `underdeep` | `goblin_warren` | `208 / 255` | `stone \| none \| dtimber \| dstone \| drock` | `d1243a0a7b5d` | `true` |

Shared 4-biome `VoxelVolume` (`temperate_meadow`, `pine_upland`, `deepwood`, `underdeep`) registers **231/255** entries (`< 255`) with zero palette-ID collisions (`buttercup=193`, `flowstone=227`).

---

## 7. Visual Capture Verification (Windowed Vulkan Forward+)

Both contact sheets (`2110×1590`) were freshly rendered on GPU (Vulkan Forward+, AMD Radeon RX 9070 XT) via `spikes/m5_structures/tools/render_m5_sheets.gd` and inspected directly via `read_file`:

### Sheet 1 — All 15 M5 Exteriors + Underdeep Hero (`spikes/m5_structures/results/m5_sheet1_exterior_15.png`)
- **All 16 tiles verified with zero cropped towers, chimneys, flagstaffs, crosses, or trees and zero floating voxels:**
  - **Defence (1–4):** `watchtower` shows ashlar courses, stone crenels, iron beacon cage, timber watch awning, and matte crimson pennant; `lockup` pairs heavy stone jail masonry and iron-barred window with exterior stocks and notice board; `palisade` shows pointed vertical log ramparts, open timber gatehouse with heraldic banners, ditch bridge, and catwalk beacon; `earthwork` shows sloped turf bank, log front revetment, stakes, timber sally-port, and crest beacon.
  - **Burial & Dungeon Entrances (5–8):** `churchyard` presents a covered timber lychgate, perimeter stone walls, grave rows, stone memorial cross, gravedigger's shed, and tall yew tree cleanly framed; `crypt` presents a vaulted mausoleum with twin gable crosses and cold-lit recessed portal; `barrow` pairs a moss-covered turf mound and standing kerb-stones with a cold cyan megalithic portal; `ossuary` renders a dark-slate charnel chapel with clear facade skull niches and skull lintel.
  - **Dark Places (9–13):** `gallows` shows the `STYLE_RULES` §7.3 timber scaffold, 18-vox steps, railings, and notice board; `gibbet` frames the crossroads braced mast, hanging iron cage over stone cairn, signpost, and stone mile-marker; `plague_house` displays diagonal boarded windows, white chalk quarantine cross, cold lantern, and lime barrels; `hex_hut` shows its steep witch-hat roof, tall chimney, bone fence, glowing amber pumpkins, and herb garden; `cult_lodge` presents an ordinary 2-storey half-timbered shopfront with striped awning masking the hidden sanctuary inside.
  - **Lairs & Underdeep Hero (14–16):** `bandit_hideout` shows its stake palisade compound, two angled canvas tents, timber captive pen, smoking fire ring, notice board, and lookout pole; `boss_hall` features a mismatched patched shingle/thatch roof, twin bone roof horns, skull door plaque, junk totem, and war banners; Tile 16 (`underdeep / boss_hall`) swaps seamlessly to rough dark `goblin_warren` rubble masonry, flat horned parapet, and dramatic cavern torchlight.

### Sheet 2 — Interiors, Cutaways & Gore Contrast (`spikes/m5_structures/results/m5_sheet2_interiors_dark.png`)
- **All 16 cutaway/detail tiles verified clean (6-connected cutaway floater pruning, zero occlusion, clear framing):**
  - **Defence Cutaways (1–4):** `watchtower` reveals the 17-vox open-balustrade timber stair, weapon rack, candlelit guard table, and banner; `lockup` displays the iron-barred cell partition, open cell gate, prisoner cot, chalk tally marks, guard desk, and exterior stocks; `palisade` shows the full rear 17-vox sentry stair climbing to the upper wall-walk, open timber gate, and beacon cage; `earthwork` exposes the stepped turf rear ramp (`rise=4, going=5`) climbing cleanly to the fighting crest and sally-port.
  - **Burial & Dungeon Cutaways (5–8):** `churchyard` shows an uncut aerial view of the lychgate, headstone rows, memorial cross, shed, and full yew crown; `crypt` displays the stone sarcophagus (lid ajar), niches, and iron-barred subterranean dungeon descent; `barrow` slices the turf mound to expose the megalithic burial chamber, sarcophagus, and glowing moss/fungus kerbs; `ossuary` highlights the `STYLE_RULES` C6 `6×6` `skull_grid` bone wall matrices flanking the candlelit stone altar.
  - **Dark Place & Lair Cutaways (9–13):** `plague_house` shows partitioned sickbeds, healer medicine counter, hearth, and floor drains; `hex_hut` displays the glowing alchemy bench, cauldron hearth, witch cot, and exterior bone fence/pumpkins; `cult_lodge` opens the front shopfront, swung-open hidden bookshelf doorway, candlelit ritual altar + crimson pool, wooden interrogation rack, and 17-vox rear stair in a single view; `bandit_hideout` surveys the full camp layout; `boss_hall` exposes the horned boss throne dais, central cauldron fire ring, treasury hoard, and iron captive pen.
  - **Gore Isolation Contrast (14–16):** Tiles 14 & 15 place `gallows (gore=off)` directly beside `gallows (gore=full)` from an identical camera — contrasting an empty coiled noose over bare timber (`0` stain/gore) against a hooded crimson figure and blood pool strictly inside `dark_anchors`; Tile 16 frames `gibbet (gore=full)` cleanly from the unobstructed SW crossroads side, displaying the full mast/crossbeam, clothed remains inside the iron gibbet cage, and crimson cairn drip directly beneath.
