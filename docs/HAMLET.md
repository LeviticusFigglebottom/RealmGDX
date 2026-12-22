# HAMLET — M3 Integrated Hamlet (GRAMMAR + VILLAGERS + NAV + STAMP)

Status: **M3 integrated verification & fix pass complete**, 2026-12-12. Project: `spikes/hamlet/` (self-contained runnable Godot 4.8 project with `run/main_scene="res://scenes/hamlet_demo.tscn"` and `bin/` holding `realm_voxel` — built with `VoxelNav` — and `chronicle` GDExtension DLLs).

This milestone integrates all four M3 tracks (`docs/GAME_PLAN.md` §4.11 & §6 M3):
1. **GRAMMAR (`CottageGrammar`)**: `GrammarAdapter` replaces the placeholder dwelling builder so every Chronicle dwelling is planned and stamped by `CottageGrammar` with Chronicle condition, burn, and ordered history driving `new`/`worn`/`abandoned`/`rebuilt`/`expanded`/`burned`/`ruined` states, synchronized bed capacity (`bed_cap >= resident_count`), biome-valid trades (zero landlocked `fisher` nets), alpine roof guards (`tile == 0` in alpine *Bramaias*), warm timber upper decks, furnished wings, pitched roofs, and guaranteed wide stairs (`W >= 16`) even on compact `1.5`-storey expanded homes.
2. **VILLAGERS (`NpcAssembler`)**: `HamletResidents` populates every occupied Chronicle household (`lineage_seed = b.owner` 64-bit Chronicle `EntityId` so kin visibly resemble each other and survive identically across histories) plus all living Chronicle notable persons residing in the settlement, with seamless robed walk strides (zero mid-stride waist tear), varied imperial attire, and physical `HamletNpcActor` (`RigActor` `CharacterBody3D` on `ACTOR_LAYER`) bodies with `SCALE.md` §10 N1 make-way.
3. **NAV (`VoxelNav`)**: `HamletNav` + `HamletSchedule` build a full-hamlet 3D voxel navigation graph (`~2.3M` nodes, `~18.1M` edges in `~5–6 s`) plus a deterministic road/lane/green centerline graph, register every door and multi-storey stair, mark bedding/pallets `VOX_NOSTAND`, reserve non-overlapping stands across all phases (`>= 12` vox apart, avoiding stair landings & market prop boxes, with 7-vox bench seating), and route every resident along roads/lanes (`86.0%` CTL / `94.3%` IGN road+walk share) at realistic speeds (`1.18–1.52 m/s`, `<= 1.41x` spread) through active non-abandoned workplaces, doors, and stairs — with fire visibly rerouting surviving residents.
4. **STAMP (`HamletStamper` + `HamletWorld`)**: stamps Chronicle `SiteDescriptor`s onto rolling biome-aware terrain with full 64-vox chunk collision, live `CollisionStream` streaming + fence + streaming physics holds + solid-voxel entrapment detection, warm interior hearth/loft lighting, horizon atmosphere, runnable `HamletDemo`, 0 falls, and byte-identical whole-hamlet determinism.

---

## 1. Integrated architecture

All integrated code lives under `spikes/hamlet/` with zero writes outside `spikes/hamlet/**` and `docs/HAMLET.md`:

