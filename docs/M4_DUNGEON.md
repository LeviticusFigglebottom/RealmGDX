# M4 Procedural Small Dungeon & Player Surfaces (`spikes/m4_dungeon/`)

*Status: verified spike on branch `m4/dungeon-and-surfaces`. Covers `GAME_PLAN.md` §4.11 & §6 M4 ("1 small generated dungeon (operations-only plus one hero room)", "Player surfaces from GAPS: swimming, rest and rented rooms, fines, day labour, a local map and journal (per player), wet_cold needs, one market with shops, material sfx and bark voices"), bound by `docs/SCALE.md`, `docs/WALKABILITY.md`, `docs/STYLE_RULES.md`, and `docs/MULTIPLAYER_READY.md`.*

---

## 1. Architecture Overview

The spike lives self-contained inside `spikes/m4_dungeon/` (own `project.godot`, `realm_voxel.gdextension`, `bin/realm_voxel.windows.template_debug.x86_64.dll`, and copied builders/rig/commands/walk-rule) and implements two cohesive, multiplayer-ready modules:

### Module 1 — Procedural Small Dungeon Generator (`spikes/m4_dungeon/dungeon/`)

- **`dungeon_grammar.gd` (`DungeonGrammar`)**: Deterministic counter-hashed planner and operations-only realizer (zero `randf()`/`randi()`).
  - **`DungeonGrammar.generate(seed, biome, theme_kind, gore_level = &"low") -> DungeonPlan`**
    - Generates a `320 × 128 × 320` voxel (`20 m × 8 m × 20 m`, exact `5 × 2 × 5` 64-voxel C++ `VoxelWorld` sections) operations-only dungeon graph on a `3 × 3` Barony-scaled grid (`PITCH = 92` vox).
    - Topology per seed: `1` Entry Vestibule, `4–5` connected mid-rooms (`guardroom`, `larder`, `barracks`, `study`, `cistern`), `1` recessed perimeter `alcove_1`, `1–2` guaranteed tactical loop corridors, framed flat-corridor doorways (`20 × 40` vox clear opening via `DungeonKit.door`), `2–3` compliant vertical stair flights connecting upper (`y = 40`) and lower (`y = 24`) tiers, and `1` oversized `2 × 1` Hero Room (`152 × 60` vox footprint, `62–68` vox ceiling).
    - **Three Hero Room themes** (with whimsical-vs-dark contrast per `STYLE_RULES.md §6–§7`):
      - `&"reliquary"` (**Flooded Reliquary**): coursed `cstone` ashlar walls & vaulted ribs, wide sunken `VoxelLiquid` basins (`30.8%` floor coverage) flanking a dry cross-causeway and raised central dais, golden open-loot chest, flanking candelabras, chamfered stone pillars grounded to the basin bed, cold/warm lanterns, leaning daylight shaft with moss/ferns, and cave fungus.
      - `&"crypt"` (**Collapsed Vaulted Crypt**): coursed ashlar vault ribs, `100%`-intact `6 × 6` ossuary skull-and-long-bone back wall on the guaranteed 0-exit short end (`STYLE_RULES C6`), exit-aware stone sarcophagi (lid off exposing bones & gold), guaranteed warm squatter's campfire/bedroll/sacks/backpack tucked cleanly along the side bay (`STYLE_RULES C2` human contrast, `20/20` across seeds `4000–4019`), collapsed rubble & daylight shaft, and cold alchemical hanging lanterns.
      - `&"strongroom"` (**Bandit Strongroom**): wainscoted & half-timbered upper walls with fallen-plaster stone patches (`STYLE_RULES D15`), guaranteed iron portcullis (`&"bars"`) doorway, raised 1-step (`rise = 4`) central treasury dais with open gold chest, captain's war table with meat/bread/mugs/candle, flush wall map with red thread, armour stand, cradled keg/barrels/crates, warm brazier, and sleeping ginger cat.
    - **Canonical M4 biome profiles** (`lakeland`, `mixed_forest`, `pine_upland`, `deepwood`, `temperate_meadow`, `underdeep`, plus legacy aliases `meadow -> temperate_meadow` and `cave -> underdeep`) apply distinct biome palette tints (`VoxelPalette.apply_biome_tint`) and tune wall stonework (`cobble`, `ashlar`, `rock_cave`), damp moss creep, floor puddles, fungus, and hanging root/moss densities (skipping finished plank ceilings).
  - **`DungeonGrammar.build(plan, world, origin) -> Dictionary`**
    - Executes strict `STYLE_RULES R2.5` pass order: `fill -> carve -> dress -> stairs/frames/doors -> room & hero furnishing -> hanging life (HEADROOM >= 34, non-plank ceilings only) -> dark_anchors gore pass`.
    - Supports lossless `DungeonPlan` JSON `stringify`/`parse_string` round-trip (`DungeonPlan.from_dict()`) and stamping directly into a C++ `VoxelWorld` on both section-aligned (`(64, 0, 64)`) and unaligned (`(10, 0, 10)`) origins (auto-initializing bounded section extents on empty `VoxelWorld` instances before `write_back_volume`).
    - Returns `{origin, entrance_pos, hero_room_pos, rooms, corridors, doors, stair_links, loot_anchors, dark_anchors, water_pools, anchors, hash, volume, pal, plan}`.
  - **Strict `content.gore` (`off` / `low` / `full`) Isolation**:
    - Every dark/gore site emits a wall-anchored, exit-clear `dark_anchors` bounding box `[bounds_lo, bounds_hi)`.
    - Architectural and furnishing passes are 100% invariant to `gore_level`; Pass 7 writes strictly inside `dark_anchors` bounds (`off` = damp `seep` + clean canvas shroud, `0` stains; `low` = reference `stain` floor patches + dry bones/rags + wall-bolted iron shackle chain with `0` floating iron + flies; `full` = `68` wall-plane spatter voxels + deep crimson floor pools + tattered remains + extra flies).
