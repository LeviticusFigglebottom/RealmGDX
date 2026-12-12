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
      - `&"reliquary"` (**Flooded Reliquary**): coursed `cstone` ashlar walls & vaulted ribs, sunken `VoxelLiquid` basin flanking a dry cross-causeway and raised central dais, golden open-loot chest, twin candelabras, chamfered stone pillars, cold/warm lanterns, leaning daylight shaft with moss/ferns, and cave fungus.
      - `&"crypt"` (**Collapsed Vaulted Crypt**): coursed ashlar vault ribs, `6 × 6` ossuary skull-and-long-bone back wall (`STYLE_RULES C6`), exit-aware stone sarcophagi (lid off exposing bones & gold ring), warm squatter's campfire/bedroll/sacks (`STYLE_RULES C2` human contrast), collapsed rubble & daylight shaft, and cold alchemical hanging lanterns.
      - `&"strongroom"` (**Bandit Strongroom**): wainscoted & half-timbered upper walls with fallen-plaster stone patches (`STYLE_RULES D15`), raised 1-step (`rise = 4`) central treasury dais with open gold chest, captain's war table with meat/bread/mugs/candle, wall map with red thread, armour stand, keg/barrels/crates, warm brazier, and sleeping ginger cat.
    - **Biome profiles** (`lakeland`, `mixed_forest`, `pine_upland`, `deepwood`, `meadow`, `cave`) tune wall stonework, damp moss creep, and hanging root/moss densities within the curated `VoxelPalette(&"dungeon")` ramps.
  - **`DungeonGrammar.build(plan, world, origin) -> Dictionary`**
    - Executes strict `STYLE_RULES R2.5` pass order: `fill -> carve -> dress -> stairs/frames/doors -> room & hero furnishing -> hanging life (HEADROOM >= 34) -> dark_anchors gore pass`.
    - Supports stamping directly into a C++ `VoxelWorld` (via `register_volume_palette` + `import_volume` on section-aligned origins or `write_back_volume`), a destination `VoxelVolume`, or returning a freshly constructed `VoxelVolume`.
    - Returns `{entrance_pos, hero_room_pos, rooms, corridors, doors, stair_links, loot_anchors, dark_anchors, water_pools, anchors, hash, volume, pal, plan}`.
  - **Strict `content.gore` (`off` / `low` / `full`) Isolation**:
    - Every dark/gore site emits an explicit `dark_anchors` bounding box `[bounds_lo, bounds_hi)`.
    - Architectural and furnishing passes are 100% invariant to `gore_level`; Pass 7 writes strictly inside `dark_anchors` bounds (`off` = damp `seep` + clean canvas shroud; `low` = reference `stain` floor patches + dry bones/rags/shackle chain + flies; `full` = wall spatter + deep crimson floor pools + tattered clothing/remains + extra flies).
- **`dungeon_walkability.gd` (`DungeonWalkability`)**:
  - 3D human-scale capsule flood-fill linter (`CAP_H = 26`, `CAP_R = 4.5`, `STEP = 4`, matching `game/tools/walkability.gd`).
  - Verifies entrance -> every room -> `hero_room_pos` reachability, floor/stair headroom (`>= 32` on stairs, `>= 26` strictly clear everywhere), stair dimensions (`width >= 16` vox — generated at `22` vox, `rise = 4`, `going = 6`, flush solid landings), clear doorways (`>= 12 × 32` — generated at `20 × 40`), and computes a BFS shortest walkable capsule waypoint path for real `CharacterBody3D` walkthrough testing.

### Module 2 — M4 Player Surfaces (`spikes/m4_dungeon/surfaces/`)

Strictly multiplayer-ready per `docs/MULTIPLAYER_READY.md`: **zero player singletons**, every per-player record keyed by `player_slot: int` / `person_id: int`, and every mutation applied deterministically through a validated, sorted command queue (`PlayerSlots` + `CommandOps` + `CommandBus`).