| Folder / File | Class | Role |
|---|---|---|
| `spikes/hamlet/bin/realm_voxel.windows.template_debug.x86_64.dll` | `VoxelVolume`, `VoxelWorld`, `VoxelNav` | Copied from `spikes/nav/bin/` (`2,154,496` B) — native C++ `VoxelNav` with `Body::margin = 0.16`, `VOX_NOSTAND`, atomic `update_volume`/`update_world`, `remove_doors_in_box`, and writer-fair concurrent queries. |
| `spikes/hamlet/grammar/{cottage_grammar,cottage_condition,plan_rng,showcase_24}.gd` | `CottageGrammar`, `CottageCondition`, `PlanRng`, `Showcase24` | Track GRAMMAR dwelling grammar (11 cultures, 18 showcase biomes, 1,221 sweep) with portable 64-bit FNV-1a `PlanRng.hash_str64`, full 64-bit `plan_seed` (no 32-bit mask), alpine terracotta guard, water-biome `fisher` guard, `owner`-seeded role continuity, compact `1.5`-storey annex/stair guard, pitched roof floor (`>= 0.50`), spaced upper windows, and restrained worn roof moss. |
| `spikes/hamlet/world/{cottage_builder,cottage_interior,bedroom_kit,interior_host}.gd` | `CottageBuilder`, `CottageInterior`, `BedroomKit`, `InteriorHost` | Upgraded builders with warm timber (`&"plank"`) upper floors, 2-pass stair search + `w >= 10` opposing-wall pinch guard (`64/64` real-`RigActor` parity), portable `PlanRng.mix` interior seeding, furnished cross-wings, and solid `InteriorHost` aliases (fixing `ginger` hearth-cat / `hedgefolk` rug foliage sway). |
| `spikes/hamlet/world/plans/npc_look.gd` | `NpcLook` | Shared look descriptor (normalized to LF). |
| `spikes/hamlet/villagers/{npc_assembler,villager_body_builder,culture_dress,villager_palette,villager_rosters,villager_rng}.gd` | `NpcAssembler`, `VillagerBodyBuilder`, `CultureDress`, `VillagerRng` | Deterministic NPC assembler (`VillagerRng` avoids colliding with `grammar/plan_rng.gd`), continuous robed/dressed pelvis & hip hem geometry + moderated robe walk stride (eliminating mid-stride waist tear), and imperial garment colour diversity. |
| `spikes/hamlet/nav/nav_helpers.gd` | `NavHelpers` | Cottage nav registration, independent `VoxelVolume` path validator (`validate_path`), and 3D route ribbon/box visualizers. |
| `spikes/hamlet/hamlet/site_source.gd` | `SiteSource` | Loads Chronicle `SiteDescriptor` via DLL (`from_chronicle`) or JSON (`from_json` / `from_json_text`, compact or pretty-printed), normalizes `"notables"` (`Array`) on both paths, attaches living settlement notables (`residence == sid`), and preserves full 64-bit Chronicle `EntityId`s via quote-aware `_parse_json_i64`. |
| `spikes/hamlet/hamlet/grammar_adapter.gd` | `GrammarAdapter` | Thread-safe default `HamletPlanAdapter` routing dwellings through `CottageGrammar` -> `HamletPalette.build_remap` -> `stamp` with immutable per-building household bed sizing (`4` for 2-storey/farmstead, `3` for 1-storey, preserving 0-diff continuity on untouched lots), delegating `well`/`wayside_shrine`/`barn`/`cleared` to `CottageAdapter`. |
| `spikes/hamlet/hamlet/hamlet_stamper.gd` | `HamletStamper` | Defaults to `GrammarAdapter`, preserves structural continuity (`0` diff on untouched pre-fire buildings), guards `MAX_VOLUME_VOXELS = 1.1e9`, stamps detailed green market stall wares, pointed lettered crossroads signposts, radial green benches (`3` on Belorgard CTL & IGN), and biome flora across 5 biomes. |
| `spikes/hamlet/hamlet/hamlet_residents.gd` | `HamletResidents` | Safely materializes occupied Chronicle households (`bed_cap`-aware member distribution, unique `member_index`, landlocked-biome role filtering, ghost-town fallback) and living notables (`Array`-safe even when `"notables"` is omitted), plus `spawn_physical_resident()`. |
| `spikes/hamlet/hamlet/hamlet_npc_actor.gd` | `HamletNpcActor` | Physical resident (`extends RigActor`, `CharacterBody3D` on `ACTOR_LAYER`) following `HamletSchedule` via `GameCommand`s, applying age/wound/seated bench postures (`NpcAssembler.apply_posture`), holding items, and implementing `SCALE.md` §10 N1 lateral make-way for approaching players (`world.players`, zero singletons). |
| `spikes/hamlet/hamlet/hamlet_nav.gd` | `HamletNav` | Builds hamlet-wide `VoxelNav` (`margin = 0.16`, doors, stairs, bedding `VOX_NOSTAND`), collects prop keep-clear boxes, builds a deterministic road/lane/green centerline waypoint graph (`build_road_graph`, `plan_road_waypoints`, `stitch_path_segments`), and resolves separated stair-clear floor/exterior stands + meaningful idle facing targets (`find_facing_target`). |
| `spikes/hamlet/hamlet/hamlet_schedule.gd` | `HamletSchedule` | Strict 3-pass stand reservation (`home` -> `work` -> `market`, `>= 12–13` vox apart across all phases, `0` stacks/overlaps), active non-abandoned workplace targeting (zero abandoned-barn commutes), road-guided batched `VoxelNav.find_paths` with direct-A* fallback, realistic walk speeds (`1.18–1.52 m/s` over `480 s` cycle), deterministic commuter micro-stagger, green bench seating (`seat_h = 7.0`), raw-voxel ground-snapped `sample_at()` (`<= 0.33` vox float), and `missing_upper_access` / `measure_road_share` diagnostics. |
| `spikes/hamlet/hamlet/hamlet_world.gd` | `HamletWorld` | Multiplayer-ready physics/visual/lighting host (`players: Array[RigActor]`, `npcs: Array[Node3D]`, zero singletons) wrapping `CollisionStream` (freezing actors in unbuilt streaming chunks with `0.000 m` drop), boundary walls, `FallNet` with `RigVillage`-parity solid-voxel entrapment probe, `build_lighting()` (warm hearth + upper loft + outdoor lanterns), and `build_environment()` (sky + sun + horizon fog). |
| `spikes/hamlet/actors/player/player_controller.gd` | `PlayerController` | 1st/3rd-person player controller with spine-to-shoulder swept collision probe, damped distance recovery, and tight-corner self-head cull (fixing 3rd-person camera collapse on boxed stairs). |
| `spikes/hamlet/scenes/hamlet_demo.{tscn,gd}` | `HamletDemo` | Runnable `project.godot` entry scene: Belorgard `HamletWorld` + visuals + warm interior/exterior lighting + all physical `HamletNpcActor` residents + `RigActor`/`PlayerController` (`WASD`, `V` FP/TP, `T` cycle day preset, `F5` toggle CTL vs IGN fire). |

