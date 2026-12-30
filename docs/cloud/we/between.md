# The road between places, by weather and hour

Branch `claude/cloud-we-between`, on `cloud-z-b11` 9c3435618a. The lead's order of 30 December, 17:50 UTC. **WIP: the measure is under way, the meetings are written, their rules are green, nothing of them has been played yet.**

## The measure (batch 11 as it is, `tests/we/we_between.gd`)
Six journeys on foot and six on horseback between two places, W held, the weather set by hand and held. For each minute of play: who is met (30 m), what is seen (beasts 60 m, places 140 m), heard, told, asked. "Seen" is by distance, not by sight: it counts too much rather than too little.
**What "an hour of his day" is:** an hour of his clock is 75 s of play, and the ways between two hamlets are 0.8 to 1.1 km, two minutes in the saddle and five to six on foot. So each journey is one whole way, however long it takes, and the minutes are minutes of play.

(The table follows when all twelve are in.)

First findings, from five journeys (fair, rain and fog ridden, rain on foot):
- **It is not empty.** No minute without somebody or something new. In a minute in the saddle he passes six to ten people.
- **There is hardly anything to answer.** In the rain on foot nothing asked for him from second 13 to second 331, five minutes and a quarter.
- **Why** (counted on the stormy walk, 54 checks of the road's director): 42 times somebody's words had only just gone (it waits 110 s after any words, and on a road with 17 things told in seven minutes that is nearly always), 12 times a town was less than 380 m ahead. It never once came to a roll. Before I had counted I held the towns for the main cause; that was wrong.
- **No road meeting stood on any of the journeys finished so far.**
- **And the weather changes nothing in what happens,** only in who shelters and what he is told.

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
