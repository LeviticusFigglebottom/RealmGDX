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
| 5 life after | `claude/cloud-db-after` (merged into `claude/cloud-db-all`) | `2bbac420` | done, not READY until the fresh-merge gates | test_db_site_after 36/36, test_db_after_reach 21/21, live_backend 8/8; datalint, save_audit, theme_lint, raw_rng, l10n strict, input strict, config_reach, fork_drift all clean | `docs/cloud/db/AFTER.md` photo list: a guarded mouth (brazier, guard), a resettled mine (lamps, cart), spoil heaps at a looted barrow, cold mist at a haunted crypt |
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
- 2026-12-22 08:55 UTC: part 5 (life after) done: `SiteAfter` state machine (re-settled, guarded, looted, haunted,
  retaken, reinforced; at most 2 changes a day, 3 hostile, 4 per site, cool-downs), new occupant plans, mouth prompt,
  banner and bounded town talk (`resident_talk.gd _show` hook). Edits outside DB folders: `site_dungeon_save.gd`
  (after field), `valley_session.gd` (progress, days, roster), `valley_site_dungeons.gd` (roster, prefetch, banner),
  `living_valley.gd` (`interact_prompt`, `site_dungeon_room_tick`), `game/dialogue/resident_talk.gd` (`_show`).
  Open: a re-cleared site pays the clear bounty again (DB will gate it at integration); mouth prompt names the POI,
  banner names the plan title (two names for one place, predates DB).
- 2026-12-22 08:20 UTC: Linux toolchain built (Godot 4.8-beta5, three .so). Baseline: data_tools_ci 80/80; `--only site`
  all pass but the mount test SM8 (above). Five parts running in parallel worktrees: kinds, bosses, loot, difficulty,
  life after.
- 2026-12-22 07:27 UTC: started. Read brief and inbox (welcome only). Base merged without conflicts.