### 1.1 Integrated usage snippet

```gdscript
# 1. Load Chronicle SiteDescriptor (with living settlement notables & full 64-bit owner EntityIds)
var site := SiteSource.from_chronicle({
	preset = "old_empire", seed = 1, settlement = 4, years = 40,
	ignite_year = 20, intensity = 200, delay_h = 6,
})
# 2. Stamp hamlet via default GrammarAdapter (CottageGrammar dwellings + HamletRealizer barns/wells/shrines/cleared)
var hamlet := HamletStamper.new().stamp(site)
# 3. Populate Chronicle households + notables via NpcAssembler (shared lineage_seed = b.owner)
var pop := HamletResidents.populate(hamlet)
# 4. Build full-hamlet VoxelNav (doors, stairs, bedding VOX_NOSTAND, road graph) & daily schedules
var nav_info := HamletNav.build_for_hamlet(hamlet, 4)
var sched := HamletSchedule.plan_day(hamlet, pop, nav_info, 4)
# Sample any resident at normalized day_t in [0, 1):
var state := HamletSchedule.sample_at(sched.schedules[0], 0.72)
# -> {pos: Vector3, yaw: float, moving: bool, phase: String, sitting: bool, seat_h: float}
```

> **Culture ID note:** Chronicle `SiteDescriptor` integer culture IDs use `_index.json` order (`0=hearthfolk, 1=fjordfolk, 2=imperial, ...`), whereas `CultureDress.resolve_id(int)` indexes alphabetically. `HamletResidents` and `GrammarAdapter` always map integer IDs through `HamletPlanAdapter.culture_id()` into canonical `StringName`s (`&"imperial"` for Belorgard) before calling `CottageGrammar` or `NpcAssembler`.

---

## 2. How to run

All commands run from `C:\Users\<user>\Documents\GitHub\RealmGDX` in Windows PowerShell 5.1 (run **one Godot process at a time**):

```powershell
$GODOT = "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"

# 0. One-time class/GDExtension import (required on a fresh checkout)
& $GODOT --headless --path spikes/hamlet --import

# 0b. Launch playable interactive hamlet demo directly (WASD, V FP/TP, T time, F5 toggle fire)
& $GODOT --path spikes/hamlet

# 1. Integrated M3 exit + fix-pass gates (I1-I14 + 14 negative controls + live physics/make-way/demo checks)
& $GODOT --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_hamlet_integrated.gd

# 2. Track STAMP gates (46/46 checks running through GrammarAdapter across Belorgard + multi-seed + alpine/wetland)
& $GODOT --headless --quit --path spikes/hamlet --script res://tests/test_hamlet_gates.gd

# 3. Track GRAMMAR gates (G1-G8 + 16 negative controls + 1,221 sweep + 12 unseen stress)
& $GODOT --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_grammar_gates.gd

# 4. Track VILLAGERS gates (G1-G8 + 627 geometry figures + 54 rigs on 7v bench + 10-culture family sweep)
& $GODOT --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_villagers.gd

# 5. Track NAV gates (18/18 checks: 64 cottages parity + RigActor margin + 28 PhysicsWalker walks + ladders + outdoor)
& $GODOT --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_nav_gates.gd

# 6. Headless fall sweep (572 chunks, 2P det, solid-wall entrapment, 2P unbuilt streaming hold) + legacy negctl
& $GODOT --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_hamlet_fall.gd
& $GODOT --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_hamlet_fall.gd -- legacy

# 7. Windowed visual captures & integrated contact sheets (NOT --headless)
& $GODOT --path spikes/hamlet --fixed-fps 30 --script res://tools/hamlet_capture.gd
& $GODOT --path spikes/hamlet --fixed-fps 30 --script res://tools/render_cottage_sheets.gd
& $GODOT --path spikes/hamlet --fixed-fps 30 --script res://tools/render_villager_sheets.gd
```

