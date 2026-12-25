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
