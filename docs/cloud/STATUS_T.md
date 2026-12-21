# STATUS T (cloud lead T: green test list, settings obeyed, second theme, modding kit)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 1. Headless CI list | `claude/cloud-t-ci` | `ac33abe8` | IN PROGRESS: full profile running (68/210 done); 5 reds so far, all fixed on the branch (causes below) | data_tools 72/72 (2 new gates), overhaul 69/69, chronicle_ci all portable PASS + new (5c) standalone runners, theme_lint 0/0 @13067, l10n --strict 0/0 | `game/ui/models/civic_cards_model.gd` `directive_cards()` (PC lane, one function) |
| 2. Settings obeyed | `claude/cloud-t-config` | `8b038bdf` | IN PROGRESS (subagent) | - | - |
| 3. B5 second theme | `claude/cloud-t-theme` | `45b74b7d` | IN PROGRESS (subagent) | - | - |
| 4. B8 modding kit | `claude/cloud-t-modkit` | `bd2fc243` | DONE on branch, not yet READY (needs fresh merge + full gates) | e2e `test_modkit_pack_e2e` 33/33, mod_lint pytest 176, data_tools 71/71, lints 0 | PC lanes touched (one function each): `settlement_planner.gd`, `schema_config.gd` `_to_chronicle_json_value`, `valley_spell_hud.gd` `selected_name`. Photograph: `docs/cloud/t/REACH_MODS.md` section 6 (llvmpipe / NOT GPU-verified). Pack biome/building reach the ground only with `REALM_REGION=1`. |
| 5. B9 parts | - | - | QUEUED | - | - |
## Log

- **2026-12-21 ~21:00 UTC:** T started fresh (no earlier STATUS_T). Base `origin/claude/trial-stage3` `c416fbbc` per INBOX_T. Bootstrapping `tools/ci/cloud_linux_toolchain.sh`.
- **2026-12-21 ~22:45 UTC:** Linux toolchain OK (13 min cold). Part 1 findings, all fixed on `claude/cloud-t-ci`:
  - `chronicle/tests/world_sites.sh` was an EMPTY tracked file since 44465a7c (2026-12-18): it ran nothing and exited 0. Restored (18/18, classic + v2 pass on Linux, so the "10 v2 failures" in PC_HANDOFF are not on this line). New `tools/ci/chronicle_standalone.sh` (chronicle_ci section 5c) runs battle, cadence, world_sites and fails a missing/empty runner; new `tools/ci/test_list_guard` (every listed Godot suite exists, is non-empty, can quit; unique names); both with planted faults.
  - REAL GAME BUG: every in-scene midnight skipped a whole Chronicle day, and a 3-day deed/journey took 6, whenever an M13 slot is joined: `ValleySession.advance_world_days` passed the Chronicle to `M13Session.advance_ticks`, which ran it again. Fixed (`valley_session.gd`, one line); `test_living_clock_valley` V3 green; new `test_world_days_follow` with a planted fault.
  - C21's war decree cards showed `[missing:directive.kind.declare_war:<id>]` (3 suites red). Fixed with parametrised keys.
  - `test_combat_sys` pinned pre-2026-12-17 combat numbers (red since the combat-feel rounds retuned profiles.json); now reads them from data, every rule kept, 123/123.
- **2026-12-21 ~22:45 UTC:** Part 4 (modkit) done by a subagent: example pack `tools/mod_lint/examples/heathland_kit` adds biome, culture, building, quest (errand), item, spell with no code; e2e 33/33. Left: pack cultures never found Chronicle settlements (C++ knob validation), errands only "bring a market good".
