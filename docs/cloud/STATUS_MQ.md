# STATUS MQ (cloud lead MQ: the story engine and the major quest lines)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 0 reach audit | `claude/cloud-mq-reach` | `567ad7e0` | done (copied into frame) | - | `docs/cloud/mq/REACH.md` |
| 1 frame (story engine) | `claude/cloud-mq-frame` | `126841c8` | in progress | `test_story_lines` 12/13 (SL2 waits for the other six lines), `test_story_engine` 14/15 (SE2b needs a second line) | `docs/cloud/mq/STORIES.md`; shared edits: `valley_session.gd` (2 lines), `valley_life.gd` (1), `valley_deeds.gd` (4), `town_pressure.gd` (4) |
| 2 seven lines | `claude/cloud-mq-frame` (past), `claude/cloud-mq-lines-a` (war, crown), `-b` (below, faith), `-c` (guilds, wild) | - | past done; six being written in parallel | validator | - |

## Log

- **2026-12-22 ~07:30 UTC:** Session start (scheduled run, no earlier STATUS_MQ). Base `origin/claude/cloud-u-all`
  (`f97d0ee9`) + `claude/cloud-z-all` (`fb72922f`) + `claude/overhaul-integration` (`ae62fb98`), clean merges, on
  `claude/cloud-mq-frame` (`18c8aa72`). Linux toolchain bootstrap running. Reach audit started in a parallel worktree.
  Plan: the engine is a pure deterministic model (like Y's `VillainRoll`) cast from a Chronicle snapshot, lines as
  data, a `ValleyLife` provider "stories" that puts the cast where the player meets them, one save chunk.
- **2026-12-22 ~09:00 UTC:** Frame pushed (`126841c8`): `StoryEngine` (pure model: leads one at a time, stages,
  waits, clocks that move on without you, checks, fights, the world's answer to cast deaths / town fallen / war /
  peace / ruler changed, recast by rule or an orphan ending, endings that mark the world, mood and price terms,
  songs; LAIR mixed save), `StoryCast` (30 person rules and 11 place rules over the live Chronicle, figures as the
  fallback so every preset casts), `ValleyStories` (ValleyLife provider: anchors, HUD prompt, card, journal quest
  `story:<line>`, effects on purse, deeds, a real death, trait nudges, bounty, rumours, notices, proclamations, pins,
  R's plot desk, a real fighter). Line validator with 9 planted faults. "Your own past" line (10 stages, 6 endings,
  casts the creator's tie). No `chronicle/` change.
