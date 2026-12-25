# M5 Track 3 — Mission-Graph Dungeons, 2-Layer Eras, Mechanics & Reachability Lint (`spikes/m5_dungeons/`)

*Status: verified spike on branch `m5/mission-dungeons`. Covers `GAME_PLAN.md` §4.11 & §6 M5 ("Mission-graph dungeons with 2-layer eras and 2 hero templates", "ladders and rope, locks, traps, puzzles", "Exit: a 12-dungeon contact sheet, a reachability lint"), `docs/GAPS.md` (G-13, G-15, G-52, G-53), `docs/SCALE.md`, `docs/WALKABILITY.md`, `docs/STYLE_RULES.md`, and `docs/MULTIPLAYER_READY.md`.*

---

## 1. Architecture Overview

The spike lives self-contained inside `spikes/m5_dungeons/` (own `project.godot`, `realm_voxel.gdextension`, `bin/realm_voxel.windows.template_debug.x86_64.dll`, shaders, voxel palette/kits, and `VoxelRig` assets) with zero edits outside `spikes/m5_dungeons/**` and `docs/M5_DUNGEONS.md`. Four cohesive GDScript modules under `spikes/m5_dungeons/dungeons/` implement the full M5 dungeon pipeline:

### 1.1 Mission-Graph Planner (`dungeons/mission_graph.gd` — `MissionGraph`)
- **API**: `MissionGraph.generate(seed, builder_era, occupant_era, hero_template, gore_level = &"low") -> DungeonPlan`
- Pure, deterministic, counter-hashed integer PRNG (zero `randf()` / `randi()` / `RandomNumberGenerator`), emitting a frozen, JSON-round-trippable `DungeonPlan` (`world/plans/dungeon_plan.gd`, schema `VERSION = 5`, `to_json()` / `from_json()` with lossless 64-bit `seed_i64` preservation and strict malformed-input validation).
- **Mission-Graph Nodes & Edges**:
  - Roles: `entrance`, `anteroom`, `key_chamber`, `vertical_shaft`, `puzzle_room`, `trap_corridor`, `hero_vault` (`2 × 1` grand chamber), `secret_alcove` (recessed perimeter chamber), plus auxiliary chambers (`guard_hall` / `relic_wing`).
  - Edges: flat passages, `shortcut_loop` (guaranteed `>= 1` non-linear Zone-0 tactical loop per dungeon that never bypasses progression gates), `locked_gate` (`locked_gate_1`, requiring `key_vault`), `puzzle_gate` (`puzzle_gate_1`, linked to dual-switch `puzzle_1`), compliant stone `stair` flights, and physical `ladder_rope` shafts.
  - Supports two mission progression archetypes (`chain`: `puzzle_1 -> puzzle_gate_1 -> key_chamber -> key_vault -> locked_gate_1 -> hero_vault`; `diamond`: dual Zone-0 branches unlocking `puzzle_gate_1` and `locked_gate_1`).
  - **Strict Solvability Guarantee**: Every key and puzzle switch is placed in a strictly earlier progression zone than the gate it unlocks; `hero_vault` is always gated behind `locked_gate_1` (`Zone 2`), and loop edges strictly connect same-zone rooms.
