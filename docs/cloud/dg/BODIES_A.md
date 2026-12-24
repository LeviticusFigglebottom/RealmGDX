# DG's bodies, first half (worker A)

Code `game/world/pois/bodies/dg/<kind>.gd`, each `static func draw(c: PoiCanvas, spec: Dictionary)`; shared strokes `dg_draw_a.gd`; rows `data/surfacing/bodies/dg.json`;
grown by `dg_bodies_a.gd`. Suite `test_dg_bodies_a` (in the CI list), with a man's walk (`tests/dg_walk.gd`) from the way in to every hook. Pictures: `bodies_a_*.jpg`, a small ray caster over the
voxel volume, **NOT GPU-verified**; the narrow last column is the view from 80 m.

**Hooks** are named by the card's own choices: `respects, read, search, view, names, bury, drive`. Besides: `dig` is bare ground, nothing is drawn there, the player's spade opens it;
`inside` a room; `keeper` and `watch` somebody's place; `crows` a perch. **What was done to it** comes in `spec.used`: `robbed, tended, burnt, laid, looted, fresh`.

| Kind | State | What it is | By seed |
|---|---|---|---|
| kurgan | drawn | a turfed mound in a kerb of stones, a sunk way to a slab, the stone guardian with its face worn blank, one small stone for each enemy, horse posts; robbed: the log chamber can be entered | one mound; with a lesser one; long |
| hillfort | drawn | earth rings with a ditch, a rotted palisade, gate not in line with the outer gap, round houses; `occupied`: new stakes, watch over the gate, smoke | two rings; three; a rampart faced with stone |
| ruined_tower | drawn | open to the sky, high on one side, fallen in a tongue on the other; the stair holds to the third floor, above it joist stumps and nests | round, square, eight-sided; motte, hall, curtain wall; some had an astronomer |

**Not proved:** placed on real ground, collision with the player's real body (the walk is one over voxels), light and look on a GPU, what a card sets into `spec.used`.
**Frames owed to the PC:** every kind near and from 80 m, by day and dusk.
