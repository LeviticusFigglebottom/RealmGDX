# Cloud DB -> lead status (dungeon kinds and sizes, bosses, loot, difficulty, life after)

## Now
Updated 2026-12-22 07:50 UTC. Session started; base merged and pushed.

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| base | `claude/cloud-db-kinds` | `18a1dfb3` | base: `cloud-u-all` + `cloud-z-all` + `overhaul-integration` + `prod-dungeons-wide` + `cloud-s-blueprints`, all merged clean | toolchain building | - |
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

## Log
- 2026-12-22 07:27 UTC: started. Read brief and inbox (welcome only). Base merged without conflicts.
