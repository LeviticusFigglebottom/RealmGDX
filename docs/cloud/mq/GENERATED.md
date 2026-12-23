# The generated quests: what is asked, and what a player can do about it (cloud MQ, 2026-12-23)

Measured on `9bc6ff90d` with `game/tests/pleas/probe_what_is_asked.gd -- base`: three presets (old_empire, shattered_provinces,
frontier_colonies), seeds 1, 7, 11, 13, 21, thirty days each, one sync of the board a day, nobody answering. "Here" is
Belorgard, "away" a settlement no road leads to while the country is closed.

## 1. As it was

Two sources fill the notice board and the residents' "I'll take the work" (`ValleyQuestBoard.notices`, `hook_quest`):
the Chronicle's situations (`QuestDirector`) and the quests the density director thinks up (`SituationDensityDirector`, `M5BeatEngine`).

| Kind | Source | Where | Notices, 15 worlds x 30 days | Worlds | Days it hangs |
| --- | --- | --- | --- | --- | --- |
| feud | director | here | 9 | 9 of 15 | 12.8 |
| lost_item | director | here | 8 | 8 of 15 | 14.8 |
| missing_person | director | here | 7 | 7 of 15 | 4.0 |
| caravan_missing | director | here | 6 | 6 of 15 | 7.5 |
| threat | director | here | 6 | 6 of 15 | 11.5 |
| plot_forming | director | here | 4 | 4 of 15 | 2.0 |
| siege | director | here | 4 | 4 of 15 | 19.0 |
| succession | director | here | 3 | 3 of 15 | 30.0 |
| debt | director | here | 2 | 2 of 15 | 11.0 |
| ambition_blocked | director | here | 2 | 2 of 15 | 7.0 |
| heresy | director | here | 2 | 2 of 15 | 7.0 |
| feud | Chronicle | here | 2 | 2 of 15 | 14.5 |
| shortage | Chronicle | here | 2 | 2 of 15 | 7.0 |
| threat | Chronicle | here | 1 | 1 of 15 | 9.0 |
| shortage | Chronicle | away | 88 | 11 of 15 | 6.6 |
| feud | Chronicle | away | 20 | 11 of 15 | 7.0 |
| threat | Chronicle | away | 18 | 10 of 15 | 5.5 |
| shortage | director | away | 18 | 14 of 15 | 5.8 |
| threat | director | away | 17 | 10 of 15 | 8.0 |
| ambition_blocked | director | away | 16 | 14 of 15 | 17.2 |
| succession | director | away | 16 | 14 of 15 | 17.5 |
| feud | director | away | 15 | 11 of 15 | 7.8 |
| caravan_missing | Chronicle | away | 14 | 9 of 15 | 3.9 |
| heresy | director | away | 14 | 14 of 15 | 12.5 |
| siege | director | away | 14 | 11 of 15 | 10.1 |
| debt | director | away | 13 | 11 of 15 | 6.2 |
| missing_person | Chronicle | away | 13 | 9 of 15 | 3.7 |
| missing_person | director | away | 12 | 12 of 15 | 8.2 |
| plot_forming | director | away | 11 | 9 of 15 | 9.5 |
| caravan_missing | director | away | 10 | 8 of 15 | 5.3 |
| lost_item | director | away | 4 | 4 of 15 | 13.8 |
| debt | Chronicle | away | 4 | 3 of 15 | 5.0 |

About 23 notices a world in thirty days; 4 of them for the town he stands in; on 9 of 15 first evenings the board holds
only other towns' work, on 5 nothing.

What each asks, and how it could be done in the walked valley (searched by code: every caller of a deed, of
`resolve_quest_branch` and `advance_quest_beat`):

| Kind | Its words ask | The deed that ends it | Where a player could do it | Verdict |
| --- | --- | --- | --- | --- |
| shortage | bring grain | `DEED_DELIVER_GOODS` | the granary's card (E at (24, -20)), for the home town only; another town's: the carter lane's part | home: whole but for a second way; away: not doable |
| threat | end the danger | `DEED_KILL_BANDIT_CAPTAIN` | Gorm at the crag, once in a life; wolves: nowhere | half: once, one way |
| feud | get the two to bury it, or see that one keeps his | `DEED_MEDIATE_FEUD` | nobody calls it | not doable |
| debt | recover it, or free the debtor | `DEED_SETTLE_DEBT` | nobody calls it | not doable |
| missing_person | find them, or bring the truth home | `DEED_RESCUE_MISSING` | nobody calls it | not doable |
| caravan_missing | get the cargo in | `DEED_ESCORT_CARAVAN` | only the vale's caravan panel, whichever cart it picks | not doable from the notice |
| succession, plot, heresy, siege | crown an heir, unmask a plot, ... | a branch of the director's quest | nobody calls `resolve_quest_branch` | not doable, and **not true**: the director made up a siege with no host before the walls |
| lost_item, ambition_blocked | bring the keepsake back; end the deadlock over the mill | a branch of the director's quest | nobody calls it | not doable |

- **A real choice:** none. The notice names approaches; no key does any of them.
- **Pay:** nobody is paid. `QuestDirector.reward_coin_for` has no caller in the walked valley; the director's coin goes to a counter of its own.
- **A week later:** nobody says anything. The board proclaims a line drawn at random from the kind's thanks ("The cow stays"), whatever he did.
- **A quest of the director's, once taken, stayed in the journal for good:** when it ran out nothing told the journal.