- **2-Layer Era Composition** (shell geometry keyed strictly on `(seed, builder_era, hero_template)` so swapping `occupant_era` preserves the shared Builder Era masonry shell while transforming interior props, traps, and lighting):
  - **Layer 1 — Builder Eras (`4`)**:
    1. `imperial_vault`: coursed `cstone` ashlar walls, `cflag` checkered flagstones, vaulted ceiling stone ribs with haunch corbels, brass/gold floor mosaics, warm hanging lanterns.
    2. `clan_crypt`: heavy ashlar masonry with darkened plinths, dark vault ribs, iron floor inlays, iron portcullis (`&"bars"`) doors, cold alchemical hanging lanterns.
    3. `forgefolk_mine`: rugged `rock_cave` stone, heavy timber shoring frames & corner posts, plank ceilings, flush iron mine-cart rails in the floor plane, warm forge lanterns.
    4. `hearthfolk_cellar`: cobble + timber wainscot dado rails + half-timbered `dplaster` upper panels with story wear (`STYLE_RULES D15`), plank floors/ceilings, woven floor rugs.
  - **Layer 2 — Occupant Eras (`5`)**:
    1. `goblin_warren`: bone-tipped timber corner barricades, glowing stone-ring campfires, stolen crates/sacks/barrels, `tripwire_dart` traps (`bleeding` / `splinter_burst`).
    2. `spider_nest`: grounded ceiling-corner cobwebs, silk-wrapped linen cocoons, cyan glowing cave `fungus` clusters, floor moss & non-plank ceiling `hmoss`, `spore_vent` traps (`poisoned` / `toxic_cloud`).
    3. `cult_sanctum`: crimson `damask` wall tapestries, floor ritual candle circles, `skull_candle` lecterns, grounded iron prison cages, cold-purple ambiance, `scorch_plate` traps (`burning` / `ignite_oil`).
    4. `bandit_hold`: armour stands, heraldic shields, war tables with food/mugs/candles, barrels/crates, bedrolls, sleeping ginger cat (`STYLE_RULES C2`), `spike_plate` traps (`crippled` / `caltrop_scatter`).
    5. `flooded_ruin`: shimmering floor puddles (`dwater`/`seep`), dense floor moss, corner stone+dirt rubble mounds, driftwood crates, cyan fungus & hanging moss/roots, `sluice_vent` traps (`soaked_chilled` / `water_surge`).
- **2 M5 Hero Room Templates (`2 × 1` merged grand chambers)**:
  1. `sunken_sanctum`: vaulted ashlar nave with wide recessed `VoxelLiquid` basins flanking a dry stone cross-causeway and raised 1-step (`rise = 4`) stepped central ritual dais, 11–12 vox clear walk aisles around a brimming open golden reliquary chest & candelabras, 4 basin-grounded chamfered stone pillars, outer cold lanterns + warm corner braziers, cyan fungus, and a leaning daylight shaft.
  2. `vault_rotunda`: grand pillared treasury hall (`74` vox tall) with octagonal gold-inlaid floor mosaic, 6 colonnade pillars, iron-barred strongbox cages gleaming with bullion, central iron-chained chandelier + twin warm braziers + treasury dais, and an exit-free **upper timber mezzanine overlook** (`mezz_y = fy + 34`, keeping `32` vox clear below and `34+` vox clear above) reached via a grounded `34`-vox timber ladder.

### 1.2 Spatial 3D Voxel Compiler (`dungeons/mission_dungeon_builder.gd` — `MissionDungeonBuilder`)
- Executes `STYLE_RULES R2.5` pass order (`bedrock -> carve -> Builder Era dress -> stairs/ladders/doors/Builder architecture -> Hero Template -> keys/puzzles/traps -> Occupant Era overlay -> dark_anchors gore pass`).
- Supports stamping into C++ `VoxelWorld` on both section-aligned and unaligned origins via `import_volume` / `write_back_volume`.
- **Physical Voxel Mechanics Props**:
  - **Ladders & Rope (`_build_ladder_shaft`, `_place_voxel_ladder`)**: sheer vertical stone ledge (`y=24 -> y=40`, plus `y=24 -> y=58` mezzanine ladder in `vault_rotunda`) with iron-bolted vertical `dtimber` rails + horizontal `dplank` rungs every `4` vox, adjacent wall-bolted iron piton + vertical braided rope descending continuously into a coiled rope pile on the lower floor (`0` floating voxels), clear climb shaft, and `H1 >= 32` top/bottom landings.
  - **Locked & Puzzle Gates (`_build_doorway`)**: `20 × 40` clear framed doorways (`D1 >= 12 × 32`) with swinging `DungeonDoor` iron/portcullis leaves, gilded lock escutcheon pillars on `locked_gate_1`, and glowing `coldlamp` rune pylons on `puzzle_gate_1`.
  - **Keys & Puzzles (`_build_keys`, `_build_puzzles`)**: stone+brass key pedestals topped with gleaming golden vault keys; dual-switch puzzle rooms combining a `wall_lever` plinth and a flush brass-bordered `weight_plate` visually linked by flush brass floor conduits.
  - **Traps (`_build_traps`)**: 5 grounded occupant-flavored hazard geometries (`tripwire_dart`, `spore_vent`, `scorch_plate`, `spike_plate`, `sluice_vent`) with clear visual tells and unobstructed bypass clearance.
  - **Strict `content.gore` (`off` / `low` / `full`) Isolation**: Pass 8 mutates voxels strictly inside wall-anchored `dark_anchors` bounds (`0` diffs outside; `0` floating voxels across all 3 levels).

