# The road between places, by weather and hour

Branch `claude/cloud-we-between`, on `cloud-z-b11` 9c3435618a. The lead's order of 30 December, 17:50 UTC. **WIP: the measure is under way, the meetings are written, their rules are green, nothing of them has been played yet.**

## The measure (batch 11 as it is, `tests/we/we_between.gd`)
Six journeys on foot and six on horseback between two places, W held, the weather set by hand and held. For each minute of play: who is met (30 m), what is seen (beasts 60 m, places 140 m), heard, told, asked. "Seen" is by distance, not by sight: it counts too much rather than too little.
**What "an hour of his day" is:** an hour of his clock is 75 s of play, and the ways between two hamlets are 0.8 to 1.1 km, two minutes in the saddle and five to six on foot. So each journey is one whole way, however long it takes, and the minutes are minutes of play.

| How | Sky | Seed, way | Length | People met | Told | Asked | Over 2 min with nothing to answer | Why the road's director set nobody down (checks) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| foot | clear | 5, hamlet_1 to hamlet_2 | 807 m, 288 s | 15 | 12 | 4 | 158 s | {"ahead": 9, "words": 32} |
| foot | rain | 11, hamlet_1 to hamlet_3 | 843 m, 332 s | 8 | 17 | 3 | 318 s |  |
| foot | fog | 5, hamlet_2 to hub | 1054 m, 385 s | 23 | 19 | 11 | none |  |
| foot | frost | 11, hamlet_1 to hamlet_2 | 955 m, 420 s (not there yet) | 19 | 13 | 7 | 123 s, 225 s |  |
| foot | storm | 5, hamlet_1 to hamlet_3 | 1132 m, 420 s (not there yet) | 20 | 17 | 6 | 170 s | {"ahead": 12, "words": 42} |
| foot | night | 11, hamlet_1 to hub | 1116 m, 400 s | 21 | 18 | 4 | 318 s | {"ahead": 23, "quiet": 15, "words": 28} |
| horse | clear | 5, hamlet_1 to hamlet_2 | 834 m, 88 s | 13 | 9 | 3 | none |  |
| horse | rain | 11, hamlet_1 to hamlet_3 | 872 m, 93 s | 6 | 15 | 1 | none |  |
| horse | fog | 5, hamlet_2 to hub | 1046 m, 118 s | 20 | 15 | 4 | none |  |
| horse | frost | 11, hamlet_1 to hamlet_2 | 995 m, 105 s | 15 | 9 | 10 | none |  |
| horse | storm | 5, hamlet_1 to hamlet_3 | 1448 m, 151 s | 24 | 11 | 6 | none |  |
| horse | night | 11, hamlet_1 to hub | 1119 m, 112 s | 20 | 17 | 5 | none |  |

**No stretch of two minutes with nothing at all, and no road meeting on any of the twelve.** Half a page:
- **The road is not empty, it is mute.** He passes 6 to 24 people a way and is told 9 to 19 things, and hardly any of it wants an answer. "Asked" counts every prompt, "Talk to" and "Read the signpost" too.
- **The emptiest: rain on foot (seed 11), over five minutes; the night on foot (seed 11), over five; frost on foot (seed 11), nearly four at one go; the storm on foot (seed 5), nearly three.** All on foot: in the saddle a way is over in two minutes and nothing falls out of it.
- **Why** (counted on the last three walks only, the driver could not count before): mostly somebody's words had only just gone (the director waits 110 s after any), then a town less than 380 m ahead, then its own quiet of 210 s. On those three it never came to a roll; of the other nine I know only that nobody stood there. Each journey was a fresh one, so the 210 s ran from its start: somebody who has played for an hour has them behind him. Before I had counted I held the towns for the main cause; that was wrong.
- **The weather changes who shelters and what he is told, and nothing of what happens.**
- **Of the 15 kinds of life beside the road he met four:** camp, a traveller's rest, field work, a shepherd (and traces). More than half of those stood without anybody at them.
- "People met" is within 30 m whether he sees them or not. The driver prints at most seven of a class a minute, so a rare kind may be missing here.

## What is built (WIP)
Rows in `data/surfacing/road_weather.json` for the road's own director (`WildEncounters`), offered by `game/scenes/valley/we/valley_way_meets.gd` when sky, ground and spot allow; rules in `game/world/wild/road_weather.gd`.

| When | Who stands there | Left behind |
| --- | --- | --- |
| rain, a tree by the road | a wayfarer with room beside them: wait it out, share food, turn them out | a name; what they tell; a grudge |
| storm, a lone tree | a shepherd under the wrong tree: call them into the ditch, or stand in too and risk it | a life saved, or a scar |
| deep mud, unpaved | a cart in to the axle: shoulder, his horse, rob it, go round | pay, a debt, a rumour |
| the river up, at a bridge | a packman whose ford is gone: walk them over, ask for another way, hold the rope | a place on the map, a name |
| fog | a bell and a sheep, heard up to 75 m off, before anybody is seen: lead, listen, steal one | a name, news, a grudge |
| frost or night, dry | a fire off the road; somebody makes room | warm and dry, a story |
| frost, shore ice by a bridge | a fisher with a sledge who thinks it bears | pay, or a sledge lost |
| fair, some days later | the one he helped, or the one he wronged, by name, saying what it was | thanks, or the debt settled |

Two in a day at most, each once in a day, in place of an ordinary meeting. Who waits, what came today and who knows him again are in the save (`way` in the slot's `wild_encounters`).

## For the lead
- **A ford and a short way over a lake do not exist in the wide country:** 81 roads, none under water off a bridge (`road_ahead.md`), and its shore ice is always thin. I made of the ford a man who has lost his, and of the ice one who trusts it wrongly. A true ford, and a lake that bears after days of frost, would be ground and water: WORLDGEN and SLOPES. Do you want them?
