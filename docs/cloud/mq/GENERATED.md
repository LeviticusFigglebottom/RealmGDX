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

About 25 notices a world in thirty days; 4 of them for the town he stands in; on 7 of 15 first evenings the board holds
only other towns' work, on 6 nothing.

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

## 2. As it is now

Every notice of the town is about people who stand in it. `PleaBook` (`game/world/pleas/plea_book.gd`, saved per slot) keeps
who asks, who else it concerns, where they stand, what he has heard and how he ended it; `ValleyPleas` (a `ValleyLife` provider)
puts them there and carries out what he does; the kinds, the ways, the prices and every word are data (`data/pleas/pleas.json`,
the prehistoric words over them in `data/themes/prehistoric/pleas/pleas.json`).

1. **Asked.** By day (6 to 21) the one who asks stands near one of the great stories' places (each walked to by
   `test_story_anchor_reach`), whether he has read the board or not. E: what they say, "I'll see what I can do". Or the board
   (or a resident's "I'll take the work"), which now says whom to ask for, and where.
2. **Heard.** The journal, the goal line and one map pin say who is next. The other side stands where they are said to be.
3. **Ended.** A card's button, each with its price under it before he presses. Some ways open only when both have been heard.
4. **A week later** somebody it concerned stands before the Flagon, is told of once and pinned, and says what came of it, by
   the end he chose. Two of them want an answer.

| Kind | Ways, and what each costs him | In the Chronicle |
| --- | --- | --- |
| debt | pay it (24 to 54, nobody pays him back) / stand surety (nothing now; in 2 of 5 the lender comes for it in a week) / take the loom for the lender (paid; the debtor has no living) | `DEED_SETTLE_DEBT` |
| feud | sit them down at one table (a supper, 10 to 16, no pay; both must be heard) / swear for the one or the other (paid 18 to 38; the loser remembers) | `DEED_MEDIATE_FEUD`; an accusation of the loser, and the feud itself goes on |
| missing_person, gone by choice | bring them home against their will (paid) / tell the kin the truth (no pay) / say nothing was found (paid; the kin goes on waiting) | `DEED_RESCUE_MISSING`; word brought; a lie |
| missing_person, hurt | carry them (three hours; the foot sets crooked) / the bonesetter (12 to 20; it sets straight) | `DEED_RESCUE_MISSING` |
| missing_person, held | pay (22 to 44, more than he gets) / fight for them | `DEED_RESCUE_MISSING` |
| caravan_missing, broken down | an axle (14 to 22) / unload and load again (five hours) / sell part of the load (theft, by the law) | `DEED_ESCORT_CARAVAN` with its cart, else with another bound for the town; a theft |
| caravan_missing, stopped | pay the toll (24 to 42) / fight | the same |
| threat, a band | fight their speaker / pay them to go (30 to 54; nobody can promise they stay gone) | `DEED_KILL_BANDIT_CAPTAIN`; money given, and the threat runs on by the Chronicle's own clock |
| threat, wolves | poisoned bait (12 to 20; the pack dies) / sit up with the flock (ten hours; they hunt elsewhere) / the den in the deepwood emptied while the notice hangs | `DEED_KILL_BANDIT_CAPTAIN` on the pack; spared; the same deed on the pack |
| lost_item | buy it from whoever has it / say he will be back with the watch (the holder loses the money) / keep it and say it was not found (a pedlar pays more) | a gift, a lie |
| ambition_blocked | four hours of talk until they share the mill / make up the price / lean on the owner (a threat: the watch may fine it) | mediation, a gift, a threat |
| shortage | here the granary's card; for another town a real cart (`ValleyCarters`, `test_carters`) | `DEED_DELIVER_GOODS` |

A fight for the crag's captain, the wolf den emptied, or a cart walked in by the vale's own way, still ends a threat or a late wagon; whoever asked then
has a word (and money) for him a week later too. Emptying the den before anybody took the notice tells the Chronicle as well. The
band of a notice has a speaker of its own on the road, so a threat can still be ended when the crag's captain is long dead.

**One kind, several stories** (`causes` in the data, 31 December 2026). A month played (Free Cities, seed 2) opened every feud with the
same grandfather's strip. Each kind above has three stories of its own now: a feud is over a strip, a well or a bed; a debt over a bad
spring, a horse or a roof; and so on, eight kinds in both themes. A story is words over the scene's own, never another way, price or
effect: its notice on the board, what each side says, the ways, the ends, the word a week later and what the town says when he left it.
Which one a notice has is settled when its run is made: by the seed, among those he has not come across; when he has had them all, the
one he had longest ago; never one that hangs there already, while there is another. Whoever asks says so, in one line, when it is not his first of the
kind (`again`). Saved per slot (`met`). `test_plea_stories` reads every sentence for another story's things.

**What is no longer offered:** a siege, an empty throne, a plot, a heresy, a famine or a threat *made up by the density
director*. Only the Chronicle may say those, and nobody could do anything about them. The director now spawns at the town he can
walk in, only the six kinds above that are between a few people (`SituationDensityDirector.kinds_allowed`, `spawn_only_at`; both
empty by default, so every other user and golden of it is as before), and one of them on the first evening. A notice of another
town of any kind but a want of grain is not shown, whether the country is closed or open: nobody there can be spoken to from here. What
he has taken stays on the board until it is over; what he has done his part in is gone from it. (`ValleyQuestBoard.doable`)

The table below was measured before the town's own work (section 5) and the carters were joined with this.

The same fifteen worlds, `probe_what_is_asked.gd` without `base`:

| Kind | Source | Where | Notices, 15 worlds x 30 days | Worlds | Days it hangs |
| --- | --- | --- | --- | --- | --- |
| ambition_blocked | director | here | 15 | 15 of 15 | 20.0 |
| feud | director | here | 15 | 15 of 15 | 12.1 |
| lost_item | director | here | 15 | 15 of 15 | 12.2 |
| caravan_missing | director | here | 12 | 12 of 15 | 6.5 |
| debt | director | here | 12 | 12 of 15 | 7.5 |
| missing_person | director | here | 9 | 9 of 15 | 5.3 |
| feud | Chronicle | here | 2 | 2 of 15 | 14.5 |
| shortage | Chronicle | here | 2 | 2 of 15 | 7.0 |
| threat | Chronicle | here | 1 | 1 of 15 | 9.0 |
| shortage | Chronicle | away | 88 | 11 of 15 | 6.6 |

Every first evening has work of the town's own, and so has every one of the 31 days in all fifteen worlds. The 88 away are
grain for other towns.

`ambition_blocked` is no longer thought up either: the walked town's are its own people's, met in their own talk (WISHES.md).

## 3. Verdict by kind

| Kind | Before | Now |
| --- | --- | --- |
| feud, debt, missing_person, caravan_missing, lost_item, ambition_blocked | not doable | whole |
| threat | half | whole |
| shortage, home | whole but for a second way | unchanged; the notice and the journal say where the grain goes |
| shortage, away | not doable | whole: by the carters |
| succession, plot, heresy, siege (director's) | not doable, not true | not offered; the great lines, W's war and U's realm have the true ones |

## 4. What he leaves to others (G131)

A notice he has read on the board, been offered in a talk or taken, and which others end or nobody does, is told him by a
townsman: the first he speaks with that day, else, from the day after, one who passes within nine metres says it in one short line.
Who did it and how is read off the quest: the director's moot names its solver ("The town watch"), the Chronicle's moot is what its
event says (the lender let it go, the two made it up, the cart came in), a term that ran out is nobody. One such word a day, none on
his first evening, none more than six days old, none about what he did himself. Other towns' grain counts too.

It is the one voice about this: the town's runner (`TownMatters`) no longer brings the same. It keeps still in a greeting
that has a great line in it; a quarrel and a thread on the road wait for it, as it is said once and they are said daily (`OneVoice.spoken`).

## 5. The town's own work, and the residents' errands (`ValleyErrands`, source "errand")

| Kind | Asks | Ends |
| --- | --- | --- |
| a data pack's row | a good brought to the board | the board's card, "Hand in" |
| the town's own work | a good the town is short of, by the Chronicle's stock and demand | bought at a stall by day (or cut, dug, hunted), handed in at the board; it goes into the Chronicle's stock |
| a resident's errand (ten) | asked in talk, not on the board | told to one of two people, or in one of two ways |

**The town's own work** (`data/themes/<theme>/quests/town_work.json`): up to three rows, less one for each notice the world posts,
so none beside three of the world's. Drawn with `RealmRng` every five days from the goods the town is shortest of; a row stands eight
days. The pay is the market's price for the goods and 15 % (at least 4): a small wage and no trade. Saved with the board (`town_work`).

**The residents' errands** (`data/quests/errands.json`): ten people of the town each have one. They say so when greeted, the row
"What is it?" explains it, "I will do it" takes it. Five of them send him to ask somebody before he can choose. Each has two ways to
end it, with its own answer, money and deed towards somebody (a gift or a lie, which the town's people remember as they do any other);
three days later the one it touched names what he did when greeted, and if he does not come by, somebody is sent after him. Three in
hand at most, eight days for each. Marta asks hers at her bar inside the Flagon as well. Saved with the board (`asked_state`).

`test_pleas_board` looks at ten seeds of two presets on the first evening: no board is empty, and every notice, once taken, is led to
an end by its own ways.

## 6. Two that were one

The same day a second session had built meetings for the board's matters (`BoardEnds`, `ends_state` in the save). These pleas took
their place. A save with `ends_state` loads; a matter taken in it is asked afresh by the people here.

## 7. Open

- A caravan of the Chronicle's that was robbed, with no cart of its own nor any other bound for the town on the road, is not on the
  board until there is one: the Chronicle has no deed that closes that situation (it would want one in `chronicle/src/players.cpp`,
  say "the drivers' fate is known"). Most of the Chronicle's own robberies are of this sort.
- The second theme has the pleas in its own words and its own town's work, but none of the ten errands.
