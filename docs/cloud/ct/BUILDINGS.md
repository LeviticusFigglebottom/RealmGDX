# Which buildings stand where, and what each is for (cloud CT, 25 December; first table, for the owner's question)

**The answer in short.** No, not enough, and the reason is not a lack of buildings. **156 of 165 building types can be raised today** (the other nine are plain
houses, a well and a shrine, which other hands raise). The planner does not ask for them. It gives every people the same list, and it gives most
trades no house. So the cure is mostly a better list, and something in front of each door that says what is sold there; only ten bodies are really missing (section 6).

## 1. What is laid today (measured, `probe_building_kinds.gd`: one place of each size for each of ten peoples, seed 1, forty places)
| Size | Houses | Public houses | Between two peoples |
| --- | --- | --- | --- |
| hamlet | 13 | tavern, churchyard, granary | the same three |
| village | 23 to 30 | tavern, grove, barn, charcoal camp, sawmill, smithy, watchtower | the same seven |
| town | 60 to 73 | 17 kinds: tavern, chapel, temple, apothecary, two bakeries, barn, dyeworks, fishery, gaol, goldsmith, granary, guildhall, market hall, moot hall, smithy, warehouse, watchtower | the same 17, a riders' town and a hearthfolk town alike |
| city | 111 to 139 | 28 kinds | the same 28 |

**In all forty places there is one list for each size, whichever of the ten peoples lives there.** Said plainly: these are the sizes' own lists by one trade each; in a journey the Chronicle's plan of a
place adds a few of its own, which is why the lead's fifteen differ a little more. (Their walls and roofs do differ: `swap` gives a clan its blackhouse for the tavern. The LIST does not.) **Businesses that live in a home which looks like every other home:**
- **village:** general shop, apothecary, bakery, tavern beside the inn. **town:** bank, tavern, alchemist, cookshop, pawnbroker, gaming house, often the barracks.
- **city:** the **arena, the theatre, the academy, the town hall** (in ten of ten; with the riders in a yurt), bank, alchemist, cookshop, gaming house, wharf.

## 2. By size: what stands there, and what for
MUST: no place of the size is without it. TRADE, WEALTH, HISTORY: only where the reason is. Each people puts its own house for it (section 3). **New** against today in bold.

| Size | MUST | By TRADE | By WEALTH | By HISTORY |
| --- | --- | --- | --- | --- |
| **farm** (1 household, 3 to 5 roofs) | the house; **a byre or barn; a store** (granary, corn kiln, stabbur); well | dovecote, bees, shepherd's hut | poor: one roof for man and beast. Rich: **a yard closed on three sides, a dovecote** | burnt barn, a grave under a tree |
| **hamlet** (7 to 13) | homes, well, a table for strangers (tavern), wayside shrine, one workhouse of its trade | mill where wind or water is, charcoal camp, sawmill, mine, fishery, salt works, smithy (iron) | rich: **one big farm** the others work for | churchyard only where it is old |
| **village** (22 to 30) | inn, smith, healer, temple, watch, stable, shop; **the hall where it meets; the common store** | two workhouses of the trade, **not one**: grain has mill and granary, fish has fishery and smokehouse, stone has quarry and kiln, cloth has weaver and dye tubs | poor (0): no more. Common (1): bakery. Well off (2): **manor or rich farm**, brewery. Rich (3): **bath or chapel of its own** | palisade and beacon after raids, toll house on a border, gallows where the law sat, pilgrims' house at a holy place |
| **town** (62 to 78) | village's, and market hall, moot or council hall, court, gaol, granary, warehouse; **bank (exchange) in its own house; watch house; an inn AND a tavern; shambles** | guildhall, three to five workshops, those of its trade first | poor: **tenements, pawnbroker**. Rich: noble house, bath, goldsmith, **merchant's houses round the market** | wall and gate after war, plague house, almshouse, foreign quarter by the trade gate |
| **city** (110 to 140, 5 quarters) | town's, and barracks, keep or citadel, second temple, bath, library, two guildhalls, **theatre OR arena OR academy, each in its own house, by its people**; tenements | eight workshops, covered bazaar, wharf and shipyard at water | nobles' street, gaming house, glassworks | cathedral where a faith is seated, necropolis, statue of a siege |
| **seat of a realm** | city's, and **the people's own seat** (section 3), exchange as the mint, second barracks, embassy inn (caravanserai) | | | the last dynasty's house, now a gaol |

**Not two alike:** of TRADE, WEALTH and HISTORY a village gets two or three, by its own facts, and two villages of one country never the same set (as the shapes and the prides do it).

## 3. By people: what only they have
"has": can be raised today. "body": wants a new one, or its own look.