### 1.3 Interactive Mechanics Runtime (`dungeons/dungeon_mechanics.gd` — `DungeonMechanics`)
Strictly `MULTIPLAYER_READY.md`-compliant: **zero player singletons**, every player record keyed by `player_slot: int`, deterministic counter-hashed rolls (zero `randf`/`randi`).
- **Player Lifecycle**: `join_player(slot, opts)`, `leave_player(slot)`, `active_slots()`, `slot_state(slot)`, `slot_hash(slot)`, `state_hash()`.
- **Locks & Lockpicking**: `pickup_key(slot, key_id)`, `unlock_with_key(slot, gate_id)`, `attempt_lockpick(slot, gate_id)` (rejects puzzle gates; deterministic roll vs `10 + lock_tier * 4`; pick breakage + louder noise on failure; quiet unlock on success).
- **Traps**: `detect_trap(slot, trap_id)` (per-slot perception map), `disarm_trap(slot, trap_id)` (permanently disarms shared trap; critical fail triggers on actor), `trigger_trap(slot, trap_id)` (applies damage, status, and MatterSim effect strictly to `slot`; repeatable vs consumed).
- **Puzzles**: `toggle_switch(slot, puzzle_id, switch_id)` (co-op shared toggles; unlocks linked gate once `active_count >= required_count`).
- **Ladders & Rope**: `climb_ladder(slot, ladder_id, &"up" | &"down")` (validates live 3D `VoxelVolume` climb column + `>= 32` top landing headroom before snapping slot `pos`), `place_rope(slot, ladder_id)`.
- **Persistence**: `save_snapshot()` / `save_json()` + `DungeonMechanics.load_snapshot()` / `load_json()` with mandatory canonical 64-bit `state_hash` verification (rejecting stripped/empty `missing_checksum`, tampered `checksum_mismatch`, malformed/forged containers, and `null` plans) and lossless 64-bit `world_seed` preservation (`> 9e15`, `INT64_MAX`, `INT64_MIN`).

### 1.4 Reachability & Progression Linter (`dungeons/mission_lint.gd` — `MissionLint`)
- **Physical 3D Walkability + Verticality**: Human-scale 3D capsule flood (`CAP_H = 26`, `CAP_R = 4.5`, `STEP = 4`) across floors, stairs, AND voxel-validated ladder shafts (verifying physical rungs, clear climb column, and `>= 32` headroom at both landings BEFORE adding the climb edge to the flood); checks `H1 >= 32`, `S3 >= 16` stair width in voxels, `D1 >= 12 × 32` full 2D doorway clear rectangle, every room/key/switch/`hero_room_pos` reached & clear, and a **26-connected interior floating-voxel audit** anchored to the bedrock shell (`0` floaters).
- **Mission Progression BFS (`lint_mission_graph`)**: Simulates exploration from `entrance` with `0` keys & `0` switches to fixed point, verifying `hero_vault` is NOT trivially ungated, every key/switch is reachable before its gate, every gate unlocks, and all rooms including `hero_vault` are reached.

---

## 2. Automated Headless Gate Results (`tests/test_m5_dungeons.gd`)