- **`dungeon_walkability.gd` (`DungeonWalkability`)**:
  - 3D human-scale capsule flood-fill linter (`CAP_H = 26`, `CAP_R = 4.5`, `STEP = 4`, matching `game/tools/walkability.gd`) supporting arbitrary non-zero `built.origin`.
  - Verifies entrance -> every room -> `hero_room_pos` reachability, voxel-level `H1` headroom (`>= 32` over every reached floor & stair tread), direct voxel-level `S3` stair clear width (`>= 16` vox — generated at `22` vox, `rise = 4`, `going = 6`, flush solid landings), full 2D `D1` doorway clear rectangles (`>= 12 × 32` across depth — generated at `20 × 40`), and computes clearance-biased forward & reverse walkable capsule paths for real `CharacterBody3D` walkthrough testing.

### Module 2 — M4 Player Surfaces (`spikes/m4_dungeon/surfaces/`)

Strictly multiplayer-ready per `docs/MULTIPLAYER_READY.md`: **zero player singletons**, every per-player record keyed by `player_slot: int` / `person_id: int`, and every mutation applied deterministically through a validated, sorted `CommandBus` (`PlayerSlots` + `CommandOps` + `CommandBus`).

- **`swim_controller.gd` (`SwimController` + `SwimController.WaterField`)**:
  - `WaterField` wraps a 2D `PackedFloat32Array` water heightfield shared by BOTH C++ `VoxelLiquid.build_mesh()` rendering AND `query_world_y(world_pos)` physics queries (also shared with Reliquary water basins via `DungeonGrammar.build_water_field()`).
  - Standalone built-in `&"swim"` BUBBLE command registered in `CommandOps.BUILTIN` (available before `ValleySurfaces.new()`).
  - Disjoint NPC (`< 0`) vs player-slot (`>= 0`) key spaces so NPCs (`slot = -1`) never collide with player slot swim state.
  - Per-slot swim physics (`step_actor`): spring-damper surface buoyancy floating feet at ~66% body depth (head cleanly above surface), diving/surfacing via `&"swim"` commands, breath drain while `head_under` and recovery at surface, heavy metal armour sink bias (`> 15 kg`, `GAPS G-12` — 25 kg plate sinks and resists surfacing), and bank step-up exit assist for 0-fall / 0-stuck water-to-shore transitions. `enabled = false` provides the sink-to-lakebed negative control.