---

## 3. Full integrated gate table (96/96 automated checks PASS, 0 failures)

Canonical Chronicle pair: `old_empire`, seed `1`, settlement `#4` (*Belorgard*, `pine_upland`, culture `2` = `imperial`, `20` lots, `3` Chronicle roads, `1664 × 224 × 1408` = `524,812,288` voxels, 40 years; **CTL** `ignite_year=-1` vs **IGN** `ignite_year=20, intensity=200, delay_h=6`).

### 3.1 Integrated M3 Exit & Fix-Pass Gates (`test_hamlet_integrated.gd` — 14/14 PASS, 14/14 negative controls, 854.3 s)

Saved to `spikes/hamlet/results/integrated_gates.txt` and `integrated_gates.json`.

| Gate | Requirement | Exact Measured Result | Negative Control (Must Fail) | Status |
|---|---|---|---|---|
| **I1. History contrast (M3 exit)** | Same seed, CTL vs IGN fire visibly & measurably differ across buildings, voxels, and living population | `10/20` lots changed (`1` ruin, `6` rebuilt, `abn 8 -> 13`), **`3,003,964`** diff voxels (**`2.255%`** non-air), population **`31 (10 hh) -> 18 (5 hh)`** | Identical CTL run 1 vs run 2: **`0`** diff across voxels/residents/nav/schedule | **PASS** |
| **I2. Integrated `CottageGrammar` + 64-bit seed** | All non-cleared dwellings built via `CottageGrammar`; 0 lot escapes; stairs `>= 16`; occupied furnished, abandoned unfurnished; bit-40 `plan_seed` distinct | CTL **`15/15`** & IGN **`15/15`** dwellings via `CottageGrammar`, `escapes = 0`, `stairs >= 16 = 21/21`, `occ_unfurn = 0`, `abn_furn = 0`, `bit40 = true` | `"temple"` refused (`true`); `48×48` lot refused (`true`) | **PASS** |
| **I3. Residents & family resemblance** | Chronicle households share `lineage_seed` & resemble kin more than strangers; 0 detached; 0 dup hashes; SCALE.md heights | CTL **`31`** (`10` fam + `3` notables, within `0.168` vs strangers `0.562`, **`+0.394`**, `str_min = 0.196`); IGN **`18`** (`5` fam + `3` notables, `0.187` vs `0.577`, **`+0.390`**); `det = 0`, `dup = 0`, `scale_bad = 0` | Shuffled `lineage_seed` -> margin **`-0.032 < 0.12`** | **PASS** |
| **I4. Full-day `VoxelNav` schedule & live `CharacterBody3D` walk** | All CTL+IGN residents complete 3 daily legs (`0` stuck, `0` missing upper access), raw-voxel validated + live `RigActor` 3-leg walk | **`147/147`** legs valid (`93` CTL + `54` IGN), **`0` stuck**, `miss_up = 0`, **`120`** door crossings, **`62`** stair traversals; live `RigActor` (`hh244_m0`): **`3/3` arrived, `0` falls, `0` mantles** | Locking front door `1128` blocks (`blocked_ok = false`); unlocking restores (`restored_ok = true`) | **PASS** |
| **I5. Fire route changes & real solid-rubble mid-day edit** | Fire reroutes surviving residents across active workplaces; mid-day solid rubble (`>100` vox) blocks & reopens via `update_volume + remove_doors_in_box` | **`16/17`** surviving residents rerouted (`11` work targets changed, **`max_delta = 1,209` vox**); dynamic rubble: **`rubble = 1,536`**, **`carved = 1,536`**, `blk = false`, `rem = 1`, `reopened = true` | Carving `1,536` rubble + `remove_doors_in_box` WITHOUT `update_volume` stays blocked (`stale = false`) | **PASS** |
| **I6. Whole-hamlet determinism** | Re-running full pipeline yields identical voxel, resident, nav, and schedule hashes | CTL run 1 == run 2: vox `0298095921`, res `556f115339`, nav `4712167608932019388`, sch `c7c8cda5ff` | CTL vs IGN diverges on all 4 hashes (`eaea909ac7`, `1625e265e6`, `5605785726084265625`, `9c631e2ac2`) | **PASS** |
| **I7. Recursive MP & determinism lint** | Zero player singletons or unseeded global RNG across ALL runtime scripts in `spikes/hamlet/` | **`120`** runtime scripts scanned recursively (excluding `tests/` & `tools/`), **`0`** hits | Synthetic bad file -> **`4`** violations caught | **PASS** |
| **I8. Unseen post-fire multi-storey stairs (*Toriven* IGN)** | Every `floors.size() >= 2` dwelling in unseen *Toriven* IGN (including compact 1.5-st slot 17) has `W >= 16` stairs & reachable upper `VoxelNav` stand | `multi = 13`, **`stairless = 0`**, `s17_stairs = 1`, `s17_up_ok = true`, `miss_up = 0`, `stuck = 0` | Bricking slot 17's stair + `update_volume` -> `upper_stand = (inf, inf, inf)` | **PASS** |
| **I9. JSON `SiteSource` & ghost-town safety** | `SiteSource.from_json_text()` normalizes `"notables"`; missing `"notables"` never crashes; all-abandoned ghost town with living notables has `0` `INF` / `0` stuck | `json_notables = true`, `json_pop = 31`, `no_not_pop = 31`, `ghost_pop = 2`, **`inf = 0`**, **`ghost_legs = 6/6`** | `VoxelNav.find_path(Vector3.INF, ...)` cleanly rejected (`ok = false`) | **PASS** |
| **I10. Zero inter-NPC overlaps/stacks & bench seating** | Across 8 timestamps (`0.05..0.98`), `0` exact stacks, `0` static capsule overlaps (`< 9` vox), `0` stall/sign/lantern prop clips, `>= 1` seated bench villager | CTL **`stacks = 0, static_ov = 0, prop = 0, seated = 3`**; IGN **`stacks = 0, static_ov = 0, prop = 0, seated = 3`** | `reserve_stands = false` -> **`132` exact stacks (`103` static overlaps)** | **PASS** |
| **I11. Physical `HamletNpcActor` & N1 make-way** | Physical `CharacterBody3D` (`ACTOR_LAYER`), diverse idle yaws (`>= 8`), bench sit posture, and lateral N1 yield when approached by player | `actor_layer = true`, **`make_way_ticks = 35`**, **`lateral = 0.96 m`**, `passed = true`, `idle_yaws = 22`, `bench_sit = true` | Bare visual `VoxelRig` has `CollisionObject3D = false` | **PASS** |
| **I12. Road-following routes, speed spread & grounding** | Outdoor road+walk share `>= 65%`, speed ratio `<= 2.2x`, max vertical sample float `<= 1.0` vox | CTL **`86.0%`** (`rd = 83.2%`), IGN **`94.3%`** (`rd = 91.4%`); **`spd_ratio = 1.41x / 1.29x`**; **`max_float = 0.19 / 0.33` vox** | `use_roads = false` drops road+walk to **`41.7%`** (`rd = 39.0%`) | **PASS** |
| **I13. Narrative coherence (beds, biome roles, workplaces)** | `bed_cap >= residents` on every occupied dwelling; `0` landlocked `fisher` roles; `0` commuters into abandoned buildings | CTL **`bed_short = 0/10, fishers = 0, abn_work = 0`**; IGN **`bed_short = 0/5, fishers = 0, abn_work = 0`** | Forced `hh = 1` -> `cap = 1 (< 3)`; `coastal_cliffs` rolls `fishers = 29/29` | **PASS** |
| **I14. Playable demo boot, warm interior lighting & TP stair camera** | `hamlet_demo.tscn` boots cleanly with physical NPCs, `>= 10` interior lights, `0` falls; 3rd-person shoulder sweep on slot 8 boxed stairs avoids `0.25 m` wall slam | `demo_boot = true`, `npcs = 31`, **`int_lights = 35`**, `ext_lights = 8`, `falls = 0`, **`tp_stair_min = 0.42 m`** | `HamletWorld` without `build_lighting()` has `interior_lights = 0` | **PASS** |

