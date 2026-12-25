# What a town is proud of (cloud CT, 25 December)

The lead's order: the country's towns as different PLACES to a man with ears and a purse. Each town has one thing it is proud of. It stands on
the square, its people speak of it, its neighbours speak of it otherwise, and there is something to do there with hand or purse.

![the twenty-six things](prides_sheet.jpg)

*Drawn by a script from the voxels: no engine, no light. **NOT GPU-verified.** The goat, the pig, the dog, the crow and the cock are missing here: in the game they are live animals.*

## The rule
- **26 prides** in `data/themes/fantasy/towns/prides.json`, of six sorts: seven of a trade, three dishes, four buildings, three saints, three
  quarrels, six beasts. One row holds everything: what it needs (trade, house, walls), the thing, its words, the deeds, three lines
  for its own people (child, grown, old), two for the neighbours, and the kind of wild place it came from.
- **Which town has which** (`TownPride.assign`): what the town lives by and what stands there, with the seed's own say, and a sort already in the
  country far behind the others. So the three places of a near country are three sorts, and no two in one country have the same. A country with more
  towns than rows gives the rest the older marks and specialties (`identity.json`).
- **It stays.** What a town was given is kept in the save (`town_life`, part `pride`): a town whose trade changes is not proud of something else tomorrow.
- **One story.** The pride is the town's headline ("known for"), its "Only here" deed, and the first thing a stranger hears; before, the headline, the
  specialty and the talk were chosen each for itself.

## What he meets
| Where | What |
| --- | --- |
| On the square | The thing, near the middle, its front to it, clear of houses, doors, stalls, pens and, where that can be had, streets (`TownPride.spot`). The goat, the pig, the dog, the crow and the cock are the game's own animals |
| The key at it | A page: what it is; or, for one who did something there, what is different since; who looks after it and when; where it came from, and that place marked on his map |
| The deed | One or, at a quarrel, one of two sides, once a day, for 0 to 4 coppers: eat, drink, ring, walk, carve, bet, take or give. The same deed is at the card of the house that looks after it, with one purse and one memory. Fourteen of the 26 can be done at any hour, the others by the hours of that house; on its day of rest the board says so |
| In the talk | The first person he speaks with there says it, if the town has no trouble of its own; then one in four at most, each line to him once (`voices.json`, `pride_share`) |
| At a keeper's "Ask about" | What it is known for; and of the two nearest towns what this one thinks of theirs |
| At home | Belorgard's shopkeeper is asked what the places round here are like: the nearest three, each marked on the map |
| When MQ's matter is on | One line on the page: the square knows of the barred granary, the cut nets, the hammer by night |

Bounds: a deed gives a meal, a day's small state, a little name and friendship. The most coin is the two bets (cock: two against six at three in ten; crow: a
pin worth six at one in three) and the ball in the wall (ten at one in eight), each once a day. Lint H01 to H07 with 14 planted faults (`tools/town_life/tests/test_town_prides.py`).


## The towns of seeds 1 to 3 and of one frontier start, as met by keys