- **`needs_sim.gd` (`NeedsSim`)**:
  - Configurable `mode = &"off" | &"wet_cold"` (`player.needs`), resetting `shiver_count` cleanly when toggled off.
  - Per-slot wetness (rising from water submersion, rain, or Tide spells; drying in air or rapidly near a hearth/fire) and cold chill (from wetness + ambient chill + wind vs clothing insulation; warm rain at `28 C` wets without hypothermia; zero-strength hearth at `-20 C` does not block cold).
  - Cold debuff scales `stamina_regen_mult` smoothly (`1.0 -> 0.45`) and emits deterministic `shiver` bark hooks (`bark_emitted(player_slot, &"shiver", text)`).
- **`valley_surfaces.gd` (`ValleySurfaces`)**:
  - Deterministic integer basis-point (`BP = 10000`) `CommandBus`-driven simulation with strict argument-type, active-slot (`PlayerSlots.leave()`), and `int64` overflow/bounds guards (`MAX_NIGHTS`, `MAX_QTY`, `MAX_FINE`, `MAX_BOUNTY`, `MAX_COIN`):
    - **Rented rooms & rest** (`&"rent_room"`, `&"sleep_rest"`, `&"agree_compression"`): per-inn isolated leases (no cross-inn merge); sleeping without a lease is rejected; enforces `MULTIPLAYER_READY.md` Rule 8 time-compression consensus (single-player auto-agrees; 2+ active players hold `world_hour` pending unanimous agreement).
    - **Day labour** (`&"day_labour"`): `&"smithy"` (24 cp / 6h -> `tools_weapons`), `&"sawmill"` (18 cp / 6h -> `timber`), `&"farmstead"` (14 cp / 6h -> `grain`); pays exact wages without unilateral 2-player clock jumps, feeds settlement market stock, emits workplace material SFX & foreman bark.
    - **Fines & justice** (`&"issue_fine"`, `&"pay_fine"`, `&"resist_fine"`): per-slot fine ledger, capped compounding assault surcharge (`MAX_FINE = 1,000,000`), bounty, and `wanted` flag.
    - **Dynamic local market shop** (`&"set_price_mult"`, `&"market_buy"`, `&"market_sell"`): 8 basic goods (`GAME_PLAN §4.4`), price multipliers clamped `[0.25x, 4.0x]`, finite stock & merchant purse, exact integer buy/sell payouts (`sell = 75%` of local buy price).
    - **Per-player local map fog-of-war & journal** (`&"discover_tile"`, `&"add_map_pin"`, `&"add_journal"`): strictly isolated per `player_slot`.
    - **Replay determinism**: `ValleySurfaces.replay()` reproduces bit-identical `state_hash()` and `slot_hash()` including queued `tick_needs` commands.
- **`material_audio.gd` (`MaterialAudio`)**:
  - Maps `VoxelPalette.Surface` kinds (`STONE`, `WOOD`, `SOIL`, `MUD`, `METAL`, `GLASS`, `CLOTH`, `GRASS`, `SEEP`) to deterministic SFX cues (`step_*`, `land_*`, `splash`, `impact_*`, plus workplace/market/law cues) and synthesizes deterministic culture-flavoured syllable pitch-contour bark profiles (`hearthfolk`, `guard`, `merchant`, `artisan`, `shiver`) with strict per-slot sequence counters (Slot 0 events never perturb Slot 1 pitch or bark notes).

---

## 2. Gate Verification Table & Negative Controls

All gates run headless at fixed 60 Hz (`Godot_v4.8-beta5_win64_console.exe`), alongside `tools/datalint/datalint.py` (`0 errors`, 229 files) and `tools/m4_check/check_m4.py --strict` (`0 errors`):

