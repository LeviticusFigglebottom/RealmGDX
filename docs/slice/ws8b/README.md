# WS8b: follow-ups to WS8 (the barrow's occupants)

Lane `ws8b`, branch `claude/cloud-ws8b`, from integration `2c4ec10`. It closes the "known gaps" of
`docs/slice/ws8-dungeon/README.md`: ranged weapons and spells against the barrow's occupants, the faction in the
save, and the two M5 bestiary hooks WS8 left out (the skeleton's `reassembles`, the spider's `web_shot` and `drop`).
`living_valley.gd` is not edited.

## What was built

### 1. Arrows and spells hit the barrow's occupants

- **The hook is in the projectile, not the valley scene.** The occupants have no colliders (each species is one
  MultiMesh), so a flying arrow passed through them.
  - `RangedArrowProjectile.step_ballistic` asks the nodes in the group `projectile_targets` for a swept hit
    (`projectile_sweep(from, to, proj)`).
  - If an occupant is nearer than the raycast's hit, the arrow lodges on that body. It vanishes into it after 0.25 s.
  - Every impact, on an occupant or on the floor, is then passed to the group's `register_projectile_hit(hit_info)`.
    The bestiary keeps only impacts inside its own dungeon volume.
- **The bestiary is in the group.** `DungeonBestiary.projectile_sweep` tests the segment against a capsule per living
  body, using its drawn position (a lurking spider is on the ceiling). The top fifth of a body is a headshot (x1.5,
  the projectile's own rule).
- **`DungeonBestiary.register_projectile_hit`** resolves an arrow or a bolt through `_damage_occupant`, the path that
  melee blows take.
  - MonsterAI applies the species' weaknesses. Arrows are `pierce`, so a skeleton takes x0.4. A staff bolt's
    element maps to a damage type: Flame `heat`, Tide `water`, Storm `shock`.
  - The kill, the lair hoard (LootRoller) and `combat_hit` follow as for a blow, so the valley's hit VFX, HUD and WS7
    skills and ledger all work unchanged.
  - **The cause is the shooter's player slot.** `shooter_id` (the RigActor's `actor_id`) is mapped to the slot
    from the rows `tick_combat` is given each frame.
- **Spells on MatterSim.** A staff bolt that lands inside a lair arena applies its spell's ops from
  `data/magic/spells.json` (MagicData) to the arena's MatterSim:
  - Flame `ember_dart`: `paint` ember motes, then `add_heat` (550 degrees, radius 6).
  - Tide `water_jet`: `paint` spring water.
  - Storm `lightning`: `discharge`.
  - The ops are blamed on blame slot `1 + player_slot`; monsters use 10 and up.
  - There is no per-spell code: the tracer's colour key picks the bolt (Flame, Tide, Storm, as in
    `ValleySpellCaster.SPELLS`), and the data supplies the ops.
- **Flame on the goblins' straw and the spider's silk** works through MatterSim's own burning. A lair that a player's
  spell set alight records `lit_by_slot`.
  - While it burns, a body standing in the fire takes 6 heat damage every 0.5 s. That damage is the igniting slot's,
    and so are the kill and the loot.
  - A fire from a goblin's own torch is no one's, and drops no loot.
- **Flame on a fallen skeleton's bones burns them** (see item 3).

### 2. The faction in the save

- **`game/world/dungeons/dungeon_barrow_save.gd` (`DungeonBarrowSave`)** is a GameSession subsystem named `barrow`
  on chunk `DUNG` (mixed scope), beside WS7's adapters, so the quick save, the autosave ring and Continue all carry
  it.
  - Shared section 255 holds `DungeonBestiary.capture_state()`:
    - per occupant: alive or dead, hp in thousandths, a coarse position (whole voxels, 1/16 m), facing in
      milliradians, loot taken, and the rise timer in ms (risen, bones broken, lurking);
    - per lair arena: its boxes, and the silk, straw, ash and char cells (cell indices).
  - Each slot's section holds its kills and the hoards it took. The items themselves are already in its ItemLedger
    (`LDGR`, WS7).
  - Whole numbers only, so the JSON envelope reads back byte for byte. No `var_to_bytes` or `store_var`.
