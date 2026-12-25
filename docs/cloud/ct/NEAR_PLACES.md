# The three places of the near country (cloud CT, 25 December)

The lead's order of 24 December, 23:05 ET. Walked by `game/tests/townlife/test_town_near_places.gd`: Title, New Journey as it stands,
the key at every door and board. It runs in a straight line to each door, sets the hour by the wait's own rule and fills the purse
(3000 copper); walls and the road between the places are other tests' work. Headless; nothing here was seen on a card.

## What was missing, and what stands now
| Found | Now |
| --- | --- |
| The notice board on a country square was a front: no key answered there | It answers: the next market, today's feast, the curfew, who sits for the law, the town's trouble, what goes on there (`TownBoard`) |
| In a city of 130 to 150 houses nobody could say where the smith or a bed is | "Where do I find...", on the board and at every keeper: eight needs, each with house, keeper and hours; one pressed is marked on map and compass; what the town lacks names the nearest town that has it. Many squares have no board (a fold, a forge yard, a shrine in the middle): there the keepers alone say it |
| A place without an inn wanted 6 to 12 copper for its bench | An hour at the woodpile does as well |
| Prices did not follow the land: a timber town asked 48 for timber (usual 12), a fen gave iron away for 7 (usual 28), and most goods stood at the same bound everywhere | `LandWorth`: a place's biome says how much of a good its ground yields; what it lives by is cheap. The Chronicle's own ratio keeps a part of its say, so hunger, war and a player's trade are still felt |
| He could not learn it | "What sells where": what is cheap and dear here, the load worth carrying off and the one worth bringing, at the very prices the stalls ask and give him for the first piece. Belorgard's shop says it too |
| Belorgard went by the name of the place he stood in, for the country's keepers | It keeps its own name |
| A harvest fair on the board above a harvest kept behind barred doors (PR) | Where nights are hungry the fair has the season's name and is a thing of the day; in hunger, fire or siege there is none |

**What a place of each size has.** Since batch 9 (worldgen's duties, the lead's order of 24 December) every village has all eight of the needs below:
bed, meal, forge, market, healer, the law (a watch tower), temple, stable; a town has its court and gaol too, and the two cities here some forty
houses with a purpose. A hamlet has a tavern with a bench, a shop, sometimes a smith; there the board and the keepers name the nearest for the rest.

