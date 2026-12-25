# DG: the ways digging matters

Code `game/scenes/valley/dg/earth_ways*.gd`, one ValleyLife provider (`earth_ways`), numbers and words `data/ai/earth_ways.json`, state `earth_ways` in TRVL (`docs/SAVES.md`). The ground is asked through `earth_ways_earth.gd` only. Suites: `test_dg_ways_unit`, `test_dg_ways_cell_e2e`, `test_dg_ways_siege_e2e`, `test_dg_ways_ground_e2e`, all in the CI list. Everything below was run headless on Linux; nothing here has been looked at on a screen.

## (a) Out of the lock-up: LIVE
**The player:** in the lock-up, E opens the guard's card. He can keep the horn spoon from his bowl, or has a pick the watch missed. "Dig under the straw" is an hour's work; by night also "until the sky pales". A pick needs two spells, a spoon ten, so some nights. A spell may be heard (by night 18 % with a pick, 5 % with a spoon; by day 62 % and 16 %): the tool goes, six hours are added (never more than 48 to sit), half the hole is stamped in. Through, he goes under the bars, with or without his pack; the pack may ring on its peg. The hole is real ground and stays: when he is let out, after a load, for the next time. The watch finds the empty cell on its round at six: a crime of its own on the sheet, the captain has his name, and taken again he sits the hours he owed too (one record with the ways of magic: `ValleyLaw` `owed`), and gets back the pack he left. He may also go back of his own will. Two days later the floor is stone: a spoon will not cut it, a pick takes twice as long.
**Nobody is shut in:** the sentence runs whatever he does.

## (b) Under the stakes in a siege: LIVE
**The player:** the town has no wall; the palisade is the besiegers'. By night, with a pick or a spade, E at the foot of the stakes on the town's side: spells of an hour and a half, sometimes heard (a spear through the roof, 12 health, a third falls in). Through, one of two things. *Bring the militia through:* he comes up among the tents with six of the town against three of the camp, a real fight; won, two days' relief; lost, the camp stops the hole with stone. *Fire the props:* three runs of the palisade lie down and stand in nobody's way, a day of relief once, and every later assault of that siege is three men, not five. A run falls whenever 60 % of the ground under it is gone, whoever took it.

## (c) The mine's fallen passage with a tool: BUILT, NOT JOINED
The cave-in is the dungeons lane's (`claude/prod-moments`): blocker `moment:rubble`, four pulls by hand, tag `dug`. With a pick in the pack one press does all four pulls, with a spade two. It calls their own pull and ends with their tag by their bus command; no second heap and no record of ours. **Not proved:** the join. It is tested against a heap of the shape they describe and a stand-in for their stage; their branch is not in this tree, so today there is no heap to press on.

## (d) A ditch: LIVE
**Fire:** a cottage that burns is simulated in cells of 1/16 m with a yard of grass, and grass carries fire. Ground dug away in the yard is taken out of those cells (when the house wakes for the fire, and while one digs). In a real cottage's matter, a fire lit in the grass 1.5 m out burnt 582 of 648 cells of grass on the house's side; with a trench half a metre wide between them, none.
**Water:** a ditch dug from the river below its level fills to that level and is water for everybody who asks `query_water_y` (swimming, wading, horses, boats). A bank of earth set across keeps it out behind. It is found again after a load.
**Bounds:** there is no flood in the game for a bank to hold back; the bank holds the river out of what one has dug.

## (e) A grave: LIVE
**The player:** by the wayside shrine lies a man under a cloak, and nobody has buried him; the name in his collar is that of a family in the town. A spade is to be had from the box for 14. He digs the grave (two spells, or with his own strokes beside the body), lays him in it, and six hours later the man's kin have heard who did it (regard +300 of 1000, and a Burial they can speak of). The old mounds beside him can be dug up: coin (18 to 46), the crime of desecration with whoever saw it, and a curse of tongues: for five days three to four more people a day have heard of it, by the town's own rumours and judged as each judges. Put back what was taken and close it, and the talk stops. A stray stroke of the spade opens no grave.

## (f) Things in the ground: LIVE
**The buried chest:** a leaning cairn west of the old quarry. The paper in the dead man's pocket tells of it; whoever digs there finds it without. A metre down: coin (60 to 110) and a chest's finds, once for the world.
**His own cache:** any hole he has dug half a metre deep takes coin or all his goods; the earth goes back over it as it was, and he alone knows the place (six at most, per player). It is there after a load. "Dig it up again" gives back what went in.

## (g) A cellar: LIVE
**What it is:** a room by its shape alone (`EarthWaysCellar.measure`): a floor two metres down, headroom of 1.5 m, 36 columns or more under whole ground, dry. Food put by there keeps. The same food in a plain hole is spoilt after three days. It is the cache's own store with `room` set, not a second one, and shares its limit of six.
**Under his own house** (one he raised with ValleyWorks): E inside with a pick or spade offers to dig one, three spells of two hours. A stair along one side, a room beside it. Of eight ways to lay it the one that spares the house's things most is taken, and no cell that `ValleyWorks.guard` speaks for. With a spade alone he stops at the stone. Lane N's bought house has none yet.
**The forgotten one:** a square of footings south-west of the fishing jetty. It hollows under the heel; a pick opens it. Coin on a shelf (70 to 130), a chest's finds, once for the world, and then it is anybody's cellar.