- **`swim_controller.gd` (`SwimController` + `SwimController.WaterField`)**:
  - `WaterField` wraps a 2D `PackedFloat32Array` water heightfield shared by BOTH C++ `VoxelLiquid.build_mesh()` rendering AND `query_world_y(world_pos)` physics queries.
  - Per-slot swim physics (`step_actor(player_slot, actor, want_xz, vertical_cmd, want_jump, dt)`): spring-damper surface buoyancy floating feet at ~66% body depth (head cleanly above surface), diving/surfacing via `&"swim"` BUBBLE commands, breath drain while `head_under` and recovery at surface, heavy metal armour sink bias (`> 15 kg`, `GAPS G-12`), and bank step-up exit assist for 0-fall / 0-stuck water-to-shore transitions. `enabled = false` provides the sink-to-lakebed negative control.
- **`needs_sim.gd` (`NeedsSim`)**:
  - Configurable `mode = &"off" | &"wet_cold"` (`player.needs`).
  - Per-slot wetness (rising from water submersion, rain, or Tide spells; drying in air or rapidly near a hearth/fire) and cold chill (from wetness + ambient chill + wind vs clothing insulation; warming rapidly near a hearth or inn rest).
  - Cold debuff scales `stamina_regen_mult` smoothly (`1.0 -> 0.45`) and emits deterministic `shiver` bark hooks (`bark_emitted(player_slot, &"shiver", text)`).
- **`valley_surfaces.gd` (`ValleySurfaces`)**:
  - Deterministic integer basis-point (`BP = 10000`) command-queued simulation for:
    - **Rented rooms & rest** (`&"rent_room"`, `&"sleep_rest"`): requires an active lease (sleeping without a lease is rejected and emits a `Trespass` deed); restores HP to max, warms/dries `NeedsSim` for that slot, consumes 1 night, and advances `world_hour`.
    - **Day labour** (`&"day_labour"`): `&"smithy"` (24 cp / 6h -> `tools_weapons`), `&"sawmill"` (18 cp / 6h -> `timber`), `&"farmstead"` (14 cp / 6h -> `grain`); pays wages, advances shift, feeds settlement market stock, emits workplace material SFX & foreman bark.
    - **Fines & justice** (`&"issue_fine"`, `&"pay_fine"`, `&"resist_fine"`): per-slot fine ledger, bounty, and `wanted` flag; paying clears debt, resisting adds a 50% assault surcharge and marks that slot wanted.
    - **Dynamic local market shop** (`&"set_price_mult"`, `&"market_buy"`, `&"market_sell"`): 8 basic goods (`GAME_PLAN §4.4`), price multipliers clamped `[0.25x, 4.0x]`, finite stock & merchant purse, exact integer buy/sell payouts (`sell = 75%` of local buy price).
    - **Per-player local map fog-of-war & journal** (`&"discover_tile"`, `&"add_map_pin"`, `&"add_journal"`): strictly isolated per `player_slot`.
    - **Replay determinism**: `ValleySurfaces.replay()` reproduces bit-identical `state_hash()` and per-slot `slot_hash()` from `command_log`.
- **`material_audio.gd` (`MaterialAudio`)**:
  - Maps `VoxelPalette.Surface` kinds (`STONE`, `WOOD`, `SOIL`, `MUD`, `METAL`, `GLASS`, `CLOTH`, `GRASS`, `SEEP`) to deterministic SFX cues (`step_*`, `land_*`, `splash`, `impact_*`, plus workplace/market/law cues) and synthesizes deterministic culture-flavoured syllable pitch-contour bark profiles (`hearthfolk`, `guard`, `merchant`, `artisan`, `shiver`).

---

## 2. Gate Verification Table & Negative Controls

All gates run headless at fixed 60 Hz (`Godot_v4.8-beta5_win64_console.exe`):

```powershell
Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/m4_dungeon --script res://tests/test_m4_dungeon.gd
Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/m4_dungeon --script res://tests/test_m4_surfaces.gd
```

### Dungeon Gates (`tests/test_m4_dungeon.gd` — **28/28 PASS**, `37.8 s`)

