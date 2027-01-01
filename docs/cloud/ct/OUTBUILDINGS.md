# The small buildings of the open country (cloud CT, 1 January)

The lead, 1 January: every outbuilding of the open country, what it is, whose, what is in it, grade 1 to 5, the worst ten first. Nothing smooth and empty, nothing coarse, no copy beside a copy.
Grades are mine, from software pictures (llvmpipe, **NOT GPU-verified**) and from the code; *not looked at* is said where it is so. Branch `claude/cloud-ct-sheds`.

## The worst ten, built anew
| What | Where, whose | Before | In it now | Now |
|---|---|---|---|---|
| lean-to | CT's places; the shepherd's hut of SLOPES' film | **1**: one brown board 2.9 m by 2, a yellow lid, straw | boards on end, a mended one, rails, a side half boarded or wattled, a lapped roof with stones; **by the place:** shepherd: hay and a hurdle for lambing, shears; witch: herbs, jars; lighthouse: casks of oil, hawser; nomads: riding gear; hermit: apples on shelves; lepers: spades in a row | 4 |
| dog's box | shepherd's hut | **1**: a box with a lid | boards, doorway, gable roof, his sack, bowl, bone, rope | 4 |
| hen house | every farm yard, Belorgard's too | **1**: its roof hung in the air, the hens too | gables up to the ridge, slatted window, nest box (left or right by seed), ladder, water, corn | 4 |
| winter's wood | every farm yard, Belorgard's too | **1**: a stack of black beams | split billets with pale ends, more or less burned by the seed | 4 |
| privy | CT's places | 2: a box | ledged door with a moon, hatch at the back, ash pail | 4 |
| hen house | CT's places | 2: a box on legs, a roof that fitted badly | slats, slide, ladder, nests, perch | 4 |
| wood pile | CT's places | 2: bars in rows | billets round, halved and quartered, bark on top, block and axe | 4 |
| hay rick, haystack | CT's places, mill, toll bridge | 2: a bare cone | three skirts of thatch, ropes with stones, ladder, fork | 4 |
| log heap, lean-to | mill, woodcutters, charcoal burners, salt pans, toll bridge | 2: a black slab; a roof over nothing | trunks with rings and stubs; the crew's beds, or the miller's sacks | 4 |
| store against a house | hermit's, hunting lodge | 2: smooth walls, a painted door | boards, roof in courses, ledged door with a hasp, a butt and a spade | 4 |

Also: the bread oven (3 to 4), hay in the rack of the beasts' roof (3 to 4), the hunter's bed of bracken under his lean-to (2 to 3).

**One cure behind many:** the mesher gives every face a layer at a time, so a post or a board on end showed a joint every 12 cm and read as a stack of bricks. `PoiWorked` now reads from the voxels how far it reaches. Every post and door of every place has it, at no triangle more.

## The rest, left as they are
| What | Whose | In it | Grade |
|---|---|---|---|
| hay rick and wain | farms, fields | rick, loaded cart; the same everywhere, its seed changes nothing | 3 |
| shed with the honey press | W, bee garden | press, pots, combs | 4 (from the code) |
| store on stones | W, mill | closed, boards in bands, a flat door | 3 |
| fisher's shed, sluice keeper's, quarry's, toll keeper's hut | W, one shared hut in many sizes | shut; the door and a window say it is lived in | 3 |
| burners' turf hut | W, charcoal | stool, cordwood, sacks | 4 (from the code) |
| lean-tos of hide and boughs | DG, bandit camp | beds, a fire | *not looked at* |
| lean-tos of the siege lines, border post | U | nothing: **still the old shared one** | 2 |
| fold with its hut | fields | wall, gate, trough | *not looked at* |
| barn, byre (longhouse), cottage | farms | grown houses; the inside is the recipe's | *not looked at* |

**Next, if it is wanted:** U's two lean-tos (one line each, through `CtOutbuildings.instead`), a seed for the hay wain.

**On falling land** (SLOPES' letter, 13:25 UTC): turf lies close round what stands at the shepherd's place; on a slope of two metres 40 of 100 faces of footings no longer show. The rest would need a floor whose edge bars his way in, or stilts.

## What holds it
`test_outbuildings.gd`, 19 rows in half a minute: no smooth patch larger than 0.95 m2 from any side (the old lean-to had 5.75), something in each that tells whose work it is, no two alike, nothing round them moved (108 yards compared with the base: the same), open side toward him who comes, the hen house in one piece. Planted: the old lean-to, the roof lifted off, the old beams.
**No new triangles:** the shepherd's place has 21 to 23 thousand, as before or fewer.

Pictures (software, **NOT GPU-verified**): `outbuildings/eight_front_and_behind_llvmpipe_NOT_GPU.jpg`, `outbuildings/farm_before_above_after_below_llvmpipe_NOT_GPU.jpg`.
**To photograph on the PC:** country seed 5, `shepherd_hut` at (312, 696), from behind and from the way in, about ten metres; any farm yard's hen house. The shipped caches of grown props must be baked after this join (`voxel_craft.gd` is in their key).
