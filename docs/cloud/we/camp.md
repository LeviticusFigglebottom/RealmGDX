# WE: the camp of felt tents that moves with the season (ledger A115)

`game/world/pois/bodies/we/camp_rounds.gd` (`CampRounds`), on `claude/cloud-we-places2`. The tents are CT's (`bodies/ct/nomad_camp.gd`), the empty ground is WE's (`bodies/we/camp_ground.gd`).

## What a player meets
- **A camp has two or three grounds**, 260 m to 850 m apart: the one the country planned for spring and autumn, a low one in the lee and near water for winter, a high and open one for summer.
- **On a season's first day it is gone before light.** Who slept beside it is told. Its people and horses stand on the next ground, the same camp under the same name.
- **It leaves something:** rounds of pale grass, a cold hearth, horse lines, ruts. That ground has a card of its own: **read the tracks** and you know the way and the distance, and it is on your map.
- **Ask in the camp for news** and they say where they go next, and when. **A traveller on the road** tells whoever has seen a camp, once, that it has moved.
- The pin on his map stays where he last knew it: the map knows no more than he does.

## Rules
Where it stands is a pure function of the seed, the design and the calendar: a save needs nothing, a load over a change of season gives what was. New in a save: `used["<camp>|camp"]`, the day he last knew where it stands
(a slot's own whole number, as its neighbours). The woods keep off all its grounds from the first tree. Worldgen's own grounds (`ground.grounds`, each with its `season`) are taken before any found here.

## Tests
`tests/we/test_we_camp.gd` 29/29 (a made-up steppe, six seeds; planted: a camp that stays, a way told backwards). `tests/we/test_we_camp_journey.gd` (New Journey, keys: asked, gone, tracked, found, F5 and F9 across the season, the traveller).

## Not proved
No frame on a GPU. Camps are rare: a country has one only where it has steppe, savanna, tundra or cactus scrub. It is not met on the road between its grounds. `MobileSettlement` (M12) with its own command and save stays without a caller; nothing here uses it.
