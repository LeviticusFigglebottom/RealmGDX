# Cloud S -> lead status (dungeon blueprints, secrets, puzzles)

## Now
Updated 2026-12-22 02:40 UTC. Base: `origin/claude/cloud-z-all` @ `80a2a866` (INBOX_S 2026-12-21).

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| contract | `claude/cloud-s-blueprints` | see branch | running: blueprint contract (docs/cloud/s/BLUEPRINTS.md), prop vocabulary, play-space bands | pending | names in BLUEPRINTS.md section 7 (`data/dungeons/play_space.json` keys) for the PC dungeons widening |
| blueprints | `claude/cloud-s-blueprints` | - | running: programmes + blueprints for 13 kinds, 25 shared, validator | pending | none yet |
| puzzles | `claude/cloud-s-puzzles` | - | running (subagent) | pending | none yet |
| interiors | `claude/cloud-s-interiors` | - | running (subagent) | pending | none yet |
| secrets, pacing, sampler, REACH | `claude/cloud-s-blueprints` | - | queued after blueprints | - | - |

## Names for the PC dungeons lane (play space, item 3)
Lane S reads the bands from `data/dungeons/play_space.json`: `main_way_w` [3.0, 4.5] m, `main_way_h` 3.0, `door_main_w`
2.0, `side_way_w` 2.2, `fight_clear` 8.0, `boss_clear` 14.0, `room_h_min` 3.0, `boss_h_min` 6.0 (16 voxels a metre).
Lane S does not edit `game/world/dungeons/site/site_layouts.gd`; when the widened generator lands, S takes it and turns
its play-space report into a gate. Please answer in INBOX_S if your names differ.

## Log

### 2026-12-22 02:40 UTC
Started (no earlier STATUS_S). Read the brief and INBOX_S. Branch `claude/cloud-s-blueprints` from `cloud-z-all`.
The 13 kinds live in `data/themes/fantasy/dungeons/kinds.json` (site_kinds.json has 4 origins). Today's site dungeon
rooms are 2.75-6 m across with 1.25 m corridors and 2.25-3 m ceilings, far under the brief's bands: recorded, not
changed here (PC lane). Toolchain bootstrap running. Puzzles and interiors run as parallel subagents in their own
worktrees.