### 3.2 Track STAMP Gates + Fall Sweep (`test_hamlet_gates.gd` 46/46 PASS + `test_hamlet_fall.gd` PASS + CONTROL PASS)

Saved to `spikes/hamlet/results/gates_report.txt` (`882.87 s`), `fall_sweep.txt` (`82.0 s`), and `fall_sweep_legacy.txt` (`78.2 s`) — running with `GrammarAdapter` throughout (including Gates `2.4`, `2.4c`, `3b-NEG`, `3i-E3`, `3i-P2`, and `3j`):

| Gate Suite / Group | Exact Measured Result (with `GrammarAdapter`) | Negative Control | Status |
|---|---|---|---|
| **1. History contrast & continuity** | CTL `0298095921884375` vs IGN `eaea909ac78c681a`; `10/20` lots changed, `3,003,964` diff vox (`2.2551%` non-air); **`9/9`** untouched lots **`0`** diff vox; **`2/2`** abandon-only exact shell & `0` cats; burned barn **`4,552/4,648` (`97.9%`)** open | Identical CTL run 1 vs run 2: `0` diff | **PASS** |
| **1b. All 5 history states + 0 floaters** | `burned/ruin`, `burned 2-st`, `rebuilt`, `expanded`, `cleared`, `abandoned`: **all `float_isl = 0`** | Baseline vs baseline = `0` diff | **PASS** |
| **2. Determinism, 64-bit JSON, adapter, palette remap & size guard** | CTL DLL == JSON CLI (`0298095921884375`); IGN run 1 == run 2 (`eaea909ac78c681a`); pretty multi-line JSON `20` bldgs (*Belorgard*); `VoxelPalette(&"cottage")` remap **`246/246`**, `0` flipped sway/glow; `GrammarAdapter` edge contract & lint **`0`** hits | `"dragon_cathedral"` refused; `12416×224×12416` city refused (`refused=true`) | **PASS** |
| **3a–3h. Geometry, floaters, slopes, orientation, 3D walk & green scale (CTL & IGN)** | `0` overlaps/escapes/refused (`20/20`); `0` floating/buried (`20/20`); **`0` floating 6-connected islands / `0` top_clips**; `max_step = 1`; `3,668/3,668` road pts (`max_slope = 0.504`); `19/19` door orient; **`20/20` reached** (`d1/d3/int/overhangs/no_table = 0`); green `signs = 1`, `lanterns = 2`, `H1/H4 = 0` bad | Lift `+6` (`1`), bury `-6` (`1`), 2× lift (`2`), `2×2×2` floater (`1/8`), 10-vox wall (`false`), plugged stair (`false`), stone barricade (`false`) — all CAUGHT | **PASS** |
| **3i–3j. Adversarial edges & multi-seed / 5-biome check (`GrammarAdapter`)** | `E2/E3/E5/P2/P3` all PASS (`cut_cols = 0`, `float_isl = 0`, `feas = 1`); **Toriven** (`27`), **Galunias** (`34`), **Caelunmund** (`48`), **Bramaias** (`34`, `GrammarAdapter`): all `blocked = 0, bad_step = 0, max_slope <= 0.505`; **alpine `pine = 89.8%, tile = 0, top_clips = 0`**; wetland `reed = 72,469, mud = 291,316, birch = 1,278,808` | Multi-seed/biome guards previously caught road/fence/tile regressions | **PASS** |
| **4. Fall sweep, 2P det, solid entrapment & 2P unbuilt streaming hold** | **`0 / 36,608`** missing cols (`572` chunks); `71` spots (`doors = 20/20, skipped_doors = 0`), `0` falls; `16` edges `0` falls; `64` 15m drops `0` falls; `2P` 600f (`45` jumps, `2p_det = true`) `0` falls; **6a solid entrapment** (`wall_why = 'sunk 0.25 m into solid voxels'`, `road_why = ''`); **6b 2P unbuilt chunk hold** (`ready_init = false`, `holds = 45`, **`max_under = 0.000 m`**); live streaming `9/572 -> 572/572` (`fences = 327`, `holds = 581`, **`0` falls, `0` respawns**) | **`legacy` control:** **`36,032/36,608`** missing cols, **`36,188` falls** (`skipped_doors = 19`) — **CONTROL PASS** | **PASS** |

