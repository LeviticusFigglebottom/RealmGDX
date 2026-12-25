# What a quarter is made of (cloud CT, 25 December; second draft, by `TOWNS_PLAN.md`)

**In short.** A place is made of quarters: 4 to 9 houses round one common thing. This page says for each kind of quarter which houses must and may stand in it, for which people
and purse, and which of the 49 businesses belongs there with what before its door. **The tables are made of the data the game reads** (`data/themes/fantasy/lands/quarters.json`; `tools/town_life/quarters_page.py`,
which also checks that they agree), so worldgen can take the file and leave the page.
**Must-houses take the place of homes; they are not added to them.** `homes` is the share of a quarter's houses that are plain homes.

**Why it was needed** (measured, forty places of ten peoples): there was ONE list of public houses for each size, whoever lived there; and the arena, the theatre, the bank and the academy stood in homes. 156 of 165
kinds of building can be raised today; the planner never asked for them.

## 1. The quarters
<!-- quarters:quarters -->
| Quarter | What for | Round what | MUST | MAY | Homes | Where | Seen from the way in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **the heart** (`heart`; village) | where everybody meets, eats and is judged | village well, bench, notice board | inn or caravanserai; moot hall or council hall or clan hall or courthouse or chapel | chapel, trading post, lockup, watchtower, apothecary, bakery. wealth 3: bathhouse | 45 % | where the ways meet | the inn's lantern, the hall's roof over the others |
| **the farmyard** (`farmyard`; hamlet, village, town) | one farm, or the big one the others work for | shepherd fold, water trough, hay rick and wain | farmstead or cottage; barn or stabbur | granary, corn kiln, smithy. wealth 2: manor house; wealth 3: manor house, granary | 60 % | on the fields' side | ricks, a dovecote, dung and hens |
| **the mill** (`mill_yard`; hamlet, village, town) | where the corn of the land becomes bread and beer | handcart, water trough | windmill or watermill; granary or corn kiln | bakery, brewery, barn, cooperage | 45 % | on the wind's hill or at the water | sails or a wheel, white doorsteps |
| **the landing** (`landing`; hamlet, village, town, city) | boats, nets and what comes in them | net poles, boat, drying rack, fish barrels | fishery or wharf | wharf, shambles, cooperage, warehouse, salt works, shipyard, lighthouse, tavern. poor: tenement | 45 % | on the bank | masts, nets on poles, gulls, smoke of the smokehouse |
| **the saw yard** (`saw_yard`; hamlet, village, town) | trees go in and beams come out | log pile, plank stack, woodpile | sawmill | charcoal camp, cooperage, bowyer, hunting lodge, warehouse | 50 % | at the wood's edge, by the way out | stacks of boards, blue smoke behind |
| **the pit head** (`pit_head`; hamlet, village, town) | stone and ore, and the men who bring them up | handcart, crates | mine head or quarry | kiln works, smithy, bellows house, tavern, lockup, warehouse. poor: tenement | 50 % | at the foot of the hill | the spoil heap, a hoist, red puddles |
| **the forges** (`forge_yard`; hamlet, village, town, city) | where ore, wood and water meet | forge yard, smith stock, water trough | smithy or bellows house | bellows house, charcoal camp, armourer, warehouse, goldsmith | 45 % | at the edge, away from the homes' wind | glow at night, hammering by day |
| **the fold and the looms** (`fold`; hamlet, village, town) | sheep on the one side, cloth on the other | shepherd fold, washing line | weaver or dyeworks | dyeworks, barn, warehouse, shambles. wealth 2: guildhall | 55 % | on the pasture's side | coloured cloth on lines, bleating |
| **the posting yard** (`posting_yard`; hamlet, village, town) | carts change horses, and men change coin | hitching rail, water trough, notice board | posting house or trading post | trading post, toll house, warehouse, smithy, tavern | 45 % | on the through road, at the way in | carts, a rail of horses, a bar across the road |
| **the orchard** (`orchard_yard`; hamlet, village, town) | rows of trees, a press, and a cellar that is never quite empty | tree ring, beehive garden, barrels | brewery; barn or stabbur | farmstead, cooperage, granary, trading post. wealth 2: manor house; wealth 3: manor house | 55 % | on the sunny side, its trees up to the houses | trees in rows, baskets, wasps in autumn |
| **the pans** (`salt_pans`; hamlet, village, town) | white water, white heaps, and thirst | crates, handcart | salt works | warehouse, cooperage, shambles, tavern, lockup. poor: tenement | 45 % | on the flat, by the brine | white heaps under roofs, steam of the boiling sheds |
| **the pilgrims' close** (`pilgrims_close`; hamlet, village) | who comes for the holy place sleeps, eats and buys a candle here | wayside shrine, bench, flower tubs | chapel or temple or holy well or stone circle; pilgrim hospice or inn | trading post, churchyard, almshouse, brewery. wealth 3: monastery | 40 % | at the end of the pilgrims' road | staffs against a wall, candles, a queue |
| **the post** (`post`; hamlet, village) | a palisade, a yard, and somebody awake | training yard, roadside well | watch house or barracks | watchtower, lockup, smithy, toll house, barn, tavern. wealth 2: fortified manor | 35 % | across the road at the border | sharpened stakes, a beacon, men who look first |
| **the great pens** (`pens`; hamlet, village, town) | cattle and horses, bought by the head | shepherd fold, water trough, hitching rail | barn or stabbur or posting house | posting house, tannery, shambles, weaver, tavern, trading post. wealth 2: manor house | 50 % | at the pasture's edge, on the drove road | dust, lowing, a rail to sit on |
| **the frames** (`hide_yard`; hamlet, village) | furs, hides and the men who know where the tracks go | washing line, woodpile | hunting lodge or tannery | tannery, trading post, weaver, shambles, bowyer | 55 % | on the wood's side, downwind | hides on frames along the lane, dogs |
| **the market green** (`market_green`; village) | one day in seven it is a town | market cross, market stall, bench | trading post or market hall | toll house, bakery, weaver, shambles, warehouse. wealth 2: guildhall; wealth 3: exchange | 40 % | where the roads meet, wide enough for carts | a cross on steps, posts for the stalls, ruts |
| **the market** (`market`; town, city, seat) | buy, sell, change and borrow | market cross, market stall | market hall or covered bazaar; exchange | trading post, bakery, apothecary, weaver, goldsmith, merchant house, guildhall, shambles. wealth 2: goldsmith, merchant house; wealth 3: goldsmith, merchant house, printing house | 35 % | where the main ways cross | stalls in rows, awnings, the hall's roof |
| **the inns** (`inns`; town, city, seat) | where a town spends its evenings | market fountain, bench, lamp post | inn or caravanserai; tavern; posting house or barn | tavern, bathhouse, gaming house, shambles, theatre. wealth 2: bathhouse, gaming house; wealth 3: bathhouse, gaming house, theatre | 35 % | between the main gate and the market, stables behind | lanterns, benches outside, music |
| **the old town** (`old_core`; town, city, seat) | round the first thing that stood here | village well, tree ring | moot hall or council hall or clan hall | chapel, library, stone keep, courthouse, alchemist, guildhall | 60 % | round the ford, the keep or the shrine | crooked lanes, small plots, old roofs |
| **the noble houses** (`noble`; town, city, seat) | gardens, gates, and nobody in a hurry | garden, tree ring, flower tubs | noble mansion or manor house or tower house | noble mansion, chapel, library, academy, goldsmith | 20 % | between the old town and the castle, on the high ground | walls with trees behind them, a coat of arms |
| **the temple close** (`temple`; town, city, seat) | quiet, bells, the sick and the dead | flower tubs, bench | temple or cathedral or monastery | churchyard, almshouse, pilgrim hospice, library, columbarium, monastery. wealth 3: cathedral | 25 % | on the high ground, with its own gate | the great roof, a wall, yews |
| **the lanes of the crafts** (`craft`; town, city, seat) | each trade with its sign, a guild over them | roadside well, handcart | guildhall | weaver, cooperage, bowyer, armourer, pottery, goldsmith, printing house, glassworks, smithy | 50 % | behind the market | a row of signs, open shutters, chips on the ground |
| **the works** (`industry`; town, city, seat) | what stinks, burns or thunders | woodpile, barrels, crates | tannery or dyeworks or kiln works or shambles | tannery, dyeworks, shambles, kiln works, glassworks, brewery, bellows house, tenement | 35 % | downstream and downwind, never above a well | smoke, vats, coloured water |
| **the stores** (`stores`; town, city, seat) | what the town eats next winter | crates, handcart | warehouse; granary or stabbur | warehouse, trading post, toll house, watch house | 25 % | by the gate or the quay | hoists, broad doors, cats |
| **a people's own quarter** (`clan`; village, town, city, seat) | one people, its hall, its court, its houses | roadside campfire, bench | clan hall or moot hall or council hall or ancestor hall | chapel, weaver, smithy, ancestor hall | 75 % | with its own way in, an arch or a gate post | its own roofs, its own sign over the way in |
| **the homes** (`homes`; village, town, city, seat) | where people live, and lend each other salt | village well, washing line, bench | homes alone | bakery, chapel, apothecary, tavern | 85 % | behind all the others | a well, washing, children |
| **the foreigners' quarter** (`foreign`; city, seat) | who came with the caravans and stayed | market fountain, market stall | caravanserai or trading post | temple, covered bazaar, warehouse, merchant house | 55 % | by the trade gate | another people's roofs, another food's smell |
| **the low quarter** (`poor`; town, city, seat) | who has nothing, and who lives off them | roadside well, washing line | tenement or shanty | tenement, shanty, gaming house, almshouse, tavern, plague house | 60 % | on the low ground and outside the wall | leaning roofs, one lamp, mud |
| **the garrison** (`garrison`; town, city, seat) | drill, watch and the town's locked doors | training yard, roadside well | barracks or watch house; gaol or lockup | watchtower, armourer, courthouse, gatehouse, barn | 20 % | by the main gate and the castle | a yard of posts and straw men, spears in a rack |
| **the castle** (`castle`; city, seat) | who rules here | training yard, roadside well | stone keep or citadel or concentric castle or fortified manor or palace | barracks, chapel, armourer, granary, council hall, barn. wealth 3: palace | 0 % | on the height, its gate to the old town | towers over everything |
| **the games** (`games`; city, seat) | bouts, plays and wagers | notice board, bench | arena or theatre | theatre, tavern, gaming house, barn | 30 % | by a gate, with room for a crowd | a ring of banks, bills on a board |
<!-- /quarters -->
Reading it: "or" means one of them stands there, the first unless the place has another already. The common thing is first in its list; the others stand round it and leave the way through free.