```powershell
Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/m4_dungeon --script res://tests/test_m4_dungeon.gd
Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/m4_dungeon --script res://tests/test_m4_surfaces.gd
python tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --baseline tools/datalint/baseline.json
python tools/m4_check/check_m4.py --strict
```

### Dungeon Gates (`tests/test_m4_dungeon.gd` — **45/45 PASS**, `123.7 s`)

| Gate | Requirement | Verified Result | Negative Control |
|---|---|---|---|
| **D-DET** | Determinism across runs + 6 distinct seeds (`4001–4006`) across 6 canonical biomes & 3 hero themes + JSON round-trip | **PASS** — 6/6 byte-exact volume, hash & plan replay; 6/6 distinct hashes (`4001=5027825714966308`, `4002=3072652022846262727`, `4003=6814741680664801447`, `4004=5060029861535992693`, `4005=-4230148659999264160`, `4006=8382809249700209544`) & topologies; legacy aliases `meadow->temperate_meadow`, `cave->underdeep`; `JSON.stringify/parse_string -> DungeonPlan.from_dict()` rebuilds exact hash `5027825714966308` | — |
| **D-VW** | `DungeonGrammar.build` stamps into empty C++ `VoxelWorld` on both aligned `(64, 0, 64)` and unaligned `(10, 0, 10)` origins | **PASS** — solid floor (`id=218`), clear air (`id=0`), and `DungeonWalkability.lint` passes on both aligned (`reached=18179`) and unaligned `(10, 0, 10)` origins | — |
| **D-REACH** | 3D capsule reachability (`SCALE.md`: `H1` headroom `>= 32`, `S3` stair width `>= 16` in voxels, `D1` full 2D doorway `>= 12 × 32`) | **PASS** — 6/6 seeds 100% rooms reached (`16,715–19,316` cells, `min_head = 32–36`, stairs `22` wide × `4` rise × `6` going, doors `20 × 40`) | **PASS (4/4 fail as intended)** — (1) walled-off hero room -> `UNREACHABLE_HERO_ROOM` + `NO_WALK_PATH_TO_HERO`; (2) `H1` ceiling lowered to `+27` -> `HEADROOM_LOW:26<32`; (3) `S3` stair narrowed to `10` vox -> `STAIR_VOXEL_WIDTH:stair_1:10<16`; (4) `D1` mid-height barred door leaving `s=0` open -> `DOOR_BLOCKED_W:door_1:1<12, DOOR_BLOCKED_H:door_1:18<32` |
| **D-GORE** | `content.gore` (`off` / `low` / `full`) differ ONLY inside `dark_anchors` bounds + grounding & wall spatter audit | **PASS** — 3 distinct hashes (`off=-7317722990906862488`, `low=3072652022846262727`, `full=-8935619526055412398`); diffs strictly inside `dark_anchors` (`off↔low: 61`, `low↔full: 117`, `off↔full: 142`, **`0` outside**); `off_stains=0`, `low_floating_iron=0`, `full_wall_spatter=68` | — |
| **D-AUDIT** | Design & architectural grounding audit across 20-seed Crypt sweep, Reliquary water basins, and all 6 seeds | **PASS** — 20-seed Crypt sweep (`4000–4019`): `20/20` warm squatter camps, `100.0%` min intact ossuary; Reliquary basins `2738/8880` cells (`30.8% >= 25%`) on both `4001` & `4004`; 6-seed audit: `float_torches=0`, `float_lanterns=0`, `plank_roots=0`, `hero_pos_blocked=0`, `strongroom_bars=true` | — |
| **D-PHYS** | Collision coverage + real `RigActor` (`CharacterBody3D`) Forward AND Reverse walkthrough on ALL 6 seeds + 0-fall sweep | **PASS** — all 6 seeds (`4001–4006`): `0` missing floor probes, `hero=true`, `rev_ent=true`, `falls=0`, `fall_guards=0`, `stair_mantles=0` | **PASS (fails as intended)** — omitting collision fails with `falls=1`, `missing_probes=8` |