## Left open, and whose
- **N:** every keeper on a card is somebody of the place now. "elsewhere" below: a resident, but not within 9 m of his door at any of the four hours; all fourteen
  are in the two cities (temples, libraries, barracks, a guildhall, a court, a noble's house, a gaming house, one shop, one apothecary).
- **X:** the watch and the court of a country town come with `cloud-x-roles7`; here the law is the house, its keeper and its acts.
- **W:** Belorgard's own board still goes by the Chronicle alone and stands at its bounds for some goods, so luxury goods to it still pay well (bought for 46, sold for 182 the first). CT's bound: a country stall has three of them at most, however cheap, and gets one back a day.
- The lead's 13, 141 and 248 houses were not met on these five worlds: they hold 10 buildings in the one hamlet, 19 to 31 in a village, 49 in the one town, 139 and 157 in the two cities.

## Prices, the rule
ratio = (the Chronicle's ratio) ^ 0.35 x (what the biome yields of it) ^ -0.6, the second part held between 0.55 and 1.7; what a place lives by at
most 0.6; luxury goods by the size of the place. All between 0.25 and 4. Numbers: `land_worth` in `data/world/settlement_rules.json`. The stalls,
the counters, the waystone and the map read one function. Test: `test_land_worth`, planted "by the history alone".

## The table
"Keeper within 9 m of the door at": 9, 13, 17 and 21 o'clock by the people's own day; in brackets, only a hand of the house. Walked on the merge with batch 9. "shut": closed at the
hour he came (most doors were tried between eleven and two).

### Frontier Colonies, seed 1: Corarmere, a hamlet of the clanfolk, blossom vale, lives by grain, 10 houses

**What he needs:** bed: The Drowned Rat; meal: The Drowned Rat; smith: The Wide Shelf; market: The Wide Shelf; healer: The Drowned Rat; law: none, nearest Belabrook; temple: none, nearest Belabrook; stable: none, nearest Belabrook.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Drowned Rat | tavern | Brannan Glengowan | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| The Wide Shelf | general_shop | Dagna of Galeford | 07:00 to 18:00 | 13/21 | haggle | 14 |
| The Yew Gate | churchyard | Maira Dunruadh | 06:00 to 20:00 | 9/17 | buys grave candle | 5 |
| Maud and Daughters, Brewers | brewery | Maud of Ulaemere | 07:00 to 19:00 | 9/17/21 | barrel roll | 10 |

**What sells where:** Cheap here: grain, luxury goods. Dear here: meat & fish, tools & weapons, iron. Worth carrying off: luxury goods. It is 43 coppers here, and the stalls in Fenothas give 101 for the first, less for each after. Worth bringing: meat & fish. It is 13 coppers in Belabrook, and the stalls here give 23 for the first, less for each after.

### Frontier Colonies, seed 1: Belabrook, a village of the clanfolk, highland moor, lives by fish, 19 houses

**What he needs:** bed: The Crossed Keys; meal: The Crossed Keys; smith: The Bellows and Tongs; market: Odo's Sundries; healer: The Willow Leaf; law: The Brazier Tower; temple: The Chapel of Belabrook; stable: Briag's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Bellows and Tongs | smith | Katla of Corilfell | 06:00 to 18:00 | 9/17 | horseshoe toss | 8 |
| The Chapel of Belabrook | temple | Briag Strathruadh | 06:00 to 20:00 | 9/17 | cast lots | 8 |
| The Brazier Tower | guard_tower | Angus Ardbane | day and night | (9)/(17)/21 | climb view | 7 |
| The Crossed Keys | inn | Isbead Kingowan | day and night | 9/13/17/21 | buys hot supper | 9 |
| Briag's Stables | stable | Briag Torbane | 05:00 to 22:00 | 9/17/21 | race bet | 8 |
| Odo's Sundries | general_shop | Odo of Osargard | 07:00 to 18:00 | 13 | haggle | 12 |
| The Willow Leaf | apothecary | Brana of Gwynuholt | 08:00 to 19:00 | (9)/13/(17)/21 | guess the jar | 9 |
| The Salt Landing | wharf | Odo of Osargard | 05:00 to 20:00 | 9/17 | local net mending | 9 |
| The Bent Nail | tavern | Rannan Kineck | 12:00 to 01:00 | (9)/13/17/21 | knucklebones | 9 |

**What sells where:** Cheap here: cloth, stone, meat & fish. Dear here: timber, iron, tools & weapons. Worth carrying off: meat & fish. It is 13 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: timber. It is 6 coppers in Belorgard, and the stalls here give 13 for the first, less for each after.

### Frontier Colonies, seed 1: Fenothas, a town of the clanfolk, pine upland, lives by timber, 49 houses

**What he needs:** bed: The Crossed Keys; meal: The Crossed Keys; smith: Brodan and Sons, Ironworkers; market: The Butter Cross Hall; healer: The Sign of the Unicorn's Horn; law: Yvain's Bench; temple: The Chapel of Fenothas; stable: Fionnan's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Brodan and Sons, Ironworkers | smith | Brodan Inverbane | 06:00 to 18:00 | elsewhere | horseshoe toss | 8 |
| The Sign of the Unicorn's Horn | apothecary | Briga Balbane | 08:00 to 19:00 | 9/13/17 | guess the jar | 9 |
| The Crow's Perch | guard_tower | Murchan Achdhu | day and night | 9/13/17 | climb view | 7 |
| The Fenothas Clink | gaol | Sorcha Inverbrae | day and night | 9/13/17/(21) | prisoner secret | 6 |
| Edda's Goods | general_shop | Edda of Dunowyn | 07:00 to 18:00 | elsewhere | haggle | 11 |
| The Crossed Keys | inn | Niallie Craiglie | day and night | 9/13 | buys hot supper | 8 |
| The Chapel of Fenothas | temple | Diarmric Lochangowan | 06:00 to 20:00 | 9/13/17/21 | cast lots | 8 |
| Fionnan's Stables | stable | Fionnan Balbane | 05:00 to 22:00 | 9/13/17/21 | race bet | 8 |
| Yvain's Bench | courthouse | Yvain of Feniafell | 09:00 to 16:00 | elsewhere | buys sealed copy | 7 |
| The Sign of the Peel | bakery | Lachain Lochanmore | 04:00 to 14:00 | (9) | coin in cake | 8 |
| The Hall of the Worshipful Company | guildhall | Petra of Caeliafell | 08:00 to 18:00 | 9/(13)/17 | join | 11 |
| The Long Store | warehouse | Sorchie Torbrae | 06:00 to 19:00 | elsewhere | rent corner | 7 |
| The Butter Cross Hall | market_hall | Isolde of Norimar | 06:00 to 17:00 | 9/13/17/21 | weigh contest | 10 |
| The Fenothas Moot Hall | town_hall | Edda of Dunowyn | 09:00 to 17:00 | elsewhere | pay taxes | 10 |
| The Foaming Jug | tavern | Godric of Bramaewyn | 12:00 to 01:00 | elsewhere | shut | 0 |
| The Hot Spring Rooms | bathhouse | Dagna of Zaniaholt | 06:00 to 14:00 | 9/13 | cold plunge | 10 |
| The Ladle | cookshop | Yvain of Feniafell | 06:00 to 21:00 | elsewhere | mystery stew | 10 |
| The Lucky Bones | gaming_house | Odo of Halenbrook | 18:00 to 03:00 | 9/13/21 | shut | 0 |
| The Pit of Fenothas | arena | Sorcha Inverbrae | 13:00 to 23:00 | elsewhere | shut | 0 |
| The Three Balls | pawnbroker | Petra of Caeliafell | 09:00 to 20:00 | elsewhere | mystery box | 7 |
| The Barley Mow | brewery | Unina Stratheck | 07:00 to 19:00 | 9/13/17/21 | barrel roll | 10 |
| The Long Blade | sawmill | Lileag Drumruadh | 06:00 to 18:00 | 9/13/17 | log roll | 7 |
| The Smoking Clamps | charcoal_burner | Padruig Drumruadh | day and night | 9/13/17/(21) | ember walk | 6 |
| The Golden Crust | bakery | Dearean Ardeck | 04:00 to 14:00 | 9 | coin in cake | 7 |
| The Bright Shaving | goldsmith | Sina Lochanbrae | 09:00 to 17:00 | 9/13/17 | true or gilt | 7 |
| The Sign of the Shears | tailor | Sinean Craigbane | 08:00 to 18:00 | 9/13/17 | dress for the hall | 8 |
| Saint Caitie's | temple | Caitie Kinbeg | 06:00 to 20:00 | 9/(13)/17/21 | cast lots | 8 |

**The board says:** ["Market: in 2 days", "The law: Yvain\'s Bench, 09:00 to 16:00"]

**What sells where:** Cheap here: timber, stone. Dear here: luxury goods, tools & weapons, cloth. Worth carrying off: timber. It is 6 coppers here, and the stalls in Belabrook give 13 for the first, less for each after. Worth bringing: luxury goods. It is 43 coppers in Corarmere, and the stalls here give 100 for the first, less for each after.

### The Old Empire, seed 1: Draunbrook, a village of the clanfolk, mixed forest, lives by grain, 25 houses

**What he needs:** bed: The Drover's Bed; meal: The Drover's Bed; smith: The Black Shop; market: Sigurd and Daughters; healer: Dagna's Physic; law: The Brazier Tower; temple: Dearina's Rest; stable: Diarmric's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Black Shop | smith | Wynn of Norarmund | 06:00 to 18:00 | 9/17/21 | shut | 0 |
| Dearina's Rest | temple | Dearina Balross | 06:00 to 20:00 | 9/17/21 | cast lots | 8 |
| The Brazier Tower | guard_tower | Fingal Achdhu | day and night | 9/17/21 | climb view | 7 |
| The Drover's Bed | inn | Niallal Balbeg | day and night | 9/13/17/21 | buys hot supper | 8 |
| Diarmric's Stables | stable | Diarmric Achdhu | 05:00 to 22:00 | 9/17/(21) | race bet | 8 |
| Sigurd and Daughters | general_shop | Sigurd of Morormund | 07:00 to 18:00 | 13/21 | shut | 0 |
| Dagna's Physic | apothecary | Dagna of Alenven | 08:00 to 19:00 | 21 | guess the jar | 9 |
| The Three Barrels | tavern | Petra of Kelaemund | 12:00 to 01:00 | 13 | knucklebones | 10 |
| The Steaming Hatch | cookshop | Sorchean Kinmore | 06:00 to 21:00 | 13/17/21 | mystery stew | 8 |
| Isbead's Ovens | bakery | Isbead Dunruadh | 04:00 to 14:00 | 9/13/17/21 | coin in cake | 7 |
| The Cut and Thread | tailor | Hilde of Moruric | 08:00 to 18:00 | 13/21 | shut | 0 |
| Lorcach's Acre | churchyard | Lorcach Achdhu | 06:00 to 20:00 | 9/17 | buys grave candle | 5 |
| Petra's Brewhouse | brewery | Petra of Kelaemund | 07:00 to 19:00 | 9/17/(21) | barrel roll | 10 |

**The board says:** ["Market: in 6 days", "The law: The Brazier Tower, day and night"]

**What sells where:** Cheap here: grain, timber. Dear here: meat & fish, tools & weapons, iron. Worth carrying off: meat & fish. It is 23 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: meat & fish. It is 9 coppers in Ithenholt, and the stalls here give 16 for the first, less for each after.

### The Old Empire, seed 1: Ithenholt, a village of the clanfolk, karst, lives by fish, 26 houses

**What he needs:** bed: The Drover's Bed; meal: The Drover's Bed; smith: Calum's Forge; market: Isolde's Goods; healer: The Mortar and Pestle; law: The Ithenholt Lookout; temple: The Bell Chapel; stable: The Hay and Halter.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Calum's Forge | smith | Calum Balgowan | 06:00 to 18:00 | 9/17 | horseshoe toss | 9 |
| The Bell Chapel | temple | Tormodain Toreck | 06:00 to 20:00 | 9/17 | cast lots | 8 |
| The Ithenholt Lookout | guard_tower | Somhairle Craigdhu | day and night | 9/17/21 | climb view | 7 |
| The Drover's Bed | inn | Iseabail Strathmore | day and night | 9/13/17/21 | buys hot supper | 8 |
| The Hay and Halter | stable | Seonag Craigdhu | 05:00 to 22:00 | 9/17/21 | race bet | 8 |
| Isolde's Goods | general_shop | Isolde of Loriawyn | 07:00 to 18:00 | 9/13/17 | haggle | 11 |
| The Mortar and Pestle | apothecary | Brana of Elarstead | 08:00 to 19:00 | 9/13/17/21 | guess the jar | 9 |
| Rhona's Wharf | wharf | Rhona Torbane | 05:00 to 20:00 | 9/17 | local net mending | 8 |
| The Brana Tap | tavern | Brana of Pellilven | 12:00 to 01:00 | 13/21 | knucklebones | 9 |
| Ivo's Pot | cookshop | Ivo of Quenador | 06:00 to 21:00 | 13/21 | mystery stew | 8 |

**What sells where:** Cheap here: meat & fish, stone. Dear here: tools & weapons. Worth carrying off: meat & fish. It is 9 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: timber. It is 6 coppers in Belorgard, and the stalls here give 8 for the first, less for each after.

### The Old Empire, seed 1: Fenothas, a city of the clanfolk, mixed forest, lives by timber, 139 houses

**What he needs:** bed: The Crossed Keys; meal: The Crossed Keys; smith: Eoinie and Sons, Ironworkers; market: The Butter Cross Hall; healer: The Long Ward; law: Cedric's Bench; temple: The Chapel of Fenothas; stable: Ailsa's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Eoinie and Sons, Ironworkers | smith | Eoinie Craigbane | 06:00 to 18:00 | 9/13/17 | horseshoe toss | 8 |
| The Sign of the Unicorn's Horn | apothecary | Ruairidh Ardbane | 08:00 to 19:00 | 9/13/17 | guess the jar | 8 |
| The Chapel of Fenothas | temple | Jory of Varathas | 06:00 to 20:00 | 9/13/17 | cast lots | 8 |
| The Crow's Perch | guard_tower | Deara Kinbeg | day and night | 9/13/17 | climb view | 7 |
| The Fenothas Clink | gaol | Morith Balbane | day and night | 9/13/17 | prisoner secret | 6 |
| Beathag's Goods | general_shop | Beathag Drumruadh | 07:00 to 18:00 | elsewhere | haggle | 10 |
| The Crossed Keys | inn | Artal Glenruadh | day and night | 9/13/17/21 | buys hot supper | 7 |
| Ailsa's Stables | stable | Ailsa Strathlie | 05:00 to 22:00 | 9/13/17/21 | race bet | 8 |
| Cedric's Bench | courthouse | Cedric of Wilawick | 09:00 to 16:00 | 9/13 | buys sealed copy | 7 |
| The Ladle | cookshop | Brannor Dunbrae | 06:00 to 21:00 | 9/13/17/21 | mystery stew | 10 |
| The Sign of the Peel | bakery | Lorcor Ardbane | 04:00 to 14:00 | 9 | shut | 0 |
| The Drawn String | bowyer | Seonag Duneck | 07:00 to 18:00 | 9/13/17 | popinjay | 7 |
| The Barley Mow | brewery | Collan Duneck | 07:00 to 19:00 | 9/13/17 | barrel roll | 10 |
| The Hot Spring Rooms | bathhouse | Calum Inverbrae | 06:00 to 14:00 | 9/13 | cold plunge | 10 |
| The Connain Bequest | library | Connain Inverbane | 08:00 to 19:00 | elsewhere | buys almanac | 12 |
| The Hall of the Worshipful Company | guildhall | Fionnan Drumruadh | 08:00 to 18:00 | 9/13/17 | join | 11 |
| The Garrison of Fenothas | barracks | Wynn of Torormere | 06:00 to 20:00 | elsewhere | arm wrestle | 7 |
| The Long Store | warehouse | Murchric Balbane | 06:00 to 19:00 | 9/(13)/17 | rent corner | 7 |
| The Gilded Gate | noble_house | Ailead Stratheck | 09:00 to 18:00 | 9/13/17 | buys estate wine | 7 |
| The Sign of the Ouroboros | alchemist | Ferghas Drumbeg | 10:00 to 20:00 | 13/17 | buys vigour elixir | 7 |
| The Foaming Jug | tavern | Juta of Wilaebrook | 12:00 to 01:00 | 9/13/(17)/21 | knucklebones | 10 |
| The Three Balls | pawnbroker | Jory of Lorarwyn | 09:00 to 20:00 | 9/13 | mystery box | 7 |
| The Butter Cross Hall | market_hall | Sigurd of Noregard | 06:00 to 17:00 | 9/13/17/21 | weigh contest | 10 |
| The Lucky Bones | gaming_house | Godric of Beloven | 18:00 to 03:00 | elsewhere | shut | 0 |
| The Lyceum | academy | Wynn of Torormere | 07:00 to 18:00 | 21 | buys lecture seat | 10 |
| Frey's Playhouse | theatre | Frey of Osofell | 14:00 to 23:00 | 21 | shut | 0 |
| The Pit of Fenothas | arena | Hilde of Yraemere | 13:00 to 23:00 | 21 | shut | 0 |
| The Fenothas Moot Hall | town_hall | Ulf of Eloias | 09:00 to 17:00 | 13/17 | pay taxes | 10 |
| The Low Rooms | slum_lodging | Fiona Strathbrae | day and night | 9/13/17 | knucklebones | 9 |
| Godric's Barracks | barracks | Godric of Beloven | 06:00 to 20:00 | elsewhere | arm wrestle | 7 |
| The Malt Shovel | brewery | Hilde of Yraemere | 07:00 to 19:00 | 9/13/17 | barrel roll | 10 |
| Saint Roisel's | temple | Roisel Torbrae | 06:00 to 20:00 | elsewhere | cast lots | 8 |
| The Long Ward | hospital | Padruig Lochanmore | day and night | (21) | dress wounds | 11 |
| The Guildhall of Fenothas | guildhall | Seorach Achdhu | 08:00 to 18:00 | elsewhere | join | 11 |
| The Bell Chapel | temple | Orlie Balross | 06:00 to 20:00 | 9/13 | cast lots | 8 |
| The Hall of the Beathas | noble_house | Beatha Inverbrae | 09:00 to 18:00 | 9/13/17 | buys estate wine | 7 |
| The Long Blade | sawmill | Morag Ardeck | 06:00 to 18:00 | 9/13/17 | log roll | 7 |
| The Smoking Clamps | charcoal_burner | Ailsa Lochanbrae | day and night | 9/13/17 | ember walk | 6 |
| The Bright Shaving | goldsmith | Moran Drumbane | 09:00 to 17:00 | 9/13/17 | true or gilt | 7 |
| The Sign of the Shears | tailor | Peigi Drumbane | 08:00 to 18:00 | 9/13/17 | dress for the hall | 8 |
| Ewanal's Glass | glassblower | Ewanal Dunbrae | 07:00 to 18:00 | 9/17 | blow bubble | 7 |

**The board says:** ["Market: in 2 days", "The law: Cedric\'s Bench, 09:00 to 16:00"]

**What sells where:** Cheap here: timber. Dear here: luxury goods, iron, cloth. Worth carrying off: meat & fish. It is 19 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: grain. It is 6 coppers in Draunbrook, and the stalls here give 12 for the first, less for each after.

### The Old Empire, seed 2: Keluthas, a village of the imperial, mixed forest, lives by timber, 26 houses

**What he needs:** bed: The Sicinia Arms; meal: The Sicinia Arms; smith: The Ringing Anvil; market: Juta and Daughters; healer: The Green Jar; law: The Brazier Tower; temple: Saint Julania's; stable: Vibius's Livery.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Ringing Anvil | smith | Carvilia Rutilidius | 06:00 to 18:00 | 9/17 | horseshoe toss | 9 |
| The Brazier Tower | guard_tower | Sabinenia Curtellius | day and night | 9/17/21 | climb view | 9 |
| The Sicinia Arms | inn | Sicinia Larconius | day and night | 9/13/17/21 | buys hot supper | 9 |
| Saint Julania's | temple | Julania Atilidius | 06:00 to 20:00 | 9/17 | cast lots | 11 |
| Vibius's Livery | stable | Vibius Curtellius | 05:00 to 22:00 | 9/17/(21) | race bet | 9 |
| Juta and Daughters | general_shop | Juta of Ulugard | 07:00 to 18:00 | 13/(21) | haggle | 12 |
| The Green Jar | apothecary | Cedric of Wilengard | 08:00 to 19:00 | 13/21 | guess the jar | 10 |
| Edda's Alehouse | tavern | Edda of Gwynofell | 12:00 to 01:00 | 13/21 | knucklebones | 12 |
| Gisla's Pot | cookshop | Gisla of Varimere | 06:00 to 21:00 | 13/21 | mystery stew | 10 |
| Frey the Baker | bakery | Frey of Rosamar | 04:00 to 14:00 | 13/21 | shut | 0 |
| Maronia's Saw Yard | sawmill | Maronia Horinius | 06:00 to 18:00 | 9/17/21 | log roll | 9 |
| The Black Clearing | charcoal_burner | Aurenia Volumnidius | day and night | 9/17 | ember walk | 8 |

**What sells where:** Cheap here: timber. Dear here: tools & weapons, meat & fish, iron. Worth carrying off: iron. It is 34 coppers here, and the stalls in Belorgard give 75 for the first, less for each after. Worth bringing: meat & fish. It is 8 coppers in Yrorwick, and the stalls here give 16 for the first, less for each after.

### The Old Empire, seed 2: Yrorwick, a village of the imperial, karst, lives by fish, 23 houses

**What he needs:** bed: The Lamp and Pillow; meal: The Lamp and Pillow; smith: Numerius the Smith; market: The Wide Shelf; healer: The Willow Leaf; law: The Long Watch; temple: The Bell Chapel; stable: The Hay and Halter.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Numerius the Smith | smith | Numerius Laelanius | 06:00 to 18:00 | 9 | horseshoe toss | 9 |
| The Bell Chapel | temple | Vinicia Aurius | 06:00 to 20:00 | 9 | cast lots | 10 |
| The Long Watch | guard_tower | Munatinia Valinius | day and night | 9 | climb view | 9 |
| The Lamp and Pillow | inn | Aulus Pinarenius | day and night | 9/13/17/21 | buys hot supper | 10 |
| The Hay and Halter | stable | Statius Scribanius | 05:00 to 22:00 | 9 | race bet | 9 |
| The Wide Shelf | general_shop | Yvain of Bramidor | 07:00 to 18:00 | 9/13/17/21 | haggle | 12 |
| The Willow Leaf | apothecary | Dagna of Fenardor | 08:00 to 19:00 | 13 | guess the jar | 10 |
| The Fish Steps | wharf | Sergenia Rubellius | 05:00 to 20:00 | 9/17 | local net mending | 9 |
| Sigurd's Alehouse | tavern | Sigurd of Galumar | 12:00 to 01:00 | 9/13/17/21 | knucklebones | 12 |

**What sells where:** Cheap here: meat & fish, stone, grain. Dear here: iron, tools & weapons. Worth carrying off: meat & fish. It is 8 coppers here, and the stalls in Belorgard give 24 for the first, less for each after. Worth bringing: grain. It is 3 coppers in Belorgard, and the stalls here give 7 for the first, less for each after.

### The Old Empire, seed 2: Draarwyn, a village of the imperial, fen, lives by grain, 26 houses

**What he needs:** bed: The Weary Boot; meal: The Weary Boot; smith: Plotia and Sons, Ironworkers; market: Sigurd and Daughters; healer: Frey, Apothecary; law: Maria's Tower; temple: The Temple of the Seven Lamps; stable: Faustus's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Plotia and Sons, Ironworkers | smith | Plotia Acilius | 06:00 to 18:00 | 9 | horseshoe toss | 9 |
| The Temple of the Seven Lamps | temple | Decimus Volumnilius | 06:00 to 20:00 | 9 | cast lots | 10 |
| Maria's Tower | guard_tower | Maria Marcius | day and night | 9/17/21 | climb view | 9 |
| The Weary Boot | inn | Serginia Pinaranius | day and night | 9/13/17/21 | buys hot supper | 10 |
| Faustus's Stables | stable | Faustus Marcius | 05:00 to 22:00 | 9 | race bet | 9 |
| Sigurd and Daughters | general_shop | Sigurd of Zanunric | 07:00 to 18:00 | 13 | haggle | 13 |
| Frey, Apothecary | apothecary | Frey of Osithas | 08:00 to 19:00 | 13 | guess the jar | 10 |
| The Three Barrels | tavern | Bertha of Halilmere | 12:00 to 01:00 | 13 | knucklebones | 11 |
| Brana the Baker | bakery | Brana of Beloias | 04:00 to 14:00 | 13 | coin in cake | 10 |
| The Salt Landing | wharf | Maria Marcius | 05:00 to 20:00 | 13 | buys fresh fish | 8 |
| The Yew Gate | churchyard | Memmidia Vergilius | 06:00 to 20:00 | 9/17/21 | buys grave candle | 7 |
| Publius's Brewhouse | brewery | Publius Larcinius | 07:00 to 19:00 | 9/17 | barrel roll | 11 |

**The board says:** ["Market: in 6 days", "Today: Collegium Day", "Curfew: from 21:00", "The law: Maria\'s Tower, day and night"]

**What sells where:** Cheap here: grain. Dear here: tools & weapons, iron, luxury goods. Worth carrying off: meat & fish. It is 17 coppers here, and the stalls in Belorgard give 32 for the first, less for each after. Worth bringing: timber. It is 6 coppers in Keluthas, and the stalls here give 13 for the first, less for each after.

### The Old Empire, seed 3: Rosenfell, a village of the imperial, temperate meadow, lives by grain, 25 houses

**What he needs:** bed: The Rosenfell House; meal: The Rosenfell House; smith: Plotatia and Sons, Ironworkers; market: Aldric's Goods; healer: The Mortar and Pestle; law: The Rosenfell Lookout; temple: Saint Quintus's; stable: Spurius's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Plotatia and Sons, Ironworkers | smith | Plotatia Duillanius | 06:00 to 18:00 | 9/17/21 | horseshoe toss | 8 |
| Saint Quintus's | temple | Quintus Porcinius | 06:00 to 20:00 | 9/17/21 | cast lots | 10 |
| The Rosenfell Lookout | guard_tower | Marcus Aufidonius | day and night | 9/17/21 | climb view | 9 |
| The Rosenfell House | inn | Lucius Decimius | day and night | 9/13/17/21 | buys hot supper | 7 |
| Spurius's Stables | stable | Spurius Aufidonius | 05:00 to 22:00 | 9/17/(21) | race bet | 8 |
| Aldric's Goods | general_shop | Aldric of Norunford | 07:00 to 18:00 | (13)/21 | haggle | 11 |
| The Mortar and Pestle | apothecary | Dagna of Torarholt | 08:00 to 19:00 | 21 | guess the jar | 9 |
| The Three Barrels | tavern | Aldric of Dunundor | 12:00 to 01:00 | 13/(21) | knucklebones | 9 |
| Njal's Pot | cookshop | Njal of Rosuven | 06:00 to 21:00 | 13/21 | mystery stew | 8 |
| The Warm Loaf | bakery | Emeric of Mororric | 04:00 to 14:00 | 13/21 | coin in cake | 7 |
| The Turned Coat | tailor | Jory of Mororias | 08:00 to 18:00 | 13 | dress for the hall | 9 |
| The Yew Gate | churchyard | Terentinia Munatanius | 06:00 to 20:00 | 9/17 | buys grave candle | 5 |
| The Copper and Tun | brewery | Aulus Duillanius | 07:00 to 19:00 | 9/(13)/17 | barrel roll | 10 |

**What sells where:** Cheap here: grain, cloth. Dear here: tools & weapons. Worth carrying off: meat & fish. It is 17 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: iron. It is 13 coppers in Draagard, and the stalls here give 21 for the first, less for each after.

### The Old Empire, seed 3: Evilfell, a village of the clanfolk, mixed forest, lives by timber, 30 houses

**What he needs:** bed: Beathel's Rest; meal: Beathel's Rest; smith: Gormas's Forge; market: The Lantern and Rope; healer: The Willow Leaf; law: The Evilfell Lookout; temple: Saint Sine's; stable: The Hay and Halter.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Gormas's Forge | smith | Gormas Dungowan | 06:00 to 18:00 | 9/17/(21) | horseshoe toss | 9 |
| The Evilfell Lookout | guard_tower | Padruig Achbrae | day and night | 9/17 | climb view | 9 |
| Beathel's Rest | inn | Beathel Kinruadh | day and night | 9/13/17/21 | buys hot supper | 10 |
| Saint Sine's | temple | Sine Kingowan | 06:00 to 20:00 | elsewhere | cast lots | 10 |
| The Hay and Halter | stable | Teagie Inverbeg | 05:00 to 22:00 | 9/17 | race bet | 9 |
| The Lantern and Rope | general_shop | Katla of Coraeford | 07:00 to 18:00 | 9/13/17/21 | haggle | 12 |
| The Willow Leaf | apothecary | Cedric of Ulunstead | 08:00 to 19:00 | elsewhere | guess the jar | 11 |
| The Bent Nail | tavern | Ivo of Selilgard | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| The Long Pier | wharf | Wynn of Norogard | 05:00 to 20:00 | 9/13/17/21 | shut | 0 |
| Eoinal's Saw Yard | sawmill | Eoinal Achbrae | 06:00 to 18:00 | 9/17/21 | log roll | 9 |
| Niallric's Mounds | charcoal_burner | Niallric Dungowan | day and night | 21 | ember walk | 8 |

**The board says:** ["Market: tomorrow", "Today: the Gathering-Small", "The law: The Evilfell Lookout, day and night"]

**What sells where:** Cheap here: timber. Dear here: meat & fish, tools & weapons, iron. Worth carrying off: meat & fish. It is 23 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: iron. It is 12 coppers in Draagard, and the stalls here give 23 for the first, less for each after.

### The Old Empire, seed 3: Draagard, a village of the imperial, alpine, lives by iron, 23 houses

**What he needs:** bed: The Weary Boot; meal: The Weary Boot; smith: The Black Shop; market: The Lantern and Rope; healer: Ulf's Physic; law: The Long Watch; temple: The Chapel of Draagard; stable: The Posting Yard.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Black Shop | smith | Jory of Osenstead | 06:00 to 18:00 | 9/17/21 | horseshoe toss | 9 |
| The Chapel of Draagard | temple | Flaminonia Licanius | 06:00 to 20:00 | 9/17/21 | cast lots | 11 |
| The Long Watch | guard_tower | Spurius Coelidius | day and night | 9/17 | climb view | 9 |
| The Weary Boot | inn | Tiberius Numitius | day and night | 9/13/17/21 | buys hot supper | 9 |
| The Posting Yard | stable | Lucius Fulvinius | 05:00 to 22:00 | 9/17/21 | race bet | 9 |
| The Lantern and Rope | general_shop | Godric of Haliaias | 07:00 to 18:00 | 9/13/17/21 | haggle | 12 |
| Ulf's Physic | apothecary | Ulf of Osarholt | 08:00 to 19:00 | 9/13/17/21 | guess the jar | 10 |
| The Jory Tap | tavern | Jory of Osenstead | 12:00 to 01:00 | 13 | shut | 0 |
| The Steaming Hatch | cookshop | Sigurd of Osuias | 06:00 to 21:00 | 9/13/17/21 | mystery stew | 10 |

**What sells where:** Cheap here: iron, stone, timber. Dear here: grain, tools & weapons, meat & fish. Worth carrying off: iron. It is 13 coppers here, and the stalls in Evilfell give 23 for the first, less for each after. Worth bringing: grain. It is 5 coppers in Rosenfell, and the stalls here give 12 for the first, less for each after.

### Free Cities, seed 2: Draarwyn, a village of the fjordfolk, olive terraces, lives by trade, 31 houses

**What he needs:** bed: The Weary Boot; meal: The Weary Boot; smith: Sigurd and Sons, Ironworkers; market: Brana and Daughters; healer: Yvain, Apothecary; law: Helhild's Tower; temple: The Temple of the Seven Lamps; stable: Yrsa's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Sigurd and Sons, Ironworkers | smith | Sigurd of Ashethas | 06:00 to 18:00 | 9/17/21 | shut | 0 |
| The Temple of the Seven Lamps | temple | Hildrun Gunnung | 06:00 to 20:00 | 9/17 | cast lots | 8 |
| Helhild's Tower | guard_tower | Helhild Raving | day and night | (9)/(17)/21 | climb view | 7 |
| Brana and Daughters | general_shop | Brana of Fenormund | 07:00 to 18:00 | 9/17/21 | shut | 0 |
| The Weary Boot | inn | Sigrun Halung | day and night | 9/13/17/21 | buys hot supper | 9 |
| Yrsa's Stables | stable | Yrsa Ulfung | 05:00 to 22:00 | 9/13/17/21 | race bet | 8 |
| Yvain, Apothecary | apothecary | Yvain of Elunmund | 08:00 to 19:00 | 13 | guess the jar | 9 |
| The Three Barrels | tavern | Brana of Fenormund | 12:00 to 01:00 | 13 | knucklebones | 10 |
| Brynborg the Baker | bakery | Brynborg Ulfung | 04:00 to 14:00 | 13 | coin in cake | 7 |

**The board says:** ["Market: in 4 days", "The law: Helhild\'s Tower, day and night"]

**What sells where:** Cheap here: cloth, luxury goods, stone. Dear here: tools & weapons, meat & fish, timber. Worth carrying off: luxury goods. It is 46 coppers here, and the stalls in Belorgard give 182 for the first, less for each after. Worth bringing: timber. It is 6 coppers in Belorgard, and the stalls here give 11 for the first, less for each after.

### Free Cities, seed 2: Halilmere, a city of the imperial, jungle, lives by timber, 157 houses

**What he needs:** bed: The Lucius Arms; meal: The Lucius Arms; smith: The Bellows and Tongs; market: The Corn Exchange; healer: The Hospital of Halilmere; law: The Halilmere Court of Pie-Powder; temple: The Bell Chapel; stable: The Hay and Halter.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Bellows and Tongs | smith | Manlidia Sematius | 06:00 to 18:00 | 9/13/17 | horseshoe toss | 9 |
| Caecilia's Physic | apothecary | Caecilia Domitinius | 08:00 to 19:00 | 9/13/17 | guess the jar | 8 |
| The Bell Chapel | temple | Sertania Caecilenius | 06:00 to 20:00 | elsewhere | cast lots | 8 |
| The Halilmere Lookout | guard_tower | Papirania Hirtius | day and night | 9/13/17 | climb view | 7 |
| The Debtors' Hole | gaol | Postumus Minucidius | day and night | 9/17 | prisoner secret | 8 |
| The Lantern and Rope | general_shop | Appius Caesatius | 07:00 to 18:00 | 9/13/17 | haggle | 9 |
| The Lucius Arms | inn | Lucius Marcius | day and night | 9/13/17/21 | buys hot supper | 8 |
| The Hay and Halter | stable | Sextus Hirtius | 05:00 to 22:00 | 9/13/17/21 | race bet | 8 |
| The Halilmere Court of Pie-Powder | courthouse | Statius Scribanius | 09:00 to 16:00 | elsewhere | local law recital | 8 |
| The Ladle | cookshop | Furellia Papiranius | 06:00 to 21:00 | 9/(13)/17/21 | mystery stew | 10 |
| The Turned Coat | tailor | Rabirellia Velenius | 08:00 to 18:00 | 9/17 | dress for the hall | 8 |
| The Barley Mow | brewery | Spurius Domitinius | 07:00 to 19:00 | 9/13/17 | barrel roll | 11 |
| Faustus's Stews | bathhouse | Faustus Pinarenius | 06:00 to 14:00 | 9/13 | cold plunge | 10 |
| The Halilmere Library | library | Appius Naevius | 08:00 to 19:00 | elsewhere | buys almanac | 11 |
| The Hall of the Worshipful Company | guildhall | Cluentidia Caesatius | 08:00 to 18:00 | 9/13/17 | join | 11 |
| The Drill Yard | barracks | Njal of Selaewyn | 06:00 to 20:00 | 9/13/17 | arm wrestle | 7 |
| The Tally House | warehouse | Aulus Licinius | 06:00 to 19:00 | 9/13/17 | rent corner | 7 |
| The Old Decimus Place | noble_house | Decimus Mamilius | 09:00 to 18:00 | elsewhere | buys estate wine | 7 |
| The Philosopher's Alembic | alchemist | Auridia Velenius | 10:00 to 20:00 | 17 | buys vigour elixir | 8 |
| The Hospital of Halilmere | hospital | Gaius Petrellius | day and night | (21) | dress wounds | 12 |
| The Three Barrels | tavern | Frey of Corarfell | 12:00 to 01:00 | 9/13/17/21 | knucklebones | 9 |
| The Wheatsheaf Bakery | bakery | Cedric of Rosiawyn | 04:00 to 14:00 | (9)/13/17/21 | coin in cake | 7 |
| The Straight Shaft | bowyer | Hilde of Fenormere | 07:00 to 18:00 | 9/13/17/21 | popinjay | 7 |
| Isolde and Sons, Bankers | bank | Isolde of Caelunfell | 09:00 to 16:00 | 9/13/17 | debtors board | 10 |
| Uncle Ragna's | pawnbroker | Ragna of Lorilric | 09:00 to 20:00 | 9/13/17/21 | mystery box | 7 |
| The Corn Exchange | market_hall | Ragna of Yrastead | 06:00 to 17:00 | 9/13/(17)/21 | weigh contest | 10 |
| The Lucky Bones | gaming_house | Njal of Eviaven | 18:00 to 03:00 | 9/13/17/21 | shut | 0 |
| The Brana College | academy | Brana of Halardor | 07:00 to 18:00 | (9)/13/17/21 | buys lecture seat | 11 |
| The Globe of Halilmere | theatre | Delia of Belorias | 14:00 to 23:00 | 9/13/17/21 | shut | 0 |
| The Iron Circle | arena | Thora of Rosilfell | 13:00 to 23:00 | 9/13/(17)/21 | shut | 0 |
| The Halilmere Moot Hall | town_hall | Gisla of Varaethas | 09:00 to 17:00 | 9/13/17/(21) | pay taxes | 10 |
| The Halilmere Quay | wharf | Bertha of Belogard | 05:00 to 20:00 | 21 | buys fresh fish | 7 |
| Ovinia's Flop | slum_lodging | Ovinia Ventidius | day and night | 9/13/17 | knucklebones | 7 |
| The Halilmere Watch House | barracks | Bertha of Belogard | 06:00 to 20:00 | 9/13/17 | arm wrestle | 7 |
| The Malt Shovel | brewery | Sergenia Rubellius | 07:00 to 19:00 | 9/17 | barrel roll | 10 |
| Saint Quinctinia's | temple | Quinctinia Sertius | 06:00 to 20:00 | elsewhere | cast lots | 8 |
| The Hall of the Seven Trades | guildhall | Ulpia Opanius | 08:00 to 18:00 | 9/13/17 | join | 11 |
| The Old Shrine of Halilmere | temple | Postumus Vinicinius | 06:00 to 20:00 | 9/13/17 | cast lots | 8 |
| Appius Court | noble_house | Appius Statilellius | 09:00 to 18:00 | 9/13/17 | buys estate wine | 7 |
| Decimus's Saw Yard | sawmill | Decimus Plotellius | 06:00 to 18:00 | 9/13/17 | log roll | 7 |
| The Black Clearing | charcoal_burner | Vibius Sematius | day and night | 9/13/17 | ember walk | 6 |
| The Blue Furnace | glassblower | Marcus Papiranius | 07:00 to 18:00 | 9/13/17 | blow bubble | 7 |
| The Reading Room | library | Gnaeus Velenius | 08:00 to 19:00 | 9/13/17 | buys almanac | 11 |
| The Bung and Stave | cooper | Marcus Velenius | 07:00 to 18:00 | 9/13/17 | barrel ride | 7 |
| The Black Shop | smith | Pomponia Gellatius | 06:00 to 18:00 | 9/13/17 | horseshoe toss | 8 |

**The board says:** ["Market: today", "The law: The Halilmere Court of Pie-Powder, 09:00 to 16:00"]

**What sells where:** Cheap here: timber, grain, meat & fish. Dear here: iron, tools & weapons, stone. Worth carrying off: luxury goods. It is 78 coppers here, and the stalls in Belorgard give 182 for the first, less for each after. Worth bringing: cloth. It is 11 coppers in Draegard, and the stalls here give 19 for the first, less for each after.

### Free Cities, seed 2: Draegard, a village of the imperial, laurel forest, lives by cloth, 29 houses

**What he needs:** bed: The Draegard House; meal: The Draegard House; smith: The Bellows and Tongs; market: The Lantern and Rope; healer: The Green Jar; law: The Long Watch; temple: The Temple of the Seven Lamps; stable: The Painted Mare.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Bellows and Tongs | smith | Publius Larcinius | 06:00 to 18:00 | 9/17 | horseshoe toss | 8 |
| The Temple of the Seven Lamps | temple | Munatellia Larcinius | 06:00 to 20:00 | 9 | cast lots | 8 |
| The Long Watch | guard_tower | Decimus Volumnilius | day and night | 9 | climb view | 7 |
| The Draegard House | inn | Plotenia Gellatius | day and night | 9/13/17/21 | buys hot supper | 9 |
| The Painted Mare | stable | Caesidia Volumnilius | 05:00 to 22:00 | 9 | race bet | 8 |
| The Lantern and Rope | general_shop | Pinaronia Sulpidius | 07:00 to 18:00 | 9/13 | haggle | 10 |
| The Green Jar | apothecary | Gisla of Zanarric | 08:00 to 19:00 | 13 | guess the jar | 9 |
| The Bent Nail | tavern | Bertha of Selarwick | 12:00 to 01:00 | 13 | knucklebones | 10 |
| The Steaming Hatch | cookshop | Aldric of Rosuwick | 06:00 to 21:00 | 13 | mystery stew | 9 |
| The Turned Coat | tailor | Hamon of Halilmere | 08:00 to 18:00 | 13/21 | dress for the hall | 9 |
| The Yew Gate | churchyard | Memmidia Vergilius | 06:00 to 20:00 | 9 | buys grave candle | 5 |
| The Malt Shovel | brewery | Hilde of Alenfell | 07:00 to 19:00 | 9 | barrel roll | 10 |

**What sells where:** Cheap here: cloth, timber, luxury goods. Dear here: tools & weapons. Worth carrying off: luxury goods. It is 56 coppers here, and the stalls in Belorgard give 180 for the first, less for each after. Worth bringing: grain. It is 3 coppers in Belorgard, and the stalls here give 8 for the first, less for each after.
