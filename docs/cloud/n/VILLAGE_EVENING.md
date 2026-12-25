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

## Special nights
- **A feast:** the place is on the green until ten; four regulars come in at seven, and the table says where the rest are.
- **Plague or unrest:** no last table, the house shuts early. **Siege:** everybody is at home, only the keeper is there.
- **Nobody there:** the keeper sits down with him, tells the day and the road, and throws dice.

## A town: each house the common room of its quarter (`claude/cloud-n-quarters`, the lead's order of 25 December)
- **Who sits where:** everybody goes to the inn or tavern nearest to where he works, else lives; a house of another quarter counts 40 m further off. Whoever has a stall goes to the inn, where the strangers are. Four regulars in each house every night.
- **Why today:** a third of the guests are others from one night to the next, by the day's own lot; a market day sends half as many more from the market, a day of rest the workshops and the temple. The card says who has come from which quarter and what the day was there: `quarters` in `evening.json`, every quarter of CT's `lands/quarters.json` and the old districts, by market, rest, feast, fire, curfew, famine, war, siege, plague, unrest.
- **What a quarter tells:** how many of its houses were open today, and two of them by name.
- **A curfew:** in a town's own trouble nobody crosses the town for a drink, and all are at home by the bell. Where the realm has a curfew by law (`TownCity.law_bell`, U's `RealmLawBook`) they go home before ten, those from another quarter first, and an inn's regulars stay where they sit till morning.
- **Fourteen are drawn** in a town's house, the keeper always among them.
- **Where the plan's quarters come in:** one function, `CityDay.quarter_of(building)`: `quarter` if the plan has it, else `district`.
- Evebrook (seed 1), 20:00, a day of rest: The Drover's Bed 33 (25 workshops, 5 market, 3 temple), Eydlaug's Alehouse 22 (all market).

## The table (by keys, near country, 25 December; `test_n_evening_e2e`)
| Seed | Place | 18:30 | 20:00 | 22:00 |
|---|---|---|---|---|
| 1 | Belabrook, village | 2 there, 4 things | 17, 6 | 8, 7 |
| 1 | Evebrook, town | 5, 4 | 50, 6 | 21, 7 |
| 1 | Beloias, hamlet | 1, 4 | 4, 6 | 3, 7 |
| 2 | Keluthas, Yrorwick, Draarwyn, hamlets | 2 to 3, 4 | 3 to 13, 6 | 2 to 7, 7 |
| 3 | Toromund, Draomere, Yrestead | 1 to 4, 4 | 4 to 25, 6 | 2 to 10, 7 |
| 4 | Coruric, Caelorwyn, hamlets | 0 to 2, 4 with the keeper | 4 to 6, 6 | 2, 7 |
| 5 | Fenarbrook, Uliamund, Evorias (its feast) | 1 to 5, 4 | 8 to 21, 6 | 2 to 11, 7 |

"Things": rows of the table's card he can press (hear, road, play, song, tale, drinks, bed), the counter's own not counted. Seed 4 was walked before the two early regulars were there.

## Found on the way
- **In every village whoever went to the inn of an evening stood on one spot in the middle of the green,** 18 to 21 o'clock (on batch 9; `VillageDay` took the record's sort of inn for a house). Cured; planted fault "green".
- **The inn's door had two cards,** the beds' (`SettlementServices`) and the house's (`TownLife`), and a step to the side decided which. The beds' card leads to the table and to the counter now.
- However small the place, four regulars sit in its inn every night, two of them late.

## A software picture
`game/world/settlement/tools/inn_look.gd` draws an inn's room with its people. Seen with it (llvmpipe / NOT GPU-verified): two inns, everybody on a bench or stool round the fire, knees free. The first version had people with their faces to the wall and two rows on one bed; a seat now wants room for the knees or a table before it.

## Not done
- He sits down himself, on the seat kept free for him, with the table's card (`RigActor.take_seat`, the motion lane; `claude/cloud-n-bench`), and walks off it. In a house without a bench he stands.
- The song is words; the inn's music is the world's own (AU), and does not know which song was called for.
- At most ten are drawn in a village's room, fourteen in a town's; whoever else is there is only counted.