| People | Great house: village / town / seat | Works of their own | Never |
| --- | --- | --- | --- |
| **hearthfolk** | manor or tithe barn / moot hall on the green / palace: has | tithe barn, dovecote, lock-up and stocks, watermill, brewery early | |
| **clanfolk** | **the chief's hall in every village** (`clan_hall`; body: its form is a timbered mead hall) / tower house / broch: has | corn kiln, cattle fold for the tryst, holy well, broch as watch, hillfort | bank before a city: the chief holds the silver |
| **fjordfolk** | **mead hall** (`clan_hall`) / stave hall / stave hall: has | naust at water, stabbur, beacon, stave church, barrow | tenements |
| **imperial** | villa estate / **basilica on a forum** (body) / palace: has | **bath in every town and rich village**, columbarium on the road out, cistern, aqueduct in a city, castrum, arena, tenements early | moot hall |
| **fenfolk** | **polder hall** (body) / the same / eel house: has | windmill, smokehouse, dike chapel, boat landing in every place at water, flood store on piles | cellars, tannery in the place |
| **wellfolk** | court house / **court with a water garden** (body) / dome temple: has | covered well in the middle, caravanserai as the inn even in a village, covered bazaar for the market hall, wind houses, sky burial tower | tavern apart from the caravanserai |
| **steppe riders** | khan's tent, small / khan's tent / khan's camp: has | herders' camp, horse lines (posting house), felt makers, kurgan; workshops on wheels | gaol (a post), granary, warehouse of stone |
| **canopy kin** | **longhouse of the council** (body) / the same / **ziggurat court** (body) | rice barns on posts, spirit house, dance ground, canoe landing | stone keep |
| **hedgefolk** | moot burrow / the same, under the oldest tree / grove: has | hat houses as workshops, stone ring, wishing well, bee garden | gaol, barracks before a city |
| **forgefolk** | **hold hall in every village** / hold hall / hold hall with the temple in it: has | bellows house, mine head, vents, hall of the ancestors, rock store, two smiths before anything else | barn, windmill |

## 4. The 49 businesses: which house, and how he knows it from the street
**Four ways a door speaks**, all as things in front of it, so that they serve a cottage, a yurt and a stilt house alike: **S** a hanging sign with the trade's own
thing on it (no letters), **C** an open counter under an awning, **B** a work bench or rack outside, **Y** a yard with its goods. Today the shop house has one window like the next; no
business in a home shows anything.

| Business | House it should have | Front | Body |
| --- | --- | --- | --- |
| general shop | trading post, else a corner home | C: sacks, rope, pots; S pair of scales | has |
| inn | inn, wayside inn, caravanserai | S bed and lantern; Y rail and trough | has |
| tavern | tavern | S mug; B barrels and a bench | has |
| smith | smithy | B anvil, horseshoes; glow | has |
| cookshop | shambles in a town, else home | C: pots and smoke; S ladle | has |
| bakery | bakery | C: loaves; S pretzel | has |
| apothecary | apothecary | B: herb rack; S mortar | has |
| alchemist | alchemist | S flask; coloured glass in the window | has |
| armourer | armourer | B: a breastplate on a post | has |
| bowyer | bowyer | B: staves; Y a butt | has |
| tailor | weaver | C: bolts of cloth; S shears | has |
| brewery | brewery | Y barrels; S hop wreath | has |
| **bank** | **exchange, in every town of wealth 1 and up** | S three balls; barred window, a guard at the door | has, **never laid** |
| money changer | a table in the market hall or bazaar, no house | C: the scales | has |
| **pawnbroker** | home in the poor quarter | C: hung with other people's things | home |
| market hall | market hall, covered bazaar | open hall | has |
| stable | posting house, barn | Y rail, hay, a cart | has |
| temple | each people's | itself | has |
| hospital | almshouse, pilgrims' hospice | S white hand; bench outside | has |
| bathhouse | bathhouse | steam; S drop | has |
| **gaming house** | gaming house | S die; red lantern | has, **never laid** |
| library | library, printing house | S book | has |
| **academy** | academy, in a city that has one | itself | has, **never laid in a city** |
| guildhall | guildhall | its guild's banner | has |
| **theatre** | theatre | itself, bills on a board | has, **never laid in a city** |
| **arena** | arena, else none: no arena in a home | itself | has, **never laid** |
| courthouse | courthouse, basilica | S scales in stone; steps | has |
| gaol | gaol, lock-up | bars, stocks | has |
| barracks | barracks, watch house | B: a rack of spears | has |
| guard tower | watchtower, broch, beacon | itself | has |
| gatehouse | gatehouse, toll house | bar across the way | has |
| town hall | moot hall, council hall, clan hall | banner, notice board | has |
| warehouse | warehouse | Y crates, a hoist | has |
| wharf | wharf, fishery | itself; nets | has |
| shipyard | shipyard | itself | has |
| noble's house | noble mansion, manor, tower house | coat of arms, gate | has |
| slum lodging | tenement, shanty | washing, a broken lantern | has |
| mill, sawmill, charcoal burner, quarry, salt works | their own | themselves | has |
| tannery, potter, glassblower, cooper, goldsmith | their own | B or Y: hides, pots, glass in the window, hoops, a barred counter | has |
| churchyard, lighthouse | their own | themselves | has |

