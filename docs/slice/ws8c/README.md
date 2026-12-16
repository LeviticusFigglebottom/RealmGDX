# WS8c: small follow-ups to the barrow's occupants

Lane `ws8c`, branch `claude/cloud-ws8c`, from integration `91ffe98` (which has WS8 and WS8b). Integration
`f82d09c` (the deferred `mouse_capture_owner` join) was merged in before the final gate run. It closes three
items from `docs/slice/ws8b/README.md`'s known limits:
1. the lock marker on a lurking spider;
2. the lair's fire and the occupants' awareness, which were not saved;
3. a quick-load of a save made before WS8b, which kept the running barrow.

`valley_world.gd`, `valley_session.gd` and `game_session.gd` are not edited. `living_valley.gd` has one line
changed, in `_tick_combat_feedback` (the telegraph ring), for item 1's follow-up.

## What was built

### 1. No lock-on and no marker on a lurking spider

- **`DungeonBestiary.get_lock_on_candidates`**: a live spider that still lurks on the ceiling gets a row with
  `valid = false` and a new `lurking = true` field. Every consumer already skips invalid rows:
  - `LockOnTargeter.pick`, `acquire`, `switch_target` and `soft_lock`;
  - the retarget rule in `update`, so a lock that is somehow on it drops at once;
  - LivingValley's melee pick.
  So no target is taken, and the AimHud's lock marker (drawn at `lock.target_point()`) never lands on the ceiling.