### Player Surfaces Gates (`tests/test_m4_surfaces.gd` — **36/36 PASS**, `340 ms`)

| Gate | Requirement | Verified Result | Negative Control |
|---|---|---|---|
| **S-INIT** | Standalone `&"swim"` op available in `CommandOps.BUILTIN` before `ValleySurfaces.new()` | **PASS** — `builtin=true`, `send_err=''` | — |
| **S-ISO & R8** | 2-player isolation + `CommandBus`/`PlayerSlots` lifecycle + `MULTIPLAYER_READY` Rule 8 time-compression consensus | **PASS** — Slot 1 `slot_hash` (`194273762`), `needs.slot_hash`, coin (`100`), HP (`80`), tiles (`0`), journal (`0`), wanted (`false`) bit-identical; reverse isolation passes; 2-player `sleep_rest` holds `world_hour=8` until Slot 1 `agree_compression` (`8->16`); day labour (`+56 cp`) never jumps shared clock; `PlayerSlots.leave(1)` rejects subsequent commands; single-player auto-agree advances `16->24` | Sleep without rented room lease rejected (`hp` stays `45`, `rest_count = 0`); inactive slot rejected (`err='slot 1 not active'`) |
| **S-SHOP & SEC** | Dynamic `2×` famine price multiplier + bit-identical replay WITH `tick_needs` + overflow/bounds/lease guards | **PASS** — grain buy `12 -> 24 cp`, sell `9 -> 18 cp`; buy `5` (`-120 cp`), sell `3` (`+54 cp`); `ValleySurfaces.replay()` reproduces exact `state_hash` (`2952843464`) with `tick_needs`; cross-inn leases isolated (`sunken_flagon=2`, `oak_hearth=1`) | Rent overflow, 5 negative/zero args & bad-type arg rejected cleanly; 90× `resist_fine` capped at `1,000,000` (zero `int64` wrap) |
| **S-NEEDS** | `wet_cold` water exposure -> cold + stamina debuff + shiver barks -> hearth dries & warms + edge cases | **PASS** — cold water reaches `wet=100, cold=100, stam_mult=0.45, shiver_barks=2`; hearth restores `wet=0.0, cold=0.0, stam_mult=1.00`; `28 C` warm rain wets (`100.0`) with `cold=0.0`; zero-strength hearth at `-20 C` reaches `cold=100.0`; `set_mode(MODE_OFF)` resets `shiver_count=0` | **PASS** — `player.needs = off` stays `wet=0.0, cold=0.0, stam_mult=1.00, barks=0` under identical cold-water exposure |
| **S-SWIM** | `VoxelLiquid` mesh + buoyancy float + dive/breath + surface/recovery + shore exit + heavy armour sink + NPC key isolation | **PASS** — `VoxelLiquid` produces 2 surfaces; Slot 0 floats at `1.04 m` (bed `0.25 m`, water `2.13 m`); dive drops to `0.25 m` & drains breath `100 -> 76`; surface rises to `1.13 m` & recovers breath to `100`; shore exit reaches dry grass (`2.26 m`, `on_floor=true`, `0` falls); `25 kg` heavy armour sinks (`0.26 m`, `head_under=true`); NPC (`slot=-1, actor_id=1`) never collides with Player Slot 1 (`p1_in_water=true, exits=0`) | **PASS** — `swim.enabled = false` sinks Slot 3 straight to lakebed (`0.25 m`, `head_under=true`, `swimming=false`) |
| **S-AUDIO & S-MULTI** | Material SFX + per-slot isolated bark contours + zero player-singleton regex lint | **PASS** — `26` slot-0 audio events, `11` voiced barks; Slot 0 events never alter Slot 1 pitch (`1.050`) or bark notes; **0 singleton lint hits** across `dungeon/` and `surfaces/` | — |

---

## 3. Visual Captures (Re-Rendered & Visually Audited via `read_file`)

Windowed Forward+ captures generated by `tools/capture_dungeon_sheet.gd` and `tools/capture_surfaces.gd`:

