# STATUS SK (cloud lead SK: skill trees in the shape of Bannerlord)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 0 engine, data rules, bridge, lint | `claude/cloud-sk-trees` | `0f49ea60` | IN PROGRESS | `test_sk_book` 9/10 (BK1 waits for all twenty skills); `skill_trees_lint` tests 14/15 (real data waits) | `docs/cloud/sk/DESIGN.md` |
| 1 might: blade, heavy, polearm | `claude/cloud-sk-might` | - | IN PROGRESS | - | - |
| 2 finesse: short, ranged, riding | `claude/cloud-sk-finesse` | - | IN PROGRESS | - | - |
| 3 grit: unarmed, athletics, smithing | `claude/cloud-sk-grit` | - | IN PROGRESS | - | - |
| 4 wits: roguery, scouting, tactics, engineering | `claude/cloud-sk-wits` | - | IN PROGRESS | - | - |
| 5 presence: charm, leadership, trade | `claude/cloud-sk-presence` | - | IN PROGRESS | - | - |
| 6 lore: medicine, stewardship, elements, mysteries | `claude/cloud-sk-lore` | - | IN PROGRESS | - | - |
| 7 screen model, teachers, books, unpicking, paths | `claude/cloud-sk-trees` | - | NEXT | - | - |
| 8 seven bots, 30 days, curves | - | - | NEXT | - | - |

Headless Linux only: nothing here is GPU-verified.

## Log

### 2026-12-22
- 07:30 UTC: session started. Brief and INBOX read; no earlier STATUS_SK. Branch `claude/cloud-sk-trees` from
  `origin/claude/cloud-u-all` @ `f97d0ee9`. Linux toolchain bootstrap running. Mapping the live hooks for every skill
  (combat, riding, athletics, craft, trade, war band, law, talk, property, healing, discovery, building, magic).
- 08:40 UTC: toolchain built (Godot 4.8-beta5 + three Linux .so). Engine `SkillBook` (game/progression/skill_book.gd):
  six attributes over twenty skills, levels 0-300, learning limit `25 + 20 x attribute + 30 x focus`, a tier every
  25 levels with two perks, bounded effect keys; GameSession subsystem `skill_book` (PLYR). Bridge
  `ValleySkillBookLife`: seeds the start once (creator, an older save's weapon levels and smithing), learns weapon
  skills from `WeaponSkills.use_recorded`, gates the 24 older weapon perks by the tree's choice, folds tree keys into
  the felt numbers, quiet toasts, a choice card after a rest. Six attribute parts started in parallel (one worktree
  each). Known: `test_life_skills` SK5-SK7 fail on this base (the tree took over the weapon toasts; a typed-array
  error in the gate, fixed in `0f49ea60`); the might part updates or fixes them.
