# Twenty interiors: does one play like the next? (cloud CT, 1 January)

The lead's question of 31 December: who lives or works here, what thing in the room tells it, what can he do here. Read from the houses as they are grown in two journeys from New Journey (`house_census.gd -- place=...`): the town **Caelawyn**
(Old Empire 4, fjordfolk, 70 houses) and the village **Draegard** (Free Cities 2, imperial, 37 houses). Number 3 of the country has no hamlets; the village stands for one. "He can" is the first of the house's own acts on its card.
**Bold: no two of the three could stand next door.** Plain: one of the three is missing or the neighbour's.

| # | House | Who | What tells it, in the room | He can |
| --- | --- | --- | --- | --- |
| 1 | Caelawyn: inn, a boat longhouse | the innkeeper | casks on their rack, a table along the wall, a guest's berth behind its screen | **ask for the room nobody takes** |
| 2 | Caelawyn: tavern, a boat longhouse | the host | casks, stools, two tables, no bed | **throw knucklebones at the back table** |
| 3 | Caelawyn: guildhall, a boat longhouse | the guild's master | the tally board with the book and the scales, chest and crates | **pay to join the guild** |
| 4 | Caelawyn: court, a boat longhouse | the judge | the high seat on its step, two rows of benches before it | **sit as a juror for the day** |
| 5 | Caelawyn: almshouse, a boat longhouse | the physician | berths in a row, a washstand | **have his wounds dressed** |
| 6 | Caelawyn: temple, a stave hall | the priest | candles, benches, lamps | **cast the lots before the altar** |
| 7 | Caelawyn: a family's boat longhouse | one of its families | the long fire, bed, weapons on the wall | visit them; nothing of its own to do |
| 8 | Caelawyn: smithy | the smith | the armour on its stand, the tools | **swing the sledge for an hour** |
| 9 | Caelawyn: gaol | the gaoler | bedroll and pot, the strongbox, his table | **pay a debtor's bail** |
| 10 | Caelawyn: stable in a naust | the stableman | **a boat**: wrong, the room is the boat shed's | sit the unbroken colt |
| 11 | Caelawyn: warehouse in a naust | the factor | **a boat**: the same room as 10 | rent a corner of the floor |
| 12 | Caelawyn: general shop in the market hall | the shopkeeper | a rug; no counter, no wares | haggle over the price of salt |
| 13 | Draegard: inn, an insula | the host and his family, on the top floor | the bar with mugs, tables, chimney; berths over it | **work the kitchen for his supper** |
| 14 | Draegard: shop, a taberna | the shopkeeper | counter, jars, the arch to the street; his rooms up the stairs | **lean on the counter and listen** |
| 15 | Draegard: an insula | a shopkeeper's family, a scribe, two porters | counter and scales; the scribe's desk; two berths behind boards | visit; nothing of their own to do |
| 16 | Draegard: a villa | a family of means | couches round the low table, mosaic, frescoes; the master's accounts; the shrine | visit; nothing of its own to do |
| 17 | Draegard: tailor in a villa | the tailor | **couches and accounts: the rooms of 16** | have a costume made |
| 18 | Draegard: cookshop in a villa | the cook | **the rooms of 16 once more** | the pie-eating contest |
| 19 | Draegard: court of law, a podium temple | the judge | the high seat, benches between columns | **nobody keeps it: no card, no act** |
| 20 | Draegard: bathhouse | nobody | its basins; no piece of furniture at all | **nobody keeps it: no card, no act** |

## What this says
- **Cured on the way** (rows 1 to 4): before this table a longhouse used as inn and as tavern had the same room, and so had guildhall and court. Each use has its own list now, and a test holds it for three forms (`test_house_fill` HF9).
- **The ones to do next, in this order:**
  1. **A business in an ordinary home** (17, 18, and the apothecary next to them): three villas side by side with three trades and one set of rooms. The use must come from who keeps the house on the first day, written down with the
     country so that it never changes under a journey.
  2. **Naust as stable and as warehouse** (10, 11): done, 1 January. Two stalls with their manger, hay, a saddle in the one; tally with scales, chest, sacks and barrels in the other; the boat stays in a fisher's home and in a fishery.
  3. **The market hall** (12): done, 1 January. The public scales on the floor, with a place for who keeps them, sacks and crates between the two stalls its builder had already drawn (they were no furniture to the census); upstairs the clerk's tally, desk and rolls.
  4. **Court and bathhouse of a village without a keeper** (19, 20): **the census was wrong, not the journey.** `house_census.gd` planned the businesses over the bare record; only over a town with its own people (`own_people`, as `TownLife` plans it) is every house
     past the tier's cap opened. In Draegard the court, the Hall of Pleas, and the baths, the Copper Tub, each have a keeper of the village, a card and acts (`test_keepers_live`). Tools and journey ask one function now (`TownSizes.as_met`), and `test_keepers` holds it.
     So column 2 and "he can" of other rows may name another keeper than the journey has: the table is the census's. The court had no judge's seat in truth, only benches round an altar: kept as a court the podium temple has the high seat now and no altar. What was empty was the bathhouse: it has towels, washstand, jars, stools and a lamp now besides its builder's two benches.
  5. **Homes** (7, 15, 16): one small thing to do in each that is theirs: read the scribe a letter, sit down to the family's table, light the shrine's lamp.
- Ours (CT): 1, 2, 4, 5. ROOMS: Belorgard's bakery and Marsh house, by the lead's word; the market hall (3) is an old builder's house: **who takes it?**
