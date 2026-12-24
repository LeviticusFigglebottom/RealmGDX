# The eight strange places (PLACE_BODIES.md, lane SK)

Scripts `game/world/pois/bodies/sk/`, rows `data/surfacing/bodies/sk.json`, contract `docs/cloud/y/BODIES.md` (Y).
Pictures: `bodies/eight.jpg`, a row a kind (all but the glass garden): three quarters, a man's eyes at the spot, 80 m off; `bodies/four_of_a_kind.jpg`, four seeds of three kinds. **llvmpipe / NOT GPU-verified**, on a bare floor.

| Kind | What it is | Its plans | What moves | Acts, and what they leave |
| --- | --- | --- | --- | --- |
| `spore_shrine` | a toadstool as tall as a house, its foot grown into an altar; gills that shine at night | one head, leaning twins, three heads | - | offer: copper and a lamp on the altar; pray: flowers where he knelt |
| `glass_garden` | fronds of black glass laid over by one blast, a way through and under the greatest | rows, a fan, a whirl | - | ritual: the ring in the ground still rings (lit); rest: three splinters set on end |
| `resonance_spire` | a crystal 12 to 16 m tall in the figure its note draws in the sand; a bar of tuned rods, one gone | one, two that lean together, a ring of seven | - | ritual: **the sand lies in another figure**, the missing rod hangs; rest: a cloth |
| `skyshard_isle` | land afloat over the hollow it was torn from, torn chains and roots hanging off it; a stair of its own stones up to the turf, a chest there | a tree, a hut, a ruin, a pond, an orchard, a ring of stones | - | ritual: a ribbon on the low chain; rest: a fire's ring; looted: the chest stands open |
| `inverted_waterfall` | a rope of water that climbs from a pool through a floating isle | one rope, three strands, two springs | the water (a running sheet), its drops, its cloud; the isle bobs | ritual: petals going round; rest: leaves on the seat |
| `mirage_pool` | the bed of a lake that was, clay plates and rims of salt; what those left who came for water | a boat, a jetty, a caravan's halt | **the lake keeps 34 m from whoever looks**, from afar a bright line with palms over it and on their heads in it, gone when he stands in the bed; from 9 to 18 o'clock (`mirage_lake.gd`) | ritual (sit and wait): it has come, and lies here; rest: last night's fire |
| `mirage_shrine` | a tiled dome on pillars over a bowl and a bell, there from 6 to 7 and 18 to 19 only (`bands`) | four arches, six, eight pillars; three domes; two towers, four or none | **by day it trembles on the horizon with its likeness under it, thins from 55 m and is gone at 30**; in its hours the bell tolls | ritual: a ring blown clean in the sand; rest: one jar more |
| `sulfur_vent` | a mouth crusted yellow, fire in it, the scraper's basket, hoe and cloth | a crack, three chimneys, a crater | its breath: puffs in the wind | ritual: the crust scraped bare; rest: a cloth on the seat |

People and beasts by the hour: a keeper, a listener, one who waits, a pilgrim (from morning till after dusk), a scraper (forenoon); a goat on the isle, a deer at the falls.

**The lead's judgement of 24 December, done:** (1) twenty of a kind are twenty places: plan, size, lean, which side the seat lies and the stair winds, and in each one thing of its own to tell
another about (a door in its frame, a chair, a birdcage, a boat, a stone dog, a ladder that leans on nothing, a laid table, a bell, a buried head, a wheel); `test_sk_bodies` SB9. (2) No rug: what a place does to
the ground lies level in the turf, in patches that fray out. (4) Water, steam and mirages are sheets and puffs. (5) Both mirages are seen from 80 m and are gone near by. (7) The isles float. (8) A spire has one quiet colour.
(3) Dusk: the lamps are in the game's hands (`c.light`), the studio shows them at `hour=dusk`.

**Proof.** The contract `test_place_bodies.gd -- lane=sk` 94/94 (with Y's twenty seeds); the hero's own body `test_place_bodies_walk.gd -- lane=sk` 59/59 (he climbs the isle to the chest, on falling ground too); `tests/sk/test_sk_bodies.gd`
9/9 with planted faults.
**Not proved:** any look on a GPU; what the new water, mirage and steam shaders cost there.

**The PC, please photograph:** the mirage shrine from 80 m at noon, from 40 and from 10, then at 17:59 and 18:01; the lake from 100 m, from the spot, and after sitting down; the falls from the spot; the gills at night;
the isle from its stair.