| Seed, town | Proud of | Sort | Done there | Said there | Its neighbour of it | Came from |
| --- | --- | --- | --- | --- | --- | --- |
| 1, **Draunbrook**, village of the clanfolk, grain; 24 m from the middle | the Long Loaf | trade | Take a slice, and leave a copper, 1 | youth: Our flour's in it as well. You can taste it, on the left. | In Draunbrook they all eat off one loaf. I'd like to know who washes the knife. | none within reach |
| 1, **Ithenholt**, village of the clanfolk, fish; 14 m from the middle | its cracked bell | house | Knock on it | elder: I rang it, that day. I've been told it wasn't my fault. I've been told that for forty years. | Ithenholt's bell is cracked, and so is whoever rings it. | the hillfort |
| 1, **Fenothas**, city of the clanfolk, timber; 9 m from the middle | a cheese older than its mayor | dish | Ask for a sliver, 3 | child: We roll the small ones down the hill. That one rolled once by itself. It went through a door. | They've a cheese in Fenothas that's older than their mayor, and has more sense. | the oracle's cave |
| 2, **Keluthas**, village of the imperial, timber; 15 m from the middle | its cracked bell | house | Knock on it | youth: The new bell's in tune. That's what's wrong with it. | Keluthas's bell is cracked, and so is whoever rings it. | gallows hill |
| 2, **Yrorwick**, village of the imperial, fish; 16 m from the middle | its smoked fish | trade | Eat one off the rack, 3 | youth: Alder, and nothing but alder. My uncle tried oak. We don't see much of him. | Fish from Yrorwick? You'll smell it on the man before you see the cart. | none within reach |
| 2, **Draarwyn**, village of the imperial, grain; 16 m from the middle | bees that have to be told everything | beast | Tell the bees your news | adult: The ribbon's for old Hanne. They wouldn't fly for three days. | Draarwyn's news goes to the bees first, and then to the husband. | the fairy ring |
| 3, **Rosenfell**, village of the imperial, grain; 19 m from the middle | a saint who was a thief | saint | Take a copper out of the bowl | adult: Nobody steals here. It would feel like copying. | Rosenfell prays to a thief. I count my change there, out of respect. | the hermit's cottage |
| 3, **Evilfell**, village of the clanfolk, timber; 15 m from the middle | a cheese older than its mayor | dish | Ask for a sliver, 3 | adult: You turn it every ninth day, and you talk to it. It doesn't matter what about. | They've a cheese in Evilfell that's older than their mayor, and has more sense. | the oracle's cave |
| 3, **Draagard**, village of the imperial, iron; 17 m from the middle | the chain every smith adds a link to | trade | Hammer a link shut, 4 | adult: A hundred and forty links, and one of them's bad. We know which. He's a baker now. | They've a chain in Draagard that isn't fastened to anything. I've always thought that said it all. | the old battlefield |
| 1, frontier start, **Corarmere**, hamlet of the clanfolk, grain; 9 m from the middle | a saint who finds what's lost | saint | Ask her for something you've lost, 1 | adult: She found my husband. I'd asked for the donkey. | Lost something? Then go to Corarmere and tell a stone. It'll be under your bed. | the oracle's cave |
| 1, frontier start, **Belabrook**, village of the clanfolk, fish; 17 m from the middle | its smoked fish | trade | Eat one off the rack, 3 | adult: Alder, and nothing but alder. My uncle tried oak. We don't see much of him. | Fish from Belabrook? You'll smell it on the man before you see the cart. | the abandoned stilt village |
| 1, frontier start, **Fenothas**, town of the clanfolk, timber; 8 m from the middle | a clock with one hand | house | Wind it for them | adult: Meet me at about four, we say here. Somebody always waits an hour. It isn't always the same one. | Fenothas's clock only has the one hand. The other one's in somebody's pocket, if you ask me. | the hillfort |

"None within reach": the pride names a wild place only when one of its kind lies near enough to be marked on the map.

## Proofs, and what is missing
| What | Result |
| --- | --- |
| By keys, seeds 1, 2, 3 and a frontier start of seed 1 (`test_town_pride_journey`) | 17 of 17 each: he rides in, reads the board, walks to the thing, does the deed, pays, hears it from its people and from the neighbours, saves, loads, comes back the next day |
| 12 near countries, 36 places (`test_town_pride`, planted faults in it) | every town its own, a free place on every square, 19 m from the middle at the most |
| `town_lint` H01 to H07 | clean, 14 planted faults |

![Draunbrook, seed 1: the Long Loaf](pride_long_loaf_software.jpg)

*Draunbrook, seed 1, at noon, in the running game: from five metres, from the square, from the road in, from above. **Software renderer (llvmpipe), NOT GPU-verified**: shapes and places only. The flowers' red and blue and the black of the grass are the renderer's fault, not the game's colours.*

![Ithenholt, seed 1: the cracked bell](pride_cracked_bell_software.jpg)

*Ithenholt, seed 1, the same four places. **NOT GPU-verified.** From the road in the bell is hidden by a barred pen on the market here; it is seen from the square itself. The third place of the seed, the city Fenothas, needs more memory in software than the cloud's box has (killed at 13.8 GB).*

On a card nobody has looked yet; `docs/cloud/ct/PHOTOS.md` says where to stand.