**Rule:** a public thing (arena, theatre, academy, town hall, bank, barracks) has its own house or is not in the place. A trade may live in a home, but never without its front.

## 5. Rich or poor, from the road
| Wealth | What he sees first | Doors | Ground |
| --- | --- | --- | --- |
| 0 | patched roofs, one house in eight empty, no lamp; the hall is the best house and needs a roof | fronts are a plank on two barrels | mud |
| 1 | sound roofs, a woodpile at every wall, one lamp at the hall | counters with an awning | gravel |
| 2 | a manor or rich farm on its own ground, dovecote, orchard; new wood | signs painted | gravel, setts at the square |
| 3 | a second great roof (bath, chapel, mill of stone), glass, flower tubs | signs gilt, lanterns | setts |

## 6. The ten bodies that matter most (please give out)
1. **Trade fronts:** 20 hanging signs and 18 counters, benches and yard sets, as voxel things for any house. **CT makes these itself, now.** They cure more doors than any house could.
2. **The clan chief's hall:** a long blackhouse, two hearths, cattle gate, shields under the eaves; loft for the men.
3. **The shop house of each people:** its own home with the street side open on a counter (blackhouse, boat house, insula, stilt house, court house, great yurt, tree house, burrow, hold house). One stroke set, nine forms.
4. **The rich farm:** house, byre and barn round a yard with a gate and a dovecote.
5. **The basilica on its forum** (imperial): two aisles, steps, a judge's niche; court and exchange in one.
6. **The longhouse of the council** (canopy kin): on posts, open sides, forty can sit, horned gables.
7. **The ziggurat court** (canopy kin's seat; the overgrown one in the wild shows what became of another).
8. **The court with a water garden** (wellfolk): blind walls outside, arcade and basin within.
9. **The polder hall** (fenfolk): on a mound, bell, the flood marks of three hundred years on its door post.
10. **The common oven and the wash house:** small, open, in the middle of a village; where people stand and talk.

## 7. How it gets into the game, and how far it is (`claude/cloud-ct-buildings`, not READY)
- **The lists are data:** `data/themes/fantasy/lands/place_works.json`: `must` by size, `trade`, `wealth`, and for each of the ten peoples `must`, `some` (one of them by the seed), `instead` (their house for a type), `only_from` (no bank with the clans below a city), and the form they give the new types. `PlaceWorks` makes a place's list of them; one call in worldgen's `SettlementCity._works`.
- **Only for journeys of country number 3** (`RegionSwitch.GROUNDED`), laid over the rules as worldgen's `village_shapes.json` is. A journey begun before keeps its towns to the last house.
- **A public thing has its own house or is not there** (`town_life.json`, `own_house_kinds`: arena, theatre, academy, town hall, bank, barracks, gaming house, library, hospital, bath).
- **Fronts:** `towns/fronts.json`, `TownFronts`: 25 signs with the trade's own thing and 18 counters, benches and yards (`tools/ai_props/aip_fronts.py`), beside the doors by the business that is really there; the goods are carried in when it shuts. In every country, old ones too: they move nothing.
- **Worldgen** lays the houses, chooses their ground and does the squares.
- **Tests:** `test_place_works` (no two peoples and no two villages with one list, each village its people's great house, no public thing in a home and none without its keeper, a bank in a town that is not poor, every duty met, a village still a village, the old journeys untouched; the old lists fail), `test_town_fronts`.

**What came of it, seed 1** (public houses only):
| | grain village | fishing village |
| --- | --- | --- |
| hearthfolk | meeting hall, granary, corn kiln, manor, brewery, chapel | meeting hall, granary, fishery, shambles, watermill, brewery |
| clanfolk | the chief's hall, corn kiln, holy well, manor, chapel | the chief's hall, corn kiln, stone ring, fishery, shambles |
| imperial | court, granary, columbarium, manor, brewery | court, granary, bath, fishery, shambles |
| fenfolk | moot hall on posts, windmill, stabbur, salt pans, manor | moot hall on posts, windmill, stabbur, salt pans, fishery, shambles |
| fjordfolk | mead hall, beacon, granary, manor | mead hall, stabbur, granary, fishery, shambles |

**Not done:** farms (one household) and seats of a realm; what comes by HISTORY beyond the Chronicle's own plan; new bodies 2 to 10 of section 6; rich and poor from the road (section 5) but for the fronts. Nothing here has been seen on a card or in a software picture yet.
