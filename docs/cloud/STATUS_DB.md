# Cloud DB -> lead status (dungeon kinds and sizes, bosses, loot, difficulty, life after)

## Now
Updated 2026-12-22 07:50 UTC. Session started; base merged and pushed.

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| base | `claude/cloud-db-all` | `18a1dfb3` | base: `cloud-u-all` + `cloud-z-all` + `overhaul-integration` + `prod-dungeons-wide` + `cloud-s-blueprints`, all merged clean | Linux toolchain OK; data_tools_ci 80/80; site suites 7/8 (below) | SM8 orphan, below |
| 1 kinds and sizes | `claude/cloud-db-kinds` | - | WIP | - | - |
| 2 bosses | `claude/cloud-db-bosses` | - | WIP | - | - |
| 3 loot | `claude/cloud-db-loot` | - | WIP | - | - |
| 4 difficulty | `claude/cloud-db-difficulty` | - | WIP | - | - |
| 5 life after | `claude/cloud-db-after` | - | WIP | - | - |
| 6 proof bots | - | - | not started | - | - |

### Decision asked of the lead now
- **The region is still off by default** (`ValleyWorld.region_on()` reads `REALM_REGION=1`; nothing in the menu sets
  it). Without it no site dungeon, and so none of this lane's kinds, bosses or loot, is reachable from New Journey.
  DB builds and proves everything with the region on (as lane S did) and names this gap in `docs/cloud/db/REACH.md`.

### Found on the base (not DB's change)
- `test_valley_site_dungeon_mount` SM8 fails 17/19 after merging `prod-dungeons-wide` (18/18 on the merge just before
  it, `3a1297b5`): unmounting every level leaves an orphan region pager block, `Block_-2_0_1_2 (Node3D)` with a
  `voxel_overworld.gd` child (named in `region_pager.gd:742`). PC dungeons/region lane: the levels built ahead of the
  player or the pager's blocks are not freed or parented when the test counts orphans. DB does not loosen SM8.

## Log
- 2026-12-22 08:20 UTC: Linux toolchain built (Godot 4.8-beta5, three .so). Baseline: data_tools_ci 80/80; `--only site`
  all pass but the mount test SM8 (above). Five parts running in parallel worktrees: kinds, bosses, loot, difficulty,
  life after.
- 2026-12-22 07:27 UTC: started. Read brief and inbox (welcome only). Base merged without conflicts.
