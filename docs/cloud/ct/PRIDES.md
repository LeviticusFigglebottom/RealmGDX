# What a town is proud of (cloud CT, 25 December)

The lead's order: the country's towns as different PLACES to a man with ears and a purse. Each town has one thing it is proud of. It stands on
the square, its people speak of it, its neighbours speak of it otherwise, and there is something to do there with hand or purse.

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
| The deed | One or, at a quarrel, one of two sides, once a day, for 0 to 4 coppers: eat, drink, ring, walk, carve, bet, take or give. The same deed is at the card of the house that looks after it, with one purse and one memory. By the hours of that house |
| In the talk | The first person he speaks with there says it, if the town has no trouble of its own; then one in four at most, each line to him once (`voices.json`, `pride_share`) |
| At a keeper's "Ask about" | What it is known for; and of the two nearest towns what this one thinks of theirs |
| At home | Belorgard's shopkeeper is asked what the places round here are like: the nearest three, each marked on the map |
| When MQ's matter is on | One line on the page: the square knows of the barred granary, the cut nets, the hammer by night |

Bounds: a deed gives a meal, a day's small state, a little name and friendship. The most coin is the two bets (cock: two against six at three in ten; crow: a
pin worth six at one in three) and the ball in the wall (ten at one in eight), each once a day. Lint H01 to H07 with 14 planted faults (`tools/town_life/tests/test_town_prides.py`).