### 3.3 Track GRAMMAR, VILLAGERS & NAV Gates Re-Run Inside `spikes/hamlet`

| Suite | Script & Runtime | Exact Measured Results Inside `spikes/hamlet` | Negative Controls | Status |
|---|---|---|---|---|
| **GRAMMAR (`8/8`)** | `test_grammar_gates.gd` (`558.4 s`, `grammar_gates.json`) | `G1`: `24/24` showcase (`11` cult/`18` biome) + **`1,221/1,221`** sweep (`0` errors); `G2`: `24/24` plan/bytes/frozen/origin-inv; `G3`: `276` pairs `min=0.235 mean=0.554 max=0.744`, `0` dups, `8` floor palettes; `G4`: `24/24` + **`12/12`** unseen stress OK (`0` viols), `stairs 10/10`, `beds 32/32`; `G5`: `24/24` 4 facings + infer `5/5` + fallback `3/3`; `G6`: `0` out-of-lot/float/clip/hollow/cliff; `G7`: **`234,226/234,226`** stands (`max_err = 0.00000 m`); `G8`: `56` files scanned, `0` hits | **`16/16`** negative controls CAUGHT | **PASS** |
| **VILLAGERS (`8/8`)** | `test_villagers.gd` (`34.6 s`, `0` errors) | `G1`: `48/48` hash/JSON/JSON-RT/`dist==0`, `held_hash=true`, `u64=true`; `G2`: `627` figs, `pal=231/255 (mono=0)`, `det=0`, `bone_det=0`, `wall_eye=0`, `grp<=6 (mean=4.6)`; `G3`: 48-roster `min=0.288 mean=0.584`, same-cul `min=0.180 mean=0.466`; `G4`: Hearthfolk `+0.502`, Clanfolk `+0.466`, 10-cul 20-fam `+0.433 (20/20)`; `G5`: `door>32=0`; `G6`: `54` rigs, `rest<=2`, `walk<=0`, `sit<=0`, `yaw<=2`, `held=0`, `swing>=43.7d`, `bench7v_err=0`; `G7`: `0` hits; `G8`: `11/11` non-people fallback, `gore_off_leaks=0` | All negative controls CAUGHT | **PASS** |
| **NAV (`18/18`)** | `test_nav_gates.gd` (`~7.5 min`, `nav_gates.json`) | 64 v2 cottages walkability parity (`margin=0.0`): **`64/64`** houses, `49` multi, `98/98` stairs, `986/986` uses; **real `RigActor` `margin=0.16`: `64/64` PASS, `0` flagged**; straw-pallet `VOX_NOSTAND`: `0` vs `364`; `NavPhysicsWalker` **`28/28` legs, `4` mantles, `0` levitation**; doorway `w=9/10/12` & H1 `28/30` parity; burned door (`3515->425`) & burned `LOCKED` door (`rem=1, cost=425`); locked/closed toggle + padded threshold; ladder hardening; outdoor `VoxelWorld` (`under=1.67, over=1.81`); contracts (`flood=2536/0`); determinism (`hash_eq=true, diffs=0`); `64^3` perf (`1t_p95=6.10ms, 4t_p95=6.06ms`) | All negative controls CAUGHT (`fault=2`, `fault=6`, stale burned door, 3 ladder bypasses, `fault=5` `10` divergences, `364` unflagged pallet stands) | **PASS** |

