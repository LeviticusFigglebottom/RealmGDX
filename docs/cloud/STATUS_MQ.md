# STATUS MQ (cloud lead MQ: the story engine and the major quest lines)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 0 reach audit | `claude/cloud-mq-reach` | - | in progress | - | `docs/cloud/mq/REACH.md` (when pushed) |
| 1 frame (story engine) | `claude/cloud-mq-frame` | `18c8aa72` (base only) | in progress | - | - |
| 2 seven lines | - | - | not started | - | - |

## Log

- **2026-12-22 ~07:30 UTC:** Session start (scheduled run, no earlier STATUS_MQ). Base `origin/claude/cloud-u-all`
  (`f97d0ee9`) + `claude/cloud-z-all` (`fb72922f`) + `claude/overhaul-integration` (`ae62fb98`), clean merges, on
  `claude/cloud-mq-frame` (`18c8aa72`). Linux toolchain bootstrap running. Reach audit started in a parallel worktree.
  Plan: the engine is a pure deterministic model (like Y's `VillainRoll`) cast from a Chronicle snapshot, lines as
  data, a `ValleyLife` provider "stories" that puts the cast where the player meets them, one save chunk.