Executed **twice** in separate headless Godot 4.8-beta5 processes (`Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/m5_dungeons --script res://tests/test_m5_dungeons.gd`):
- **Run 1**: **40/40 PASS** (`exit 0`, `102,065 ms`), `M5_DUNGEONS_MASTER_HASH=000000009be128ba`, `M5_DUNGEONS_MECHANICS_HASH=0000000092f1515f`
- **Run 2**: **40/40 PASS** (`exit 0`, `104,958 ms`), `M5_DUNGEONS_MASTER_HASH=000000009be128ba`, `M5_DUNGEONS_MECHANICS_HASH=0000000092f1515f` (bit-identical cross-process!)
- **`python tools/config_lint.py .`**: `0 errors` (`0` warnings in `M5_DUNGEONS`, `exit 0`)
- **`python tools/datalint/datalint.py data`**: `229 files; 0 errors, 0 warnings, 0 info` (`exit 0`)
- **`python tools/m4_check/check_m4.py --strict`**: `0 errors` (`3 warnings, 8 info`, baseline unchanged, `exit 0`)

| Gate | Checks | Result | Verified Proof & Negative Controls |
|---|---|---|---|
| **D1** | 19 / 19 | **PASS** | All 12 seeds (`5001–5012`) cover 4/4 Builder Eras × 5/5 Occupant Eras × 2/2 Hero Templates; **12/12 distinct voxel hashes**, **12/12 distinct topologies**, **12/12 pass `MissionLint`** (`0` floaters, `min_head = 32..38`, `loops >= 1`, `locks = 2`, `traps = 2`, `ladders = 1..2`, `100%` collision ray probes); `content.gore` (`off`/`low`/`full`) diffs `100%` inside `dark_anchors` (`outside_diffs = 0,0`, `floaters = 0,0`); `VoxelWorld` non-zero origin `(64,0,64)` stamp & lint pass (`reached = 19,019`); adversarial empty/unknown eras & extreme int64 seeds (`0`, `-1`, `INT64_MAX`, `INT64_MIN`) normalize cleanly & pass `MissionLint` (`4/4`). |
| **D2** | 2 / 2 | **PASS** | Same `(seed, builder_era, hero_template)` with two `occupant_era`s preserves Builder Era shell while transforming interiors: (1) `5001 imperial_vault` (`goblin_warren` vs `cult_sanctum`): **`99.8%` shell match**, **`9,376` interior diffs**, `tripwire_dart` vs `scorch_plate`; (2) `5007 forgefolk_mine` (`spider_nest` vs `bandit_hold`): **`98.1%` shell match**, **`11,962` interior diffs**, `spore_vent` vs `spike_plate`. |
| **D3** | 6 / 6 | **PASS** | All 6 negative controls **FAIL as intended**: (1) key behind own lock -> `MISSION_KEY_UNREACHABLE` + `MISSION_GATE_UNSOLVABLE` + `MISSION_HERO_UNREACHABLE`; (2) walled-off `hero_vault` -> `UNREACHABLE_HERO_ROOM` + `DOOR_BLOCKED`; (3) blocked ladder shaft -> `LADDER_SHAFT_BLOCKED` + `climb_ladder` rejected; (4) ceiling lowered to `+27` -> `HEADROOM_LOW:26<32`; (5) synthetic `2×2×2` floating block -> `FLOATING_VOXELS:8`; (6) omitted collision -> `missing = 8/8` probes. |
| **D4** | 8 / 8 | **PASS** | Key pickup/dup/unlock; lockpick denies `puzzle_gate_1`, failed roll breaks pick (`3->2`, `noise=45`), success unlocks (`+15` noise); traps detect per-slot, trigger damage/status/MatterSim effect isolated to Slot 0 (`Slot 1 HP=100`), disarm blocks re-trigger, non-repeatable consumed; ladder climb up/down + rope placement; co-op dual-switch puzzle unlocks shared `puzzle_gate_1`; **Slot 1 hash bit-identical (`00000000315c261e`) across all Slot 0 actions**; static lint confirms **0 player singletons & 0 unseeded global RNG calls across all 31 `.gd` files in `spikes/m5_dungeons/`**; adversarial slots/IDs/0-pick/double-unlock/consumed-disarm/stat-clamp & `null` guards verified. |
| **D5** | 5 / 5 | **PASS** | `DungeonPlan.to_json()`/`from_json()` round-trip rebuilds exact voxel hash (`1319396326`) & byte-identical volume; mid-run `DungeonMechanics` JSON round-trip reproduces exact `state_hash` (`0000000092f1515f`), `slot0` (`00000000124ebf55`), and `slot1` (`00000000e2f834d2`); **large `int64` (`> 9e15`: `2^53+1`, `INT64_MAX`, `-INT64_MAX`, `INT64_MIN`) round-trip bit-exact** in both `DungeonPlan` & `DungeonMechanics`; bad JSON, tampered (`checksum_mismatch`), stripped/empty checksum (`missing_checksum`), forged/wrong-type malformed snapshots (`7/7` `Plan.from_json`, `Plan.from_dict`, `null` plan), and post-`leave_player` commands all rejected cleanly. |

