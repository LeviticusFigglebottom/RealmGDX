# What the notice board offers, and how it can be ended (cloud MQ, 2026-12-23)

The rule: neither the board nor a giver offers work that cannot be ended from where the player can go today. The country
is closed by default, so most work posted "in the realm" was work for a town no road leads to.

## Where the rule lives

- `data/quests/ways.json`: per kind, the way it is ended: `home` (work in the town he stands in), `away` (work in another
  town, done from here), `open` (he must go there: only while the roads are open). `""` = no way yet.
- `game/scenes/valley/quest_ways.gd` (`QuestWays`): `of_quest(session, slot, q, source)` -> `{ok, way, words}`; `check`
  holds one line per way id (does it stand open now, and the words that name it).
- `ValleyQuestBoard._offer`: a row without a way is not posted (unless already taken); a way's words go on the notice, into
  the giver's mouth and into the journal's objective.
- `game/tests/errands/test_board_reach.gd`: ten seeds, first evening and the days after, roads shut. Every way id has a
  *walker* there that ends such a quest by it. A kind that names a way without a walker is red.

**To make a kind finishable:** build its way, give it an id, name the id in `ways.json`, add its line to
`QuestWays.check`, add its walker to the test.

## The kinds, over ten seeds (New Journey, the first 20 days, `game/tests/errands/probe_kinds.gd`)

| Source | Kind | Where | Posted | Way (roads shut) | Whose |
| --- | --- | --- | --- | --- | --- |
| Chronicle | shortage | away | 60 | the carter by the granary | carter |
| Chronicle | shortage | home | 2 | the granary | carter |
| Chronicle | caravan_missing | away 4, home 1 | 5 | walk with a cart bound there, while one is on the road (3 of 5) | carter |
| Chronicle | feud | away | 10 | **none** | errands |
| Chronicle | threat | away 8, home 1 | 9 | **none** (at home the captain's death ends it: needs its line) | errands |
| Chronicle | missing_person | away 5, home 1 | 6 | **none** | errands |
| Chronicle | debt | away | 2 | **none** | errands |
| M5 | shortage | away | 6 | the carter (being built) | carter |
| M5 | caravan_missing | away | 8 | walk with a cart (being built) | carter |
| M5 | lost_item | away | 10 | **none** | errands |
| M5 | feud | away | 9 | **none** | errands |
| M5 | threat | away | 9 | **none** | errands |
| M5 | succession | away 8, home 1 | 9 | **none** | errands |
| M5 | ambition_blocked | away | 8 | **none** | errands |
| M5 | siege | away | 8 | **none** | errands |
| M5 | plot_forming | away | 7 | **none** | errands |
| M5 | heresy | away 6, home 1 | 7 | **none** | errands |
| M5 | debt | away | 6 | **none** | errands |
| M5 | missing_person | away | 6 | **none** | errands |

No M5 quest could be ended by a player at all before this: `resolve_quest_branch` has no caller in the game.

## The first evening, seed by seed (roads shut)

Seeds 1, 2, 3, 5, 7, 8, 9 have a shortage somewhere (1 to 15 measures wanted; grain is 47 in seeds 1 and 7, 3 to 6
elsewhere; the purse is 150). Seed 4 has one feud, seeds 6 and 10 have nothing: there the board needs work of the town's own.