---

## 4. Visual captures & integrated sheets (all 20 PNGs rendered & viewed via `read_file`)

All 20 PNGs under `spikes/hamlet/results/` were rendered from `spikes/hamlet`'s actual integrated builders (`0` script errors) and visually inspected via `read_file`:

### 4.1 Integrated Hamlet Captures (`hamlet_capture.gd` — UNSTAGED residents + real `HamletWorld` lighting)
- **`overview_ctl.png` / `overview_ign.png` / `overview_compare.png`**: Elevated 3/4 aerial pair of Belorgard (`CTL` left, `IGN` right) with steeper pitched imperial roofs, restrained roof weathering, and unstaged Chronicle residents striding cleanly along roads and lanes (`31 -> 18` residents, `2 -> 1` stalls, slot 7 charred barn ruin, 6 crisp terracotta rebuilds, 9/9 untouched lots visually identical).
- **`fire_routes_ctl.png` / `fire_routes_ign.png` / `fire_routes_compare.png`**: Locked-camera overview with road-following `VoxelNav` Leg-0 route ribbons (`hh244_m0` cyan, `hh5082_m0` gold, `Brana` coral). All ribbons visibly hug the graded roads, feeder lanes, and green ring with crisp 90° street turns (`86.0%` CTL / `94.3%` IGN road+walk share) instead of cutting diagonally across lawns, and visibly reroute across the hamlet in IGN around the burned barn ruin at slot 7.
- **`street_level_green.png`**: **100% UNSTAGED** eye-level market hour (`day_t = 0.72`) across Belorgard CTL's village green. Foreground left shows an elder imperial villager seated flush on a 7-voxel wooden bench facing the plaza; center frames the pointed, dark-lettered crossroads signpost and unobstructed stone well; midground shows spaced unstaged residents (`Thora` in purple veil, helmed guards, and imperial families) with zero overlaps/stacks and natural facing toward well and stalls; right shows the red-and-cream striped market stall with glowing green lantern posts, amphora/basket/cloth wares, and warm lit cottages behind.
- **`street_level_lane.png`**: **100% UNSTAGED** eye-level morning commute looking north up Belorgard IGN's east lane. A helmed imperial guard with yellow pack strides squarely down the gravel lane centerline (zero fence clipping) beside rebuilt slot 8 (pitched terracotta roof, spaced shuttered upper leaded windows without glasshouse repetition, fresh timber framing) with slot 7's charred barn skeleton framed ahead.
- **`interior_fp_lit.png`**: Real in-world 1st-person eye-level interior view inside slot 8 CTL (`day_t = 0.05`) illuminated by `HamletWorld.build_lighting()` — warm amber hearth glow washes the dining table, candle, chairs, timber ceiling joists, red hearth/stair rug, and doorway view into the adjoining room with leaded glass.
- **`interior_family.png`**: Clean dual-floor dollhouse cutaway (**Ground Floor** left | **Upper Floor** right) of slot 8 CTL with **non-duplicated residents** partitioned strictly by floor (`1` ground-floor resident in green sash; `3` distinct upstairs residents in blue apron, crimson tunic, and guard helm), **warm oak plank upper floor**, both a silk double bed AND timber bunk bed (`bed_cap = 4` for 4 residents), stocked hearth/table/dresser, and furnished right-hand wing.
- **`contrast_closeup_ctl.png` / `contrast_closeup_ign.png` / `contrast_burned_rebuilt.png`**: Locked-camera before/after of slots 7 & 8 showing intact mossy-thatched barn -> open charred timber skeleton beside rebuilt slot 8's steeper terracotta roof and clean spaced upper windows, with unstaged commuters walking cleanly down the gravel lane centerline (zero fence impalement).
- **`biome_alpine_bramaias.png`**: Elevated view of *Bramaias* (`shattered_provinces` s30, alpine mountain, 34 buildings) stamped via `GrammarAdapter`: ~90% dark conifers, birches, dead snags, rocky scree, unobstructed diagonal trails, warm window glow, and **`0` red terracotta tile roofs** (every dwelling uses alpine slate, shingle, stone slab, or thatch).
- **`cleared_plot.png`**: Robbed stone footings (`0..3` vox), mossy rims, raised hearth base pad, scattered stones, clumped weeds/flowers, and `0` floating voxels.

