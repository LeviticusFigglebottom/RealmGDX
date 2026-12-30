# Is a dungeon a formula? The numbers (DB, 29 December 2026)

252 generated places: every one of the 28 kinds, tiers 1, 3 and 5, three seeds each, as the planner of today makes them (fed5ee5cde; nothing of it has
changed since). Asked of the game's own rules: who stands where on the built levels, and who notices him by the bestiary's own senses, every 0.75 m of a walk that does
everything (each riddle after its clues, each prize, then the lord), at a walk. Every door is open and nobody has been drawn off by a fight, so in play it is rather worse than better.

    godot --headless --path game --script res://world/dungeons/db/tools/run_db_form.gd -- --shard=0/3 --out=a.jsonl     then     python3 game/world/dungeons/db/tools/form_table.py *.jsonl

## In short
- **Foes: of the rooms with foes every second one holds exactly two, and no room but the lord's ever holds more than three.** 5855 rooms: 1789 with none, 1066 with one, 2005 with two, 995 with three.
- **They all notice him at the same 9 m.** 44 % when he is in the room or on its threshold, 14 % never (rooms he does not come through).
- **Riddles: 529 of 969 are told of in another room**, in the middle 55 m and four rooms off, and 201 of them on another level. 55 % cannot be done without the words.
- **Ways: of all rooms he goes through 45 % he goes through twice or more** when he does everything, one of them up to seven times; 24 % even when he only wants the lord. A key lies 42 m and three rooms from its lock.
- **Rooms: 77 % have a twin** in the same place (outline, breadth and length within a metre, height within half a metre); in a deep delve 85 %. Half of all rooms are rectangles. Three heights a place.

## With the new senses (SENSES.md), the same people on the same spots
56 places, tiers 1 and 3, one seed; whom a call brings counts as knowing of him.

| | as it was | with senses and calls |
|---|---|---|
| know of him only when he is in the room | 27 % | **21 %** |
| ... or on its threshold (2.5 m) | 48 % | **31 %** |
| find him from nearer than 4 m / 4 to 8 / 8 to 10 / further | 11 / 6 / 70 / 6 % | 9 / 24 / 6 / **57 %** |
| never | 7 % | 4 % |

In these places they face any way at all, for nobody has told them where to look. A scene that does will show more of it.

## Kind by kind
"Just two": of the rooms with foes. "Walked twice": of the rooms he goes through. "Twin": of all rooms. The ways are metres and rooms, the middle one of all.

