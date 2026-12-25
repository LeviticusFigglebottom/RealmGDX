# What each place lives by (cloud W, 25 December)

The owner's order (`docs/cloud/TOWNS_PLAN.md`, 2): each settlement has ONE niche out of its land, the Chronicle and its roads; what it makes, what it lacks and from which
neighbour it gets it; no two alike in one near country where the land allows another.

**Result.** Twenty countries of all six presets, sixty places: no niche twice in any country, no trade twice (so MQ's matters, one a trade, do not repeat either). Thirteen of the sixteen niches
occur; salt, orchards and bridge places need lands these twenty have not, or a neighbour less.

**How it is found** (`TownNiches`, `data/themes/fantasy/lands/niches.json`: every number, noun and word is there, none in the code)
1. Each place is scored for each niche: what its biome yields, and its special goods (salt, cider, furs); the ground (water, hills within 320 m, flat land, woods); the ways (highroad, lanes, a bridge); what lies near (an old mine, a holy place);
   its size, whether it is the country's biggest; whether another realm begins behind it; why the Chronicle says it was founded.
2. The strongest claim in the country is granted first. A niche already taken goes to nobody else while another is worth a quarter of that place's best; a trade already taken counts less than half.
3. A town may be something of a second thing, a city of three more. `sure` over 0.5: it does what it does best; under it: a neighbour has that.
4. `lacks`: the three goods it needs most and its land gives least, from the nearest place that has them, else from far off (the long carts, `ROAD_DAYS.md`).

Whole numbers and one small draw of the seed: the same on every machine (row TN4 pins the answer). It takes **4 ms a country at most**, besides the reading of the ground.

**On a settlement's profile and record:** `niche`, `niche_more`, `makes`, `wares`, `lacks` [{good, from, at, m}], `sure`, `niche_why`. `TownNiches.label(id, size)`, `.reasons(record)` and `.say(...)` give the words.
**Old journeys:** the niche gives trade and goods only in a country of number 4 or later (`TownNiches.FROM`); before that it is read out of the trade the place was built for, and nothing else changes.
**Not in it yet:** coast (these countries have none), the prices of the day (a store a history left full says nothing about what a place lives by), Belorgard itself.

## The sixteen
| Id | People say | Trade it is built as | Sells | Sends for | Seen from the road |
| --- | --- | --- | --- | --- | --- |
| `farms` | farming | grain | grain | tools and weapons, timber, stone, cloth | ricks and barns |
| `mill` | mill | grain | grain, ale | stone, tools and weapons, timber, cloth | a wheel or sails over the roofs |
| `orchard` | orchard | grain | fine things, grain | timber, tools and weapons, meat and fish, cloth | rows of trees up to the first houses |
| `fishing` | fishing | fish | meat and fish | grain, timber, cloth, tools and weapons | nets on poles, smoke of the smokehouse |
| `salt` | salt | fish | meat and fish, fine things | grain, timber, cloth, tools and weapons | white pans, white heaps, boiling sheds |
| `wood` | woodcutters' | timber | timber, charcoal | grain, iron, meat and fish, cloth | stacks of boards, blue smoke behind |
| `trappers` | trappers' | cloth | cloth, meat and fish | grain, iron, tools and weapons, timber | hides on frames along the lane |
| `quarry` | quarry | stone | stone | grain, meat and fish, tools and weapons, timber | a bitten hill and white dust |
| `mine` | mining | iron | iron, stone | grain, timber, meat and fish, cloth | a spoil heap, a hoist, red puddles |
| `forges` | forge | iron | tools and weapons, iron | iron, timber, grain, meat and fish, cloth | glow at night, hammering by day |
| `sheep` | weavers' | cloth | cloth, wool | grain, tools and weapons, timber, fine things | coloured cloth on lines |
| `herds` | herders' | cloth | meat and fish, cloth | grain, timber, tools and weapons, fine things | pens as big as the village |
| `market` | market | trade | fine things, cloth | grain, meat and fish, timber, stone | stalls in rows, awnings, a hall's roof |
| `crossing` | bridge | trade | cloth, tools and weapons | grain, meat and fish, timber, stone | carts waiting at the water |
| `pilgrims` | pilgrims' | trade | fine things | grain, cloth, meat and fish, timber | a tower with a bell, and beds to let |
| `garrison` | garrison | iron | tools and weapons | grain, meat and fish, iron, cloth, timber | a palisade and somebody on it |

## Twenty countries
Made by `game/world/settlement/tools/niche_table.gd`. "Sends for" without a name: from far off.

**Seed 1, free_cities**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Wilaemere | town, clanfolk | deepwood | **market town** | 44 | woodcutters' town | luxury goods, cloth, timber (everything) | grain, meat & fish (Uliias, 0.7 km), stone | it is the biggest place far and wide; the roads meet there |
| Belorgard | village, clanfolk | mixed forest | **woodcutters' village** | 100 |  | timber, charcoal (charcoal, boards) | grain, iron, cloth (Wilaemere, 1.0 km) | its land gives timber; the wood stands at its door; it was founded for that |
| Uliias | hamlet, fjordfolk | fen | **fishing hamlet** | 44 |  | meat & fish (eels, smoked fish) | cloth (Wilaemere, 0.7 km), timber (Wilaemere, 0.7 km), grain | it lies at the water; its land gives meat & fish; its land has eels |

**Seed 2, frontier_colonies**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Ulaemund | village, clanfolk | karst | **quarry village** | 71 |  | stone (lime, cut stone) | grain, tools & weapons, meat & fish (Halilmere, 0.8 km) | its land gives stone; the hill begins behind it; its land has lime |
| Halilmere | village, hearthfolk | fen | **fishing village** | 85 |  | meat & fish (eels, smoked fish) | timber (Wiloven, 1.2 km), grain, cloth | it lies at the water; its land gives meat & fish; its land has eels |
| Wiloven | hamlet, hearthfolk | mixed forest | **woodcutters' hamlet** | 78 |  | timber (charcoal, boards) | grain, iron, cloth | its land gives timber; the wood stands at its door; its land has charcoal |

**Seed 3, shattered_provinces**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Eliford | hamlet, clanfolk | steppe | **herders' hamlet** | 87 |  | meat & fish (horses, kumis) | timber, grain (Zanodor, 0.5 km), tools & weapons | its land gives meat & fish; its land has horses; its ground is flat and open |
| Ulormund | town, clanfolk | temperate meadow | **market town** | 60 | farming town | luxury goods, cloth, grain (everything) | meat & fish (Eliford, 1.0 km), timber, stone | it is the biggest place far and wide; its land gives cloth |
| Zanodor | town, clanfolk | temperate meadow | **mill town** | 63 |  | grain, ale (flour, beer) | stone, tools & weapons, timber | its land gives grain; it lies at the water; it was founded for that |

**Seed 4, dark_age**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Bramarmund | village, imperial | fen | **farming village** | 28 |  | grain (corn) | tools & weapons (Fenawick, 0.9 km), timber, stone | its ground is flat and open |
| Fenawick | city, clanfolk | pine upland | **forge city** | 74 | market city | tools & weapons, iron, luxury goods (ploughshares, blades) | grain (Bramarmund, 0.9 km), cloth (Rosormar, 1.1 km), meat & fish | its land gives timber; the wood stands at its door; it was founded for that |
| Rosormar | hamlet, clanfolk | highland moor | **weavers' hamlet** | 58 |  | cloth (wool, cloth) | grain (Bramarmund, 1.2 km), timber, tools & weapons (Fenawick, 1.1 km) | its land gives cloth; its land has wool; its ground is flat and open |

**Seed 5, daggerfall_classic**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Caelemar | hamlet, fjordfolk | steppe | **herders' hamlet** | 86 |  | meat & fish (horses, kumis) | timber (Torarfell, 1.1 km), grain, tools & weapons | its land gives meat & fish; its land has horses; its ground is flat and open |
| Torarfell | village, clanfolk | birch hills | **woodcutters' village** | 74 |  | timber, charcoal (birch tar, boards) | grain, iron, meat & fish (Caelemar, 1.1 km) | its land gives timber; the wood stands at its door; it was founded for that |
| Wiliaven | hamlet, clanfolk | necropolis plain | **quarry hamlet** | 95 |  | stone (grave goods, cut stone) | meat & fish (Caelemar, 1.0 km), grain, timber (Torarfell, 0.6 km) | the hill begins behind it; its land gives stone; its land has grave goods |

**Seed 6, old_empire**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Elunstead | hamlet, hearthfolk | mixed forest | **woodcutters' hamlet** | 99 |  | timber (charcoal, boards) | grain (Variagard, 0.5 km), iron (Belunric, 1.1 km), cloth | its land gives timber; the wood stands at its door; its land has charcoal |
| Variagard | village, hearthfolk | temperate meadow | **mill village** | 60 |  | grain, ale (flour, beer) | tools & weapons (Belunric, 1.4 km), stone, timber (Elunstead, 0.5 km) | its land gives grain; it lies at the water; the hill begins behind it |
| Belunric | village, hearthfolk | birch hills | **forge village** | 23 |  | tools & weapons, iron (ploughshares, blades) | grain (Variagard, 1.4 km), timber (Elunstead, 1.1 km), meat & fish | its land gives timber; the wood stands at its door |

**Seed 7, free_cities**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Torostead | town, fenfolk | pine upland | **woodcutters' town** | 66 | forge town | timber, charcoal, tools & weapons (resin, boards) | grain (Norimere, 1.3 km), iron, cloth | its land gives timber; the wood stands at its door; it was founded for that |
| Norimere | town, fenfolk | temperate meadow | **mill town** | 71 | fishing town | grain, ale, meat & fish (flour, beer) | tools & weapons (Torostead, 1.3 km), stone, timber (Torostead, 1.3 km) | its land gives grain; it lies at the water; the hill begins behind it |
| Evawick | village, fenfolk | birch hills | **garrison village** | 34 |  | tools & weapons (boots and blades) | grain (Norimere, 1.3 km), meat & fish (Norimere, 1.3 km), iron | another realm begins behind it; the hill begins behind it |

**Seed 8, frontier_colonies**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Ashilstead | village, fenfolk | temperate meadow | **farming village** | 53 |  | grain (corn) | tools & weapons, timber (Alemund, 0.5 km), stone | its land gives grain; its ground is flat and open; it was founded for that |
| Alemund | hamlet, fenfolk | mixed forest | **woodcutters' hamlet** | 96 |  | timber (charcoal, boards) | grain (Ashilstead, 0.5 km), iron, cloth | its land gives timber; the wood stands at its door; its land has charcoal |
| Haluwyn | hamlet, fenfolk | birch hills | **pilgrims' hamlet** | 24 |  | luxury goods (candles, medals) | grain (Ashilstead, 1.2 km), cloth, meat & fish | the barrow is near |

**Seed 9, shattered_provinces**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Halargard | town, imperial | chalk downs | **market town** | 65 | weavers' town | luxury goods, cloth (everything) | timber (Osildor, 1.0 km), grain, meat & fish | its land gives cloth; it is the biggest place far and wide |
| Osildor | village, imperial | pine upland | **woodcutters' village** | 74 |  | timber, charcoal (resin, boards) | grain, iron (Halorias, 0.7 km), cloth (Halargard, 1.0 km) | its land gives timber; the wood stands at its door; it was founded for that |
| Halorias | hamlet, imperial | birch hills | **mining hamlet** | 41 |  | iron (ore) | grain, timber (Osildor, 0.7 km), meat & fish | it was founded for that; the hill begins behind it; the abandoned mine is near |

**Seed 10, dark_age**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Belunstead | hamlet, imperial | birch hills | **woodcutters' hamlet** | 76 |  | timber (birch tar, boards) | grain, iron, cloth (Dunenbrook, 1.2 km) | its land gives timber; the wood stands at its door; it was founded for that |
| Yrarstead | hamlet, imperial | pine upland | **quarry hamlet** | 49 |  | stone (cut stone) | grain, tools & weapons, meat & fish | the hill begins behind it; its land gives stone |
| Dunenbrook | city, fjordfolk | blossom vale | **market city** | 100 |  | luxury goods, cloth (everything) | timber (Belunstead, 1.2 km), meat & fish, stone (Yrarstead, 1.1 km) | its land gives luxury goods; it is the biggest place far and wide |

**Seed 11, daggerfall_classic**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Belaias | village, hearthfolk | lakeland | **fishing village** | 100 |  | meat & fish (eels, smoked fish) | grain (Coriador, 1.2 km), timber (Belaewick, 0.8 km), cloth | its land gives meat & fish; it lies at the water; it was founded for that |
| Coriador | hamlet, hearthfolk | temperate meadow | **mill hamlet** | 51 |  | grain (flour, beer) | stone, timber (Belaewick, 0.9 km), tools & weapons | its land gives grain; it lies at the water; the hill begins behind it |
| Belaewick | hamlet, hearthfolk | deepwood | **woodcutters' hamlet** | 100 |  | timber (boards, charcoal) | grain (Coriador, 0.9 km), iron, cloth | its land gives timber; the wood stands at its door |

**Seed 12, old_empire**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Corungard | village, fjordfolk | witchwood | **trappers' village** | 36 |  | cloth, meat & fish (herbs, furs) | iron, grain, tools & weapons | the wood stands at its door; its land has herbs |
| Osebrook | town, fjordfolk | mixed forest | **market town** | 64 | woodcutters' town | luxury goods, cloth, timber (everything) | grain, meat & fish (Corungard, 1.0 km), stone | it is the biggest place far and wide; the roads meet there |
| Kelorven | village, fjordfolk | birch hills | **woodcutters' village** | 81 |  | timber, charcoal (birch tar, boards) | grain, iron, cloth (Corungard, 0.7 km) | its land gives timber; the wood stands at its door; its land has birch tar |

**Seed 13, free_cities**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Wilunmar | hamlet, hearthfolk | birch hills | **woodcutters' hamlet** | 90 |  | timber (birch tar, boards) | grain (Ithilwick, 1.2 km), iron, cloth (Halidor, 0.5 km) | its land gives timber; the wood stands at its door; its land has birch tar |
| Halidor | city, fenfolk | highland moor | **market city** | 100 |  | luxury goods, cloth (everything) | timber (Wilunmar, 0.5 km), grain (Ithilwick, 1.0 km), meat & fish | its land gives cloth; it is the biggest place far and wide |
| Ithilwick | town, fjordfolk | temperate meadow | **mill town** | 73 | bridge town | grain, ale, cloth (flour, beer) | stone, timber (Wilunmar, 1.2 km), tools & weapons | its land gives grain; it lies at the water; the hill begins behind it |

**Seed 14, frontier_colonies**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Rosilfell | village, imperial | mixed forest | **farming village** | 23 |  | grain (corn) | tools & weapons (Norilmund, 1.4 km), timber (Rosilwick, 1.2 km), cloth | its ground is flat and open; it was founded for that |
| Rosilwick | hamlet, clanfolk | pine upland | **woodcutters' hamlet** | 77 |  | timber (resin, boards) | grain (Rosilfell, 1.2 km), iron (Norilmund, 0.5 km), cloth | its land gives timber; the wood stands at its door; its land has resin |
| Norilmund | town, hearthfolk | pine upland | **forge town** | 54 | market town | tools & weapons, iron, luxury goods (ploughshares, blades) | grain (Rosilfell, 1.4 km), timber (Rosilwick, 0.5 km), meat & fish | its land gives timber; the wood stands at its door; the abandoned mine is near |

**Seed 15, shattered_provinces**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Selaholt | village, hearthfolk | karst | **farming village** | 58 |  | grain (corn) | tools & weapons, timber (Evamere, 1.2 km), cloth | its ground is flat and open; its land gives grain |
| Evamere | village, fjordfolk | mixed forest | **woodcutters' village** | 52 |  | timber, charcoal (charcoal, boards) | grain (Selaholt, 1.2 km), iron, cloth | its land gives timber; the wood stands at its door; its land has charcoal |
| Corarthas | village, hearthfolk | witchwood | **pilgrims' village** | 51 |  | luxury goods (candles, medals) | grain (Selaholt, 0.8 km), cloth, meat & fish | the barrow is near |

**Seed 16, dark_age**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Ashomund | town, hearthfolk | birch hills | **forge town** | 44 | market town | tools & weapons, iron, luxury goods (ploughshares, blades) | grain (Elunholt, 0.9 km), timber, meat & fish | its land gives timber; the wood stands at its door; the roads meet there |
| Elunholt | town, imperial | fen | **farming town** | 44 | forge town | grain, tools & weapons (corn) | timber, stone, cloth (Alildor, 1.0 km) | its ground is flat and open; it was founded for that |
| Alildor | city, hearthfolk | mixed forest | **market city** | 77 | forge city | luxury goods, cloth, tools & weapons (everything) | grain (Elunholt, 1.0 km), meat & fish, stone | it is the biggest place far and wide |

**Seed 17, daggerfall_classic**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Draewyn | village, imperial | steppe | **herders' village** | 86 |  | meat & fish, cloth (horses, kumis) | timber (Noremar, 1.0 km), grain (Ithenbrook, 0.6 km), tools & weapons | its land gives meat & fish; its land has horses; its ground is flat and open |
| Ithenbrook | hamlet, imperial | temperate meadow | **mill hamlet** | 68 |  | grain (flour, beer) | stone, timber (Noremar, 0.5 km), tools & weapons | its land gives grain; it lies at the water; the hill begins behind it |
| Noremar | hamlet, imperial | mixed forest | **woodcutters' hamlet** | 87 |  | timber (charcoal, boards) | grain (Ithenbrook, 0.5 km), iron, cloth (Draewyn, 1.0 km) | its land gives timber; the wood stands at its door; its land has charcoal |

**Seed 18, old_empire**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Varenias | hamlet, fenfolk | pine upland | **woodcutters' hamlet** | 62 |  | timber (resin, boards) | grain (Zanamar, 1.5 km), cloth (Yrador, 1.2 km), iron | its land gives timber; the wood stands at its door; its land has resin |
| Yrador | town, fenfolk | blossom vale | **market town** | 83 | orchard town | luxury goods, cloth (everything) | timber (Varenias, 1.2 km), grain (Zanamar, 0.5 km), meat & fish | its land gives luxury goods; it is the biggest place far and wide |
| Zanamar | hamlet, fenfolk | temperate meadow | **mill hamlet** | 64 |  | grain (flour, beer) | stone, timber (Varenias, 1.5 km), tools & weapons | its land gives grain; the hill begins behind it; it lies at the water |

**Seed 19, free_cities**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Ulaeven | town, hearthfolk | birch hills | **forge town** | 39 | woodcutters' town | tools & weapons, iron, timber (ploughshares, blades) | grain, meat & fish, cloth | its land gives timber; the wood stands at its door; the abandoned mine is near |
| Wilorford | hamlet, fjordfolk | blossom vale | **pilgrims' hamlet** | 58 |  | luxury goods (candles, medals) | meat & fish, grain, cloth | its land gives luxury goods; the sunken temple is near; the roads meet there |
| Uleven | hamlet, clanfolk | mixed forest | **woodcutters' hamlet** | 99 |  | timber (charcoal, boards) | iron (Ulaeven, 1.0 km), grain, cloth | its land gives timber; the wood stands at its door; its land has charcoal |

**Seed 20, frontier_colonies**

| Place | Size, people | Land | Lives by | Sure | Also | Makes | Sends for | Because |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Elidor | village, fjordfolk | birch hills | **woodcutters' village** | 72 |  | timber, charcoal (birch tar, boards) | grain (Elaeholt, 1.1 km), iron, cloth (Osenfell, 1.1 km) | its land gives timber; the wood stands at its door; its land has birch tar |
| Elaeholt | hamlet, fjordfolk | temperate meadow | **mill hamlet** | 57 |  | grain (flour, beer) | stone, timber (Elidor, 1.1 km), tools & weapons | its land gives grain; it lies at the water; it was founded for that |
| Osenfell | hamlet, fjordfolk | chalk downs | **weavers' hamlet** | 59 |  | cloth (wool, cloth) | timber (Elidor, 1.1 km), grain (Elaeholt, 0.5 km), tools & weapons | its land gives cloth; its land has wool; its ground is flat and open |
