# The hamlets of the near country, each with a matter of its own (cloud MQ, 25 December)

The lead's order (a), INBOX_MQ 741eb7b0e. This is the plan; what stands is said at the end.

## What a hamlet is, by the code
- A new journey has two to four outlying hamlets. No two of them have the same trade while seven trades last (grain, fish, timber, stone,
  iron, cloth, trade). Which three a seed has is the land's to say. So "three matters" are **seven, one for each trade**, and every journey
  meets three of them.
- Whoever works there stands before the door of the workhouse from 7 to 12 and from 13 to 18. The innkeeper is at the inn. These are
  the people of the crowd, with their own names, homes and hours. Nobody is put there for the matter.
- The country has places between the hamlets (Y's bodies). The one that lies best between a hamlet and its neighbour is part of the matter.

## What stood already, and what this keeps out of
- CT's town matters live at the counters of the keepers, turn over in days, and their mark fades after six. Y's entering speaks only of a
  crisis of the Chronicle, and it goes first: while it has something to say, this is silent. The pleas and the great lines are Belorgard's.
- So this has no board, no counter and no card for people: it is a row in the talk of the resident it concerns.

## How one goes
1. **Riding in.** Something stands before the workhouse that should not, and two people speak of it when they think nobody listens.
2. **Asking.** Anybody can be asked; most say whom to ask. Two people of the village know a part, each at their own hours and place.
3. **The place outside.** One of them names a place in the country. What lies there says more than they did.
4. **The other village.** A third person, in the neighbour hamlet, holds the other end of it.
5. **An end by his word.** At least two ends for each, and doing nothing is one too: ten days after he first saw it, it ends without him.
6. **Afterwards.** What stands before the workhouse is another thing now; prices, who is still there, what they say to him, what the
   neighbours say, and what travellers on the road tell. A week later one of them has a word for him.

## The seven
| Trade | Seen on riding in | What is under it | Ends |
|---|---|---|---|
| grain | the granary barred, full sacks outside | black rye; the neighbours have bought forty sacks of it | burnt, shared, sold on, left |
| fish | cut nets, a boat drawn up | whoever cuts them has a drowned child in that water | the boat fetched together, told, kept quiet, the neighbours blamed, left |
| timber | the saw hung up | iron spikes in the trees, and who bought them | the wood halved, told, the line burnt, left |
| stone | a load sent back | the bad face was known; the good stone lies under the old graves | shut, dug, built up again, hushed, left |
| iron | a hammer by night | blades for robbers, who hold somebody | fetched, brittle, given away, all eleven made, left |
| cloth | more sheep than yesterday | a flock hidden from a lender for somebody in the neighbour village | paid, shorn, seized, left |
| trade | a cart without its driver | the driver, and who waits for him | sent on, halved, kept, left |

## Where
Words and rules: `data/themes/fantasy/hamlets/matters.json`. State: `game/world/hamlets/hamlet_book.gd` (saved, per slot). In the world:
`game/world/hamlets/valley_hamlets.gd` (ValleyLife provider "hamlets"). Rows in the talk: one line in `settlement_talk.gd`. The road: one
line in `road_life.gd`. Who has gone away: one line in N's `town_city.gd`. Prices: a TownLife part.

## Proof wanted
Every matter, every end, by the book alone (no world); five seeds that are not 1 have a whole matter in each hamlet (people, place,
neighbour); one played by keys as a newcomer, saved in the middle, F9, and the week after.

## What stands (25 December, 12:00 UTC)
**In batch 9 by Z:** all of the above, and the way there (QA AUDIT_9):
- the guided road's last word names the nearest village and why (`breath`), the goal line at home the same, its compass leads into it;
- a notice a day on the home board, second from the top: the villages' own matters first (`notice`), then small errands to somebody there (`errands`, eight; paid there);
- in the village the line names one person and what they are doing (`arrive`), the compass leads to them, and **they speak first**;
- whoever a matter needs comes before the shop's door they stand at; the counters say whom to ask (`TownHamlet.about_more`).

**For batch 10, on `claude/cloud-mq-hamlets10`** (READY, 25 December; STATUS_MQ says on what it is green):
- **One deed of every matter is done with his own hands** (`hands` on a way): he says so, they answer, and pieces lie there, each one press of the key and one line. Black rye: four sacks to the fire. Fish: the drowned boy's boat hauled out at the neighbours'. Timber: spikes drawn, out by the trees. Stone: stones lifted up to the quarrier on the gable. Iron: the last blades struck while the smith holds. Cloth: the flock shorn. Trade: the crates loaded. No two villages have the same (a rule of the data's check, with a planted fault). The hours after it are told in one breath on the card.
- **Something stays there** (`keep`, 24 ends): the first thing before the workhouse can be looked at for good, and it has his part in it.
- **The same evening** (`eve`, from an hour after): the first he speaks with, and the counters, say what it is like now; the next day `folk` as before. Nobody speaks of themselves by name.
- **They think of him** (`regard`): every house there by one step or two, up or down.
- **The seed picks the first village that calls** among those up to 1.6 times as far as the nearest (`_calling`: road, goal line, compass, board).
- **The one the goal names comes before the door** they stand at (90 against 40 for the others of the matter). Nobody says the same piece twice: the row to ask is there only when they have something new.
- **The card of a house whose keeper has a part in it** has a row to speak with them of it (`TownHamlet.extra_choices`).
- **Two fresh readers** (`B`/`A-` at the first reading, `A-` and `B+`/`A-` after the mending): the goal line must name the decision; what a speech promises (barley, ears, money) must still be true an hour later; read each new village to somebody who does not know it.
- **The War leads out:** the levy's farm lies by the village nearest home (`ValleyStories.out_village`), and it remembers (`ValleyHamlets.mind`).
- **They greet him** by day whenever he comes, once it is over (`greet`, 31 ends).

**For batch 11, WIP on `claude/cloud-mq-hamlets11`** (from batch 10's 2671836802):
- **One matter meets him ON the road** ("Send the cradle", `RoadCompany`, `game/world/hamlets/road_company.gd`): once a journey, by day, when a village's matter is behind him and he goes along a road that leads to a village 300 to 640 m on, somebody of the neighbour village sits by the way with a cradle and does not go on. He can walk along with them (they go at his side, wait when he stays behind, speak five times), carry it alone, or send them home. A run of HamletBook like any other, with the id `road_<hamlet>`; the body is a guest among the road's parties (`RoadLife.guests`). Two fresh readers: A and A-, "the best thing I've read from this game"; their notes are in the words since.
- **Grave words** (AUDIT_11, 1): `resp["grave"]` and `ValleyHamlets.grave_for(lv, key)`; no greeting before them. That nothing follows them is N's half, on `claude/cloud-n-evening2`.
- **Not begun: three matters that pay with a thing** (cloak, blade, a bed for life). W's call is `TownSavedFor.give` on `claude/cloud-w-worth-wanting` (INBOX_MQ, 20:50 UTC); an end then gets `"gift": "<id>"`, given in `ValleyHamlets._speaks_of_it` with the word of the week, or in `_done`.
- **The tools** that write the words and print them for a reader: `mq/tools/` on the hub (`gen_ham.py <tree>`, `paper.py`, `paper_road.py <tree> <out>`).

**Who reads these words elsewhere:** N's evening at the inn (`hint`, `breath`), CT's prides (`HamletBook.runs`, `open`), U's road talk (`road`), the interface's goal line (`free_goal`, `free_point`). Do not rename them without telling these four. The work, the evening and what stays are read by nobody else.

**Tests:** `test_hamlet_book` (no world, five seeds, ten planted faults), `test_hamlet_board` (what sends him out, about 20 min, any seed), `test_hamlet_play` (one matter to the week after its end, about 25 min, any seed). `-- seed=N`; the last two also take `arrive` and `after` for a short look.

**Learnt:** what a goal line says must be a person, not a crowd ("Ask anybody" read as a template the second time). A shop's door takes the key from whoever stands before it. Rain sends people home from the green, not from before a house. Two readers who know nothing find in ten seconds what ten suites do not.

## 30 December: the road in every world, and three thanks that are things

- **The road's matter** (`RoadCompany`): the way ahead is followed over the crossings to the nearest village by road (300 to 640 m); whoever sits there
  sits before the next crossing where the road parts, so he comes by whichever way he takes.
- **Things** (`week.gift` = {id, by, in, say}; `ValleyHamlets._thanks`, lane W's `TownSavedFor.give`): eleven_sheep.paid and .shorn a mantle,
  night_hammer.fetched the smith's knife, no_driver.sent a bed for life next door. `give` stays beside it: the coin where the thing cannot be given.
- **The JSON goes on by hand:** `tools/gen_ham.py` writes the state of 25 December.
