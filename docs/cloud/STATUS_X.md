# STATUS X (cloud lead X: milestone B2, a life in the world)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 0 reach audit + ValleyLife hook | `claude/cloud-x-reach` | `e0cb6679` | done | `test_valley_life_hook` 5/5 (Linux) | `docs/cloud/x/REACH.md`; one 7-line hook in `living_valley.gd` (candidates, prompt, use, frame) |
| 1 skills and perks | `claude/cloud-x-skills` | - | in progress | - | - |
| 2 factions | `claude/cloud-x-factions` | - | in progress | - | - |
| 3 companions | `claude/cloud-x-companions` | `1e9a69b4` | done on its branch (not yet merged with the others) | `test_life_companions` 11/11; data_tools 70/70; lints 0; `test_m_warband_live`, `test_m7_progression_integrated` 32/32 green | `docs/cloud/x/companions.md` photo list (7 shots: recruits at the yard, Flagon door, square, granary; camp fire; lent weapon; parting). Edits: `valley_war_band.gd` (`_member_fell` + 3 new funcs), `companion_party.gd` (gear, camp_rest) |
| 4 property | `claude/cloud-x-property` | - | in progress | - | - |
| 5 law | `claude/cloud-x-law` | - | in progress | - | - |

## Log

- **2026-12-21 ~20:55 UTC:** Session start. Base `origin/claude/trial-stage3` (`c416fbbc`) per INBOX_X. Linux toolchain bootstrap running; reach audit (`docs/cloud/x/REACH.md`) in progress.
- **2026-12-21 ~21:35 UTC:** Linux toolchain OK (Godot 4.8-beta5, 3 .so built, import clean). Reach audit pushed (`docs/cloud/x/REACH.md`): XP from hits, rank verbs at two cards, war band bodies, the estate at the waystone and witnessed theft/arrest are reachable; perks have no effect in play, recruiting/joining/promotion/trials are panel-only, motions never resolve, no reputation-gated door, no house in town, no world stash, no prison time, disguise unread, fences and syndicates headless-only. Added `ValleyLife` (a provider hook on the interact key) and `tests/life/life_journey.gd` (New Journey + walk/press/card helpers). Five parts started in parallel worktrees.
- **2026-12-21 ~22:35 UTC:** Part 3 companions done (`1e9a69b4`): six companions wait in town with terms; four join and follow as war-band bodies; approval spoken after deeds; camp at night; lent weapons change the body's family; parting and death with words. Wired but not staged end-to-end: a death in a real fight, a walk-out at broken.
