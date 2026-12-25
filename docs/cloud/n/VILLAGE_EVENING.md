# An evening in a country place (N, 25 December 2026)

Order: lead, 25 December ("the evening: what is there for him between 18 and 23 o'clock; no hour in which he only waits"). Branch `claude/cloud-n-evening`, on batch 9 c667554d14. For every place with an inn, by its record; no name, no fixed coordinate.
Rules `game/world/townlife/tavern_evening.gd`, the part `parts/town_evening.gd`, the room `game/world/settlement/inn_room.gd`, words and numbers `data/themes/fantasy/towns/evening.json`.

## The hours
| Hour | Who is there | What he can do, beside the house's own counter |
|---|---|---|
| 18 | the first come in from the fields and the stalls | ask how the day went; ask what is heard on the road; stand them a drink; a bed |
| 19 to 21 | about two of five of the grown people of a village | besides: a round of dice with those who sit there; a song |
| 21 to 23 | the last table, two of five of those | besides: the old story of this place |
| 23 | they go home | the bed |
| the morning after, 6 to 9 | whoever gave his word stands by the door | he shows the way; the keeper has a word about last night |

## What makes it a place and no menu
1. **They are the people of the place,** with their names, on the inn's own benches (`InnRoom` reads the room from the house's collision, so no house and no cache is changed). E beside one is his own talk.
2. **Why each sits there** comes from the hours he had today: the field, the stall, the workshop, the grave, the well.
3. **What is told is so:** how many were on the land, a death, a feast, the market tomorrow, who is off in the town, a price that pays in the next place, the Chronicle's news.
4. **The road leads somewhere:** the matter of this hamlet and of the next ones (MQ's `HamletBook`), a horse market within three days, a place of the country (through U's rumours, told honestly here). It goes on his map.
5. **One and Out:** each in turn throws one die as often as he likes; it adds up, a one takes it all; the best has the pot. Nobody is far from fair in it. Six rounds a night, stakes of 2 to 6.
6. **A word given is kept:** one of them stands by the inn's door next morning, points the way, and it is pinned on the map.

## Found on the way
- **In every village whoever went to the inn of an evening stood on one spot in the middle of the green,** 18 to 21 o'clock (on batch 9; `VillageDay` took the record's sort of inn for a house). Cured; planted fault "green".
- **The inn's door had two cards,** the beds' (`SettlementServices`) and the house's (`TownLife`), and a step to the side decided which. The beds' card leads to the table and to the counter now.
- However small the place, four regulars sit in its inn every night, two of them late.

## A software picture
`game/world/settlement/tools/inn_look.gd` draws an inn's room with its people. Seen with it (llvmpipe / NOT GPU-verified): two inns, everybody on a bench or stool round the fire, knees free. The first version had people with their faces to the wall and two rows on one bed; a seat now wants room for the knees or a table before it.

## Not done
- He himself does not sit down: the card stands for it.
- The song is words; the inn's music is the world's own (AU), and does not know which song was called for.
- At most ten are drawn in the room, whoever else is there is only counted.
