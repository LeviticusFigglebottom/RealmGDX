# WS8: a dungeon worth entering (lane `ws8-dungeon`)

Branch `claude/cloud-ws8-dungeon`, built on `claude/overhaul-integration` plus `claude/cloud-toolchain` (merged for the
Linux headless toolchain). Scope: VERTICAL_SLICE_PLAN WS8, R25. The barrow is entered through its portal (plan
section (e), Q3).

## What was built

- **An occupant faction in the Hollowbone Barrow** (the valley's generated DungeonGrammar dungeon,
  `valley_world.gd` `_build_embedded_dungeon`). It is drawn from the M5 bestiary (`data/monsters/*.json` through
  `MonsterData`):
  - restless dead (`skeleton`, 2-3) hold the hero room, which is the crypt;
  - a `giant_spider` (1-2) has its web hollow in one side room;
  - a `goblin_tribe` band (2-3) camps in another side room on straw bedding.
- **`game/world/dungeons/dungeon_occupants.gd` (`DungeonOccupants`)** is pure data. It plans who stands where:
  - only on cells of the walkability flood (`DungeonWalkability.lint(built, {keep_reach = true})`);
  - at least 3 m from the entrance, 0.9 m from each other and clear of walls;
  - for a lair with live matter, near the room's centre.
  Every choice is a RealmRng draw (`STREAM_MON_SPAWN`), and `layout_hash` is the determinism key.