### 4.2 Integrated Contact Sheets
- **`sheet_24_cottages_exterior.png`** & **`sheet_24_cottages_interior.png`**: All 24 dwellings spanning 11 cultures, 18 biomes, 4 facings, all condition states, steeper pitched roofs (notably `#10` and `#11` imperial townhouses), warm timber upper decks, Ground | Upper splits for all 10 multi-storey homes, 8 floor palettes, wall-backed beds, and `0` floaters.
- **`sheet_48_villagers.png`**, **`sheet_family_row.png`**, & **`sheet_walk_sit_poses.png`**: All 48 villagers across 10 cultures / 4 ages / 4 wealth / 22 roles / wounds (zero wall-eyes, grounded feet), both 6-kin families vs strangers (`0.136` vs `0.638` Hearthfolk; `0.153` vs `0.619` Clanfolk), and all 8 rigs across rest / mid-walk / seated on a 7-vox wooden bench — confirming **elimination of the mid-stride horizontal waist tear** on robed `Well schol` while maintaining `swing >= 43.7 deg` and `bench7v_err = 0`.

---

## 5. Honest limitations & what M4 needs next

No automated gates fail (`96/96` PASS across all 6 suites, `0` script errors across all 20 renders). Remaining architectural limits for **M4+**:

1. **Chunked region streaming & prefab cache (beyond dense `MAX_VOLUME_VOXELS`):** Single dense `1664×224×1408` stamping takes `~60–90 s` in pure GDScript and caps at `1.1e9` voxels (~48-building towns) with a visible rectangular patch boundary softened by horizon fog. M4 should move to `GAME_PLAN.md` §4.11's chunked region streamer + persistent prefab cache and C++ interior stamping.
2. **Ship `VoxelNav` & `CottageInterior` pinch fix into `game/` & `game_bin/`:** Once M2's concurrent branch merges, rebuild `game_bin/` with `VoxelNav` and upstream the `CottageInterior`, `CottageGrammar`, `InteriorHost`, and `PlayerController` fixes.
3. **Full multi-agent ORCA / group steering:** `HamletNpcActor` handles `SCALE.md` §10 N1 player make-way cleanly (`0.96 m` lateral yield, `0` pass-through); M4 should generalize to NPC-NPC local avoidance for dense crowds and narrow-doorway queuing.
4. **Live Chronicle simulation hooks & non-rectangular culture shells (M4/M5/M8+):** Interactive dialogue/quest hooks over Chronicle notables & families, real-time fire ignition/extinguishing callbacks, non-rectangular culture shells (yurts/courtyards/caverns), and two-handed pole sockets remain for subsequent milestones.
