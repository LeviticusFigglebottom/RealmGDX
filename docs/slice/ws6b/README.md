# WS6b: follow-ups to WS6 magic (hand-over to cloud B)

Branch `claude/cloud-ws6b` (from integration `633f181`). **Status: WIP, handed to cloud B** on the cloud lead's
stop order. All five items have code and a headless test. The full core list was **not** run. The four new tests and
the three ws6 tests were each run alone and pass (numbers below). Every edit to a shared file is listed.

## Per item

| # | Item | State | What's left |
|---|---|---|---|
| 1 | Deed sink wire-up | **Done.** `LivingValley._bind_spells_ws6b` sets `sp.deed_sink = _deeds_presenter().on_matter_deed`. The granary is now a MatterSim site: `SITE_TYPES += "granary"`, and `ValleyMatterSite._build_m4` uses `VoxelCraft.grow_structure("granary", 13)`, the same builder the town draws. `ValleySpellCaster._on_deed` sends one Arson per player per building to the sink. When the sink's record carries a Chronicle deed (ws5 `burn_granary`), the caster does not submit its own `DEED_BURN_BUILDING`. | Nothing. The new checks in `test_valley_deeds_live` have not been run yet. |
| 2 | Perf: degrade ladder, worker stepping, MatterWatch bug | **Done; measured headless.** Async stepping: MatterSim plus the chunk meshes run on a WorkerThreadPool task, double-buffered. The main thread does `_pre_step` (focus, ladder knobs, `MagicSystem.tick`) and `_post_step` (bodies, watch, fire, crew, mesh queue) in the same order as sync. Ladder: `budgets.json` `site_ladder` with rungs full / ease / strain / overload, read by `ValleyMatterLadder`. It sets step_hz, focus_scale, `MagicSystem.radius_scale`, mesh budget, swaps per frame, far-site LOD, and refuses ignition at overload. `ValleyMatterView` swaps in the worker-built meshes. MatterWatch: a fire's `pos` now follows its strongest spot. | Optional: the main-thread max spike (40 ms) is not gated. Its likely source is the post-step `MatterWatch` footprint `count_box` (GDScript loop) or a burst of mesh swaps. The per-frame log in the test separates join frames from other frames, so it can be traced there. |
| 3 | Double draw | **Done with a fallback; merge point open.** `ValleySiteDraw` (a child of the caster) hides the building on `site_added` and restores it on `site_removed`. If ws5b's `res://world/grammar/craft_cell_patch.gd` exists and the overworld has `dress`, it calls `CraftCellPatch.hide_site(ow, id, hide, true)`. Otherwise it cuts the triangles inside the building's box out of `Craft_%02d` and `CraftGlow_all` on a worker, and restores the original mesh afterwards. | ws5b had not pushed `CraftCellPatch` (it was only in their worktree, uncommitted). **Merge point:** once ws5b lands, the same calls use it with no code change. The fallback reads the chunk arrays back once on the main thread (a one-off hitch on the PC that has not been measured). |
| 4 | Spell HUD | **Done.** `game/ui/valley_spell_hud.gd` (`ValleySpellHud`). Per slot; shows the selected substance marked with a diamond; the keys come from `InputBinder.get_effective_binding` or the InputMap; upright; worst contrast 7.65:1; shown only with the staff in hand. `mount_on(orchestrator)`: placed in `hud_root` bottom right (offset -40, -178, above the weapon strip) and `register_hud_prompt`. Mounted by `LivingValley._mount_spell_hud`. | The overlap with the weapon strip and the safe zone needs the PC runtime probe. |
| 5 | cast_touch key | **Done.** `cast_touch` moves from `KEY_H` to `KEY_CAPSLOCK` (no letter or digit key was free). No action was added (still 124). Valley `_unhandled_input` has a `cast_touch` branch calling `action_cast_spell_touch()` (reach 1.5 m). HOW_TO_PLAY.txt (MAGIC paragraph and key table), `test_release_pkg` GUIDE_KEY_LINES, docs/INPUT.md and the inn F1 help line are updated. | None. Note: the inn help already said 4/5/6 for spells before this lane; actions.json has 5/6/7. That is not fixed. |

## Measurements (headless, this shared 4-core box)