| kind | places | rooms with 0 / 1 / 2 / 3 / 4 / 5 foes | of the rooms with foes: just two | notice him only when he is in the room | ... or on its threshold (2.5 m) | never | median m | rooms walked twice, what he must | the same, all there is | one room, most often | riddles told of elsewhere | the farthest clue: way, rooms | lock to key: way, rooms | riddles that need the words | rooms with a twin | heights a place |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | 9 | 22 % / 19 % / 41 % / 18 % / 0 % / 0 % | 52 % | 20 % | 37 % | 16 % | 9 | 33 % | 46 % | 5 | 19 of 35 | 53 m, 4 | 37 m, 2 | 54 % | 73 % | 2.7 |
| beast_nest | 9 | 16 % / 20 % / 36 % / 27 % / 0 % / 0 % | 43 % | 33 % | 58 % | 3 % | 9 | 19 % | 38 % | 5 | 18 of 33 | 50 m, 3 | 29 m, 2 | 55 % | 73 % | 2.4 |
| blight | 9 | 25 % / 15 % / 41 % / 18 % / 0 % / 0 % | 55 % | 15 % | 39 % | 16 % | 9 | 28 % | 44 % | 5 | 19 of 35 | 55 m, 4 | 45 m, 3 | 54 % | 77 % | 3.3 |
| catacomb | 9 | 38 % / 18 % / 29 % / 14 % / 0 % / 0 % | 47 % | 13 % | 31 % | 20 % | 9 | 21 % | 41 % | 4 | 19 of 35 | 30 m, 2 | 32 m, 2 | 54 % | 80 % | 2.7 |
| cave | 9 | 21 % / 18 % / 41 % / 20 % / 0 % / 0 % | 52 % | 27 % | 52 % | 12 % | 9 | 13 % | 44 % | 5 | 19 of 35 | 83 m, 5 | 35 m, 2 | 54 % | 52 % | 4.3 |
| crypt | 9 | 34 % / 19 % / 36 % / 11 % / 0 % / 0 % | 54 % | 17 % | 36 % | 23 % | 9 | 23 % | 44 % | 6 | 19 of 34 | 58 m, 3 | 45 m, 3 | 56 % | 77 % | 3.6 |
| cult_shrine | 9 | 32 % / 17 % / 33 % / 17 % / 0 % / 0 % | 49 % | 21 % | 35 % | 7 % | 9 | 31 % | 48 % | 6 | 19 of 33 | 66 m, 5 | 40 m, 3 | 58 % | 76 % | 3.8 |
| delve_hold | 9 | 28 % / 23 % / 31 % / 19 % / 0 % / 0 % | 43 % | 26 % | 49 % | 12 % | 9 | 34 % | 43 % | 6 | 19 of 35 | 54 m, 4 | 46 m, 3 | 54 % | 71 % | 3.7 |
| dragon_roost | 9 | 22 % / 18 % / 53 % / 6 % / 0 % / 0 % | 68 % | 34 % | 59 % | 8 % | 9 | 22 % | 47 % | 6 | 19 of 35 | 48 m, 3 | 48 m, 3 | 54 % | 62 % | 3.8 |
| fey_hollow | 9 | 26 % / 14 % / 39 % / 21 % / 0 % / 0 % | 53 % | 28 % | 47 % | 15 % | 9 | 11 % | 37 % | 5 | 19 of 35 | 46 m, 3 | 37 m, 2 | 54 % | 63 % | 4.1 |
| flooded_depth | 9 | 32 % / 22 % / 29 % / 16 % / 0 % / 0 % | 44 % | 24 % | 45 % | 16 % | 9 | 33 % | 45 % | 5 | 19 of 35 | 53 m, 4 | 45 m, 3 | 54 % | 80 % | 2.8 |
| geode | 9 | 25 % / 16 % / 41 % / 18 % / 0 % / 0 % | 55 % | 30 % | 52 % | 14 % | 9 | 19 % | 42 % | 6 | 19 of 34 | 47 m, 3 | 31 m, 2 | 56 % | 74 % | 3.2 |
| haunted_manor | 9 | 33 % / 19 % / 34 % / 13 % / 0 % / 0 % | 51 % | 27 % | 47 % | 9 % | 9 | 41 % | 53 % | 6 | 19 of 35 | 53 m, 4 | 60 m, 4 | 54 % | 82 % | 3.8 |
| ice_cavern | 9 | 34 % / 16 % / 38 % / 12 % / 0 % / 0 % | 57 % | 28 % | 46 % | 15 % | 9 | 32 % | 51 % | 5 | 19 of 35 | 63 m, 4 | 39 m, 2 | 54 % | 80 % | 3.1 |
| insect_hive | 9 | 29 % / 18 % / 34 % / 20 % / 0 % / 0 % | 47 % | 14 % | 32 % | 25 % | 9 | 11 % | 44 % | 6 | 19 of 35 | 53 m, 4 | 40 m, 3 | 54 % | 87 % | 3.0 |
| lair | 9 | 28 % / 15 % / 34 % / 24 % / 0 % / 0 % | 46 % | 37 % | 60 % | 9 % | 9 | 25 % | 43 % | 6 | 19 of 33 | 48 m, 2 | 23 m, 2 | 58 % | 60 % | 3.8 |
| lava_depth | 9 | 30 % / 16 % / 36 % / 18 % / 0 % / 0 % | 52 % | 25 % | 44 % | 17 % | 9 | 29 % | 49 % | 5 | 19 of 35 | 55 m, 4 | 59 m, 4 | 54 % | 73 % | 3.4 |
| mine | 9 | 30 % / 19 % / 32 % / 18 % / 0 % / 0 % | 46 % | 20 % | 41 % | 11 % | 9 | 30 % | 48 % | 5 | 19 of 35 | 54 m, 4 | 34 m, 2 | 54 % | 85 % | 2.7 |
| oubliette | 9 | 32 % / 14 % / 36 % / 18 % / 0 % / 0 % | 52 % | 17 % | 40 % | 11 % | 9 | 18 % | 43 % | 4 | 17 of 32 | 56 m, 4 | 44 m, 3 | 56 % | 80 % | 2.7 |
| ruin_hideout | 9 | 32 % / 20 % / 31 % / 17 % / 0 % / 0 % | 46 % | 23 % | 44 % | 12 % | 9 | 26 % | 44 % | 6 | 19 of 35 | 60 m, 3 | 55 m, 3 | 54 % | 87 % | 2.9 |
| sewer | 9 | 33 % / 17 % / 34 % / 16 % / 0 % / 0 % | 51 % | 20 % | 43 % | 10 % | 9 | 21 % | 45 % | 5 | 19 of 35 | 44 m, 3 | 44 m, 3 | 54 % | 90 % | 2.8 |
| siege_tunnel | 9 | 33 % / 20 % / 30 % / 16 % / 0 % / 0 % | 45 % | 19 % | 40 % | 8 % | 9 | 27 % | 50 % | 5 | 19 of 35 | 59 m, 4 | 44 m, 3 | 54 % | 89 % | 2.3 |
| smugglers_cove | 9 | 26 % / 17 % / 36 % / 21 % / 0 % / 0 % | 49 % | 30 % | 52 % | 7 % | 9 | 32 % | 49 % | 5 | 19 of 35 | 52 m, 4 | 41 m, 2 | 54 % | 82 % | 2.8 |
| spire | 9 | 50 % / 19 % / 19 % / 12 % / 0 % / 0 % | 39 % | 22 % | 40 % | 24 % | 9 | 8 % | 45 % | 7 | 19 of 35 | 63 m, 5 | 18 m, 1 | 54 % | 79 % | 3.4 |
| sunken_temple | 9 | 31 % / 21 % / 30 % / 19 % / 0 % / 0 % | 43 % | 14 % | 42 % | 11 % | 9 | 26 % | 45 % | 5 | 19 of 35 | 59 m, 4 | 44 m, 3 | 54 % | 76 % | 4.9 |
| vault_library | 9 | 34 % / 20 % / 29 % / 17 % / 0 % / 0 % | 44 % | 23 % | 40 % | 14 % | 9 | 20 % | 43 % | 4 | 19 of 35 | 60 m, 4 | 51 m, 3 | 54 % | 75 % | 3.1 |
| warren | 9 | 35 % / 21 % / 28 % / 15 % / 0 % / 0 % | 44 % | 20 % | 40 % | 20 % | 9 | 14 % | 41 % | 5 | 19 of 35 | 55 m, 3 | 30 m, 2 | 54 % | 79 % | 2.8 |
| ziggurat | 9 | 29 % / 15 % / 39 % / 17 % / 0 % / 0 % | 55 % | 24 % | 45 % | 12 % | 9 | 23 % | 46 % | 6 | 19 of 35 | 52 m, 3 | 30 m, 2 | 54 % | 74 % | 3.6 |
| **den** | 8 | 16 % / 68 % / 16 % / 0 % / 0 % / 0 % | 19 % | 39 % | 61 % | 0 % | 9 | 0 % | 48 % | 4 | 5 of 6 | 36 m, 2 | - | 100 % | 22 % | 2.1 |
| **hold** | 76 | 24 % / 49 % / 27 % / 0 % / 0 % / 0 % | 35 % | 24 % | 44 % | 9 % | 9 | 24 % | 45 % | 6 | 76 of 152 | 45 m, 3 | 43 m, 2 | 50 % | 55 % | 2.9 |
| **delve** | 84 | 27 % / 24 % / 33 % / 16 % / 0 % / 0 % | 45 % | 27 % | 48 % | 8 % | 9 | 18 % | 42 % | 6 | 196 of 335 | 44 m, 3 | 30 m, 2 | 59 % | 70 % | 3.4 |
| **deep_delve** | 84 | 33 % / 10 % / 36 % / 21 % / 0 % / 0 % | 55 % | 20 % | 41 % | 17 % | 9 | 28 % | 46 % | 7 | 252 of 476 | 79 m, 5 | 49 m, 3 | 53 % | 85 % | 3.6 |
| **all** | 252 | 31 % / 18 % / 34 % / 17 % / 0 % / 0 % | 49 % | 23 % | 44 % | 14 % | 9 | 24 % | 45 % | 7 | 529 of 969 | 55 m, 4 | 42 m, 3 | 55 % | 77 % | 3.3 |

Who noticed him from another room, by what lay between: {'a passage': 3577, 'open': 1607, 'door': 284, 'lever_gate': 58, 'flooded': 16, 'crawl': 11, 'bridge': 6, 'collapse': 5, 'oneway': 1}
Foes in a room, exactly: {0: 1789, 1: 1066, 2: 2005, 3: 995}

What the numbers do not say: how a room looks, whether a clue can be seen, whether a riddle is understood. Nobody has been watched playing for them.
