# DG's bodies, first half (worker A)

To Y's contract (`docs/cloud/y/BODIES.md`): `game/world/pois/bodies/dg/<kind>.gd`, rows in `data/surfacing/bodies/dg.json`, shared strokes `dg_draw_a.gd`
(land raised from a height rule, things that follow the land, letters that can be rubbed clean, weather that never makes a riser of two). All rows are `lay: open` and do their own weather (`passes: []`).
Pictures: `bodies_a_*.jpg`, a small ray caster over the voxel volume, **NOT GPU-verified**; the narrow frame of each row is the view from 80 m.
Suites: `test_place_bodies.gd -- lane=dg`, `test_place_bodies_walk.gd -- lane=dg` (Y's), and `test_dg_bodies_a.gd` for what those do not ask (size, a walk on two slopes, rooms, bare ground to dig, every state, what holds him). To look without a display: `tests/dump_dg_bodies.gd`.

| Kind | What it is | By seed | What is done there is seen |
|---|---|---|---|
| kurgan | a turfed mound in a kerb of stones, a sunk way to a slab, the stone guardian with its face worn blank, a small stone for each enemy, horse posts, standards or a cairn on the crown | one mound; with a lesser one; long, of two burials | robbed: the slab broken, spoil, the log chamber can be entered; tended: flowers, light, a bowl; read: letters clean |
| hillfort | an outer bank, a rampart with what is left of its palisade, a gate, round houses, a way up to the crest | rampart of turf, of laid timber with a third bank, of dry stone | in use again (`occupied`, `intact`, or a ruin in war): whole palisade, watch over the gate, thatch, two men; searched, burnt |
| ruined_tower | open to the sky, high on one side, fallen in a tongue on the other; the stair holds to the third floor, above it joist stumps and nests | round, square, eight-sided; a motte, a hall, a curtain wall; some had an astronomer | chest gone, letters clean, a visitor's three stones |
| battlefield | grave mounds, a trophy of a dead man's mail, the torn standard, arms standing in churned ground, a dead tree | the line behind stakes, in a ring of wagons, before a burnt siege tower | the looters' barrow tipped, rows of new graves, the heap turned over; `facts.years` 0 to 6: fresh dead |
| plague_pit | hurdles, thrown earth, white lime over rows of shrouds, the warning post taller than two men | a round pit, a trench, two | closed with earth and a posy; a shroud open; the hurdles up again |
| mausoleum_row | a flagged street between family tombs and black trees, the oldest house across its end; one gate stands open to a chamber | three or four a side, four kinds of roof, fallen ones | lamps lit, the lid off, the name legible |
| giant_grave | a cairn thirty paces long in the shape of the one under it, a knucklebone the size of a cart wheel at its head; one can walk along him | a headstone, his rusted sword, his ribs where the cairn fell in | a hole by the hand, a light and white pebbles |
| bog_body_site | a bay cut in black peat, he on his side with the cord, an awning, the forked old ones along the rim | square, long, stepped; three to five of them | covered and lit; holes round him and the cord cut |
| cliff_dwellings | a brow of rock over rooms in two storeys, a round tower, a kiva; hook `mouth` at a gate 2.75 m wide and 4.5 m high for DB's `hold_gate` | which side is high, what has lost its front | jars gone, painted hands wiped clean |

**A hook of ours: `dig`.** Bare ground (nothing drawn in 0.4 m round it) at every grave and ruin, for the player's own spade. Nothing listens to it yet: it is where `ValleyEarth` may put a find.

## To correct in `data/world/place_ground.json` (`claude/prod-worldgen-places`)
| Kind | there | here (`half` [across, front to back]) | else |
|---|---|---|---|
| ruined_tower | 7, 7 | 12, 12 | tower 9 m broad, its hall and rubble round it: a pad of 7 is enough, 12 kept clear |
| hillfort | 17, 17 | 20, 20 | relief 6 is much: over 2 m the banks cost more than the contract's bound; 2 to 3 |
| kurgan | 9, 9 | 18, 18 | relief 3 is fine |
| plague_pit | 7, 6 | 11, 10 | |
| battlefield | 18, 14 | 20, 16 | |
| mausoleum_row | 13, 8 | 13, 20 | the street runs from front to back |
| giant_grave | 5, 13 | 17.5, 9 | he lies across the way in |
| bog_body_site | 5, 5 | 10, 9 | his front to the dry side |
| cliff_dwellings | 11, 6 | 16, 8 | it brings a rock of its own, 12 to 14 m high: with a cliff of 6 m or more behind it stands out of that |

`faces`: the front (+Z) of all nine is the way in; none looks at water.


## Proved, and not
**Numbers** (24 December, headless on Linux): `test_place_bodies -- lane=dg` 94/94; `test_place_bodies_walk -- lane=dg` 53/63 as it stands and 63/63 with 40 s a leg (1 below); `test_dg_bodies_a` 0 failed, in two runs (the row of tombs was mended after the first)
(three seeds in two lands and two slopes a kind, every state, six planted faults); `test_every_script_loads` on the merged tree: 2866 scripts, none fails. Raw RNG and public lints clean; the theme lint's one finding is the windmill's (`#ffb868`), not ours.
**Asked of Y:** (1) `test_place_bodies_walk` gives each leg 12 s; at his walk that is 33 m, so PW4 (round behind it, and nothing else) falls for the five bodies of 32 m and more
(`kurgan`, `hillfort`, `battlefield`, `giant_grave`, `cliff_dwellings`): 53 of 63. With 40 s a leg: 63 of 63. Time by distance, please.
(2) `PoiBody.keep_of` leaves the ends of a long narrow body uncovered (half 13 by 20, 16 by 8): `mausoleum_row`, `giant_grave` and `cliff_dwellings` were made broader for it.
(3) A straight line from the spot to every act is what the walk goes; so the fort's gate lies in line with the gap in its bank.
**On falling ground** (a slope of 1 in 11) every act is still come to, but the great mound and the fort cost up to half as many triangles again: they want ground as level as `ground: rise` can give.
**Not proved:** a body on real country (only on the flat and on a made slope); the `mouth` with DB's gate in it; the people (`person:keeper`, `watch`, `seeker`, `sexton`, `lookout`) seen at their work; `facts.years`, which nothing fills yet, so no field is ever fresh in the game; light and look on a GPU.
**Frames owed to the PC:** each kind near and from 80 m by day and dusk; the tower from its third floor; the kurgan robbed, from inside its chamber; the street with its lamps lit by night.
