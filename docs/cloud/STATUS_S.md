# Cloud S -> lead status (dungeon blueprints, secrets, puzzles)

## Now
Updated 2026-12-22 (session S, first run). Base: `origin/claude/cloud-z-all` @ `80a2a866`; `cloud-z-all` has moved to
`74ed0045`: merging it next, before any READY.

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| 1-2 programmes + blueprints | `claude/cloud-s-blueprints` | `ee221359` | done, not READY (z-all merge pending) | `blueprint_lint` 0 errors over 249 blueprints (13 kinds x 15-21 + 35 shared), B01-B10 pytest 15/15 with planted faults; `test_room_blueprints` 94/94 | nothing to see yet: props are data (SiteFurnish), the builder does not place them (proposal below) |
| 3 play space | same | - | measured, not changed (PC lane) | SAMPLE.md: 5357 of 5432 rooms smaller than their blueprint | names in `data/dungeons/play_space.json`, below |
| 4 secrets | same | - | done | `test_site_secrets` 48/48 (fairness proof, 3 planted faults) | - |
| 5 puzzles | `claude/cloud-s-puzzles` (merged into blueprints) | `27159f09` | done | `test_site_puzzles` 23/23 (13 families, solver, 4 planted faults) | - |
| 6 pacing + sample | `claude/cloud-s-blueprints` | - | done | sampler 200 dungeons 0 faults, 60/60 level-0 walk lint clean (docs/cloud/s/SAMPLE.md) | - |
| live reach | same | - | done (region on only) | `test_s_site_dungeon_reach` 7/7; `test_valley_site_dungeon_mount` 17/17 unchanged | banner lines; clue toasts (REACH.md) |
| 7 interiors | `claude/cloud-s-interiors` | - | running (subagent) | pending | - |

Lint state on `ee221359`: theme_lint 0 T01/T02 at 12970 (baseline), raw_rng_lint 0, l10n_lint --strict 0/0,
input_lint --strict-raw 0, save_audit --check OK, fork_drift fresh. data_tools_ci and overhaul_checks_ci running.
No `chronicle/` change: no DLL rebuild needed.

### Files outside lane S folders (small, function-scoped)
- `game/scenes/valley/valley_site_dungeons.gd`: `banner()` adds `purpose_label`, `story_line`; `nearest_use()` adds
  lane S points (`s|...`); `use_prompt()`, `use_point()` route them; new `use_s_point()`.
- `game/scenes/valley/living_valley.gd`: `_site_use_line()` shows a point's text and a puzzle's strain.
- `game/scenes/valley/valley_session.gd`: `record_site_dungeon_progress()` actions `read_clue`, `solve_puzzle`,
  `skip_puzzle`.
- `game/world/dungeons/site/site_dungeon_save.gd`: optional sets `puzzles_solved`, `puzzles_skipped` (255) and
  `clues_read` (slot), written only when not empty (older saves byte-equal; SAVES.md row updated).
- CI rows: `run_godot_headless_ci.ps1` (4 tests), `data_tools_ci.sh` (gate 24).

### For the PC / lead
- **The region is off by default** (`REALM_REGION=1` only, no menu switch): without it no site dungeon, and none of
  this, is reachable. Lead decision (REACH.md).
- Builder hook proposal: `SiteDungeonBuilder.build_level` may call `SiteFurnish.level(plan, level)` and place each
  room's `props` (pos in level voxels, facing, footprint, height, blocks) with the creative-liberty look; until the
  widened generator lands most rooms get a squeezed blueprint (`fit: under`, blocking props dropped).
- Puzzle verbs other than look and force need a puzzle panel (PC UI lane): the live API is
  `ValleySiteDungeons.use_s_point(slot, id, player_slot, verb)`; `SiteLive.use` returns the verbs.

## Names for the PC dungeons lane (play space, item 3)
Lane S reads the bands from `data/dungeons/play_space.json`: `main_way_w` [3.0, 4.5] m, `main_way_h` 3.0, `door_main_w`
2.0, `side_way_w` 2.2, `fight_clear` 8.0, `boss_clear` 14.0, `room_h_min` 3.0, `boss_h_min` 6.0 (16 voxels a metre).
Lane S does not edit `game/world/dungeons/site/site_layouts.gd`; when the widened generator lands, S takes it and turns
its play-space report into a gate. Please answer in INBOX_S if your names differ.

## Log

### 2026-12-22, later
All 13 kinds' programmes and blueprints (subagents bp1-bp3) merged, puzzles merged; validator made stricter after
the authors' notes (all four size corners, prop id clashes, unknown occupant factions; Python/GDScript parity with a
shared tolerance). Furnish layer, secrets, pacing, sampler and live hooks in. Read INBOX_S night note (creative
liberty): next, a `look` block for the prop vocabulary (form, material, light) for the builder.

### 2026-12-22 02:40 UTC
Started (no earlier STATUS_S). Read the brief and INBOX_S. Branch `claude/cloud-s-blueprints` from `cloud-z-all`.
The 13 kinds live in `data/themes/fantasy/dungeons/kinds.json` (site_kinds.json has 4 origins). Today's site dungeon
rooms are 2.75-6 m across with 1.25 m corridors and 2.25-3 m ceilings, far under the brief's bands: recorded, not
changed here (PC lane). Toolchain bootstrap running. Puzzles and interiors run as parallel subagents in their own
worktrees.
