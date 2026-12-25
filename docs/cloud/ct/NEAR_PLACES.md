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

**What a place of each size has.** Every village: a bed, a meal, a forge to mend at (the shop's, where there is no smith), a shop that buys and
sells, somebody who sees to hurts. The law, a temple and a stable are not in every village; board and keepers name the nearest. A town or
city has all but the stable, which a city without a road trade may lack.

## Left open, and whose
- **N:** "nobody of this place" below: the card's keeper is no resident, so nobody stands there (churchyards, some temples, a town hall). N has given those houses one of the
  residents on `claude/cloud-n-keepers`, which was not in this tree when it was walked; CT's half (a shop in a house whose people all work elsewhere is kept by one who lives there) is in.
  "elsewhere": a resident, but not at his door at any of the four hours (two temples, a library, a noble's house in the city; its hospital only at night).
- **X:** the watch and the court of a country town come with `cloud-x-roles7`; here the law is the house, its keeper and its acts.
- **W:** Belorgard's own board still goes by the Chronicle alone and stands at its bounds for some goods, so luxury goods to it still pay well (bought for 46, sold for 182 the first). CT's bound: a country stall has three of them at most, however cheap, and gets one back a day.
- The lead's 13, 141 and 248 houses were not met on these four worlds: they hold 21 to 27 houses in a village and 132 to 151 in a city.

## Prices, the rule
ratio = (the Chronicle's ratio) ^ 0.35 x (what the biome yields of it) ^ -0.6, the second part held between 0.55 and 1.7; what a place lives by at
most 0.6; luxury goods by the size of the place. All between 0.25 and 4. Numbers: `land_worth` in `data/world/settlement_rules.json`. The stalls,
the counters, the waystone and the map read one function. Test: `test_land_worth`, planted "by the history alone".

## The table
"Keeper within 9 m of the door at": 9, 13, 17 and 21 o'clock by the people's own day; in brackets, only a hand of the house. "shut": closed at the
hour he came (most doors were tried between eleven and two).

### The Old Empire, seed 1: Draunbrook, a village of the clanfolk, mixed forest, lives by grain, 21 houses

**What he needs:** bed: The Drover's Bed; meal: The Drover's Bed; smith: Sigurd and Daughters; market: Sigurd and Daughters; healer: The Drover's Bed; law: The Brazier Tower; temple: none, nearest Fenothas; stable: Wynn's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Three Barrels | tavern | Gillie Craigross | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| Sigurd and Daughters | general_shop | Sigurd of Morormund | 07:00 to 18:00 | 9/13/17/(21) | shut | 0 |
| The Drover's Bed | inn | Dagna of Alenven | day and night | 9/13/17/21 | buys hot supper | 10 |
| The Steaming Hatch | cookshop | Alastan Kindhu | 06:00 to 21:00 | 9/13/17/21 | mystery stew | 8 |
| The Cut and Thread | tailor | Sorchean Kinmore | 08:00 to 18:00 | 9/13/21 | shut | 0 |
| Wynn's Stables | stable | Wynn of Norarmund | 05:00 to 22:00 | 9/13/17/21 | race bet | 7 |
| The Brazier Tower | guard_tower | Hilde of Moruric | day and night | (9)/13/17/(21) | climb view | 6 |
| Ansel's Ovens | bakery | Ansel of Alewyn | 04:00 to 14:00 | 9/13/17 | coin in cake | 7 |
| Strathbrae's Acre | churchyard | Dunan Strathbrae | 06:00 to 20:00 | nobody of this place | buys grave candle | 5 |
| Petra's Brewhouse | brewery | Petra of Kelaemund | 07:00 to 19:00 | 9/13/17/(21) | barrel roll | 10 |

**The board says:** ["Market: in 6 days", "The law: The Brazier Tower, day and night"]

**What sells where:** Cheap here: grain, timber. Dear here: meat & fish, tools & weapons, iron. Worth carrying off: meat & fish. It is 23 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: meat & fish. It is 9 coppers in Ithenholt, and the stalls here give 16 for the first, less for each after.

### The Old Empire, seed 1: Ithenholt, a village of the clanfolk, karst, lives by fish, 21 houses

**What he needs:** bed: The Drover's Bed; meal: The Drover's Bed; smith: Brana's Forge; market: Isolde's Goods; healer: The Mortar and Pestle; law: none, nearest Fenothas; temple: The Bell Chapel; stable: none, nearest Fenothas.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Catriona Tap | tavern | Catriona Torbeg | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| The Bell Chapel | temple | Ruairidh Glendhu | 06:00 to 20:00 | nobody of this place | cast lots | 8 |
| Rhona's Wharf | wharf | Rhona Torbane | 05:00 to 20:00 | 9/13/17 | local net mending | 8 |
| Isolde's Goods | general_shop | Isolde of Loriawyn | 07:00 to 18:00 | 9/13/17 | haggle | 11 |
| The Drover's Bed | inn | Brana of Elarstead | day and night | 9/13/17/21 | buys hot supper | 8 |
| Brana's Forge | smith | Brana of Pellilven | 06:00 to 18:00 | (9)/13/(17)/(21) | horseshoe toss | 9 |
| Ivo's Pot | cookshop | Ivo of Quenador | 06:00 to 21:00 | 9/13/21 | mystery stew | 8 |
| The Mortar and Pestle | apothecary | Wynn of Lorilias | 08:00 to 19:00 | 9/13/(17)/21 | guess the jar | 9 |

**What sells where:** Cheap here: meat & fish, stone. Dear here: tools & weapons. Worth carrying off: meat & fish. It is 9 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: iron. It is 17 coppers in Belorgard, and the stalls here give 21 for the first, less for each after.

### The Old Empire, seed 1: Fenothas, a city of the clanfolk, mixed forest, lives by timber, 132 houses

**What he needs:** bed: The Crossed Keys; meal: The Crossed Keys; smith: Corwin and Sons, Ironworkers; market: The Butter Cross Hall; healer: The Long Ward; law: Hilde's Bench; temple: The Chapel of Fenothas; stable: Frey's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Foaming Jug | tavern | Artal Glenruadh | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| The Ladle | cookshop | Peigi Drumbane | 06:00 to 21:00 | 9/13/17/21 | mystery stew | 10 |
| The Sign of the Peel | bakery | Eoinie Craigbane | 04:00 to 14:00 | 9/13 | coin in cake | 8 |
| The Sign of the Unicorn's Horn | apothecary | Seonag Duneck | 08:00 to 19:00 | 9/13/17 | guess the jar | 8 |
| The Drawn String | bowyer | Ruairidh Ardbane | 07:00 to 18:00 | 9/13/17 | popinjay | 7 |
| The Barley Mow | brewery | Lorcor Ardbane | 07:00 to 19:00 | 9/17 | barrel roll | 10 |
| The Butter Cross Hall | market_hall | Beathag Drumruadh | 06:00 to 17:00 | elsewhere | weigh contest | 10 |
| The Chapel of Fenothas | temple | Jory of Varathas | 06:00 to 20:00 | 9/13/17 | cast lots | 8 |
| The Hot Spring Rooms | bathhouse | Calum Inverbrae | 06:00 to 14:00 | 9/13 | cold plunge | 10 |
| The Connain Bequest | library | Connain Inverbane | 08:00 to 19:00 | elsewhere | buys almanac | 12 |
| The Hall of the Worshipful Company | guildhall | Fionnan Drumruadh | 08:00 to 18:00 | elsewhere | join | 11 |
| The Fenothas Clink | gaol | Morith Balbane | day and night | 9/13/17 | prisoner secret | 6 |
| The Garrison of Fenothas | barracks | Wynn of Torormere | 06:00 to 20:00 | elsewhere | arm wrestle | 7 |
| The Long Store | warehouse | Murchric Balbane | 06:00 to 19:00 | 9/(13)/17 | rent corner | 7 |
| The Gilded Gate | noble_house | Ailead Stratheck | 09:00 to 18:00 | 9/13/17 | buys estate wine | 7 |
| The Lyceum | academy | Cedric of Wilawick | 07:00 to 18:00 | 9/13/17 | buys lecture seat | 10 |
| Juta's Goods | general_shop | Juta of Wilaebrook | 07:00 to 18:00 | 9/13/(17)/(21) | haggle | 10 |
| The Crossed Keys | inn | Jory of Lorarwyn | day and night | 9/13/(17)/(21) | buys hot supper | 7 |
| Corwin and Sons, Ironworkers | smith | Corwin of Galunmund | 06:00 to 18:00 | 9/13/(17)/(21) | horseshoe toss | 8 |
| The Sign of the Ouroboros | alchemist | Sigurd of Noregard | 10:00 to 20:00 | 9/13/17/21 | buys vigour elixir | 7 |
| The Three Balls | pawnbroker | Godric of Beloven | 09:00 to 20:00 | elsewhere | mystery box | 7 |
| Frey's Stables | stable | Frey of Osofell | 05:00 to 22:00 | 21 | race bet | 7 |
| The Lucky Bones | gaming_house | Wynn of Torormere | 18:00 to 03:00 | 21 | shut | 0 |
| Ulf's Playhouse | theatre | Ulf of Eloias | 14:00 to 23:00 | 9/13/17/21 | shut | 0 |
| The Pit of Fenothas | arena | Dagna of Aliabrook | 13:00 to 23:00 | 9/13/(17)/21 | side bet | 15 |
| Hilde's Bench | courthouse | Hilde of Yraemere | 09:00 to 16:00 | 21 | buys sealed copy | 7 |
| The Crow's Perch | guard_tower | Tavas Lochanbrae | day and night | 9/13/21 | climb view | 6 |
| The Fenothas Moot Hall | town_hall | Frey of Varorwyn | 09:00 to 17:00 | 21 | pay taxes | 9 |
| The Low Rooms | slum_lodging | Muiread Craiglie | day and night | 9/13/17/21 | knucklebones | 9 |
| Godric's Barracks | barracks | Godric of Beloven | 06:00 to 20:00 | elsewhere | arm wrestle | 7 |
| The Malt Shovel | brewery | Hilde of Yraemere | 07:00 to 19:00 | 9/13/17 | barrel roll | 10 |
| Saint Roisel's | temple | Roisel Torbrae | 06:00 to 20:00 | elsewhere | cast lots | 8 |
| The Long Ward | hospital | Padruig Lochanmore | day and night | (21) | dress wounds | 11 |
| The Guildhall of Fenothas | guildhall | Seorach Achdhu | 08:00 to 18:00 | elsewhere | join | 11 |
| The Bell Chapel | temple | Orlie Balross | 06:00 to 20:00 | 9/13 | cast lots | 8 |
| The Hall of the Beathas | noble_house | Beatha Inverbrae | 09:00 to 18:00 | 9/13/17 | buys estate wine | 7 |
| The Long Blade | sawmill | Morag Ardeck | 06:00 to 18:00 | 9/13/17 | log roll | 7 |
| The Smoking Clamps | charcoal_burner | Ailsa Lochanbrae | day and night | 9/13/17 | ember walk | 6 |
| The Bright Shaving | goldsmith | Deara Kinbeg | 09:00 to 17:00 | 9/13/17 | true or gilt | 7 |
| The Sign of the Shears | tailor | Ailsa Strathlie | 08:00 to 18:00 | 9/13/17 | dress for the hall | 8 |
| Moran's Glass | glassblower | Moran Drumbane | 07:00 to 18:00 | 9/13/17 | blow bubble | 7 |

**The board says:** ["Market: in 2 days", "The law: Hilde\'s Bench, 09:00 to 16:00"]

**What sells where:** Cheap here: timber. Dear here: luxury goods, iron, cloth. Worth carrying off: meat & fish. It is 19 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: grain. It is 6 coppers in Draunbrook, and the stalls here give 12 for the first, less for each after.

### The Old Empire, seed 2: Keluthas, a village of the imperial, mixed forest, lives by timber, 23 houses

**What he needs:** bed: The Cedric Arms; meal: The Cedric Arms; smith: The Ringing Anvil; market: Juta and Daughters; healer: Saint Petrinius's; law: none, nearest Yrorwick; temple: Saint Petrinius's; stable: Kaeso's Livery.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Terentenia's Alehouse | tavern | Terentenia Vipsatius | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| Saint Petrinius's | temple | Gnaeus Petrinius | 06:00 to 20:00 | nobody of this place | cast lots | 12 |
| Juta and Daughters | general_shop | Juta of Ulugard | 07:00 to 18:00 | 9/13 | haggle | 12 |
| The Cedric Arms | inn | Cedric of Wilengard | day and night | 9/13/17/21 | buys hot supper | 10 |
| The Ringing Anvil | smith | Edda of Gwynofell | 06:00 to 18:00 | (9)/13/17/(21) | horseshoe toss | 9 |
| Gisla's Pot | cookshop | Gisla of Varimere | 06:00 to 21:00 | 9/13/(17)/21 | mystery stew | 10 |
| Frey the Baker | bakery | Frey of Rosamar | 04:00 to 14:00 | (9)/13/(17)/21 | shut | 0 |
| Kaeso's Livery | stable | Kaeso Mucinius | 05:00 to 22:00 | 13/17/21 | race bet | 8 |
| Maronia's Saw Yard | sawmill | Maronia Horinius | 06:00 to 18:00 | 9/13/17/21 | log roll | 9 |
| The Black Clearing | charcoal_burner | Aurenia Volumnidius | day and night | 9/13/17 | ember walk | 8 |

**What sells where:** Cheap here: timber. Dear here: tools & weapons, meat & fish, iron. Worth carrying off: iron. It is 34 coppers here, and the stalls in Belorgard give 75 for the first, less for each after. Worth bringing: meat & fish. It is 8 coppers in Yrorwick, and the stalls here give 16 for the first, less for each after.

### The Old Empire, seed 2: Yrorwick, a village of the imperial, karst, lives by fish, 23 houses

**What he needs:** bed: Numerius's Alehouse; meal: Numerius's Alehouse; smith: Numerius the Smith; market: The Wide Shelf; healer: The Willow Leaf; law: The Long Watch; temple: The Bell Chapel; stable: none, nearest Draarwyn.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| Numerius's Alehouse | tavern | Numerius Hirtius | 12:00 to 01:00 | 9/13/17/21 | knucklebones | 13 |
| The Bell Chapel | temple | Appius Tucanius | 06:00 to 20:00 | nobody of this place | cast lots | 10 |
| The Fish Steps | wharf | Sergenia Rubellius | 05:00 to 20:00 | 9/(13)/17/(21) | local net mending | 9 |
| The Wide Shelf | general_shop | Yvain of Bramidor | 07:00 to 18:00 | 9/13/17 | haggle | 13 |
| Numerius the Smith | smith | Numerius Laelanius | 06:00 to 18:00 | 9/13/17/21 | horseshoe toss | 9 |
| The Willow Leaf | apothecary | Sigurd of Galumar | 08:00 to 19:00 | 9/13/17/21 | guess the jar | 10 |
| The Long Watch | guard_tower | Aldric of Keliias | day and night | 9/13/17 | climb view | 8 |

**What sells where:** Cheap here: meat & fish, stone, grain. Dear here: iron, tools & weapons. Worth carrying off: meat & fish. It is 8 coppers here, and the stalls in Belorgard give 24 for the first, less for each after. Worth bringing: grain. It is 3 coppers in Belorgard, and the stalls here give 7 for the first, less for each after.

### The Old Empire, seed 2: Draarwyn, a village of the imperial, fen, lives by grain, 21 houses

**What he needs:** bed: The Weary Boot; meal: The Weary Boot; smith: Bertha and Sons, Ironworkers; market: Sigurd and Daughters; healer: The Temple of the Seven Lamps; law: none, nearest Yrorwick; temple: The Temple of the Seven Lamps; stable: Maria's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Three Barrels | tavern | Serginia Pinaranius | 12:00 to 01:00 | 9/13/17/21 | knucklebones | 12 |
| Sigurd and Daughters | general_shop | Sigurd of Zanunric | 07:00 to 18:00 | 9/13/17/21 | haggle | 12 |
| The Weary Boot | inn | Frey of Osithas | day and night | 9/13/17 | buys hot supper | 11 |
| Bertha and Sons, Ironworkers | smith | Bertha of Halilmere | 06:00 to 18:00 | 13/(21) | horseshoe toss | 9 |
| Brana the Baker | bakery | Brana of Beloias | 04:00 to 14:00 | 9/13/17/21 | coin in cake | 10 |
| Maria's Stables | stable | Maria Marcius | 05:00 to 22:00 | 9/13/17/21 | race bet | 8 |
| The Temple of the Seven Lamps | temple | Lucius Seminius | 06:00 to 20:00 | (9)/13/(17)/(21) | cast lots | 11 |
| The Salt Landing | wharf | Aulus Atilonius | 05:00 to 20:00 | 9/13/(17)/21 | buys fresh fish | 8 |
| The Yew Gate | churchyard | Aulus Laberatius | 06:00 to 20:00 | nobody of this place | buys grave candle | 7 |
| Publius's Brewhouse | brewery | Publius Larcinius | 07:00 to 19:00 | 9/(13)/17 | barrel roll | 11 |

**The board says:** ["Market: in 6 days", "Today: Collegium Day", "Curfew: from 21:00", "The law: nobody sits here; the nearest is in Yrorwick"]

**What sells where:** Cheap here: grain. Dear here: tools & weapons, iron, luxury goods. Worth carrying off: meat & fish. It is 17 coppers here, and the stalls in Belorgard give 32 for the first, less for each after. Worth bringing: cloth. It is 15 coppers in Belorgard, and the stalls here give 26 for the first, less for each after.

### The Old Empire, seed 3: Rosenfell, a village of the imperial, temperate meadow, lives by grain, 21 houses

**What he needs:** bed: The Rosenfell House; meal: The Rosenfell House; smith: Aldric's Goods; market: Aldric's Goods; healer: The Rosenfell House; law: The Rosenfell Lookout; temple: none, nearest Evilfell; stable: Jory's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Three Barrels | tavern | Gnaeus Tucius | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| Aldric's Goods | general_shop | Aldric of Norunford | 07:00 to 18:00 | 9/13/17/(21) | haggle | 12 |
| The Rosenfell House | inn | Quintus Porcinius | day and night | 9/13/17/21 | buys hot supper | 9 |
| The Rosenfell Lookout | guard_tower | Aldric of Dunundor | day and night | (9)/13/21 | climb view | 8 |
| Njal's Pot | cookshop | Njal of Rosuven | 06:00 to 21:00 | 9/13/17/21 | mystery stew | 8 |
| The Warm Loaf | bakery | Emeric of Mororric | 04:00 to 14:00 | 9/13/17/21 | coin in cake | 7 |
| Jory's Stables | stable | Jory of Mororias | 05:00 to 22:00 | (9)/13/17/21 | race bet | 7 |
| The Turned Coat | tailor | Quintus Munatanius | 08:00 to 18:00 | (9)/13/17/(21) | dress for the hall | 9 |
| The Yew Gate | churchyard | Kaeso Ovinatius | 06:00 to 20:00 | nobody of this place | buys grave candle | 5 |
| The Copper and Tun | brewery | Aulus Duillanius | 07:00 to 19:00 | 9/13/17/21 | barrel roll | 10 |

**What sells where:** Cheap here: grain, cloth. Dear here: tools & weapons. Worth carrying off: meat & fish. It is 17 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: iron. It is 13 coppers in Draagard, and the stalls here give 21 for the first, less for each after.

### The Old Empire, seed 3: Evilfell, a village of the clanfolk, mixed forest, lives by timber, 27 houses

**What he needs:** bed: Toreck's Rest; meal: Toreck's Rest; smith: Ivo's Forge; market: The Lantern and Rope; healer: The Willow Leaf; law: none, nearest Draagard; temple: Saint Strathgowan's; stable: The Hay and Halter.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Bent Nail | tavern | Seonag Ardbrae | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| Saint Strathgowan's | temple | Cuanal Strathgowan | 06:00 to 20:00 | nobody of this place | cast lots | 10 |
| The Lantern and Rope | general_shop | Katla of Coraeford | 07:00 to 18:00 | 9/13/17/21 | haggle | 12 |
| Toreck's Rest | inn | Somhain Toreck | day and night | nobody of this place | buys hot supper | 10 |
| Ivo's Forge | smith | Ivo of Selilgard | 06:00 to 18:00 | 9/13/17 | horseshoe toss | 9 |
| The Hay and Halter | stable | Wynn of Norogard | 05:00 to 22:00 | 9/13/17/21 | race bet | 8 |
| The Willow Leaf | apothecary | Hilde of Pellaewick | 08:00 to 19:00 | 9/13/17/21 | guess the jar | 11 |
| The Long Pier | wharf | Jory of Moraeford | 05:00 to 20:00 | 9/13/17 | shut | 0 |
| Eoinal's Saw Yard | sawmill | Eoinal Achbrae | 06:00 to 18:00 | (21) | log roll | 9 |
| Niallric's Mounds | charcoal_burner | Niallric Dungowan | day and night | elsewhere | ember walk | 8 |

**The board says:** ["Market: tomorrow", "Today: the Gathering-Small", "The law: nobody sits here; the nearest is in Draagard"]

**What sells where:** Cheap here: timber. Dear here: meat & fish, tools & weapons, iron. Worth carrying off: meat & fish. It is 23 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: iron. It is 12 coppers in Draagard, and the stalls here give 23 for the first, less for each after.

### The Old Empire, seed 3: Draagard, a village of the imperial, alpine, lives by iron, 21 houses

**What he needs:** bed: The Weary Boot; meal: The Weary Boot; smith: The Black Shop; market: The Lantern and Rope; healer: The Chapel of Draagard; law: The Long Watch; temple: The Chapel of Draagard; stable: none, nearest Evilfell.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Decimus Tap | tavern | Decimus Validius | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| The Black Shop | smith | Jory of Osenstead | 06:00 to 18:00 | (9)/13/(17) | horseshoe toss | 9 |
| The Long Watch | guard_tower | Kaeso Caninellius | day and night | nobody of this place | climb view | 8 |
| The Lantern and Rope | general_shop | Godric of Haliaias | 07:00 to 18:00 | 9/13/17/(21) | haggle | 12 |
| The Weary Boot | inn | Ulf of Osarholt | day and night | 9/13/17/(21) | buys hot supper | 10 |
| The Steaming Hatch | cookshop | Spurius Coelidius | 06:00 to 21:00 | 9/13/17 | mystery stew | 10 |
| The Chapel of Draagard | temple | Sigurd of Osuias | 06:00 to 20:00 | 9/13/17/(21) | cast lots | 11 |

**What sells where:** Cheap here: iron, stone, timber. Dear here: grain, tools & weapons, meat & fish. Worth carrying off: meat & fish. It is 21 coppers here, and the stalls in Belorgard give 42 for the first, less for each after. Worth bringing: grain. It is 5 coppers in Rosenfell, and the stalls here give 12 for the first, less for each after.

### Free Cities, seed 2: Draarwyn, a village of the fjordfolk, olive terraces, lives by trade, 26 houses

**What he needs:** bed: The Weary Boot; meal: The Weary Boot; smith: Brynborg and Sons, Ironworkers; market: Brana and Daughters; healer: The Temple of the Seven Lamps; law: none, nearest Halilmere; temple: The Temple of the Seven Lamps; stable: Helhild's Stables.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Three Barrels | tavern | Asthild Kalding | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| The Temple of the Seven Lamps | temple | Brand Hviting | 06:00 to 20:00 | nobody of this place | cast lots | 9 |
| Brana and Daughters | general_shop | Brana of Fenormund | 07:00 to 18:00 | 9/17/21 | shut | 0 |
| Helhild's Stables | stable | Helhild Raving | 05:00 to 22:00 | 9/13/21 | race bet | 7 |
| The Weary Boot | inn | Yvain of Elunmund | day and night | 9/13/(21) | buys hot supper | 10 |
| Brynborg and Sons, Ironworkers | smith | Brynborg Ulfung | 06:00 to 18:00 | 9/13/17/21 | shut | 0 |
| Gudborg the Baker | bakery | Gudborg Ketung | 04:00 to 14:00 | 9/13/17/21 | coin in cake | 7 |

**The board says:** ["Market: in 4 days", "The law: nobody sits here; the nearest is in Halilmere"]

**What sells where:** Cheap here: cloth, luxury goods, stone. Dear here: tools & weapons, meat & fish, timber. Worth carrying off: luxury goods. It is 46 coppers here, and the stalls in Belorgard give 182 for the first, less for each after. Worth bringing: timber. It is 6 coppers in Belorgard, and the stalls here give 11 for the first, less for each after.

### Free Cities, seed 2: Halilmere, a city of the imperial, jungle, lives by timber, 151 houses

**What he needs:** bed: The Cedric Arms; meal: The Cedric Arms; smith: The Bellows and Tongs; market: The Corn Exchange; healer: The Hospital of Halilmere; law: The Halilmere Court of Pie-Powder; temple: The Bell Chapel; stable: The Hay and Halter.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Three Barrels | tavern | Aulus Naevius | 12:00 to 01:00 | 9/13/17/21 | shut | 0 |
| The Bellows and Tongs | smith | Auridia Velenius | 06:00 to 18:00 | 9/17 | horseshoe toss | 9 |
| The Ladle | cookshop | Sextus Hirtius | 06:00 to 21:00 | 9/13/17/21 | mystery stew | 10 |
| Caecilia's Physic | apothecary | Caecilia Domitinius | 08:00 to 19:00 | 9/13/17 | guess the jar | 8 |
| The Turned Coat | tailor | Marcus Papiranius | 08:00 to 18:00 | 9/13/17 | dress for the hall | 8 |
| The Barley Mow | brewery | Manlidia Sematius | 07:00 to 19:00 | 9/13/17 | barrel roll | 11 |
| The Corn Exchange | market_hall | Appius Caesatius | 06:00 to 17:00 | 9/13/17 | weigh contest | 10 |
| The Bell Chapel | temple | Sertania Caecilenius | 06:00 to 20:00 | elsewhere | cast lots | 8 |
| Faustus's Stews | bathhouse | Faustus Pinarenius | 06:00 to 14:00 | 9/13 | cold plunge | 10 |
| The Halilmere Library | library | Appius Naevius | 08:00 to 19:00 | elsewhere | buys almanac | 11 |
| The Hall of the Worshipful Company | guildhall | Cluentidia Caesatius | 08:00 to 18:00 | 9/13/17 | join | 11 |
| The Debtors' Hole | gaol | Postumus Minucidius | day and night | 9/17 | prisoner secret | 8 |
| The Drill Yard | barracks | Njal of Selaewyn | 06:00 to 20:00 | 9/13/17 | arm wrestle | 7 |
| The Tally House | warehouse | Aulus Licinius | 06:00 to 19:00 | 9/13/17 | rent corner | 7 |
| The Old Decimus Place | noble_house | Decimus Mamilius | 09:00 to 18:00 | elsewhere | buys estate wine | 7 |
| The Hospital of Halilmere | hospital | Gaius Petrellius | day and night | (21) | dress wounds | 12 |
| The Statius College | academy | Statius Scribanius | 07:00 to 18:00 | 17 | buys lecture seat | 11 |
| The Lantern and Rope | general_shop | Frey of Corarfell | 07:00 to 18:00 | 9/13/17/(21) | haggle | 9 |
| The Cedric Arms | inn | Cedric of Rosiawyn | day and night | (9)/13/17/21 | buys hot supper | 8 |
| The Wheatsheaf Bakery | bakery | Hilde of Fenormere | 04:00 to 14:00 | 9/13/17/21 | coin in cake | 7 |
| The Philosopher's Alembic | alchemist | Thora of Rosilfell | 10:00 to 20:00 | 9/13/(17) | buys vigour elixir | 8 |
| The Straight Shaft | bowyer | Isolde of Caelunfell | 07:00 to 18:00 | 9/13/17 | popinjay | 7 |
| Brana and Sons, Bankers | bank | Brana of Halardor | 09:00 to 16:00 | (9)/13/17/21 | debtors board | 10 |
| Uncle Ragna's | pawnbroker | Ragna of Lorilric | 09:00 to 20:00 | 9/13/17/21 | mystery box | 7 |
| The Hay and Halter | stable | Ragna of Yrastead | 05:00 to 22:00 | 9/13/(17)/21 | race bet | 7 |
| The Lucky Bones | gaming_house | Njal of Eviaven | 18:00 to 03:00 | 9/13/17/21 | shut | 0 |
| The Globe of Halilmere | theatre | Maud of Ashimere | 14:00 to 23:00 | 9/13/(17)/21 | shut | 0 |
| The Iron Circle | arena | Delia of Belorias | 13:00 to 23:00 | 9/13/17/21 | side bet | 14 |
| The Halilmere Court of Pie-Powder | courthouse | Gisla of Varaethas | 09:00 to 16:00 | 9/13/17/(21) | local law recital | 8 |
| The Halilmere Lookout | guard_tower | Emeric of Quenaemere | day and night | 9/13/17/(21) | climb view | 6 |
| The Halilmere Moot Hall | town_hall | Sextus Flaminidius | 09:00 to 17:00 | nobody of this place | pay taxes | 9 |
| The Halilmere Quay | wharf | Bertha of Wilormere | 05:00 to 20:00 | 9/13/17/(21) | buys fresh fish | 7 |
| Servius's Flop | slum_lodging | Servius Vipsellius | day and night | 9/13/17/21 | knucklebones | 7 |
| The Halilmere Watch House | barracks | Bertha of Belogard | 06:00 to 20:00 | 9/13/17 | arm wrestle | 7 |
| The Malt Shovel | brewery | Sergenia Rubellius | 07:00 to 19:00 | 9/17 | barrel roll | 10 |
| Saint Quinctinia's | temple | Quinctinia Sertius | 06:00 to 20:00 | elsewhere | cast lots | 8 |
| The Hall of the Seven Trades | guildhall | Ulpia Opanius | 08:00 to 18:00 | 9/13/17 | join | 11 |
| The Old Shrine of Halilmere | temple | Postumus Vinicinius | 06:00 to 20:00 | 9/13/17 | cast lots | 8 |
| Appius Court | noble_house | Appius Statilellius | 09:00 to 18:00 | 9/13/17 | buys estate wine | 7 |
| Decimus's Saw Yard | sawmill | Decimus Plotellius | 06:00 to 18:00 | 9/13/17 | log roll | 7 |
| The Black Clearing | charcoal_burner | Vibius Sematius | day and night | 9/13/17 | ember walk | 6 |
| The Blue Furnace | glassblower | Papirania Hirtius | 07:00 to 18:00 | 9/13/17 | blow bubble | 7 |
| The Reading Room | library | Spurius Domitinius | 08:00 to 19:00 | 9/13/17 | buys almanac | 11 |
| The Bung and Stave | cooper | Furellia Papiranius | 07:00 to 18:00 | 9/(13)/17 | barrel ride | 7 |

**The board says:** ["Market: today", "The law: The Halilmere Court of Pie-Powder, 09:00 to 16:00"]

**What sells where:** Cheap here: timber, grain, meat & fish. Dear here: iron, tools & weapons, stone. Worth carrying off: luxury goods. It is 78 coppers here, and the stalls in Belorgard give 182 for the first, less for each after. Worth bringing: cloth. It is 11 coppers in Draegard, and the stalls here give 19 for the first, less for each after.

### Free Cities, seed 2: Draegard, a village of the imperial, laurel forest, lives by cloth, 27 houses

**What he needs:** bed: The Draegard House; meal: The Draegard House; smith: The Bellows and Tongs; market: The Lantern and Rope; healer: The Green Jar; law: none, nearest Halilmere; temple: The Temple of the Seven Lamps; stable: none, nearest Halilmere.

| House | Kind | Keeper | Open | Keeper within 9 m of the door at | Done there | Things to do |
| --- | --- | --- | --- | --- | --- | --- |
| The Bent Nail | tavern | Volumnania Octavanius | 12:00 to 01:00 | 9/13/17/21 | knucklebones | 10 |
| The Lantern and Rope | general_shop | Pinaronia Sulpidius | 07:00 to 18:00 | 9/13/17/21 | haggle | 10 |
| The Draegard House | inn | Gisla of Zanarric | day and night | 9/13/17 | buys hot supper | 9 |
| The Bellows and Tongs | smith | Bertha of Selarwick | 06:00 to 18:00 | 13/(21) | horseshoe toss | 8 |
| The Steaming Hatch | cookshop | Aldric of Rosuwick | 06:00 to 21:00 | 9/13/17/21 | mystery stew | 9 |
| The Green Jar | apothecary | Hamon of Halilmere | 08:00 to 19:00 | 9/13/17/21 | guess the jar | 9 |
| The Turned Coat | tailor | Leofric of Osador | 08:00 to 18:00 | (9)/13/(17)/(21) | dress for the hall | 9 |
| The Temple of the Seven Lamps | temple | Corwin of Varabrook | 06:00 to 20:00 | 9/13/(17)/21 | cast lots | 8 |
| The Yew Gate | churchyard | Gnaeus Fabratius | 06:00 to 20:00 | nobody of this place | buys grave candle | 5 |
| The Malt Shovel | brewery | Hilde of Alenfell | 07:00 to 19:00 | 9/13/17/21 | barrel roll | 10 |

**What sells where:** Cheap here: cloth, timber, luxury goods. Dear here: tools & weapons. Worth carrying off: luxury goods. It is 56 coppers here, and the stalls in Belorgard give 180 for the first, less for each after. Worth bringing: grain. It is 3 coppers in Belorgard, and the stalls here give 8 for the first, less for each after.