| Gate | Requirement | Verified Result | Negative Control |
|---|---|---|---|
| **D-DET** | Determinism across runs + 6 distinct seeds (`4001–4006`) across 6 biomes & 3 hero themes | **PASS** — 6/6 byte-exact volume, hash & plan replay; 6/6 distinct hashes & topologies; 7–8 rooms, 2 loops, 2–3 stairs, 4–6 doors per seed | — |
| **D-VW** | `DungeonGrammar.build` stamps into C++ `VoxelWorld` at non-zero origin `(64, 0, 64)` | **PASS** — solid floor (`id=68`) and clear air (`id=0`) verified at `entrance_pos + origin` | Unaligned origin detected earlier by C++ guard (`% 64`), fixed via section alignment / `write_back_volume` |
| **D-REACH** | 3D capsule reachability (`SCALE.md`: headroom `>= 32` on stairs, `>= 26` everywhere, stairs `>= 16` vox wide, doors unblocked) | **PASS** — 6/6 seeds 100% rooms reached (`18,661–21,852` cells, `min_head = 33–38`, stairs `22` wide × `4` rise × `6` going, doors `20 × 40`) | **PASS (fails as intended)** — walling off Hero Room corridors on seed 4001 fails with `UNREACHABLE_ROOM:hero_room`, `UNREACHABLE_HERO_ROOM`, `DOOR_BLOCKED`, `NO_WALK_PATH_TO_HERO` |
| **D-GORE** | `content.gore` (`off` / `low` / `full`) measurably differ ONLY inside `dark_anchors` bounds | **PASS** — 3 distinct hashes; voxel diffs strictly inside `dark_anchors` (`off↔low: 64`, `low↔full: 72`, `off↔full: 89`) and **`0` outside** | — |
| **D-PHYS** | Collision coverage + real `RigActor` (`CharacterBody3D`) walkthrough entrance -> stairs -> Hero Room + 0-fall sweep | **PASS** — seeds 4001 (reliquary), 4002 (crypt), 4003 (ascending strongroom): `0` missing floor probes, `hero=true`, `0` falls, `0` fall guards, `0` stair mantles | **PASS (fails as intended)** — omitting collision fails with `falls=1`, `missing_probes=8` |

### Player Surfaces Gates (`tests/test_m4_surfaces.gd` — **23/23 PASS**, `385 ms`)

| Gate | Requirement | Verified Result | Negative Control |
|---|---|---|---|
| **S-ISO** | 2-player isolation: Slot 0 swimming/wet/cold, rent/rest, day labour, fines, shop, map, journal never leak to Slot 1 (and reverse) | **PASS** — Slot 1 `slot_hash`, `needs.slot_hash`, coin (`100`), HP (`80`), tiles (`0`), journal (`0`), wanted (`false`) bit-identical before & after; reverse isolation also passes | Sleep without rented room lease rejected (`hp` stays `45`, `rest_count = 0`) |
| **S-SHOP** | Dynamic 2× famine price multiplier doubles grain buy/sell cleanly + bit-identical command replay | **PASS** — grain buy `12 -> 24 cp`, sell `9 -> 18 cp`; buy `5` (`-120 cp`), sell `3` (`+54 cp`); `ValleySurfaces.replay()` reproduces exact `state_hash` (`2034632539`) | — |
| **S-NEEDS** | `wet_cold` water exposure -> cold + stamina debuff + shiver barks -> hearth dries & warms | **PASS** — cold water reaches `wet=100, cold=100, stam_mult=0.45, shiver_barks=2`; hearth restores `wet=0.0, cold=0.0, stam_mult=1.00` | **PASS** — `player.needs = off` stays `wet=0.0, cold=0.0, stam_mult=1.00, barks=0` under identical cold-water exposure |
| **S-SWIM** | `VoxelLiquid` mesh + buoyancy float + dive/breath drain + surface/recovery + clean shore exit (`0` falls) | **PASS** — `VoxelLiquid` produces 2 surfaces; Slot 0 floats at `1.04 m` (bed `0.25 m`, water `2.13 m`); dive drops to `0.25 m` & drains breath `100 -> 76`; surface rises to `1.13 m` & recovers breath to `100`; shore exit reaches dry grass (`2.26 m`, `on_floor=true`, `0` falls) | **PASS** — `swim.enabled = false` sinks Slot 1 straight to lakebed (`0.25 m`, `head_under=true`, `swimming=false`) |
| **S-AUDIO & S-MULTI** | Material SFX + deterministic bark voice contours + zero player-singleton regex lint | **PASS** — 23 slot-0 audio events, 10 voiced barks with pitch contours, **0 singleton lint hits** across `dungeon/` and `surfaces/` | — |