- **Staging.** A save is read before the world, and so the barrow, exists. The adapter stages what it reads, and
  `ValleyWorld._build_embedded_dungeon` applies it when it mounts the barrow (`DungeonBarrowSave.bind`).
  - A world rebuilt without a load (travel between hamlets) keeps the faction as it stood: the outgoing barrow's
    state is staged as it leaves the tree.
  - A save of another barrow (a different `layout_hash` or count) or a malformed one is refused, with a warning,
    and the barrow starts whole.
- `docs/SAVES.md` has the mapping row. `save_audit --check`: OK, 373 entry points mapped.

### 3. The skeleton's reassembling, and the spider's drop and web-spit

- **Skeleton `reassembles`** (species hook: `seconds` 20, `unless` sanctity or crush):
  - A skeleton slain by anything else lies twitching for 20 s, then stands again (a 1.2 s rise) at half health.
    It rises once.
  - Killed by a crushing blow, by sanctity or by heat (burned), it stays down.
  - While it lies, a crushing blow on its bones (`apply_player_melee_hit` finds the fallen body when nobody is
    standing) scatters them. Flame landing within about 1.6 m burns them. Either way it does not rise.
  - Its loot was rolled at the first death and is not rolled again. The player is told each step:
    - "The bones twitch on the flagstones. Smash them or burn them, or they will rise."
    - "The bones knit together, and the skeleton rises again."
    - "The bones scatter across the flagstones. This one will not rise."
- **Spider `drop`** (archetype attack: reach 6 m, wind-up 0.4 s, x1.2):
  - A giant spider starts lurking, drawn belly-up 1.7 m above its stand cell.
  - When a quarry comes within 6 m (and more than 2 m away), it holds the wind-up, then lands at the quarry's
    side. Its blow lands through `RigActor.receive_hit`, as every monster blow does.
  - A quarry that is already beneath it, or an arrow in it, brings it straight down.
- **Spider `web_shot`** (reach 10 m, wind-up 0.6 s, applies `snared`):
  - An awake spider whose quarry is 3 to 10 m away holds the wind-up, which the HUD shows as the telegraph ring,
    then spits. The cooldown is 5 s.
  - The quarry is snared through MonsterAI's own debuff (+35 % from the next bites).
  - Inside the lair's arena, a small sheet of `mon_web` (blamed on the spider) lands at its feet.
- **Draw calls are unchanged.** The lurking pose, the rise and the spit use the existing species MultiMesh and the
  lair-matter MultiMesh: **6 draws for the faction** in every gate.

### Fixes found on the way

- **A struck occupant that had not noticed its striker took no damage.** MonsterAI keeps that player's slot
  "inactive", and `apply_damage_from_slot` refused the hit. This affected an arrow from the dark, or a blow on a body
  still asleep after the hero had been near it. `_damage_occupant` now makes the striker's slot active first. WS8's
  own gates never hit an unaware body, which is why it was not seen.
- **The warren's straw pallets did not fit broken floors.** The valley's barrow (dungeon seed 42) fitted none of the
  six pallet spots, so it had no straw at all, and seed 4001 fitted one. After the six spots, the floor is now
  scanned until three pallets lie. The digests are unchanged, because the gates hold the goblins still.

## Decisions (one line each)

- The ranged hook is a group contract in the projectile (`projectile_targets`), so `living_valley.gd` (where cloud-b
  changes the spell HUD, cast keys and deed sink) needs no edit, and `_on_player_projectile_impacted` is untouched.
- An unknown shooter (no row has that `actor_id`) counts as slot 0; in the valley the hero's row is given every frame.
- A dungeon cast still goes through `ValleySpellCaster.cast` unchanged: it finds no cottage ("no matter here") and
  so charges no Will. The bolt's matter comes from the barrow. Will in the barrow is the caster's to decide (cloud-b).
- Burned bones count as an "unless" for reassembling, besides the data's sanctity and crush (the task's
  "burned/scattered"); a heat kill therefore stays down too.
- Fire is not carried across a save: flame cells are dropped, and what had burned is already ash or char.
  Temperatures are not saved.
- A lit arena keeps stepping around the spell's impact point (a focus point beside the players'), so straw lit from
  afar burns on. Before this, only cells within 2.5 m of a player were stepped.
- MonsterAI's internal state (aggro, debuffs, ticks) is not saved: occupants come back unaware, at their saved hp
  and cell ("coarse").
