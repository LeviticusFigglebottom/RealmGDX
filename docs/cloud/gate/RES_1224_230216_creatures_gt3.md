# Result 1224_230216_creatures_gt3 (final, 23:49 UTC, by GT3)
- branch: claude/prod-creatures-bodies @ 7f5e40d72; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Superseded by 50009aed (1224_234621_creatures): what has no row here is not run.**

test_place_bodies_stand is two rows, one for each list of Y_BODIES asked (the first body names the row).

**test_beast_places, 53 of 54: red is the new BP10** (each side of the wolf's den in its own colour, green on the left, violet on the right). Counted beyond 3 m of the middle: 354 green points on the left and 168 violet on the right, as wanted; none violet on the left; but **79 pure green ones on the right, none allowed.** So the green gets over to the right and the violet never to the left: a lean to one side (an offset of `origin`, or a part placed by its own x and not by the place's) would do that, noise or a coarse grid would not. That is read from the numbers, not tried. Pure arithmetic, so no second run; BP1 to BP9 are green, the land's shades (BP9) among them.

**test_place_bodies, 687 of 721. Of the 34 red rows one is this branch's:**

- **PB9 dragon_skeleton: "6.00 m off, clear false".** PoiBody.site has moved it as far aside as it may (SHIFT_M = 6.0) and it still does not lie clear of the road. Green on e49b5754 (149 s, the creatures' own seven then), so it came after that: its ground has grown, or the road's rule has.
- PB2 charcoal_burners_clearing (walls 24650, 24000 allowed) and PB2 haunted_manor (far 14334 and 14128, 14000 allowed): Y's, the same figures on 61661e52 (GT4).
- PB13, 31 kinds: Y's, known ("may be red, no other").

**For creatures and Y: PB13 is green for the creatures' seven kinds and says nothing about them.** All seven give "most alike 0.00, on average 0.00, house 0.00, yard 0.00, 1 heights". `outline` reads the voxel grid of the body (`canvas.vol.get_column_top`); these seven are grown as meshes of their own (BeastBody.grown) and leave that grid empty, so twenty empty outlines are compared, `alike` of nothing is 0, and the row passes. Whether twenty wolf dens are twenty places has not been asked yet. Two cures: take the outline of a beast's place from its mesh's vertices, and let PB13 fail when an outline has no cell (that would be the planted fault for it).

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | **red** | 74 | 2.5 | 1 |
| test_place_bodies | **red** | 961 | 2.8 | 2 |

test_beast_places:
```
  [FAIL] BP10 the ground's own colour where it is known, each side its own (planted: without it the form is another) -- [354, 168, 0, 79]
BEAST PLACES: FAIL (53 passed, 1 failed)
```

test_place_bodies:
```
FAIL PB13 glass_garden: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.71, on average 0.33; house alike 0.19, yard alike 0.33, 3 heights [one height]]
FAIL PB13 windmill: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.94, on average 0.58; house alike 0.65, yard alike 0.53, 3 heights [one height]]
FAIL PB13 caravanserai: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.92, on average 0.57; house alike 0.51, yard alike 0.48, 3 heights [one height]]
FAIL PB13 floodgate: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.85, on average 0.52; house alike 0.33, yard alike 0.61, 4 heights [one yard]]
FAIL PB13 salt_pans: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.83, on average 0.36; house alike 0.28, yard alike 0.36, 2 heights [one height]]
FAIL PB13 fishing_weir: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.74, on average 0.37; house alike 0.28, yard alike 0.32, 3 heights [one height]]
FAIL PB2 charcoal_burners_clearing: grows within its bounds  [seed 2: near 106542, far 6754, walls 24650, 667 ms]
FAIL PB13 woodcutters_camp: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.78, on average 0.36; house alike 0.37, yard alike 0.29, 3 heights [one height]]
FAIL PB13 beehive_garden: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.79, on average 0.49; house alike 0.30, yard alike 0.52, 2 heights [one height]]
FAIL PB13 peat_cuttings: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.82, on average 0.65; house alike 0.00, yard alike 0.65, 4 heights [one yard]]
FAIL PB13 toll_bridge: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.93, on average 0.50; house alike 0.25, yard alike 0.68, 8 heights [one yard]]
FAIL PB13 lighthouse: twenty seeds are twenty places  [8 of 190 pairs are one plan; most alike 0.90, on average 0.41; house alike 0.49, yard alike 0.22, 4 heights]
FAIL PB13 shepherd_hut: twenty seeds are twenty places  [46 of 190 pairs are one plan; most alike 1.00, on average 0.45; house alike 0.49, yard alike 0.42, 2 heights [one height]]
FAIL PB13 hermit_cottage: twenty seeds are twenty places  [14 of 190 pairs are one plan; most alike 0.98, on average 0.56; house alike 0.65, yard alike 0.20, 1 heights [one height]]
FAIL PB13 witch_hut: twenty seeds are twenty places  [30 of 190 pairs are one plan; most alike 0.94, on average 0.69; house alike 0.75, yard alike 0.58, 3 heights [one house] [one height]]
FAIL PB13 hunting_lodge: twenty seeds are twenty places  [91 of 190 pairs are one plan; most alike 1.00, on average 0.61; house alike 0.63, yard alike 0.55, 1 heights [one height]]
FAIL PB13 nomad_camp: twenty seeds are twenty places  [5 of 190 pairs are one plan; most alike 0.94, on average 0.52; house alike 0.30, yard alike 0.42, 2 heights [one height]]
FAIL PB13 mushroom_hollow: twenty seeds are twenty places  [10 of 190 pairs are one plan; most alike 0.96, on average 0.71; house alike 0.72, yard alike 0.31, 9 heights]
FAIL PB13 oracle_cave: twenty seeds are twenty places  [115 of 190 pairs are one plan; most alike 0.98, on average 0.87; house alike 0.70, yard alike 0.60, 4 heights [one yard]]
FAIL PB13 leper_colony: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.88, on average 0.54; house alike 0.53, yard alike 0.50, 3 heights [one height]]
FAIL PB13 plague_village: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.87, on average 0.54; house alike 0.50, yard alike 0.38, 1 heights [one height]]
FAIL PB2 haunted_manor: grows within its bounds  [seed 0: near 123532, far 14334, walls 9206, 1156 ms, seed 2: near 118442, far 14128, walls 9854, 1223 ms]
FAIL PB13 haunted_manor: twenty seeds are twenty places  [97 of 190 pairs are one plan; most alike 0.99, on average 0.67; house alike 0.67, yard alike 0.63, 2 heights [one yard] [one height]]
FAIL PB13 gallows_hill: twenty seeds are twenty places  [58 of 190 pairs are one plan; most alike 1.00, on average 0.48; house alike 0.68, yard alike 0.46, 3 heights [one height]]
FAIL PB13 gibbet_cage: twenty seeds are twenty places  [135 of 190 pairs are one plan; most alike 1.00, on average 0.91; house alike 0.00, yard alike 0.88, 2 heights [one yard]]
```