---

## 3. Visual Captures (Viewed & Audited via `read_file`)

Windowed Forward+ captures generated by `tools/capture_dungeon_sheet.gd` and `tools/capture_surfaces.gd`:

1. **`spikes/m4_dungeon/results/dungeon_sheet.png` (1920 × 1080, 6-seed Cutaway + Hero Room contact sheet)**
   - **Cutaways (left of each seed pair):** All 6 seeds (`4001–4006`) show clearly distinct room layouts with 7–8 rooms, 2 tactical loops, wide stone stairs, framed doorways, timber beams, furnished corners (crates, barrels, tables, warm braziers, glowing cyan cave fungus), and an unmistakable oversized `2 × 1` Hero Room.
   - **Reliquary Hero Rooms (Seeds 4001 `lakeland`, 4004 `deepwood`):** Coursed ashlar stonework with moss plinths, chamfered pillars, gleaming golden open-loot chest flanked by lit candelabras on the mossy central stone dais, clear deep-teal translucent water basins flanking the causeway, and a rigged voxel explorer showing human scale.
   - **Crypt Hero Rooms (Seeds 4002 `mixed_forest`, 4005 `meadow`):** Vaulted ashlar ceiling ribs, pale green-blue cold hanging alchemical lantern (`STYLE_RULES L1`), hanging moss strands, moss patch under the daylight shaft, stone sarcophagi, and the `6 × 6` ossuary skull-and-long-bone back wall. *Honest note:* the warm squatter's campfire/bedroll sits off to the side bay of the chamber, so it reads in the top-down cutaways but sits outside the straight-on ossuary Hero camera cone.
   - **Strongroom Hero Rooms (Seeds 4003 `pine_upland`, 4006 `cave`):** Warm wainscoted and half-timbered plaster walls with intentional fallen-plaster cobble patches (`STYLE_RULES D15`), hanging ceiling roots, raised central stone dais with open gold chest and explorer standing behind it, wall map with red thread on the side wall, and furnished rear bay.

2. **`spikes/m4_dungeon/results/surfaces_capture.png` (1600 × 900, Swimming + Hero Room + Per-Player HUD)**
   - **Left panel (Swimming & `wet_cold`):** Translucent blue-teal `VoxelLiquid` lake reflecting a sun highlight over the stepped sandy bed; Slot 0 villager floating chest-deep with head clearly above water and legs visible underwater; timber jetty and flower-dotted green grass shore with glowing stone-ring campfire; Slot 1 armed villager standing dry beside the campfire with full body cleanly framed. Top-left Slot 0 HUD shows live `BREATH`, `WETNESS`, `COLD CHILL` bars, `Stamina Regen: 55% | Float Y: 0.92m`, shiver bark `"B-brrr... soaked to the bone."`, and `SFX: step_water / splash | Buoyancy: ACTIVE`; bottom-right Slot 1 HUD confirms `Wetness: 0% | Cold: 0% | Stamina Regen: 100% (Isolated Slot!)`.
   - **Right panel (Flooded Reliquary Hero Room + Per-Player Map/Journal HUD):** Clear view of the golden open-loot chest, twin glowing candelabras, mossy dais, ashlar masonry, chamfered pillar, and rigged explorer. Bottom overlays render live authoritative `ValleySurfaces` data: Slot 0's `LOCAL MAP [SLOT 0 FOG-OF-WAR]` (7 colored discovered tiles + 2 yellow pins vs `Slot 1: 0`) and `PER-PLAYER JOURNAL & MARKET [SLOT 0]` showing coin (`49 cp`), rented room (`sunken_flagon`), shifts (`1`), wanted (`false`), the `2x FAMINE` price board alert (`Grain Buy 24 / Sell 18 cp`), and 6 journal records across `[LODGING]`, `[LABOUR]`, `[PRICES]`, `[TRADE]`, and `[LAW]`.