- `snared` has no movement penalty on the hero (RigActor has none); it is MonsterAI's +35 % damage.
- The live-valley gate (`test_ws8b_valley_barrow`, two valley boots) is in the full profile, like WS8's valley
  test. The core list has the session-level Continue gate, `test_ws8b_barrow_save`.

## Edits to shared files (for the PC lead's merge)

| File | Function | Edit and why |
|---|---|---|
| `game/scenes/valley/valley_session.gd` | `_rebuild_subsystems` | One line after `_register_session_subsystems()`: `DungeonBarrowSave.register(self)`. This registers the `barrow` subsystem on each new GameSession. The function is not touched by ws5b, which edits `_register_session_subsystems` and `load_valley`. |
| `game/scenes/valley/valley_world.gd` | `_build_embedded_dungeon` | One line after `dungeon_bestiary.setup(...)`: `DungeonBarrowSave.bind(session, dungeon_bestiary)`. This applies a loaded or carried-over state. The function is WS8's own edit; ws5b edits `build_valley`, `apply_deed_voxel_update` and `_process`. |
| `game/combat/ranged_arrow_projectile.gd` | consts | `TARGET_GROUP`, `BODY_LODGE_SEC`. |
| same | `step_ballistic` | The swept test against the group before the raycast; the nearer of the two wins; `_notify_targets()` after a raycast lodge. |
| same | `lodge_at` | New optional last parameter `target_id`. `hit_info` gains `element`, `dir` and, on a body, `target_id`. Existing callers are unchanged. |
| same | new `_sweep_targets`, `_lodge_on_target`, `_notify_targets` | The group contract. |
| `game/world/dungeons/dungeon_bestiary.gd` | (WS8's lane file) | The occupant fields; `setup` (group, bounds); `apply_player_melee_hit` (bones); `_damage_occupant` (rise, unaware fix); `tick_combat`, `_ai_step` (rise, specials); `_build_arenas` (pallet scan); `_step_arenas` (focus point, burning); `_sync_visuals`; new sections for hooks, ranged, save. |
| `docs/SAVES.md` | mapping table | One row for `dungeon_barrow_save.gd` (placed after `dungeon_mechanics.gd`, away from ws5b's rows). |
| `tools/ci/run_godot_headless_ci.ps1` | core list | Three rows after `test_ws8_dungeon_occupants`. Full list: one row after `test_ws8_valley_dungeon_combat`. Both are placed so as not to touch the list ends that ws5b, polish-r4, slice-ws9 and valley-crash edit. |

Collision check (2026-12-16, `git diff HEAD...origin/claude/<b>`):
- cloud-ws5b, cloud-ws6b, cloud-polish-r4, slice-ws2, slice-ws9 and cloud-valley-crash: none edits a function
  changed here.
- cloud-b-ws6b, cloud-b-review and cloud-b-pad do not exist on origin.
- slice-ws2's `ranged_arrow_projectile.gd` diff comes only from its older base; its own commits do not touch the
  file.

## Gates (Linux headless, Godot 4.8-beta5, `/home/user/.cache/realmgdx-cloud/godot/godot --headless --path game --script <res://...>`)

| Test | Profile | Result |
|---|---|---|
| `world/dungeons/tests/test_ws8_dungeon_occupants.gd` | core | **11/11 PASS**. `WS8_DIGEST=c214efcaf2bb68b7afce1b97269337fc3c068c2c09543602faa2cb3c6f6b1342`, unchanged. |
| `scenes/valley/tests/test_ws8_valley_dungeon_combat.gd` | full | **6/6 PASS**. `WS8_VALLEY_DIGEST=f0c23aed367484559e3f703e684214b6a1978a5520d8d6c40a2efdee845b095d`, unchanged. |
| `world/dungeons/tests/test_ws8b_ranged_spells.gd` | core | **8/8 PASS** (details below) |
| `world/dungeons/tests/test_ws8b_barrow_save.gd` | core | **11/11 PASS** (details below) |
| `world/dungeons/tests/test_ws8b_species_hooks.gd` | core | **10/10 PASS** (details below) |
| `scenes/valley/tests/test_ws8b_valley_barrow.gd` | full | **5/5 PASS**, 50 s (details below) |

`test_ws8b_ranged_spells` (8/8):
- **R1**: a flying arrow strikes a skeleton through the sweep: 70.0 -> 52.0 (a 45.0 headshot x0.4), cause slot 1.
- **R2**: arrows kill it, and the kill and `crypt_hoard` are slot 1's.
- **R3**: a Flame bolt hurts a goblin: 45 -> 21, as `heat`.
- **R4**: Flame lodged on the goblins' straw sets it alight: 41 fire cells at peak, straw 70 -> 54, 3,899 cells
  blamed on blame slot 2 (slot 1), `lit_by_slot` 1. A goblin sleeping in the straw burns, 45 -> 0, the damage
  slot 1's.
- **R5**: Flame on the spider's silk: web 118 -> 43.
- **R6**: an impact outside the barrow is ignored; 6 draws; 0 orphans.

`test_ws8b_barrow_save` (11/11):
- **B1**: the `barrow` subsystem is on `DUNG`, mixed.
- **B2**: a fresh journey has all 8 bodies whole, and so does a new journey after a played one.
- **B3**: after a fight the save carries `DUNG`:
  - slot 1 killed a goblin, and slot 0 wounded the spider (64/90) and cut down a skeleton;
  - the straw burned (66 ash or char cells), and 118 silk cells lay.
- **B5**: travel keeps the faction byte-exact.
- **B4**: Continue in a new `ValleySession` plus the barrow mount:
  - the faction (2,484 chars) and both slots' spoils are byte-exact;
  - the dead stay dead with no second hoard;
  - the skeleton rises on time after Continue.
- **B6**: a malformed save and a foreign barrow are refused, and the barrow starts whole; 0 orphans.

`test_ws8b_species_hooks` (10/10):
- **S1**: cut down, a skeleton is still down at 19.5 s and up at 20.5 s with 35.0/70 hp; it rises once; the
  notices are shown.
- **S2**: a crush kill stays down.
- **S3**: a mace on the bones scatters them, and Flame on the bones burns them; neither rises.
- **S4**: the spider lurks on the ceiling (drawn 1.7 m up), and drops from 4.0 m to 0.9 m: hero 100.0 -> 78.4
  via `giant_spider_strike` (receive_hit).
- **S5**: at 5.0 m it spits after a visible wind-up, and the hero is snared (3).
- **S6**: 6 draws in every bestiary; 0 orphans.

`test_ws8b_valley_barrow` (5/5), on the live valley, seed 42:
- **L1**: an arrow loosed into the crypt (the player's projectile root, the valley's impact handler, the dungeon's
  colliders, physics frames) strikes `barrow_skeleton_1` for 12.0 (30 x0.4), for the player's slot.
- **L2**: after a goblin kill and a wound on the spider, the quick save carries `DUNG`.
- **L3**: Continue from that save gives a faction (3,072 chars) and slot spoils that are byte-exact.
- **L4**: 0 orphans.

| Check | Result |
|---|---|
| `bash tools/ci/data_tools_ci.sh` | **54/55**. The one failure is `fork_drift doc check`: FORK_DRIFT.md is stale by +1 GDScript file (1379 -> 1380). This is expected; it is not refreshed or committed, per the lead's rule. `save_audit --check` and its pytest pass. |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0, 67 tests passed. rig_scale and road_vignettes PASS; the rest NEEDS_PC (report-only). |
| `input_lint --strict-raw` | 0 raw-key matches |
| `raw_rng_lint check` | 0 errors |
| Core list `bash tools/ci/run_godot_headless_ci.sh` | **57/57 passed**. See "Core list result" at the end. |

## Known failures and limits

- Not carried across a save: MonsterAI's aggro and debuffs, arena temperatures, and a fire in progress. Occupants
  come back unaware.
- Quick-loading, inside a running session, a save made **before** this branch (no `DUNG` chunk) keeps the barrow as
  it stood before the load, instead of resetting it. Continue from the menu is not affected, because it builds a
  fresh session.
- If the GameSession load fails after the `DUNG` chunk was staged, the staged state is applied at the next barrow
  mount. Hooking `load_valley`'s rollback would need an edit in a function ws5b changes.
- Lock-on shows a lurking spider's marker at the ceiling (its drawn position). Melee still measures the floor cell.

## Frames owed (PC lead, windowed Forward+ 1080p High, valley seed 42 / New Journey)

All frames are in the Hollowbone Barrow: F6 `debug_toggle_dungeon`, or the Sunken Barrow portal. The lair rooms are
those of WS8's frames: the crypt is the hero room, the spider's web hollow and the goblins' warren are side rooms.

1. **An arrow kill in the crypt.**
   - Setup: bow in hand (loadout slot with the recurve bow). Stand 4-6 m from the nearest skeleton.
   - Camera: third person over the shoulder, about 3 m behind and 1.2 m above the hero, aimed at the skeleton.
   - Time: any (underground).
   - Frames:
     - (a) The arrow in flight.
     - (b) The hit spark on the skeleton (bone material) and the target bar losing about 12 hp (pierce x0.4; a
       headshot 18).
     - (c) The killing arrow: the skeleton toppling, and the toast "The skeleton falls. You take: ...".
   - Then wait at the bones: the toast "The bones twitch on the flagstones..." must show.
2. **Flame on the goblins' straw.**
   - Setup: staff in hand, Flame selected. Stand 4-5 m from a straw pallet in the warren (the yellow cube patches
     on the floor; three of them now).
   - Camera: as frame 1, aimed at the pallet.
   - Frames: the Flame bolt in flight, then the pallet at +1 s, +4 s and +10 s:
     - flame cubes spreading over the straw;
     - a goblin standing in it toppling;
     - grey ash and char cubes where the straw was.
   - Check the faction stays at 6 draws (route_perf or the perf HUD) while it burns.
3. **A skeleton rising.**
   - Setup: kill a skeleton with a sword (not a mace). Stand 3 m away.
   - Camera: low, about 1 m above the floor, 3 m from the bones.
   - Frames:
     - +15 s: the bones twitching on the flagstones;
     - +20.0 s and +20.6 s: the skeleton lifting back to standing over 1.2 s;
     - the toast "The bones knit together, and the skeleton rises again.";
     - the target bar at half health.
   - Second frame set: kill one with a sword, then strike the bones with a mace. The toast "The bones scatter..."
     shows, and nothing rises at +25 s.
4. **Continue after a fight.**
   - Setup: in the barrow, kill a goblin, wound the spider, and burn a straw pallet. Quick-save, quit to the menu,
     then Continue.
   - Frames, back in the barrow:
     - the goblin's body gone, no second loot toast;
     - the spider's target bar at the same health;
     - the burned pallet's ash and char where it was.
   - A New Journey afterwards must show the whole faction (all bodies, full bars, straw unburned).
5. **The spider's drop and spit.**
   - Setup: walk into the web hollow. The spider is clinging belly-up to the ceiling.
   - Camera: looking up from 4-5 m.
   - Frames:
     - (a) the spider on the ceiling;
     - (b) its 0.4 s wind-up and the drop beside the hero;
     - (c) backing off to 5-8 m: its rear-back wind-up, and the toast "The spider spits a rope of silk. It clings
       to your legs." Inside the hollow, white web cubes land at the hero's feet.
   - Check the rig is not upside down after the drop.

## PC-lead actions

- Merge: the edits are one line in `valley_session.gd` `_rebuild_subsystems`, one line in `valley_world.gd`
  `_build_embedded_dungeon`, and the projectile's group contract (see the table). No `living_valley.gd` edit.
- Run `test_ws8b_valley_barrow` (full profile) on Windows. Compare `WS8_DIGEST` and `WS8_VALLEY_DIGEST` with the
  values above.
- cloud-b (spell HUD and caster) may want a dungeon cast to charge Will: `ValleySpellCaster.cast` returns "no matter
  here" in the barrow, and the matter is the barrow's own.
- Regenerate `docs/FORK_DRIFT.md` at merge: one new GDScript file under `game/` (non-test).

## Core list result

`bash tools/ci/run_godot_headless_ci.sh` (core profile) on commit `9841c25` gave **57/57 passed in 1,557.7 s**:
- the Python hygiene checks: `input_lint --strict-raw`, `raw_rng_lint`, `mouse_capture_lint`, `shortcut_clash_lint`
  and `verify_release_readiness --strict`;
- `lint_player_singleton`;
- every Godot suite, including `test_ws8_dungeon_occupants`, the three `test_ws8b_*` rows, `test_release_readiness`,
  `test_valley_spell_*` and `test_ws7_economy`.