- **`game/world/dungeons/dungeon_bestiary.gd` (`DungeonBestiary`)** is the live faction, a Node3D under the
  dungeon root:
  - Each body is driven by an M5 `MonsterAI` brain, ticked at 10 Hz.
    - It walks on the flood and slides along walls, closing to contact with the hero's capsule.
    - It holds a readable wind-up (the species' `windup_s`) before each blow. The valley's telegraph ring and
      target bar show it, because candidates report `state = "windup"` and `windup_frac`.
  - It exposes the same API as `ValleyCombatEncounters` (`get_lock_on_candidates`, `apply_player_melee_hit`, the
    `combat_hit` and `enemy_attack_resolved` signals), so the valley's lock-on, melee targeting, hit VFX and HUD
    work unchanged.
  - Monster blows land through **`RigActor.receive_hit`**, the same shared path as the bandits' and wolves'
    blows, so block, parry, dodge i-frames and downing all apply.
  - Player damage uses the species' weaknesses. For example, a mace (crush) does 1.8x to a skeleton.
  - **A kill rolls the lair's hoard through `LootRoller.roll_hoard`**: `crypt_hoard`, `wrapped_victims` or
    `goblin_hoard`. The loot is kept per player slot (`loot_by_slot`), and a player-facing toast lists it.
  - **MatterSim**: the spider's web hollow and the goblins' bedding are live `MatterSim` arenas (64x24x64 cells).
    - The spider spins `mon_web` cells at its quarry. They snare (MonsterAI's +35 % damage), and the cells are
      blamed on the spider's blame slot.
    - A goblin throws its torch when the quarry stands near fuel. The straw (or silk) catches fire, and the fire
      burns whoever stands in it.
    - The cells (silk, straw, flame, ash, char) draw as one coloured-cube MultiMesh.
  - **Draws**: each species is one merged mesh (all posed parts baked into a body surface and a glow surface),
    drawn by one `MultiMeshInstance3D`. Bodies animate per instance: bob, rear back on wind-up, lunge, flinch, and
    topple on death. The matter cells are one more draw. **6 draws for the whole faction** (gate W7).
- **`game/world/dungeons/dungeon_lair_reactor.gd` (`DungeonLairReactor`)** is a `SimReactor` whose
  `sense_environment` probes only fuel cells for the burning flag. A lair arena holds no fuel liquid, so the result
  is the same, at about a third of the cost.
- **Combat ticks inside the dungeon**. `LivingValley._tick_live_combat` now has a dungeon branch, so the barrow's
  occupants tick, telegraph and strike while `_in_dungeon` is true. Lock-on and melee resolve against them.
- **The Sunken Vault scene has the shared HUD and orchestrator**. `scenes/dungeon/dungeon_world_hud.gd`
  (`DungeonWorldHud.mount`) mounts the `WorldHudOrchestrator` the way the hamlet and the inn do, with:
  - a per-slot `GameSession`, `PlayerQuestLog` (one quest: "Beneath the Sunken Vault"), `CraftingData` and
    `ItemLedger`;
  - the vault as the one known site.
  While any orchestrator modal is open, the walker stops and gives up the mouse, and he walks on when it closes.

## Decisions (one line each)

- **Roster**: skeleton, giant spider and goblin (three of the six M5 v1 species), because they fit a barrow (crypt,
  web hollow, warren). The ghost is left out because the player has no sanctity damage in the slice, and the drake
  and wolf are left out because they are not barrow dwellers.
- **MatterSim exploiter**: the spider's `mon_web` spinning is the gated matter change. The goblin's torch on bedding
  or web is the second, emergent interaction; it is not gated, because it needs the hero to stand on straw.
- **MatterSim scope**: matter lives in small per-lair arenas, not in the whole dungeon volume. The dungeon's voxels
  have no MatterSim twin, and a whole-dungeon sim would be WS9's budget.
- **Arena stepping**: an arena is stepped only for 6 s after a heat event or while it burns. Silk and straw lie
  still, so an idle barrow costs about 0.05 ms a frame.
- **Sensing budget**: MonsterAI senses its lair at most once per AI step across the faction, and each body at most
  every 4th of its steps (about 2 ms each). This stops two sensing passes from landing in one frame.
- **Reach**: MonsterAI measures reach centre to centre and in its own units, so it is shown the near surface of the
  hero's capsule. Bodies close to contact instead of overlapping him.
- **Monster DoT** (venom, burning): taken straight off `vitals.hp` and never below 1 hp. Only a real blow through
  `receive_hit` can down the hero.
- **Loot ledger**: loot is held per slot on the bestiary (`loot_by_slot`) and announced. Binding it into the
  valley's ItemLedger is WS7's job (it binds the ledger into the hub), and the hook is one line on `loot_rolled`.
- **Sunken Vault host**: it keeps its hand-built `DungeonBuilder`. `ProceduralDungeonHost` is the M5 mission-graph
  runner (its own test suite), not the vault's host. Swapping it would change the vault's look and its perf baseline
  (WS9).
- **"Shared HUD" for the vault**: this means the `WorldHudOrchestrator`, as the hamlet and inn mount it. The vault
  has no RigActor hero, so the valley's ValleyHud and AimHud do not apply.
- **Skeleton `reassembles` hook**: not modelled. A killed skeleton stays down.
- **Player arrows and spell bolts in the dungeon** still resolve only against valley encounters, so ranged weapons
  do not hurt barrow occupants yet. This is listed as a known gap.

## Edits to shared files (for the PC lead's merge)

`game/scenes/valley/living_valley.gd`:
- `_lock_on_candidates`: inside the dungeon, it returns the barrow's candidates. Before, it returned `[]`.
- New `_dungeon_foes()`, `_melee_foes()` and `_tick_dungeon_foes(dt, frozen)`, placed right after
  `_lock_on_candidates`. They pick the encounter set and run the dungeon's combat frame, which connects
  `combat_hit`, `enemy_attack_resolved` and `notice` to the existing handlers or toast, and handles downing.
- `_pick_melee_target`: the candidates come from `_melee_foes()` instead of `combat_encounters`.
- `action_perform_melee_swing`: the null guard uses `_melee_foes()`, and the blow goes to
  `_melee_foes().apply_player_melee_hit`.
- `_tick_live_combat`: adds `elif _in_dungeon and _dungeon_foes() != null:`, which runs `_tick_dungeon_foes` and
  `_tick_combat_feedback`. This is the ~:2972 skip.
- `_tick_combat_feedback`: the rows come from `_melee_foes()`.

`game/scenes/valley/valley_world.gd`:
- New `var dungeon_bestiary: DungeonBestiary`.
- `build_valley`: `dungeon_bestiary = null` next to `dungeon_walk_report.clear()`.
- `_build_embedded_dungeon`:
  - the lint now runs with `{keep_reach = true}`, its flood is passed on, and `reach` is erased from
    `dungeon_walk_report`, so the report is unchanged;
  - after `local_off`, it mounts `DungeonBestiary` under `_dungeon_root` with
    `setup(dungeon_built, reach, d_seed, DUNGEON_WORLD_OFFSET, d_off, build_visuals_enabled)`.

`game/scenes/dungeon/dungeon.gd` (WS9 also lists `scenes/dungeon/*` for perf):
- New vars `mount_vault_hud`, `vault_hud`, `vault_hud_ctx` and `_vault_hud_paused_walk`.
- `_ready` calls `_mount_vault_hud()` last. New `_mount_vault_hud()` and `_on_vault_hud_modal_state_changed()`.
- `prepare_for_teardown` disconnects the HUD and closes it.
- `_process` returns early while an orchestrator modal is open.
- The names carry a `vault_` prefix because `scenes/inn/inn_evening.gd` **extends `dungeon.gd`** and has its own
  `world_hud` and `_mount_world_hud(p)`. The inn overrides `_ready`, `_process` and `prepare_for_teardown`
  without calling super, so the vault's mount never runs in the inn.

`game/world/dungeons/dungeon_walkability.gd`:
- `lint(built, opts := {})`: with `opts.keep_reach`, it adds `reach` to the result. The default behaviour is
  unchanged. The spike copy is a separate fork, and FORK_DRIFT was refreshed.

`tools/ci/run_godot_headless_ci.ps1`:
- `test_ws8_dungeon_occupants` is in the **core** list.
- `test_ws8_valley_dungeon_combat` and `test_ws8_vault_hud` are in the **full** profile, because they boot the
  whole valley (about 100 s on Linux) and generate the vault (about 36 s).

`docs/FORK_DRIFT.md` was regenerated (`dungeon.gd` drift line).

## Gates (Linux headless, Godot 4.8-beta5, `/home/user/.cache/realmgdx-cloud/godot/godot`)

`godot --headless --path game --script res://world/dungeons/tests/test_ws8_dungeon_occupants.gd` (core list):
**11/11 PASS**. `WS8_DIGEST=c214efcaf2bb68b7afce1b97269337fc3c068c2c09543602faa2cb3c6f6b1342`, identical over 3 runs.

| Gate | Result |
|---|---|
| W1 reachability lint (M5 exit) | seed 4001: 0 violations, 17,289 reached cells, 8 rooms; seeds 4002 and 4017: 0 violations, occupants (8 and 6) all on reachable cells |
| W2 spawn | 6 occupants, 3 species (skeleton, giant_spider, goblin_tribe), 0 unreachable, 2 MatterSim arenas, setup 260-320 ms |
| W3 MatterSim | spider spins `mon_web`: 0 -> 81 cells, 81 cells blamed on its blame slot 13 |
| W4 player -> monster | skeleton hp 70.0 -> 37.6 (mace, crush x1.8 = 32.4) |
| W4 monster -> player | hero hp 100.0 -> 84.1 through `RigActor.receive_hit` (`attack_id = skeleton_strike`) |
| W5 kill -> loot | `crypt_hoard` rolled through LootRoller: 2 rolls (2 items), kept for slot 0 |
| W6 determinism | same seed gives the same layout hash (`9c675447521ec02d…`), also from a fresh dungeon build and from the live bestiary; seed + 1 gives a different hash |
| W7 draws | 6 draws for the whole faction (3 species meshes with body and glow surfaces, plus the matter MultiMesh) |
| W8 teardown | 0 orphan nodes |

`godot --headless --path game --script res://scenes/valley/tests/test_ws8_valley_dungeon_combat.gd` (full profile):
**6/6 PASS**. `WS8_VALLEY_DIGEST=f0c23aed367484559e3f703e684214b6a1978a5520d8d6c40a2efdee845b095d`.
- **V1**: the live valley (seed 42) builds the barrow with 8 occupants of 3 species, and the lint is ok.
- **V2**: through `action_toggle_dungeon`, the hero's lock-on sees all 8.
- **V3**: `action_perform_melee_swing` lands on a skeleton (70.0 -> 54.6).
- **V4**: `_tick_live_combat` ticks the barrow, and a skeleton's blow lands through receive_hit (100.0 -> 83.7).
- **V5**: the kill rolls the crypt hoard, and the portal brings the hero back out.
- **V6**: 0 orphans.

`godot --headless --path game --script res://scenes/dungeon/tests/test_ws8_vault_hud.gd` (full profile): **3/3 PASS**.
- **H1**: the orchestrator is mounted and bound to a session, quest log (1 quest) and ledger.
- **H2**: the journal opened over the vault stops the walker, and he walks on when it closes.
- **H3**: 0 orphans.

Also run:

| Check | Result |
|---|---|
| `scenes/dungeon/tests/test_dungeon_polish_integrated.gd` (instantiates `dungeon.gd` with the HUD) | 23/23 PASS |
| `bash tools/ci/data_tools_ci.sh` | 55/55 passed |
| `raw_rng_lint check` | 0 errors |
| `input_lint --strict-raw` | 0 raw keys |
| `mouse_capture_lint` | 0 errors |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only); see the note below |

`road_vignettes` FAIL comes from the valley's static road layout and is pre-existing (this lane touches no road). The
other checks are PASS or NEEDS_PC.

Core list (`bash tools/ci/run_godot_headless_ci.sh`): see "Core list result" at the end.

Per-frame cost (headless, probe on this shared 4-core box, so noisy):
- idle barrow: about 0.02-0.06 ms a frame;
- a fight with the spider or goblins: about 0.1 ms a frame on average, with peaks of about 4-5 ms on the frame
  where a lair is sensed or a burning arena is stepped.
The PC lead should confirm this windowed.

## Known gaps

- Bow arrows and spell bolts do not hit barrow occupants yet (`_on_player_projectile_impacted` goes only to
  `combat_encounters.register_projectile_hit`). The next step is a `register_projectile_hit` on DungeonBestiary.
- Loot is not yet in the player's ItemLedger (see Decisions). It is in `world.dungeon_bestiary.loot_by_slot`.
- The occupants are not saved: a reload respawns the faction at full strength. MonsterAI has `to_save_dict` and
  BubbleStore is ready for a `BUBL` chunk.
- The skeleton's `reassembles` hook and a spider's `drop`/`web_shot` attacks are not modelled (melee only).

## Frames owed (PC lead, windowed Forward+ 1080p High)

1. **Shot-11-style combat in the barrow.**
   - Setup: New Journey (or valley seed 42), then F6 `debug_toggle_dungeon`, or walk into the Sunken Barrow
     portal. Walk to the hero room (the crypt, vaulted ashlar).
   - Camera: third person over the shoulder, about 3 m behind and 1.2 m above the hero, aimed at a skeleton 1-1.5 m
     away.
   - Time: any (underground).
   - Must be visible: the skeleton reared back in its wind-up with the telegraph ring at its feet, the lock marker,
     and the target bar "Skeleton" with part of its health gone. Take a second frame on the hit: bone-coloured
     sparks and a hit-stop pose.
2. **Each species visible.**
   - (a) 2-3 skeletons standing in the crypt.
   - (b) The giant spider in its side room, after it has spun silk at the hero (a white web block at his feet).
   - (c) The goblins in their room on the straw pallets (yellow cube patches). If possible, also a frame of a
     thrown torch setting the straw alight (orange flame cubes, then ash).
   - Note whether the rigs face the hero. They should face +z toward him; if they face away, the fix is a 180°
     yaw in `_sync_visuals`.
3. **Dungeon draw calls, windowed.**
   - (a) The barrow with all occupants awake: the same pose as frame 1 and an overhead of the crypt. Read the
     renderer's draw calls (route_perf or the perf HUD). Target ≤ 350. The faction adds about 6.
   - (b) The Sunken Vault scene, now with the orchestrator:
     `godot --path game --script res://tests/overhaul_checks/perf_probe.gd -- scene=dungeon out=<dir>/perf_dungeon.json`.
     The BASELINE was 2,376 draw calls before WS9; any reduction is WS9's work. Confirm that the HUD adds only
     a handful.
4. **The vault's HUD.** One frame of the Sunken Vault with the journal open over it. The journal should show
   "Beneath the Sunken Vault" and the walker should be stopped. Check contrast and upright text.

## PC-lead actions

- Merge order: this branch touches `living_valley.gd` in 6 small places, and `valley_world.gd` and `dungeon.gd` (see
  the edits list). Conflicts are most likely with WS7, which also touches the lock-on and melee areas, and with WS9
  (`scenes/dungeon/*`).
- Render the frames above and confirm the rigs' facing.
- Run `test_ws8_valley_dungeon_combat` and `test_ws8_vault_hud` on Windows (full profile). Compare `WS8_DIGEST`
  with the Linux value above; a difference would be a Linux/Windows determinism report, not a reason to change
  goldens.
- Delete the untracked `*.import` and `*.uid` files that the Linux import scattered over `game/`, if any appear
  locally. None were committed.

## Core list result

`bash tools/ci/run_godot_headless_ci.sh` (core profile: the Python hygiene checks plus the Godot suites) on commit
`d0f7fb0` gave **23/24**.
- The one failure was `test_release_readiness`, at RS17 and RS24, and this lane caused it: `inn_evening.gd`
  extends `dungeon.gd`, and the vault HUD's first names (`world_hud`, `_mount_world_hud`) collided with the inn's.
- The fix renamed them to `vault_hud` and `_mount_vault_hud`.
- The rerun, `bash tools/ci/run_godot_headless_ci.sh --skip-python --only test_release_readiness`, gave **1/1 PASS
  (24/24 checks, 518.7 s)**, and the inn boots and tears down with 0 orphans.
- Every other suite passed in the full run, including `lint_player_singleton`, `test_combat_brains` and
  `test_ws8_dungeon_occupants`.
