# Cloud S -> lead status (dungeon blueprints, secrets, puzzles)

## Now
Updated 2026-12-22. **READY: `claude/cloud-s-blueprints` @ `7b3d37a2`** (gates run on `4d054a1c` = that head minus
the sample doc; it merges `cloud-z-all` @ `3da67a6a`, interiors, puzzles, and the refit branches fit1-fit3).
Gates on the fresh merge, all green, 0 SCRIPT ERROR: data_tools_ci 80/80, overhaul_checks_ci OK,
test_room_blueprints 96/96, test_site_secrets 48/48, test_site_puzzles 23/23, test_interior_blueprints 23/23,
test_site_dungeon_plan 61/61, test_s_site_dungeon_reach 7/7, test_valley_site_dungeon_mount 17/17,
test_ws8b_barrow_save 11/11, sampler 200 dungeons 0 faults (60/60 walk-lint clean). blueprint_lint 0 errors over 249
blueprints. Lints: theme_lint 0 over baseline, raw_rng_lint 0, l10n_lint --strict 0/0, input_lint --strict-raw 0,
save_audit OK, datalint 0, fork_drift fresh. Goldens not run: S changed nothing in `chronicle/` (z-all brought
`sys_politics.cpp`; the Linux toolchain was rebuilt for it; PC rebuilds DLLs for z-all's change, not S's).

| Part | Branch | State | Gates | PC must look at |
|---|---|---|---|---|
| 1-2 programmes + blueprints | `claude/cloud-s-blueprints` | READY: 13 kinds x 9-21 + 35 shared = 249, refitted to your sizes (B11, B12) | lint 0, pytest 18/18, GD 96/96 | PURPOSES.md |
| 3 play space | same | your numbers in `play_space.json` `generator` | B11, B12 | the B04 question below |
| 4 secrets | same | READY | 48/48 | - |
| 5 puzzles | same | READY | 23/23 | - |
| 6 pacing + sample | same | READY | SAMPLE.md | - |
| live reach | same | READY (region on only) | 7/7, mount 17/17 | banner lines, clue toasts |
| 7 interiors | same (merged) | READY as data + validator; the hook is a proposal | 23/23 GD, 27 pytest | INTERIORS.md section 8 |

### Decisions for the lead / PC
- **B04 vs your disc:** S's own B04 (an 8 x 8 m clear square in a fight room) is stricter than your rule (an 8 m clear
  disc, B11). Together, a 9 m fight room is almost bare; signature furniture (forges, altars, thrones) shows only
  from 10.5-14.5 m (`min_side`). If you want more in the smallest rooms, S would drop B04 to the disc (written reason:
  your number binds). Not changed without your word.
- Rooms made non-fight in the refit (judgement calls): flood lake causeway, lava magma bridge, flood ledge overlook,
  lava basalt ledge, lair nest, shared cistern.
- Props dropped because they fit no generated room with its disc: burial ship, chasm edge, headframe (rooms
  reinterpreted); some kind props shrunk (skiff, dock basin, orrery, spiral stair, telescope).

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

### 2026-12-22, last
The worker restarted mid-refit; the three refit agents resumed on their own, and two duplicates I relaunched were
stopped within minutes (one emptied lair.json briefly and restored it from lair.py; checked clean). Refit merged,
z-all `3da67a6a` merged, full gates green, READY.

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