1. **`spikes/m4_dungeon/results/dungeon_sheet.png` (1920 × 1080, 6-seed Cutaway + Hero Room contact sheet)**
   - **Cutaways (left of each seed pair):** All 6 seeds (`4001–4006`) show clearly distinct canonical-biome colour palettes and room layouts with `7–8` rooms, `2` tactical loops, wide flush-walled stone stairs, framed doorways (with swinging `DungeonDoor` leaves & Strongroom portcullis bars), timber beams, furnished corners, and an unmistakable oversized `2 × 1` Hero Room.
   - **Reliquary Hero Rooms (Seeds 4001 `lakeland`, 4004 `deepwood`):** Coursed ashlar stonework with distinct biome tints (blue-slate `lakeland` vs mossy olive `deepwood`), chamfered pillars grounded into the wide deep-teal `VoxelLiquid` basins (`30.8%` floor area), gleaming golden open-loot chest flanked by lit candelabras on the dry central dais, and a rigged voxel explorer standing cleanly on the dry dais flank with zero clipping.
   - **Crypt Hero Rooms (Seeds 4002 `mixed_forest`, 4005 `temperate_meadow`):** Vaulted ashlar ceiling ribs, pale green-blue cold hanging alchemical lantern (`STYLE_RULES L1`), hanging moss strands, moss/tufts under the daylight shaft, stone sarcophagi, the `100%`-intact `6 × 6` ossuary skull-and-long-bone back wall, the warm squatter's campfire/bedroll/backpack tucked cleanly along the left wall bay (`STYLE_RULES C2` contrast visible directly inside the Hero Room frame!), and the explorer standing cleanly in the open central nave (`hero_pos_blocked=0`).
   - **Strongroom Hero Rooms (Seeds 4003 `pine_upland`, 4006 `underdeep`):** Warm wainscoted and half-timbered plaster walls with intentional fallen-plaster stone patches (`STYLE_RULES D15`), clean timber ceilings (`plank_roots=0`), raised central stone dais with open gold chest facing the camera and explorer standing cleanly behind it, cradled keg in the foreground, barrel/crate stash, and subtle cyan underdeep cave fungus on Seed `4006`.

2. **`spikes/m4_dungeon/results/surfaces_capture.png` (1600 × 900, Swimming + Hero Room + Per-Player HUD)**
   - **Left panel (Swimming & `wet_cold`):** Translucent blue-teal `VoxelLiquid` (`water.gdshader`) cove reflecting sun shimmer over the stepped sandy bed; Slot 0 villager floating chest-deep (`Float Y: 1.01m`) with head cleanly above water; timber jetty and flower-dotted green grass shore with glowing stone-ring campfire; Slot 1 armed villager standing dry beside the campfire. Top-left Slot 0 HUD shows live `BREATH`, `WETNESS`, `COLD CHILL` bars, `Stamina Regen: 62%`, shiver bark `"B-brrr... soaked to the bone."`, and `SFX: splash / step_water | Buoyancy: ACTIVE`; bottom-right Slot 1 HUD confirms `Wetness: 0% | Cold: 0% | Stamina Regen: 100% (Isolated Slot!)`.
   - **Right panel (Flooded Reliquary Hero Room + Per-Player Map/Journal HUD):** Clear view of the golden open-loot chest, flanking candelabras, ashlar masonry, chamfered pillar, and rigged explorer. Bottom overlays render live authoritative `ValleySurfaces` data: Slot 0's `LOCAL MAP [SLOT 0 FOG-OF-WAR]` (7 colored discovered tiles + 2 yellow pins vs `Slot 1: 0`) and `PER-PLAYER JOURNAL & MARKET [SLOT 0]` showing coin (`49 cp`), rented room (`The Sunken Flagon`), shifts (`1`), wanted (`No`), the `2x FAMINE` market board alert (`Grain Buy 24 / Sell 18 cp`), and 6 journal records across `[LODGING]`, `[LABOUR]`, `[PRICES]`, `[TRADE]`, and `[LAW]`.
