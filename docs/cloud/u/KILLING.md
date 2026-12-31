# A killing counts everywhere (batch 12, lane U)

The order: the lead, 30 December, 16:50 UTC. This is the half page asked for before the building.

## A hamlet of twelve, at noon
He strikes the smith once, lightly: the smith starts back and says so, no harm done. The second blow is meant. The smith is bold and
fights with his hammer; the weaver beside him would have run for her door. Whoever saw it does what a neighbour does, for there is no
watch: one runs to the horn by the well and blows it. At the horn mothers take the children in and the doors shut; three or four grown
neighbours who have the heart come with what they had in their hands, a fork, an axe, a flail, and stand between him and the houses.
If he lowers his hands they do not kill him: he may lay down the price of what he did, or go. The smith, once down, dies only of a second
blow that is meant. Then the oldest head of a house, who is the reeve here, sends to the seat; he is named to him: "Ashdown will hear of it."

## The same hamlet at night
Everybody is behind a door. Whom he meets by the well he can kill unseen; nobody cries, nothing is written against him. The dead lies there
until first light. Then somebody finds them, the horn blows, and nobody knows who it was: they speak of a stranger, and look at him
if he is still there.

## The journey after he has killed the smith
- **That day:** the forge is cold and its shutter says why. Nobody of the hamlet trades with him or tells him anything.
- **The next day:** the burial, by the custom of that people (a churchyard, a cairn, a barrow, a pyre, an urn), the whole place standing
  by, no work in the fields. The grave stays, with the name.
- **The word at the seat:** it is a day on the way. Until then the other towns of the realm know nothing, and their courts have
  nothing to try him for: only the place itself, by its oldest, can take him before that ("Go with them"). After it the watch of every town of that realm asks for him. Another realm does not ask, but it has heard.
- **His name goes before him:** on the road and in the next places they tell of the smith, and those who know his face say it to him.
- **The post:** in a village a son or a journeyman lights the forge again after some days, and knows whose blade it was. In a hamlet of twelve there is
  often nobody who knows the work: then the forge stays cold, till after some months somebody from elsewhere settles there.

## Rules
- Children never, and nobody who is not grown (the town's own rule, `TownDead.young`).
- Whom a story needs: he gets away wounded and keeps to his house for some days, or one of his house takes the matter over. A wall
  of "he cannot die" only where neither is possible; each such name goes to the lead in a list.
- Belorgard's own rules stay PEOPLE's. Nothing of them is written twice: who is warned, struck, down and killed is the same everywhere.

## One evening empties no place for ever
All numbers in `data/world/killing.json`, "toll". Counted are the killed of a place within 30 days.
- **From two dead, or 6 in 100 of its souls if that is more:** on its guard for 30 days: five neighbours come instead of three, and the
  alarm is raised at the sight of him, once a day, until he has answered for it.
- **From three dead, or 15 in 100:** the rest leave in the night for their kin. The oldest stays, and three in ten of the households
  without children. Doors are nailed shut and say so.
- **After 60 to 90 days** they come home over 20 days, and heirs take the posts.
- **Without an heir** somebody from elsewhere follows after 120 to 300 days. A year on every house has its people; the graves stay.

## When nobody saw it
A dog within 35 m of the body barks and gets somebody up. For two days the blood on him is seen by whoever stands near him by day, unless
water has taken it. For six days the dead one's money, spent in the same place, may be known. A hood at the deed keeps his face out of it.

## One of the house
Five to twenty days after his name was known somebody of the dead one's house stands on a road before him, by day and away from every town: with
a word, a blade or an offer. Who has paid or sat for it meets the blade seldomer. Once a killing, and one a place within thirty days.

## What is built, and by which test it is played
| Part | Files (`game/world/killing/`) | Test |
| --- | --- | --- |
| The country's people in the town's own rules (TownFighters) | `land_folk.gd`, `land_fighters.gd` | `test_land_killed` |
| The book of the dead, heirs, the toll | `land_dead.gd` | `test_land_dead` |
| The alarm, the neighbours, who speaks for the place | `land_horn.gd` | `test_land_horn` |
| Graves by a people's customs | `land_graves.gd` | `test_land_killed` LK9 |
| Traces | `land_traces.gd` | `test_land_traces` |
| One of the house | `land_kin.gd`, kinds `kin_*` in `data/surfacing/wild_encounters.json` | `test_land_kin` |
| Inns of the country | `land_folk.gd` (TownEvening's guests) | `test_land_inn` |
| Road folk | `road_folk.gd`, `road_fighters.gd`, `road_dead.gd` | `test_road_killed`, `_country`, `test_road_dead` |

**Whom the blade does not take:** nobody under age. One of the Chronicle's own people, or who still has a part in his journal, gets away wounded
and is not seen for three days. There is no list of names.

**Belorgard's own carts and walkers** (RoadTraffic) and **the pilgrims, drovers and patrols of the country's roads** (RoadsideTravellers) are
struck by the same rules (`road_folk.gd`; `test_road_killed_valley`, `test_road_killed_wayside`). They go the same way every day, so whoever was
struck down there is followed by others, with other names and faces, after `others_days` (six).

**Not covered:** the people of
staged meetings before he has chosen, the collector and other callers, men of the seat who would stand guard in a place.

## To film (nobody has looked at any of it: every test ran without a picture)
1. New Journey, The Old Empire, seed 1, the country on. Caelunmund, the hamlet of twenty houses, 10:30: strike somebody by the well twice. The
   runner, the alarm, doors, three neighbours with spears. Stand still: the oldest speaks.
2. The same and kill. The body, next noon the grave: is it the form of their people, does it stand well on its plot?
3. Seed 5, Corathas, 20:00, its inn: strike a guest on the bench. Does the body lie on the boards?
4. A pedlar on a road by day: the others scatter, the body, the cairn a day later.
5. By night: a dog, a door, somebody who comes to look.