## 2. A place of each size
<!-- quarters:sizes -->
| Size | Quarters | Always | By its niche | Also, by wealth and seed |
| --- | --- | --- | --- | --- |
| hamlet, 4 to 9 houses | 1 | - | 1 work quarter | - |
| village, 10 to 20 houses | 2 to 3 | heart | 1 work quarter | farmyard, clan, homes |
| town, 45 to 90 houses | 5 to 8 | market, inns, old core, homes | 1 work quarter | craft, temple, clan, stores, garrison, industry, noble, poor |
| city | 10 to 18 | market, inns, old core, craft, temple, industry, stores, garrison, homes, homes, noble | 1 work quarter | clan, foreign, poor, games, castle |
| seat | 12 to 20 | castle, noble, old core, market, inns, craft, temple, industry, stores, garrison, clan, foreign, homes, homes | 1 work quarter | poor, games |
<!-- /quarters -->
- **A village** of 10 to 20 houses: the heart (6 to 8), its niche (4 to 7), and perhaps a farmyard, its people's own quarter or homes. **Its duties are bed, shop and hall** (lead, 25 December); healer and shrine live in a home or the hall; smith, stable and watch
  come with a niche or not at all, and the board and the people name the nearest. A hamlet keeps a bed for the night.

**The niches** (cloud W's sixteen, `lands/niches.json`; the seven trades under them are the way back):
<!-- quarters:niches -->
| Niche or trade | Work quarters |
| --- | --- |
| grain | the mill, the farmyard |
| fish | the landing |
| timber | the saw yard |
| stone | the pit head |
| iron | the forges, the pit head |
| cloth | the fold and the looms, the farmyard |
| trade | the posting yard |
| farms | the farmyard, the mill |
| mill | the mill |
| orchard | the orchard |
| fishing | the landing |
| salt | the pans |
| wood | the saw yard |
| trappers | the frames |
| quarry | the pit head |
| mine | the pit head, the forges |
| forges | the forges |
| sheep | the fold and the looms |
| herds | the great pens |
| market | the market green, the posting yard |
| crossing | the posting yard |
| pilgrims | the pilgrims' close |
| garrison | the post |
<!-- /quarters -->

## 3. What only a people has
<!-- quarters:peoples -->
| People | Its own quarter | Its must-houses | Elsewhere otherwise |
| --- | --- | --- | --- |
| **hearthfolk** | the green: round village well, tree ring, bench | moot hall | **heart**: also lockup, brewery |
| **clanfolk** | the clan's close: round roadside campfire, shepherd fold | clan hall; may: corn kiln, holy well | **market**: market hall, no bank below a city: the chief holds the silver. **old core**: also tower house, stone circle. **heart**: clan hall; inn |
| **fjordfolk** | the long hall's yard: round roadside campfire, bench | clan hall; may: stabbur | **landing**: also stabbur, beacon. **poor**: stabbur. **heart**: clan hall; inn |
| **imperial** | the insulae: round market fountain | tenement | **the forum**: courthouse; council hall, also columbarium, library, bathhouse. **inns**: inn; tavern; bathhouse. **games**: arena. **heart**: inn; courthouse, also columbarium, bathhouse |
| **fenfolk** | the mound: round roadside campfire, bench | moot hall; may: windmill, stabbur | **industry**: dyeworks or brewery, no tannery on the water they drink. **mill yard**: windmill; stabbur |
| **wellfolk** | the well court: round roadside well, tree ring | council hall; may: cistern, holy well | **market**: covered bazaar; exchange. **inns**: caravanserai; bathhouse. **heart**: caravanserai; council hall, also cistern. **temple**: also mystery sanctum, sky burial tower |
| **steppe riders** | the ring of tents: round roadside campfire, hitching rail | council hall; may: herder camp | **farmyard**: herder camp. **the horse lines**: watch house; posting house, no gaol: a post. **stores**: trading post. **poor**: herder camp. **the wrestling ring**: arena. **mill yard**: herder camp; bakery |
| **canopy kin** | the dance ground: round roadside campfire, tree ring | council hall; ancestor hall | **the steps**: temple citadel. **poor**: dyeworks. **heart**: inn; moot hall, also ancestor hall |
| **hedgefolk** | the ring: round tree ring, village well | moot hall; stone circle; may: holy well | **garrison**: watch house; lockup. **industry**: brewery or kiln works, no tannery, no shambles. **the oldest grove**: grove sanctuary |
| **forgefolk** | the hold's court: round forge yard, smith stock | council hall; ancestor hall | **the row of vents**: guildhall; armourer, also bellows house. **farmyard**: granary; barn. **mill yard**: bellows house; granary. **heart**: council hall; inn, also bellows house |
<!-- /quarters -->

## 4. The businesses: house, quarter, sign and front
A post with the trade's own thing stands by the door, its arm over the street, its face along it, no letters; a counter, bench or yard stands beside the door while the house is open. All of them are made (25 signs, 18 fronts) and stand at the doors now, whatever people's house is behind.
<!-- quarters:businesses -->
| Business | Its house | Quarters | Sign | Front |
| --- | --- | --- | --- | --- |
| general shop | shop house, trading post, market cross (its own, else a home with its front) | heart, posting yard, orchard yard, pilgrims close, pens, hide yard, market green, market, stores, homes, foreign | shop | goods |
| inn | inn, wayside inn, posting house (its own, else a home with its front) | heart, pilgrims close, inns, foreign | inn | hay |
| tavern | tavern, inn, gaming house (its own, else a home with its front) | heart, landing, pit head, posting yard, salt pans, post, pens, inns, homes, poor, games | tavern | barrels |
| smith | smithy, smithy house, bellows house (its own, else a home with its front) | farmyard, pit head, forge yard, posting yard, post, craft, industry, clan | smith | smith |
| cookshop | shambles, shop house, tenement (its own, else a home with its front) | landing, fold, salt pans, pens, hide yard, market green, market, inns, industry | cookshop | food |
| bakery | bakery (its own, else a home with its front) | heart, mill yard, market green, market, homes | bakery | bread |
| apothecary | apothecary, alchemist (its own, else a home with its front) | heart, market, temple, homes | apothecary | herbs |
| alchemist | alchemist, apothecary, mystery sanctum (its own, else a home with its front) | old core | alchemist | glass |
| armourer | armourer, smithy house, bellows house (its own, else a home with its front) | forge yard, craft, garrison, castle | armourer | arms |
| bowyer | bowyer, hunting lodge (its own, else a home with its front) | saw yard, hide yard, craft | bowyer | bows |
| tailor | weaver, dyeworks, shop house (its own, else a home with its front) | fold, pens, hide yard, market green, market, craft, industry, clan | tailor | cloth |
| brewery | brewery, granary (its own, else a home with its front) | mill yard, orchard yard, pilgrims close, industry | brewery | barrels |
| bank | exchange (only its own) | market green, market | bank | - |
| money changer | exchange, covered bazaar (its own, else a home with its front) | market, foreign | bank | coin |
| pawnbroker | shop house, tenement, townhouse row (its own, else a home with its front) | market, homes, poor | pawnbroker | pawn |
| market hall | market hall, covered bazaar, exchange (its own, else a home with its front) | market green, market, foreign | shop | crates |
| stable | posting house, barn, caravanserai (its own, else a home with its front) | farmyard, mill yard, fold, posting yard, orchard yard, post, pens, inns, stores, garrison, castle | stable | hay |
| temple | chapel, temple, cathedral (its own, else a home with its front) | heart, pilgrims close, old core, noble, temple, clan, homes, foreign, castle | itself | - |
| hospital | pilgrim hospice, almshouse, plague house (only its own) | pilgrims close, temple, poor | hospital | herbs |
| bathhouse | bathhouse, cistern (only its own) | heart, inns | bathhouse | - |
| gaming house | gaming house (only its own) | inns, poor, games | gaming house | - |
| library | library, printing house, monastery (only its own) | market, old core, noble, temple, craft | library | - |
| academy | academy, library, monastery (only its own) | old core, noble | itself | - |
| guildhall | guildhall, moot hall, exchange (its own, else a home with its front) | fold, market green, market, old core, craft, foreign | guildhall | - |
| theatre | theatre, anatomy theatre (only its own) | inns, games | itself | - |
| arena | arena (only its own) | garrison, games | itself | - |
| courthouse | courthouse, moot hall, council hall (its own, else a home with its front) | heart, old core, garrison | itself | - |
| gaol | gaol, lockup, watch house (its own, else a home with its front) | heart, pit head, salt pans, post, garrison | itself | - |
| barracks | barracks, watch house, fortified manor (only its own) | post, old core, garrison, castle | barracks | arms |
| guard tower | watchtower, wall tower, beacon (its own, else a home with its front) | heart, post, stores, garrison | itself | - |
| gatehouse | gatehouse, toll house, palisade (only its own) | posting yard, post, market green, stores, garrison | itself | - |
| town hall | moot hall, council hall, clan hall (only its own) | heart, old core, clan, castle | itself | - |
| warehouse | warehouse, granary, caravanserai (its own, else a home with its front) | farmyard, mill yard, landing, saw yard, pit head, forge yard, fold, posting yard, orchard yard, salt pans, market green, stores, foreign, castle | itself | crates |
| wharf | wharf, fishery, sea wall (its own, else a home with its front) | landing | itself | nets |
| shipyard | shipyard (only its own) | landing | itself | - |
| noble house | noble mansion, manor house, tower house (its own, else a home with its front) | farmyard, orchard yard, pens, noble, castle | itself | - |
| slum lodging | tenement, shanty (its own, else a home with its front) | pit head, salt pans, industry, poor | inn | - |
| mill | watermill, windmill, corn kiln (only its own) | farmyard, mill yard | itself | - |
| sawmill | sawmill (only its own) | saw yard | itself | - |
| charcoal burner | charcoal camp (only its own) | saw yard, forge yard | itself | - |
| quarry | quarry, mine head (only its own) | pit head | itself | - |
| saltworks | salt works (only its own) | landing, salt pans | itself | - |
| tannery | tannery (only its own) | pens, hide yard, industry | tannery | hides |
| potter | pottery, kiln works (only its own) | pit head, craft, industry | potter | pots |
| glassblower | glassworks (only its own) | craft, industry | itself | glass |
| cooper | cooperage (only its own) | mill yard, landing, saw yard, orchard yard, salt pans, craft | cooper | barrels |
| goldsmith | goldsmith (only its own) | forge yard, market, noble, craft | goldsmith | - |
| churchyard | churchyard, crypt, ossuary (only its own) | pilgrims close, temple | itself | - |
| lighthouse | lighthouse (only its own) | landing | itself | - |
<!-- /quarters -->
A public thing ("only its own") has a house of its own or is not in the place.

## 5. Rich or poor, from the road
| Wealth | What he sees first | Doors | Ground |
| --- | --- | --- | --- |
| 0 | patched roofs, an empty house, no lamp; the hall is the best house and needs a roof | a plank on two barrels | mud |
| 1 | sound roofs, a woodpile at every wall, one lamp at the hall | counters with an awning | gravel |
| 2 | a manor or a rich farm on its own ground, an orchard; new wood | signs painted | gravel, setts at the common thing |
| 3 | a second great roof (bath, chapel, stone mill), glass, flower tubs | signs gilt, lanterns | setts |

## 6. The bodies that matter most (DG)
Chief's hall, meeting hall, bank, general store, stable and manor farm are with DG by the plan. Then, in this order:
1. **The shop house of each people:** its own home with the street side open on a counter (blackhouse, boat house, insula, stilt house, court house, great yurt, tree house, burrow, hold house). One stroke set, nine forms.
2. **The common oven and the wash house:** small, open; for `heart` and `homes`, where people stand and talk.
3. **The way into a quarter:** an arch, a gate post, a hedge with a gap, by people; without it a quarter has no edge.
4. **The basilica on its forum** (imperial, `old_core`): two aisles, steps, a judge's niche.
5. **The longhouse of the council** (canopy kin, `clan`): on posts, open sides, forty can sit, horned gables.
6. **The court with a water garden** (wellfolk): blind walls outside, arcade and basin within.
7. **The polder hall on its mound** (fenfolk): a bell, the flood marks of three hundred years on the door post.
8. **The ziggurat court** (canopy kin's seat).
9. **The smokehouse** (`landing`) and **the row of vats** (`industry`): today a shambles and a dyeworks stand for them.
10. **The weigh house** (`market`): the scales everybody trusts, on four posts.

## 7. Ground and things that nobody has made yet
What each quarter wants beside the houses, so that one sees from the way in what it is (for the lead and DG; the first of each row matters most):
<!-- quarters:wants -->
| Quarter | Wanted |
| --- | --- |
| the heart | common oven |
| the farmyard | a dung heap; a yard wall with a gate |
| the mill | a sack hoist; white dust on the ground |
| the landing | a jetty; a smokehouse |
| the saw yard | a saw pit |
| the pit head | a spoil heap; a hoist |
| the forges | a slag heap |
| the fold and the looms | dye vats; a shearing floor |
| the posting yard | a bar across the road |
| the orchard | a fruit press; trees in rows; ladders and baskets |
| the pans | pans of brine; heaps of salt; a boiling shed |
| the pilgrims' close | a candle stand |
| the post | a gate in a palisade for a village; a rack of spears |
| the great pens | great pens of rails; a loading ramp |
| the frames | hides on frames along a lane |
| the market green | stall posts for days without a market |
| the market | a weigh house |
| the inns | tables outside |
| the old town | a first stone or ford mark |
| the noble houses | a garden wall with a gate |
| the temple close | a close's wall with its gate |
| the lanes of the crafts | chips, shavings and offcuts by trade |
| the works | a row of vats; a drain that shows its colour |
| the stores | a loading beam |
| a people's own quarter | an arch or gate post by people |
| the homes | a wash house |
| the foreigners' quarter | a string of lanterns by people |
| the low quarter | a lean-to of rags and boards |
| the garrison | straw men; a rack of spears |
| the castle | a gate court |
| the games | benches in a ring |
<!-- /quarters -->

## 8. How it gets into the game, and whose
- **Worldgen** makes the quarters and lays them; it reads `lands/quarters.json`. **CT** keeps that file, the businesses and the fronts. **W** gives each place its niche. Only for journeys of country number 3 and later.
- **Until quarters are laid,** `claude/cloud-ct-buildings` has the step before: a list for each place by people, trade and purse (`lands/place_works.json`, `PlaceWorks`), proved on ten peoples and on New Journey seed 1 by keys, the owner's old journeys whole. Its houses take the place of homes since worldgen's word of 12:45 (`PW8`). It chooses houses, not where they stand: once quarters are laid, the quarters' file
  takes its place. What stays of the branch in any case: no public thing in a home, the bank before the money changer, a people's own names for its hall, temple and inn, signs and counters, fish cheap with fishers.
- **Strip before a door:** counters stand 0.4 to 1.4 m out, to the door's one side, a sign 0.5 m out on the other. A bench against the wall is welcome on the sign's side.
- Nothing here has been seen on a card or in a software picture yet.
