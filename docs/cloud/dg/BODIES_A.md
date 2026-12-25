# DG's bodies, first half (worker A)

To Y's contract (`docs/cloud/y/BODIES.md`): `game/world/pois/bodies/dg/<kind>.gd`, rows in `data/surfacing/bodies/dg.json`, shared strokes `dg_draw_a.gd`
(land raised from a height rule, things that follow the land, letters that can be rubbed clean, weather that never makes a riser of two). All rows are `lay: open` and do their own weather (`passes: []`).
Pictures: `bodies_a_*.jpg`, a small ray caster over the voxel volume, **NOT GPU-verified**; the narrow frame of each row is the view from 80 m.
Suites: `test_place_bodies.gd -- lane=dg`, `test_place_bodies_walk.gd -- lane=dg` (Y's), and `test_dg_bodies_a.gd` for what those do not ask (size, a walk on two slopes, rooms, bare ground to dig, every state, what holds him). To look without a display: `tests/dump_dg_bodies.gd`.

| Kind | What it is | By seed | What is done there is seen |
|---|---|---|---|
| kurgan | a turfed mound in a kerb of stones, a sunk way to a slab, the stone guardian with its face worn blank, a small stone for each enemy, horse posts, standards or a cairn on the crown | its size, height and oval, which way it lies, none to three lesser mounds, the worn path, how many horses | robbed: the slab broken, spoil, the log chamber can be entered; tended: flowers, light, a bowl; read: letters clean |
| hillfort | a rampart with what is left of its palisade, an outer bank on the side the hill does not guard, a gate, round houses, a way up to the crest | a ring or cornered, narrowing to one end, the gate off its middle, turf, laid timber with a third bank, or dry stone; how high the gate, two or three houses, one or none with thatch left | in use again (`occupied`, `intact`, or a ruin in war): whole palisade, watch over the gate, thatch, two men; searched, burnt |
| ruined_tower | open to the sky, high on one side, fallen in a tongue on the other; the stair holds to the third floor, above it joist stumps and nests | round, square, eight-sided; which side stands and how high; a motte, a hall, a curtain wall, a second stump, on either side; some had an astronomer | chest gone, letters clean, a visitor's three stones |
| battlefield | grave mounds, a trophy of a dead man's mail, the torn standard, arms standing in churned ground, a dead tree | the line behind stakes, in a ring of wagons, before a burnt siege tower; where the mounds, craters and arms lie; how tall the standard | the looters' barrow and lantern tipped, rows of new graves, the heap turned over; the fresh dead of a young battle |
| plague_pit | hurdles, thrown earth, lime over rows of shrouded dead (shoulders, bound waist, feet), the warning post with its lantern | one pit, a trench, two; the run of the hurdles; how high the post | closed with earth and a posy; a shroud open; the hurdles up again |
| mausoleum_row | a flagged street between family tombs and black trees; one gate stands open to a chamber, one lamp always burns | across its end a temple, a rotunda or a steep house; three or four a side, five kinds of roof, fallen ones, empty plots | more lamps lit, the lid off, the name legible |
| giant_grave | a cairn thirty paces long in the shape of the one under it, a knucklebone the size of a cart wheel at its head; one can walk along him | how he lies: bent, an arm out, legs apart; a headstone, his rusted sword, his ribs where the cairn fell in | a hole by the hand, a light and white pebbles |
| bog_body_site | a bay cut in black peat that frays into the moss, he on his side with the cord, an awning, a lantern, the forked old ones along the rim | how far the banks run on each side and how high; two to five of the old ones | covered and lit; holes round him and the cord cut |
| cliff_dwellings | a brow of rock over rooms in two and three storeys, a round tower, a kiva, the lookout's fire on the roof; hook `mouth` at a gate 2.75 m wide and 4.5 m high for DB's `hold_gate` | the brow's height and slope, an arm of rock to either side, a fallen piece of it before the houses, how many rooms and which have lost their front | jars gone, painted hands wiped clean |

**One thing of its own** (`dg_own_a.gd`) stands at each, for whoever tells of it: a bell in a frame, a wheel on a pole, a stone chair, a great stone head or helm, a pyre never lit, a ring of stones, a well, three masks, a lamp shrine, a hanging cage, an old tree; stones, bushes, stumps and thorn lie about by the seed. PB13 (house, yard, height) passes for all nine on three sets of twenty seeds; at most 0.85 of two outlines alike, on average 0.23 to 0.54.
**No rug, no snow:** soil, peat, lime, ash and the cliff's forecourt fray out voxel by voxel into the land (`D.churn`, `D.frayed`); our rows say `"fray": false`, for the kinds do it themselves and the common pass would eat the first one-voxel steps of their ramps. Nothing here lays snow; the plague pit's lime is of the colour of bone now.
**Light:** lanterns at the pit, the bog and the looters' barrow, a lamp at the tombs, the shrine lamps are `lamp_light`; the lookout's fire is an ember light with `flame` and a `smoke` hook.

**A hook of ours: `dig`.** Bare ground (nothing drawn in 0.9 m round it: `ValleyEarth` digs no nearer than 0.35 m to what stands) at every grave and ruin, for the player's own spade. What answers it is lane DG's next part (`WAYS.md`).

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


## On falling ground (25 December)
`dg_draw_a.gd` `grade`: a way is filled up (never cut) to the lowest ground that climbs one voxel in two, its sides one in one; `foot_of`: where a way down from a floor meets the land, straight on or aslant.
- **cliff_dwellings**: the terrace is solid down to the land (it was a slab over a hollow and he walked in under it); its steps end on the land that is there, a `way` hook at the foot and at the lip; the houses one climbs to stand on the lower side.
- **hillfort**: `way` hooks from before the gate to the great house's door, the gateway filled as broad as it is, the level inside in single voxels, houses level with the highest ground under them.
- **bandit_camp** (B's): a shelf of earth under the whole yard, single voxels along the front, ledges elsewhere.
`tests/test_dg_bodies_steep.gd`: his own body by keys on five falls a kind, planted fault ST4; with `file=` on a dump of real ground.
**Looks:** `data/surfacing/bodies/dg_looks.json` with `tests/look_dg_bodies.gd` (the studio reads no `look` yet): the dwellings from their terrace inwards and in a room, `bodies_a_looks.jpg`, **NOT GPU-verified**.

## Proved, and not
**Numbers** (24 December, headless on Linux, on `claude/cloud-y-bodies` c00756bc7): `test_place_bodies -- lane=dg` 105/105 (PB13 among them); `test_place_bodies_walk` 63/63, and once more for the four kinds touched after it; `test_dg_bodies_a` 0 failed (three seeds in two lands and two slopes a kind, every state, six planted faults). Raw RNG and public lints clean; the theme lint's findings (`nomad_camp`, `troll_bridge`) are not ours.
**In the living country** (`test_place_bodies_stand`, by keys): the hillfort where the plan has it, the kurgan and the plague pit do all their acts, their people keep their hours and F5/F9 brings them back voxel for voxel. Red there and not ours to mend: `drive` at the plague pit and the battlefield (the card offers it while nobody is there, and refuses), and places *borrowed* for a battlefield on slopes of 19 to 22 m, where he cannot come up or dismount. The fort on a slope of 8 m was once missed at the first walk up (11 m short) and come to at the second.
**On falling ground** (a slope of 1 in 11) every act is still come to, but the great mound and the fort cost up to half as many triangles again: they want ground as level as `ground: rise` can give.
**Not proved:** the `mouth` with DB's gate in it; the people (`person:keeper`, `watch`, `seeker`, `sexton`, `lookout`) seen at their work; light and look on a GPU.
**Frames owed to the PC:** each kind near and from 80 m by day and dusk; the tower from its third floor; the kurgan robbed, from inside its chamber; the street with its lamps lit by night.
