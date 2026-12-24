# The eight strange places (PLACE_BODIES.md, lane SK)

Scripts `game/world/pois/bodies/sk/`, rows `data/surfacing/bodies/sk.json`, contract `docs/cloud/y/BODIES.md` (Y).
Picture: `bodies/eight.jpg`, a row a kind: three quarters, a man's eyes at the spot, 80 m off. **llvmpipe / NOT GPU-verified**, on a bare floor.

| Kind | What it is | Its plans | What moves | Acts, and what they leave |
| --- | --- | --- | --- | --- |
| `spore_shrine` | a toadstool as tall as a house, its foot grown into an altar; gills that shine at night | one head, leaning twins, three heads | - | offer: copper and a lamp on the altar; pray: flowers where he knelt |
| `glass_garden` | fronds of black glass laid over by one blast, a way through and under the greatest | rows, a fan, a whirl | - | ritual: the ring in the ground still rings (lit); rest: three splinters set on end |
| `resonance_spire` | a crystal 12 to 16 m tall in the figure its note draws in the sand; a bar of tuned rods, one gone | one, two that lean together, a ring of seven | - | ritual: **the sand lies in another figure**, the missing rod hangs; rest: a cloth |
| `skyshard_isle` | land hanging on three chains over the hollow it was torn from; a stair of its own stones up to the turf, a chest there | a tree, a hut, a ruin | - | ritual: a ribbon on the low chain; rest: a fire's ring; looted: the chest stands open |
| `inverted_waterfall` | a rope of water that climbs from a pool through an isle held by roots | one rope, three strands, two springs | the ropes and drops are screws that turn, so they climb | ritual: petals going round; rest: leaves on the seat |
| `mirage_pool` | the bed of a lake that was, clay plates and rims of salt; what those left who came for water | a boat, a jetty, a caravan's halt | **the lake keeps 34 m from whoever looks** (`mirage_lake.gd`), from 9 to 18 o'clock | ritual (sit and wait): it has come, and lies here; rest: last night's fire |
| `mirage_shrine` | a tiled dome on pillars over a bowl and a bell, there from 6 to 7 and 18 to 19 only (`bands`) | four arches, six, eight pillars; three domes | the bell tolls when it is rung | ritual: a ring blown clean in the sand; rest: one jar more |
| `sulfur_vent` | a mouth crusted yellow, fire in it, the scraper's basket, hoe and cloth | a crack, three chimneys, a crater | its breath | ritual: the crust scraped bare; rest: a cloth on the seat |

People and beasts by the hour: a keeper, a listener (afternoon), one who waits (evening), a pilgrim (before dusk), a scraper (forenoon); a goat on the isle, a deer at the falls.

**Proof.** `test_place_bodies.gd -- lane=sk` (the contract, 83/83) and `tests/sk/test_sk_bodies.gd` (7/7, planted faults in SB7): the isle is climbed on foot to the chest in six
seeds, a way runs through the garden in six, the shrine bars nothing at noon and is walked into at dusk, the lake is never nearer than 34 m on a walk of forty, all that turns climbs.
**Not proved:** a look on a GPU; the lake's shader and the shrine's coming and going seen in the game.

**The PC, please photograph:** the lake from the spot at noon and again after ten steps; the shrine at 17:59 and 18:01; the falls from the spot (does the water climb?); the gills at night; the low chain and the stair of the isle.
