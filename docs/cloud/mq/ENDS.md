# What the notice board asks, and what ends it (cloud MQ, 2026-12-23)

The lead's order: "`ValleyQuestBoard.notices` and `hook_quest` never offer an errand that cannot be ended from where the
player can go." The rule now: a quest of the town he walks in is posted only when `BoardEnds.ends(q)` says that an act of the
player ends it today; a quest of another town only when it is the Chronicle's own and either the roads are open or it is a
want of grain (a cart takes that). Everything below was played by `game/tests/world/test_board_ends.gd` to the journal's
"completed", except where it says otherwise.

## The Chronicle's Situations (`QuestDirector`, source "chronicle"), in the home town

| Kind | The notice asks | What really ends it | Where the player does it | Before | Now |
| --- | --- | --- | --- | --- | --- |
| shortage | bring the grain stores back | `DEED_DELIVER_GOODS` until 8 days of grain stand in store | the tithe granary's card, grain from any stall | works | works, the notice says so |
| threat, outlaws | end the danger | `DEED_KILL_BANDIT_CAPTAIN` | Gorm Ironhand at the watchtower crag while he lives | works, not said | works, the notice names him and the place |
| threat, outlaws, Gorm dead | the same | the same deed | a camp in the wild (one of four places): fight their leader | missing | wired |
| threat, wolves | the same | the same deed, naming the pack | the wolf den in the deepwood, cleared | missing (clearing the den told the Chronicle nothing) | wired; not posted while the den is empty |
| feud | "see that X keeps what is his", "get A and B to bury it" | `DEED_MEDIATE_FEUD` | hear A, hear B, then A again: they shake hands | missing | wired |
| debt | recover it, or see him free of it | `DEED_SETTLE_DEBT` | pay the creditor, or carry the debtor's pledge to him | missing | wired |
| missing_person | find them, bring word | `DEED_RESCUE_MISSING` | find them in the wild, bring word to who asks | missing | wired |
| caravan_missing, a cart on the road | get the cargo here | `DEED_ESCORT_CARAVAN` | the stuck cart on the highroad or the quarry road; also by walking beside a cart (`ValleyCaravanParties`) | by chance | wired |
| caravan_missing, robbed, no other cart bound here | the same | **no deed of the Chronicle closes it** | nowhere | missing | **not posted** until a cart is on the road again |

In another town, with the country closed: only a shortage of grain is posted (`far_wants`), ended by a real cart
(`ValleyCarters`, `test_carters`).

## The beat engine's own quests (`SituationDensityDirector` / `M5BeatEngine`, source "m5")

They are not in the Chronicle. Each has choices (`resolution_options`), and until now nothing in the game ever called
`resolve_quest_branch`: a quest taken could only run out, and the journal was not told even that.

| Kind | Where the player ends it | The choice it books | Before | Now |
| --- | --- | --- | --- | --- |
| feud, debt, missing_person, caravan_missing | the same meetings as above | `broker_peace`; `persuade_forgive` or `settle_coin`; `broker_return`; `ransom_recover` | missing | wired |
| ambition_blocked | hear the holder, take the answer to the buyer | `broker_partnership` | missing | wired |
| lost_item | the finder (buy it, or name its mark), then the owner | `buy_or_persuade` | missing | wired |
| threat | Gorm, the den, or the camp (fight, or pay them to move on) | `slay_captain`, `bribe_redirect` | missing | wired; a threat of goblins, a troll or the dead is not posted, there are none here |
| shortage, succession, plot_forming, heresy, siege, fire, opportunity | nowhere | - | missing | **not posted** |

Why the last row is left out and not wired: these notices state things of the whole town which are not so ("one loaf per
hearth until the road opens" with nobody at the gate; "no flour shall leave" over a full granary; "summoned to acknowledge the
rightful heir" with the ruler alive). An act that ended them would end nothing. The Chronicle's own shortage is posted when
there is one. They need the Chronicle behind them, or other words.

The director knows the first five towns of the Chronicle. In the New Journey looked at (old_empire,
seed 11) the home town was not among them, so none of these quests could lie at home; now it always is (`sync_valley_from_chronicle(..., home)`).

## Errands (`ValleyErrands`, source "errand")

| Kind | Asks | Ends | State |
| --- | --- | --- | --- |
| a data pack's row | a good brought to the board | the board's card, "Hand in" | works (as before) |
| the town's own work (new) | a good the town is short of, by the Chronicle's stock and demand | bought at a stall by day (or cut, dug, hunted), handed in at the board; it goes into the Chronicle's stock | works |
| a resident's errand (new, ten) | asked in talk, not on the board | told to one of two people, or in one of two ways | works |

**The town's own work** (`data/themes/<theme>/quests/town_work.json`): up to three rows, less one for each notice the world
posts, so none beside three of the world's. Drawn with `RealmRng` every five days from the goods the town is shortest of; a row
stands eight days. The pay is the market's price for the goods and 15 % (at least 4), so it is a small wage and no trade.
Saved with the board (`town_work`).

**The residents' errands** (`data/quests/errands.json`): ten people of the town each have one. They say so when greeted, the
row "What is it?" explains it, "I will do it" takes it. Five of them send him to ask somebody before he can
choose. Each has two ways to end it, with its own answer, money and deed towards somebody (a gift or a lie, which the
town's people remember as they do any other); three days later the one it touched names what he did when greeted, and if he
does not come by, somebody is sent after him. Three in hand at most, eight days for each. Marta asks hers at her bar inside
the Flagon as well as in the valley. Saved with the board (`asked_state`).

## How a matter is met (`BoardEnds`, `ValleyBoardEnds`, `data/themes/fantasy/quests/board_ends.json`)

Taking a notice puts its people in the town or in the wild: 9 places in town, 4 in the wild, 2 by the road, each looked at for
clear, level ground (`test_board_ends_walked` BW1). The notice and the journal name the person and the place. The interact key
opens their card; what is said there leads to the deed or the choice. Two matters never share a place while one is free.
Nobody stands there before the notice is taken. State: `ends_state`, saved with the board.

## Open

- A robbed caravan with no other on the road has no end in the Chronicle: it needs a deed in `chronicle/src/players.cpp`
  (say, "the drivers' fate is known") before its notice can stand.
- With the roads open, the Chronicle's quests of other towns are posted as before. The meetings work in the town he stands
  in; that was not played in a second town.
- The people of a matter have bodies of their own (`StandIns`); they are not residents, have no home and no day. How they
  look was not seen: every run here was headless.
- The second theme uses the fantasy words for the matters (it has its own for the town's work) and has none of the ten errands.
