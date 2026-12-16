# b-review: an independent review of the slice merges (cloud B)

Branch `claude/cloud-b-review`, based on `claude/overhaul-integration` and merged up to `e3e22e2` (this
includes valley-crash). I reviewed `git diff 528b684 e3e22e2` and spent most of the time on `game/`: ws4 clock,
ws5 deeds, ws6 magic, ws7 economy, ws8 dungeon, ws10, world/AI/polish round three, slice-ws1, props, valley-crash.
Before fixing anything, I reproduced each finding headless with a test that failed on the old code. Each finding is
one commit and has its own regression test in the core list (`tools/ci/run_godot_headless_ci.ps1`, block
"b-review regressions").

## Fixed

| # | Where | Evidence (failing before the fix) | Fix commit |
|---|---|---|---|
| F1 | `game/scenes/valley/valley_economy_binding.gd` `_on_loot_dropped` / `_poll_loot` | `ValleyCombatEncounters.build_encounters` sets `_drop_seq = 0`, so after a quick load or a hamlet trip the first bandit drop gets the same id (`loot_rondel_dagger_1`) as one already in `_loot_awarded`. That pickup was never rolled into the ledger. In `test_review_loot_rebuild` the old code awarded 1 drop where it should have awarded 2. | `b28e625` |
| F2 | `game/scenes/valley/living_valley.gd` `_valley_spells` (cast_refused toast) | The toast showed MagicSystem's log reason as is, e.g. "The spell fizzles: too many cells (120 > 50)." or "op paint not available yet (p2)." `test_valley_spell_matter` already shows that reason reaching `cast_refused`. Fix: `ValleySpellCaster.refusal_line(why)`. `test_review_spell_refusal_text` reads every reason from `magic_system.gd`, so a reason added later is checked too. | `38b0b76` |
| F3 | `game/scenes/valley/valley_grounded_props.gd` `build` / `_process` | Travel (and a quick load) rebuilds the same `ValleyWorld` with a new landscape, because each hamlet has its own terrain. `build` returned early for the same world, so the 8 props stayed on the old terrain: up to 0.75 m off the ground after a trip to hamlet 1, and their re-hosted mechanics opened from the old spots. The props now record the landscape they were placed on and are placed again when it changes. Test: `test_review_props_travel`. | `9ae44bf` |
| F4 | `game/scenes/valley/living_valley.gd` `_rebuild_world_for_hamlet`, new `_drop_valley_spells` | After a trip, `ValleySpellCaster` still held the old player body: its focus getter returned `Vector3.ZERO`, so matter near the player stopped stepping. Its fire crew held freed residents, its plan sites were the old hamlet's, and a cottage it had lit kept burning after a load. The rebuild now drops the caster and frees its views under the world; the next use builds a new one, and each slot keeps its chosen spell. Test: `test_review_spells_rebuild` (3 of 8 checks failed before the fix). | `70694a7` |
| F5 | `game/crafting/loot_roller.gd` `_heirloom_weapon` / altar item, `game/crafting/item_model.gd` `create_loot_unique` | The Inventory page's PROVENANCE line read "Recovered from the Hollowbone Barrow (31 yrs old; original owner=8814)" and "Recovered Victim Belongings (owner_of_record=8814)". The code is older than this review range, but WS7/WS8 now put that loot in the valley ledger, so players see it. It is now prose. `WS8_DIGEST` and the 43/43 crafting gates are unchanged. Test: `test_review_loot_provenance_text`. | `756130d` |
| F6 | `game/ui/screens/hub_page.gd` `empty_state` / new `_settle_empty` (lead INBOX_B 08:30) | Each empty state deferred a settle lambda that captured 8 of its nodes. A refresh followed by the page being freed in the same frame ran that lambda on freed captures: 16 "Lambda capture at index N was freed" errors from the Companions page's 2 empty states, the same 16 ws5c counted in the live valley. The settle now holds the box by WeakRef and finds its parts by name. In `test_review_empty_state_refresh` the old code logged 16 of these errors; it now logs 0. `test_hub_empty_states` passes 36/36. | see git log ("Review F6") |

Shared-file edits:
- `living_valley.gd`: one line in `_rebuild_world_for_hamlet`, new `_drop_valley_spells()`, two lines in
  `_valley_spells()`, one new var `_spells_selection`, and the one cast_refused toast line.