`test_valley_matter_perf`, full cottage fire, async plus visuals plus the ladder, 60 fps paced frames:
- 7535 frames, 1501 matter steps (50 s of fire), burning peak 59,435 cells, 16 % of the house lost.
- **Main-thread matter cost per frame, after: median 0.055 ms, p95 0.685 ms, max 40.4 ms.** This run covered only the last 3600 frames (the caster's rolling window). The test now keeps every frame of the fire; it has not been rerun since that change.
- **Before** (what the main thread paid stepping in place, which is now the worker's step plus the post-step): median 68.9 ms, p95 177.7 ms, max 264.8 ms. The ws6 README gave median 29-34 and p95 41-49 at 13 s.
- The ladder moved to ease at 2 s, strain at 3 s and overload at 47 s. (The p95 printed in that log was 0 because of a bug; it is fixed in the WIP commit.)
- Determinism: the same 420-step schedule gives an identical SHA-256 of the voxels sync vs async (`48941a58…`).
- The test_valley_spell_matter fire window (sync path) is now 13 ms median at 13 s, on a quieter box.

## Tests (new ones are registered in `run_godot_headless_ci.ps1` after `test_valley_fire_crew`)

| Test | State |
|---|---|
| `test_valley_matter_perf` (ladder, sync = async hash, full-fire main p95 <= 4 ms, MatterWatch moves a fire, overload fizzle, ease radius x0.8) | PASS 12/12 (before the all-frames stats edit, which has not been rerun) |
| `test_valley_spell_granary` (granary arson via ws5, structure state burned, exactly one Chronicle burn deed) | PASS 11/11 |
| `test_valley_site_draw` (one drawable owns the cottage while live, and again after restore) | PASS 7/7, exit 0 |
| `test_valley_spell_hud` (mount, select, per slot, keys from the bindings and rebind, upright, contrast, modal hide, staff gate) | PASS 13/13 |
| ws6 `test_valley_spell_matter` / `_deed` / `fire_crew` | PASS 24/24, 10/10, 5/5 (crew 356 vs 442 cells after the MatterWatch fix) |
| `test_valley_deeds_live` (ws5's test): two ws6b checks added (sink bound to the presenter; HUD on the orchestrator) | **not run** |
| `data_tools_ci` | 54/55: only the FORK_DRIFT staleness check fails (expected; not committed) |
| `overhaul_checks_ci` | exit 0; ui_layout static 0 findings (60 files); road_vignettes FAIL was already there |
| input_lint `--strict-raw` / shortcut_clash_lint / release_pkg guide tests | clean / 0 / 2 passed |
| core list | **not run** (stop order) |

## Shared-file edits (by function)

- `game/scenes/valley/living_valley.gd`:
  - `_valley_spells`: `async_step = true` and a call to `_bind_spells_ws6b`.
  - New: `_bind_spells_ws6b`, `var spell_hud`, `_mount_spell_hud`, `action_cast_spell_touch`.
  - `_mount_hud_and_pause`: one line, `_mount_spell_hud(_spells)`.
  - `_unhandled_input`: a `cast_touch` branch.
- `game/matter/matter_watch.gd` `_scan_fires`: a fire's position follows its strongest spot. The file is CRLF and the endings are kept.
- `game/magic/magic_system.gd`: `var radius_scale`, used in `_impact` for the paint and add_heat radius (CRLF).
- `game/scenes/inn/inn_hud.gd` `HELP`: H changed to Caps Lock.
- `data/input/actions.json` (cast_touch key and docs), `data/magic/budgets.json` (new `site_ladder`), `docs/INPUT.md`, `tools/release_pkg/HOW_TO_PLAY.txt`, `tools/release_pkg/tests/test_release_pkg.py`, `tools/ci/run_godot_headless_ci.ps1` (4 rows), `game/scenes/valley/tests/test_valley_deeds_live.gd` (2 checks added).
- WS6 lane files: `valley_spell_caster.gd` (async, ladder, deed routing, `dispose` on remove), `valley_matter_site.gd` (M4 build, `dispose()`).
- Not edited: `game/core/input_binder.gd`. `_HUMAN_LABELS` is changed on overhaul-polish, so the HUD names keys with `OS.get_keycode_string`.

## Decisions (one line each)
- Caps Lock for cast_touch: every letter and digit key already has a world default; Caps Lock is the only free key under the left hand.
- The first burn of a building by a player reaches ws5 as Arson, even when MatterWatch saw the damage before a witness saw the fire, so the granary deed cannot be missed or sent twice.
- With the ladder, a slow machine makes the fire burn more slowly, never differently; for the same step schedule, async gives the same result as sync.
- **Found and fixed:** closures in a site (the deed sink, body getters) held the site in a reference cycle. A caster in the tree with a site crashed the process at exit ("corrupted double-linked list"; reproduced on the base code). `ValleyMatterSite.dispose()` is called in `remove_site` and on the caster's predelete.

## Frames owed (PC)
1. Spell HUD: valley, staff in hand (weapon slot 4), 18:30. Bottom right above the weapon strip: "◆ Flame  Tide  Storm" and "G  Cast a bolt  CapsLock  Touch". Press 6: Tide is marked. Also run the ui_layout runtime probe.
2. Fire with the ladder active: the ws6 F2 camera at cottage_nw (TP at (-19, h+1.7, 10.3) looking at the door). Flame at the door; frames at +12 s, +30 s and +50 s. **The static town cottage must not show through the burnt walls** (ValleySiteDraw). At overload, the toast "The air is thick with fire…" appears and a new Flame fizzles.
3. Perf during a cast: the same shot with the perf overlay; `ValleySpellCaster.perf_report(0, "main")` and `"worker"` at +1, +3, +15 and +30 s, and the hitch when the site attaches or hides (the mesh-cut readback if ws5b is not merged).
