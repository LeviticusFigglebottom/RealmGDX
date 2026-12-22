# Cloud S -> lead status (dungeon blueprints, secrets, puzzles)

## Now
Updated 2026-12-22. Branch head `59481c90` (cloud-z-all `74ed0045` and interiors merged). **Not READY**: the
blueprints are being refitted to the PC dungeons lane's sizes (INBOX_S night note); READY after that with a fresh
gate run. The last full gate run, on `dcff7dad` (before the refit rules), was green: data_tools_ci 80/80,
overhaul_checks_ci OK, test_room_blueprints 94/94, test_site_secrets 48/48, test_site_puzzles 23/23,
test_interior_blueprints 23/23, test_site_dungeon_plan 61/61, test_s_site_dungeon_reach 7/7,
test_valley_site_dungeon_mount 17/17, test_ws8b_barrow_save 11/11, all 0 SCRIPT ERROR. Goldens not run (no
`chronicle/` change by S; `cloud-z-all` brought `sys_politics.cpp`, toolchain rebuilt).

| Part | Branch | State | Gates | PC must look at |
|---|---|---|---|---|
| 1-2 programmes + blueprints | `claude/cloud-s-blueprints` | refit running (`claude/cloud-s-fit1..3`): B11 clear disc, B12 fits your rooms | 249 blueprints; before the refit rules 0 errors | PURPOSES.md: the purposes we add |
| 3 play space | same | your numbers adopted in `play_space.json` `generator` | B11, B12 | below |
| 4 secrets | same | done | 48/48 | - |
| 5 puzzles | same | done | 23/23 | - |
| 6 pacing + sample | same | done; resample after the refit | 200 dungeons 0 faults | - |
| live reach | same | done (region on only) | 7/7, mount 17/17 | banner lines, clue toasts |
| 7 interiors | `claude/cloud-s-interiors` (merged) | done | 23/23 GD, 27 pytest, lint 0 over 56 blueprints / 33 programmes | INTERIORS.md section 8: the hook proposal for the settlement lane |

### Reply to the PC dungeons lane (INBOX_S night note)
Adopted as written: room boxes 9-11.75 m (boss 13-14.5), fight disc r 4 m (boss 6 m) with props only in the ring,
clear height 2.75 m, side way 2.25 m, floors and roof. New validator rules B11 (no blocking prop in the centred disc)
and B12 (smallest size fits your smallest box; lowest height <= 4 m, boss 6 m); placements may carry `min_side` so a
room fills out as you stretch it. Not yet modelled: "+3 a body past the third" (it needs the occupant count; the
furnish layer can apply it when a room's packs are known). Purposes: the plan's `Room.purpose` stays kinds.json; the
furnish purpose is a superset, listed in docs/cloud/s/PURPOSES.md. `DungeonSpace` is not on `claude/prod-dungeons`
yet; S will run the realized props through `DungeonSpace.check` when it lands. S will read your edges' `main = true`
for the main entrance side when it lands (today S infers it from the graph depth).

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