- `valley_spell_caster.gd`: new static `refusal_line()`.
- `valley_economy_binding.gd`: `_on_loot_dropped`.
- `valley_grounded_props.gd`: `build`, `_process`, new var `_landscape_id`.
- `hub_page.gd`: `empty_state` (the settle moved into the static `_settle_empty`).
- `run_godot_headless_ci.ps1`: 6 core rows.
- No changes to `valley_world.gd` or `launcher.gd`.

## Not fixed (and why)

- **Combat hits do not say which slot struck** (`valley_combat_encounters.gd` `_apply_damage_to_target`: the
  `combat_hit` payload has no `attacker_slot`). Because of that, `ValleyEconomyBinding._on_combat_hit` and
  `ValleyDeedsPresenter.on_combat_hit` credit the host's `local_slot`. I could not reproduce a misattribution: today
  only the local slot swings, and projectiles carry no slot at all. Worth adding when a second local slot can fight.
- **`ValleySpellCaster` builds a matter site on a worker** while the main thread steps other sites against the same
  `MatterRegistry`. The code's own comment says "the registry is written while a site is built". I did not
  reproduce this, and ws6b (MatterWatch / perf) is working on it now.
- **CrowdRigFactory warm-up** fills `CultureDress._cache` only for the people cultures. `get_culture()` with a
  non-people id writes `_cache` from the worker. Every caller I traced passes people cultures, so I could not
  reproduce it.
- **LivingClock `_pending_minutes` is not saved.** On Continue, `bind_rig(sync_hour)` moves the sky back to the
  Chronicle's hour, which can be up to 59 game minutes earlier. This follows from WS4's hourly step design, and
  fixing it would touch the save schema that the valley cold load lane owns.
- **Valley deeds and Belorgard's people (`ValleyDeeds` store) are not saved.** ws5b ("saving people") is on this now.
- **Barrow occupants respawn on reload.** This is known and listed in `docs/slice/ws8-dungeon/README.md`.
- **Developer text that predates the range**:
  - the quick-load toast "Loaded (.rlmsav v%d, hash %s)" and "Load failed: <raw error>" (`action_quick_load`)
  - "Claimed %s (%s) into Slot %d"
  - "Travelled to %s (<biome id>)"
  - the dungeon's "Delver Slot 0" actor names

  The task scope is the merges since 528b684, so I left these alone. A small UI-text pass could do all of them.
- `voxel_craft_job.gd:139` signal 11 is cloud A's lane. I hit it once before merging e3e22e2 and none since.
- **Merges e3e22e2..5091478** (ws5b, WS2 Flagon door, WS9 round one): I only had time for a light pass. It found
  one latent case. `FlagonDoor.entry()` caches its `minimal_entry` fallback and keeps that cache across a hamlet
  trip, but the fallback is only used when the world gives no `tavern_entry`, and integration's world does give
  one. My edits do not conflict with these merges: the only file we both touch is `living_valley.gd`, in separate
  hunks.
- Checked with no finding: wall-clock and RNG use in the new sim code (every `Time.get_ticks_*` call measures
  performance only; RNG is RealmRng or seeded), signal connects (all guarded by `is_connected` or one-shot), the
  telegraph `body` refs (stale entries are skipped before any cast), and the soundscape prewarm worker (pure PCM,
  installed on the main thread). In the valley-crash merge, the locks cover `M4BiomeData.profile` and the cottage
  data cache, and the job waits for its workers in PREDELETE.

## Gates

- Input lint `--strict-raw` (`--data data/input/actions.json --scan game`): 0 raw-key matches in 736 files.
  Without `--data/--scan` the tool scans 0 files and still reports clean. The CI rows pass the arguments, so this
  only matters when it is run by hand.
- `raw_rng_lint.py check`: 0/0.
- `data_tools_ci.sh`: 55/55.
- `overhaul_checks_ci.sh`: OK. The gates are report-only; 2 PASS and 4 NEEDS_PC.
- Core list (`run_godot_headless_ci.sh`): see the lane's final report to the lead.

## Frames owed

None. Every fix is logic covered by a headless test. If the PC lead wants to see F3/F4: walk to hamlet 1 from the
Belorgard spawn (`_travel_to_hamlet(1)`), stand at the sparring ring, and cast Flame at the nearest cottage.
