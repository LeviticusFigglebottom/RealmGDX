# A roof as a reason to stop (25 December)

Asked for by the lead: in storm, blizzard, gale and frost he looks for a roof. Until now rain wetted him under every roof but his own house's, a gale
chilled nobody, and hours waited out in a blizzard cost nothing.

## The rule
`WeShelter` (`game/scenes/valley/we/we_shelter.gd`): something solid over his head and round it (a beam, a branch and a tree's crown are no roof), and
walls in the way of the wind. No list of kinds. It is asked in two ways that say the same:
- `here`: of the world as it stands, by rays. Any roof counts: a mill, a cave, a town's shed, one he built himself.
- `cover`: of a place's body as it is grown on the worker. It walks in from outside in steps he can take, and keeps the spots under a roof
  (`PoiBodyStand.made_of(id)["cover"]`). A room nobody can walk into does not count.

| where he is | rain | wind | air |
| --- | --- | --- | --- |
| in the open | all of it | a cold gale goes through his coat | as it is |
| behind a wall | all of it | none | as it is |
| under a roof, open to the wind | none | as in the open | as it is |
| in a room (six of eight sides walled) | none | none | up to 6 degrees milder, 13 at the most |

## What a player meets
- **He stays dry under any roof**, and his clothes dry there.
- **A roof he can see is told**, once in six hours of foul weather: which way, how far, and its name if he knows it. Never one where he would not be welcome (dens, bandits, the sick).
- **The wait key's card says how he would sit**, and where his horse stands, before he chooses. In foul weather it offers to wait until it has gone by, by the forecast that will bring it.
- **Hours in the open in foul weather leave him wet and cold** (never harmed) and his horse stiff; under a roof he dries.
- **A small fire** (wet or cold, on the same card): half an hour, dry and warm. It does not take with rain on it or in a gale; the card says so. The same for the companions' camp.
- **Other open fires go down in the same wet** and burn again after it: a camp's by the road, a place's in the open. Under a roof they burn on, and so does a lighthouse.
- **Somebody else may be there already**: in four of ten six-hour turns of foul weather. They came before he did and go after it; asked, they say how long it will last and how the way is.
- `weather.consequences` 0: none of this.

## For other lanes
`ValleyShelter.of(host).read(host)` gives `{roof, lee, walls, kind}` for the local player. `ValleyShelter.dry_spots(stand, id)`: where one is dry at a place. Who shelters is one of five trades in
`weather_words.json` `shelter.people`; when the people lane's folk of places are joined, theirs should be asked first. Numbers: `weather_acts.json` `shelter_body`.

## Tests
`tests/we/test_we_shelter.gd` (every body on three seeds, voxels against rays; planted), `tests/we/test_we_shelter_journey.gd` (New Journey, keys, F5 and F9; planted).

## What the PC must look at (nothing was drawn here)
- Rain and snow inside a mill or a hut: they are kept out of a box round him, measured by rays; is the edge seen in the doorway?
- The person under the roof: do they stand in a wall or in the hearth? The small fire on a wooden floor.