---

## 3. Verified 12-Dungeon Matrix (`MissionGraph.MATRIX_12`)

| Seed | Builder Era (L1) | Occupant Era (L2) | Hero Template | Arch | Rooms | Loops | Locks | Traps | Ladders | Reached | Min Head | Float | Col | Voxel Hash |
|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|
| `5001` | `imperial_vault` | `goblin_warren` | `sunken_sanctum` | `diamond` | 8 | 1 | 2 | 2 | 1 | 19,019 | 37 | 0 | 8/8 | `1071778070` |
| `5002` | `imperial_vault` | `cult_sanctum` | `vault_rotunda` | `chain` | 8 | 1 | 2 | 2 | 2 | 21,632 | 32 | 0 | 9/9 | `1319396326` |
| `5003` | `imperial_vault` | `flooded_ruin` | `sunken_sanctum` | `diamond` | 8 | 1 | 2 | 2 | 1 | 18,735 | 38 | 0 | 8/8 | `4103145563` |
| `5004` | `clan_crypt` | `spider_nest` | `sunken_sanctum` | `diamond` | 8 | 1 | 2 | 2 | 1 | 18,554 | 36 | 0 | 8/8 | `1321997117` |
| `5005` | `clan_crypt` | `cult_sanctum` | `vault_rotunda` | `diamond` | 9 | 1 | 2 | 2 | 2 | 24,234 | 32 | 0 | 10/10 | `960734725` |
| `5006` | `clan_crypt` | `bandit_hold` | `sunken_sanctum` | `diamond` | 8 | 1 | 2 | 2 | 1 | 20,699 | 36 | 0 | 8/8 | `2951328820` |
| `5007` | `forgefolk_mine` | `goblin_warren` | `vault_rotunda` | `diamond` | 8 | 1 | 2 | 2 | 2 | 21,603 | 32 | 0 | 9/9 | `4169859144` |
| `5008` | `forgefolk_mine` | `spider_nest` | `sunken_sanctum` | `diamond` | 8 | 1 | 2 | 2 | 1 | 18,515 | 37 | 0 | 8/8 | `1336176829` |
| `5009` | `forgefolk_mine` | `flooded_ruin` | `vault_rotunda` | `diamond` | 8 | 1 | 2 | 2 | 2 | 21,575 | 32 | 0 | 9/9 | `3809361196` |
| `5010` | `hearthfolk_cellar` | `bandit_hold` | `vault_rotunda` | `diamond` | 9 | 1 | 2 | 2 | 2 | 25,137 | 32 | 0 | 10/10 | `388379875` |
| `5011` | `hearthfolk_cellar` | `goblin_warren` | `sunken_sanctum` | `chain` | 8 | 1 | 2 | 2 | 1 | 19,022 | 37 | 0 | 8/8 | `3585557119` |
| `5012` | `hearthfolk_cellar` | `spider_nest` | `vault_rotunda` | `diamond` | 8 | 1 | 2 | 2 | 2 | 21,132 | 32 | 0 | 9/9 | `1448552506` |