- **The drop wind-up is still telegraphed** (follow-up from the cloud lead: "enemy telegraphs that the player
  learns").
  - Each row has a new `telegraph_valid` field, true while a live body winds up.
  - A lurking row's `feet` are on the ground under the spider (its stand cell). Its `point` and `pos` stay on the
    ceiling.
  - The ring pass in `LivingValley._tick_combat_feedback` now asks `DungeonBestiary.telegraph_shown(row)`: the
    row winds up, and it is valid or `telegraph_valid`. So the drop's 0.4 s wind-up draws its ring on the floor
    under the spider, while lock-on and the marker still skip it.
  - Valley encounter rows have no `telegraph_valid` field, so their rule is unchanged.
- **When it drops**, `lurk` turns false. Its row becomes valid, with `point` and `feet` at its drawn position
  (`_visual_pos`, which is now the landing cell). Lock-on can take it, and the marker follows its body as it moves.

### 2. The lair's fire and the occupants' awareness in the save

The save schema goes from 1 to 2. **Schema 1 (WS8b) saves still load**, calm and cold. Whole numbers only; no
`var_to_bytes` or `store_var`.

- **Per lair arena** (`_capture_fire` / `_restore_fire`), next to the existing cells:
  - `flame`: the `fire` and `ember_motes` cells (cell indices);
  - `burning`: the fuel cells alight (MatterSim's own burning flag, read with `probe` on fuel cells only);
  - `temps`: `[cell, whole degrees]` pairs, flattened and sorted by cell, for every lair-box cell at least 2 degrees
    off the arena's ambient;
  - `focus`: where a spell set the lair alight (whole cells), or `[]`.
  - A calm arena gives four empty lists.
- **How the fire comes back.** MatterSim has no setter for its burning flag, so:
  - On restore, the fuel cells get their saved heat, which is above their ignition point. They catch again, by
    MatterSim's own deterministic ignition rule, on the arena's first step. The gate sees 61 of 61.
  - Until that step, the save reports them exactly as they were saved (`burn_pending`).
  - Every other lair cell is set back to ambient.
  - The arena is marked hot (stepped).
  - A fire that no spell lit (a goblin's torch) is stepped around the centre of its saved fire (`burn_focus`).
- **Per occupant** (`_capture_awareness` / `_restore_awareness`):
  - `awake`;
  - `target_slot` (its quarry);
  - `hurt_by_slot`;
  - `ai_state`: idle, stalk, flank, flee or enrage. A blow in progress comes back as `stalk`;
  - `aggro_milli`: `[slot, aggro x 1000]` pairs;
  - `seen`: `[slot, x, y, z]`, the last sight of each player it was watching, in whole cells.
  - A calm or dead body gives `false`, `-1`, `-1`, `"idle"`, `[]`, `[]`.
  - After Continue, an alerted body keeps its quarry out to its 22 m leash, and the slot that hurt it is noticed at
    any range, exactly as before the save.
- **`DungeonBarrowSave`** accepts schema 1 to 2. `docs/SAVES.md` has the updated row.

### 3. A load without the barrow resets it

- **The adapter can now tell a load from travel.** `GameSession.load_from_file` commits a new `PlayerSlots`
  object on every load that succeeds, and only then. The adapter keeps the instance id it saw when the barrow was
  bound (`_load_mark`, `loaded_since_bind`).
- If a load was committed since the bind and it staged no barrow state (no `DUNG` chunk, as in a save from before
  WS8b), then:
  - the outgoing barrow is not stashed;
  - anything stashed earlier is dropped;
  - the new barrow mounts as the fresh journey's faction.
- This holds whether the old barrow leaves before or after the new one mounts.
- Travel (no load) still carries the faction as it stood. A quick-load of a save that has the barrow still
  restores that save's barrow.

## Decisions (one line each)

- The drop wind-up's ring is drawn on the ground directly under the lurking spider (its stand cell). It is not
  drawn at the landing spot at the hero's side, because that spot is only chosen when the spider lets go.
- Melee still measures a lurking spider's floor cell when a swing has no target id (unchanged WS8b behaviour). Only
  target picking skips it.
- "Burning cells" means MatterSim's flame cells plus its fuel cells alight. Smoke is not saved.
- Temperatures are saved only inside the lair boxes, where the matter is scanned. Cells within 2 degrees of ambient
  count as ambient.
- Restoring a fuel cell's burning flag uses MatterSim's own ignition rule (saved heat, then the first step), not a
  new native setter. So no `.so` rebuild is needed.
- The load is detected through GameSession's committed `PlayerSlots`. This avoids edits to `load_valley` (WS5b)
  and `action_quick_load` (living_valley), and it covers every load path. If GameSession ever stops replacing
  `slots` on a load, `test_ws8c_barrow_fire_save` F6 fails.
- Cost: `capture_state` scans each lair box for heat. It takes about 6.5-7 ms, only when a save is written.

## Edits to shared files (for the PC lead's merge)

| File | Function | Edit and why |
|---|---|---|
| `game/world/dungeons/dungeon_bestiary.gd` (WS8/WS8b lane file) | `get_lock_on_candidates` | `valid` is false and `lurking` is true while a live spider lurks (item 1). New `telegraph_valid` field; a lurking row's `feet` are on the floor under it. |
| same | consts in the save section | `SAVE_SCHEMA` 2, `SAVE_SCHEMA_MIN`, `FLAME_MATS`, `TEMP_EPS_C`, `SAVE_AI_STATES`. |
| same | `capture_state` | Merges `_capture_awareness(rec)` into each occupant and `_capture_fire(a)` into each arena. |
| same | `validate_state` | Accepts schema 1 to 2. |
| same | `restore_state` | Resets `hurt_by_slot`, then calls `_restore_awareness(rec, o)`. |
| same | `_restore_arena` | Calls `_restore_fire(a, sa)` last. |
| same | `_step_arenas` | Drops `burn_pending` after a step. Steps around `burn_focus` when there is no spell focus. |
| same | new `_cell_idx`, `_idx_cell`, `_capture_fire`, `_restore_fire`, `_capture_awareness`, `_restore_awareness` | Placed before `restore_slot`. |
| same | new static `telegraph_shown(row)` | The ring rule (valid or `telegraph_valid`, and winding up). |
| `game/scenes/valley/living_valley.gd` | `_tick_combat_feedback` | One line: the ring pass's `if not bool(row.get("valid", false)) or state != "windup": continue` becomes `if not DungeonBestiary.telegraph_shown(row): continue`. Collision check: no listed branch edits this function beyond what is already in HEAD. cloud-b-ws6b's two hunks there (the `node` argument and the colour-blind mode) come from its older merge base and are already in `91ffe98`. |
| `game/world/dungeons/dungeon_barrow_save.gd` (WS8b lane file) | header, consts, `register`, `attach`, `_on_barrow_leaving`, `load_shared_dict`; new `_load_mark`, `loaded_since_bind` | Schema 2 (1 still loads), and the load-without-barrow reset (item 3). |
| `docs/SAVES.md` | mapping table | The `dungeon_barrow_save.gd` row now lists the fire, heat and awareness fields and the reset. |
| `tools/ci/run_godot_headless_ci.ps1` | core list | Two rows after `test_ws8b_species_hooks`, away from the list ends that other lanes edit. |

Collision check (2026-12-16, `git diff HEAD...origin/claude/<b>` on the five files above): slice-ws3, cloud-ws5c,
cloud-ws7b, cloud-polish-r4, cloud-ws9b, cloud-docs-sync, cloud-b-ws6b, cloud-b-review, cloud-b-pad, and the
earlier branch list (cloud-ws4-clock ... slice-ws9).
- None of them touches `dungeon_bestiary.gd`, `dungeon_barrow_save.gd` or the `dungeon_barrow_save` row of
  SAVES.md.
- Their `run_godot_headless_ci.ps1` and SAVES.md hunks are at other lines: list ends and tooling rows.
- cloud-b-ws6b's `lock_on_targeter.gd` hunk is a comment from its older base. This lane does not edit that file.
- cloud-b-load does not exist on origin.

## Gates (Linux headless, Godot 4.8-beta5, `/home/user/.cache/realmgdx-cloud/godot/godot --headless --path game --script <res://...>`)

| Test | Profile | Result |
|---|---|---|
| `world/dungeons/tests/test_ws8_dungeon_occupants.gd` | core | **11/11 PASS**. `WS8_DIGEST=c214efcaf2bb68b7afce1b97269337fc3c068c2c09543602faa2cb3c6f6b1342`, unchanged. |
| `world/dungeons/tests/test_ws8b_ranged_spells.gd` | core | **8/8 PASS** |
| `world/dungeons/tests/test_ws8b_barrow_save.gd` | core | **11/11 PASS**. Continue is still byte-exact; the faction is now 14,222 chars, because it carries the fire's heat. |
| `world/dungeons/tests/test_ws8b_species_hooks.gd` | core | **10/10 PASS** |
| `world/dungeons/tests/test_ws8c_lurk_lock.gd` (new) | core | **6/6 PASS** (details below) |
| `world/dungeons/tests/test_ws8c_barrow_fire_save.gd` (new) | core | **11/11 PASS**, about 60 s (details below) |

`test_ws8c_lurk_lock` (6/6):
- **K1**: the spider is on the ceiling, 1.70 m up, and its row has `valid=false` and `lurking=true`.
  - Acquire, with the camera aimed straight at it, takes nothing. The soft-lock takes nothing, and the melee pick
    skips it.
  - A lock forced onto it is dropped on the next update.
- **K1b**: during the drop wind-up, while the spider is still on the ceiling, the row has `valid=false`,
  `telegraph_valid=true` and `state=windup`.
  - Fed through `telegraph_shown` into a `CombatFeedbackVfx`, the ring shows at (-0.31, 1.5, -6.56), exactly the
    floor under the spider.
  - Acquire with the camera on the spider still takes no lock and draws no marker on it.
- **K2**: after the drop (hero 100.0 -> 78.4), lock-on takes it. The marker is at (-3.3, 1.86, -5.79): 0.00 m off
  its centre line, 0.36 m above its feet (1.5), and below the ceiling (3.20).
- **K3**: as it moves, the lock and the marker stay on its body every frame. 6 draws; 0 orphans.

`test_ws8c_barrow_fire_save` (11/11):
- **F1**: a calm barrow saves calm (8 bodies; no flame, burning or warm cells; nobody awake). Continue gives it
  back byte for byte.
- **F2**: slot 1 alerts the crypt and strikes a skeleton, and slot 1's Flame burns the straw. Saved mid-fire, the
  warren has 27 flame cells, 61 fuel cells alight and 693 cells off ambient; 8 bodies are alerted to slot 1. `DUNG`
  is in the save.
- **F3**: after Continue:
  - the fire (flame, burning, temps and focus; 7,119 chars) is byte-exact;
  - every alerted body is still alert to slot 1, and the skeleton keeps hurt-by 1, aggro 8.4 and its last sight;
  - the whole faction (11,010 chars) is byte-exact.
- **F4**: 61 of 61 saved fuel cells are alight again after the first step (13 flame cells). An alerted skeleton
  keeps its quarry at 12 m. A fresh one at the same spot sleeps on.
- **F5**: a schema-1 state (fields stripped) loads, calm and cold.
- **F6**: a save with no `DUNG` chunk, quick-loaded in the running session after a fight, resets the barrow to
  the fresh faction: byte-equal to a new journey's, in both mount orders. Travel still carries the fought state. A
  quick-load of a save with the barrow restores that save. 0 orphans.

With the two lane files reverted to `91ffe98`, `test_ws8c_lurk_lock` fails both K1 checks (the spider's row was
valid, so acquire locked it on the ceiling) and passes K2 and K3. `test_ws8c_barrow_fire_save` does not parse on
the base, because it uses the new `_idx_cell` helper.

| Check | Result |
|---|---|
| `bash tools/ci/data_tools_ci.sh` (after merging `f82d09c`) | **52/55**. FORK_DRIFT passes: there is no new non-test GDScript file. All three failures are **pre-existing** and outside this lane: (a) and (b) `save_audit tests` and `save_audit mapping` fail on one STALE row, `game/tools/visual_audit/ws2_flagon_frames.gd` (line 409, WS2's frames tool). `save_audit.py --check docs/SAVES.md` on unmodified `91ffe98` gives the same single problem. The barrow row is mapped (376 entry points). (c) `release_pkg tests`: `test_exported_exe_smoke_script_exists_and_clean` expects the token `input=122/122`, but integration `f82d09c` changed `test_exported_exe_smoke.ps1` to 124 actions. The test and the script disagree on integration itself. Before that merge (on `91ffe98`) the lane was at 53/55. |
| `bash tools/ci/overhaul_checks_ci.sh` (after merging `f82d09c`) | exit 0, 67 tests passed (report-only gates; runtime parts NEEDS_PC) |
| Core list `bash tools/ci/run_godot_headless_ci.sh` (after merging `f82d09c`) | **73/73**. The full run gave 69/73 in 3,189 s, including all 6 WS8, WS8b and WS8c rows and `WS8_DIGEST` unchanged. The other 4 were **OOM kills (exit 137)** while other agents shared the machine: `test_release_readiness`, `test_journey_continuity`, `test_first_ten_minutes` and `test_ws9_census_hamlet`. Each passed on its first sequential retry (`--only`), in 389 s, 279 s, 429 s and 208 s. |

## Known limits

- MonsterAI's debuffs on players (snared, venom) and a blow's wind-up in progress are still not saved. A body in a
  wind-up comes back stalking.
- Heat outside the lair boxes (smoke rising more than 4 cells above a box) is not saved.
- Unchanged from WS8b: if the GameSession load fails after `DUNG` was staged, the staged (pre-load) state is applied
  at the next mount.

## Frames owed (PC lead, windowed Forward+ 1080p High, valley seed 42 / New Journey)

All frames are in the Hollowbone Barrow: F6 `debug_toggle_dungeon`, or the Sunken Barrow portal.

1. **A lurking spider with no marker.**
   - Setup: walk into the web hollow and stop 4-5 m from the spider clinging belly-up to the ceiling. Press
     lock-on (`lock_on`) with the camera aimed at it.
   - Camera: third person, about 3 m behind and 1.6 m above the hero, pitched up at the spider.
   - Time: any (underground).
   - Must be visible: the spider on the ceiling, and **no lock marker** on it or anywhere on the ceiling. No target
     bar names the spider. If another occupant is in the cone, the marker may sit on that one.
2. **The drop, with the marker on it.**
   - Setup: from frame 1, step to within 3-4 m so it drops. Press lock-on right after it lands.
   - Camera: as frame 1, level.
   - Frame (a): during the 0.4 s before it lets go, the **telegraph ring on the floor under the spider**, with still
     no lock marker on it.
   - Frames: the spider landing beside the hero, then the marker **on the spider's body**, at about chest height on
     the body and not on the ceiling, with its target bar showing. Back off 3 m: the marker follows the body.
3. **Continue mid-fire.**
   - Setup: Flame (staff) on a straw pallet in the goblins' warren, and get the goblins and skeletons to see you.
     About 1-2 s after the straw catches, quick-save, quit to the menu, and Continue.
   - Camera: as WS8b frame 2, about 3 m behind the hero, aimed at the pallet.
   - Frames, back in the barrow:
     - (a) the same pallet still burning (flame cubes over the straw) on the first frames after Continue;
     - (b) +4 s: the fire spreading on, then ash and char;
     - (c) the occupants that were after you still coming at you, with telegraph rings, while a body that never
       saw you still sleeps.
   - Also: quick-load a save from before WS8b inside a running session after a fight. The barrow must be whole
     again (all bodies, full bars, straw unburned).

## PC-lead actions

- Merge: lane files (`dungeon_bestiary.gd`, `dungeon_barrow_save.gd`), two core rows, one SAVES.md row, and one
  line in `living_valley.gd` `_tick_combat_feedback` (the ring rule). No edits to `valley_world.gd` or
  `valley_session.gd`.
- Follow-up gate rerun (after the telegraph change): `test_ws8c_lurk_lock` 6/6, `test_ws8_dungeon_occupants` 11/11
  (`WS8_DIGEST` unchanged), `test_ws8b_species_hooks` 10/10. The rest of the core list was not rerun after this
  change, as asked.
- `release_pkg tests` fails on integration `f82d09c` itself: the smoke script expects 124 input actions, but the
  pytest still looks for `input=122/122`. Update `tools/release_pkg/tests/test_release_pkg.py`.
- The pre-existing stale SAVES.md row `game/tools/visual_audit/ws2_flagon_frames.gd` fails `save_audit --check` on
  the base already. Drop the row, or restore the tool's file write, at the next merge.
- Run `test_ws8b_valley_barrow` (full profile) on Windows after the merge. The barrow state is larger while a fire
  burns, but the valley's Continue path is unchanged.
