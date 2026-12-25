# Towns that make sense: the owner's order of 25 December, and how it is built

**The owner's words (25 Dec, 07:37 ET):** "Ensure the town building is logical; small villages and hamlet should be smaller and
arranged around common quarters, and if like precincts/'parts of a whole,' should have niches; a market town, an industry village,
etc (with respect to the local economy and environment). Similarly this should translate semi-fractally and pragmatically to bigger
cities, and kingdoms, with clustered 'market districts' (shops, stalls, banks), industrial sectors, clan quarters, a common area with
inns/restaurants, an 'old town'/noble area near the castle, etc."
Earlier the same day: squares must be "logical and organic", nothing cluttering an open centre; several building types for every size.

This page wins over older orders on the layout of settlements. It holds for NEW journeys only; old ones keep their places bit for bit.

## 1. One building stone: the QUARTER
A quarter is 4 to 9 houses round ONE common thing they share: a yard, a green, a well, a landing, a forge yard, a cloister, a lane of shops.
It has a purpose, a way in, an edge one can see (a turn of the street, an arch, a hedge, a change of ground), its own ground, its own people
and its own sound. Houses turn their fronts to the common thing. Everything that stands in it belongs to its purpose.
**The same rule at every size**, so that a city is made of places as readable as a hamlet:

| Size | Quarters | Buildings (guide, not a pin) | What it is |
|---|---|---|---|
| Farm | a part of one | 1 to 4 | house, barn, yard |
| Hamlet | 1 | 4 to 9 | one yard or green, one work |
| Village | 2 to 3 | 10 to 20 | a heart (inn, hall or shrine, well) and one or two work quarters |
| Town | 5 to 8 | 45 to 90 | market, craft, homes by people or clan, temple, gate and inns, the old core |
| City | 10 to 18 | as many as the frame bears | districts, each of 2 to 4 quarters |
| Seat of a realm | a city and its castle | | castle, old town and noble houses at its foot, court, garrison |

## 2. Every place has a NICHE, and it comes from its land and the Chronicle's economy
Market town at a crossing of roads; mining village at the mountain; smelting and smithing where ore, wood and water meet; fishing hamlet; ferry or
bridge place; mill village; woodcutters and charcoal burners; shepherds and weavers; vineyard or orchard; salt; pilgrims' place at a holy site; garrison at a border.
- The niche decides the heart, the work quarters, the goods on the stalls, the smells and sounds, what is told of it, and what it LACKS and buys from its neighbour.
- Neighbours complete each other: no two places of one near country with the same niche where the land allows another.
- One must see it from the road: smoke, wheel, nets, stacks, spoil heap, tower.

## 3. Where a quarter stands: reasons, not dice
- **Market district** where the main ways meet: hall, stalls in rows, shops with fronts, bank and money changer, weigh house. Dear shops nearest.
- **Inns, taverns, cookshops** between the main gate and the market, stables behind them: the common evening area.
- **Industry** by its need: tannery, dyers and shambles downstream; mills on the water; smiths and potters at the edge away from the houses' wind; stores by gate or quay.
- **Old town** round the first thing that stood there (keep, ford, shrine): narrow, crooked, small plots; later quarters straighter and wider.
- **Noble houses** between old town and castle, on the high ground, with gardens and walls.
- **Clan or people's quarters:** each with its own hall or shrine and court, its own house forms; a foreign quarter by the trade gate.
- **Temple** with its own close; **garrison** by gate and castle; **poor** on low ground and outside the wall; gardens and pens between and round about.
- Wealth falls with the distance from castle and market; density rises toward the market; the edge thins out into gardens, fields and lone farms.
- A place may lack a district: a poor or young town has fewer, a ruined one shows an empty one.

## 4. Who does what
- **worldgen (PC):** the quarter as the planner's unit, districts made of quarters, niches from land and economy, the squares (`market_place.gd`). Owns the layout.
- **CT:** `docs/cloud/ct/BUILDINGS.md`: per quarter kind which buildings (must, may), per people and wealth; which business in which quarter with what front.
- **W:** the niches: from the Chronicle's goods, ground and roads to one of about fifteen niches, what each makes, lacks and buys; as data and a pure function.
- **DG:** the missing bodies (chief's hall, meeting hall, bank, general store, stable, manor farm, then by CT's list).
- **FC, N:** who lives and works in each quarter by the hour; **MQ, Y, X:** their matters use the quarters by name; **interface:** quarters on the town's map and on signs.

## 5. Proof before it goes in
1. Plans from above, coloured by quarter with its purpose written in: ten seeds, all sizes, two peoples at least. A stranger must be able to say from the plan what the place lives by.
2. The audit's rows: each quarter has its common thing and a way in; each building belongs to its quarter's purpose or is a home; no industry upstream of the wells; no two neighbours of one niche where the land allows another; every shop has its front to a way.
3. Walks at eye height through one hamlet, one village, one town, one city; judged by the lead, then shown to the owner.
4. Time to plan a place not above today's; frames in the square not worse; old journeys unchanged.