---

## 4. Windowed Forward+ Capture Verification (Audited via `read_file`)

Rendered via `Godot_v4.8-beta5_win64_console.exe --path spikes/m5_dungeons --fixed-fps 30 --script res://tools/capture_m5_dungeons.gd`:

1. **`spikes/m5_dungeons/results/dungeon_12_sheet.png` (`1920 × 1260`, 4 × 3 M5 Exit 12-Dungeon Contact Sheet)**
   - Visually verified across all 12 tiles (`5001–5012`): every tile shows a distinct floorplan with `8–9` rooms, `1` guaranteed non-linear loop, `2` gated doorways, `2` traps, `1–2` ladders, `0` floaters, and a live green `PASS` badge.
   - All 4 Builder Eras (`IMPERIAL` golden ashlar mosaics, `CRYPT` dark slate flagstones, `FORGEMINE` rough stone + iron mine-cart rails, `CELLAR` warm timber planks + rugs), all 5 Occupant Eras (`GOBLIN` orange campfires/barricades, `CULT` lavender-cold ritual chambers, `FLOODED` green moss/puddles, `SPIDER` glowing cyan fungus/webs, `BANDIT` fortified camp/rugs), and both Hero Templates (`SANCTUM` turquoise flooded basins vs `ROTUNDA` golden rotunda + upper timber mezzanine) read unmistakably at contact-sheet scale with zero HUD clipping.

2. **`spikes/m5_dungeons/results/dungeon_eras_mechanics.png` (`1920 × 1080`, 3 × 2 Hero Templates + 2-Layer Era Contrast + Mechanics Showcase)**
   - **`[0,0]` Hero Template 1 (`SUNKEN SANCTUM`, Seed `5001`)**: Framed vaulted ashlar chamber with translucent turquoise `VoxelLiquid` basins flanking the dry causeway, stepped central dais with brimming golden open chest & candelabra, cool-lit stone pillar, and a rigged `VoxelRig` explorer standing cleanly on the causeway.
   - **`[1,0]` Hero Template 2 (`VAULT ROTUNDA`, Seed `5002`)**: Warm golden treasury rotunda displaying octagonal gold floor mosaic, twin blazing iron braziers flanking the central chest, tall colonnade pillars, iron-barred strongbox cage, explorer figure, and the **upper timber mezzanine overlook with balustrade, chest, candelabra, and grounded 34-vox ladder**.
   - **`[2,0]` Verticality Close-Up (`VOXEL LADDER + HANGING ROPE SHAFT`)**: Unobstructed interior close-up showing the sheer stone ledge (`y=24 -> y=40`), bolted timber ladder rails and 4 horizontal rungs, adjacent iron piton + braided hanging rope descending into its coiled floor pile, and the upper room landing beyond.
   - **`[0,1]` vs `[1,1]` 2-Layer Era Contrast (`IMPERIAL VAULT -> GOBLIN WARREN` vs `CULT SANCTUM`)**: Side-by-side identical camera angle on `key_chamber` in the same `(seed=5001, imperial_vault)` `99.8%`-matched ashlar shell (preserving the shared ashlar walls, doorway, gold floor medallion, and golden vault key pedestal)—visibly contrasting warm orange goblin campfire glow, crates & `tripwire_dart` stakes against cool violet cult lighting, crimson-and-gold wall banner, grounded iron prison cage, skull-candle lectern & charred `scorch_plate`.
   - **`[2,1]` Puzzles & Locks Close-Up (`DUAL SWITCHES + RUNE GATE`)**: Crisp cutaway framing the iron portcullis gate (`puzzle_gate_1`) with glowing rune pylons and timber surround, stone-and-iron `wall_lever` plinth with gold handle, flush brass floor conduit leading to the `weight_plate` switch, and skull-candle lectern.
