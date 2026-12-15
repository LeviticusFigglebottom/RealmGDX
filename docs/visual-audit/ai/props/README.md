# AI track: voxel props (previews)

Branch `claude/cloud-props`. These are the voxel models that replace the flat box stand-ins in the valley
(decision D-14 in `docs/AI_BEHAVIOR_AUDIT_SPEC.md`): animals, carts, furniture, market goods and held tools.

**These images are not game captures.** They are drawn in pure Python by `tools/ai_props/ai_props.py render`
from `data/ai/voxel_props.json`: flat colours, a simple top light, no game mesher, material, shadow or grass.
The game was not run for this work. Each sheet was opened and looked at.

Each sheet shows front, side and three-quarter views. The grey figure is a 26-voxel (1.63 m) person.
1 voxel = 1/16 m. `lineup.png` puts every idle model on one ground line at one scale, in colour and as a
flat silhouette.

## How they are made

- Source: `tools/ai_props/` (`aip_animals.py`, `aip_quadruped.py`, `aip_things.py`, on `aip_sculpt.py`).
  `ai_props.py export` writes the data file; never edit the JSON by hand.
- Format: unchanged from the WIP loader (`game/ai/models/ai_voxel_models.gd`): `size`, `origin`,
  `materials`, `voxels`. Added keys the loader ignores: `kind`, `stance`, `markers` (wheel hubs, hitch) and a
  top-level `assemblies` list (cart and wagon with their wheels).
- Animals are pose frames the game swaps. Every model name the game already asks for is still there.
- Colour: muted and worn. The checker refuses any colour with chroma over 0.45. Boards are toned board by
  board; there is no per-voxel speckle.

## Models

Sizes are x across, y up, z along, for the idle frame.

| Model | Data name | Voxels | Metres | Sheet | Notes |
|---|---|---|---|---|---|
| Red deer hind | `deer_stand` | 7 x 28 x 30 | 0.44 x 1.75 x 1.88 | `deer_hind.png` | Frames: stand, walk_a, walk_b, graze, run_a, run_b. Reads well from the side. Head-on it is a narrow column (7 wide). |
| Red deer stag | `stag_stand` | 13 x 41 x 32 | 0.81 x 2.56 x 2.00 | `stag.png` | Same frames. Antlers are one voxel thick and 13 wide: strong from the side and front, but thin lines may shimmer at distance in game. |
| Rabbit | `rabbit_sit` | 5 x 10 x 10 | 0.31 x 0.62 x 0.62 | `rabbit.png` | Frames: sit, alert, hop, hop_b. About hare size (the body is 3 wide); reads by the ears and white scut. |
| Songbird | `bird_perch` | 3 x 6 x 8 | 0.19 x 0.38 x 0.50 | `songbird.png` | Frames: perch, peck, fly_a, fly_b. Larger than life (0.5 m long): a true songbird is 2 voxels. **Unsure**: head-on it is a 3-wide post; in flight the wings are one voxel thick. |
| Crow | `crow_perch` | 5 x 9 x 13 | 0.31 x 0.56 x 0.81 | `crow.png` | Frames: perch, walk_a, walk_b, peck, fly_a, fly_b. Raven-sized. Black on black: the form is carried by the outline and a pale eye, little inner detail shows. |
| Wolf | `wolf_stand` | 5 x 18 x 32 | 0.31 x 1.12 x 2.00 | `wolf.png` | Frames: stand, walk_a, walk_b, run_a, run_b, crouch, lunge, howl. Charcoal (coat `#3c3b3f`, back `#242327`) on the grass tone of the sheets it stands out clearly; amber glow eyes (2 voxels). Round two: the jaw hinges at the skull and drops two voxels at the front; the gape is a dark wedge with pale fangs above and below, and reads in crouch, lunge and howl. |
| Boar | `boar_stand` | 7 x 19 x 30 | 0.44 x 1.19 x 1.88 | `boar.png` | Frames: stand, walk_a, walk_b, root, run_a, run_b. Round two: snout shortened and deepened (muzzle 4.6 long, was 6.0), the bristle ridge stops at the withers, and the ears are a paler brown and stand clear of it. Hump, ridge, ears and tusks read in profile. |
| Fox | `fox_stand` | 3 x 11 x 23 | 0.19 x 0.69 x 1.44 | `fox.png` | Frames: stand, walk_a, walk_b, run_a, run_b, sit. Reads by the brush and ears. Round two: fox_sit is a true sit (haunches on the ground, forelegs plumb under a raised chest, brush trailing). Legs are single voxels. |
| Mule | `mule_stand` | 7 x 33 x 38 | 0.44 x 2.06 x 2.38 | `mule.png` | Frames: stand, walk_a, walk_b, graze. Long ears, upright mane, pale muzzle, leather halter. |
| Mule with pack | `mule_pack_stand` | 17 x 33 x 38 | 1.06 x 2.06 x 2.38 | `mule_pack.png` | Frames: stand, walk_a, walk_b. Blanket, girth, canvas panniers, roll on top; 17 wide. 16 colours, the limit. |
| Two-wheel cart | `cart_body` | 24 x 19 x 65 | 1.50 x 1.19 x 4.06 | `cart.png` | Body only; with 2 x `cart_wheel` it is 30 x 21 x 65. Hubs at x +13 and -13, y 8, z 0 (markers), as `road_traffic.gd` places them. Shafts rise to the mule's flank; the second row of the sheet shows it behind `mule_stand`. |
| Cart wheel | `cart_wheel` | 4 x 16 x 16 | 0.25 x 1.00 x 1.00 | `cart.png` | Radius 8 (0.5 m), origin at the hub. Spokes are a little ragged close up. |
| Four-wheel wagon with canvas tilt | `wagon_body` | 26 x 33 x 79 | 1.62 x 2.06 x 4.94 | `wagon.png` | With 2 x `cart_wheel` (rear) and 2 x `wagon_wheel_front` it is 32 x 38 x 79 (2.0 x 2.4 x 4.9 m). Hub markers in the data. Not placed by any game code yet. |
| Wagon front wheel | `wagon_wheel_front` | 4 x 12 x 12 | 0.25 x 0.75 x 0.75 | `wagon.png` | Radius 6. |
| Bench | `bench` | 18 x 7 x 6 | 1.12 x 0.44 x 0.38 | `furniture.png` | Seat top 7 voxels up, as `ai_props.gd` expects. |
| Trestle table | `table` | 28 x 12 x 14 | 1.75 x 0.75 x 0.88 | `furniture.png` | Top 12 up. `ai_props.gd` scales it 0.6 to 1.6 on x and z, which will stretch the boards. |
| Stool | `stool` | 6 x 7 x 6 | 0.38 x 0.44 x 0.38 | `furniture.png` | Round two: four plumb legs tied by stretchers (a splayed leg in whole voxels steps sideways and reads as bent). |
| Market crate | `crate` | 10 x 8 x 8 | 0.62 x 0.50 x 0.50 | `goods.png` | Slatted, with turnips and two cabbages. |
| Basket of goods | `basket_goods` | 12 x 12 x 10 | 0.75 x 0.75 x 0.62 | `goods.png` | Stands on the ground: loaves and apples under a hoop handle. |
| Barrel | `barrel` | 10 x 13 x 10 | 0.62 x 0.81 x 0.62 | `goods.png` | Toned staves, four hoops, sunk head. |
| Smith's hammer | `hammer` | 3 x 8 x 12 | 0.19 x 0.50 x 0.75 | `tools.png` | Cross-peen, steel face toward -y. |
| Ladle | `ladle` | 3 x 5 x 14 | 0.19 x 0.31 x 0.88 | `tools.png` | Small: 3 wide bowl. Reads as a ladle only close up. |
| Broom | `broom` | 5 x 5 x 32 | 0.31 x 0.31 x 2.00 | `tools.png` | Besom. |
| Basket (held) | `basket` | 8 x 9 x 8 | 0.50 x 0.56 x 0.50 | `tools.png` | Hangs from the fist by its handle. |
| Lantern | `lantern` | 5 x 11 x 5 | 0.31 x 0.69 x 0.31 | `tools.png` | 10 glow voxels (flame and its light in the panes). |
| Hoe | `hoe` | 5 x 5 x 26 | 0.31 x 0.31 x 1.62 | `tools.png` |  |
| Scythe | `scythe` | 1 x 14 x 31 | 0.06 x 0.88 x 1.94 | `tools.png` | **Unsure**: one voxel thick, so edge-on it vanishes; the blade is 13 long and reads from the side only. |

Other held props the game asks for, re-made in the same palette (`tools_other.png`): `tankard` 3 x 5 x 4, `poker` 1 x 3 x 16, `sack` 7 x 10 x 7, `waster` 5 x 2 x 18, `spear` 1 x 3 x 36, `ledger` 5 x 2 x 6, `pail` 5 x 8 x 5, `staff` 1 x 3 x 28, `bedroll` 10 x 4 x 4.

`python -I -B tools/ai_props/ai_props.py sizes` prints the full table for all 79 models.

## Checker

`python -I -B tools/ai_props/ai_props.py check` (rules in `tools/ai_props/aip_check.py`, tests in
`tools/ai_props/tests/`): 79 models, 2 assemblies, 0 errors. Every model is one face-connected piece, so
there are no floating voxels and no pieces of 4 voxels or fewer. It checks box and size limits by kind,
palette (at most 16 colours, each used, known surface, not toy-bright, at most 12 glow voxels), ground
contact (lowest voxel on y = 0, centre of mass over the footprint, four feet down for a standing animal),
that every animal has an idle frame and two cycle frames, and that cart and wagon rest on their wheels in
one piece.

## Not verified (needs the game)

- How any of this looks through the real mesher and `rig_voxel.gdshader`: baked AO, lighting, the wolf
  against real grass, the lantern's glow at night.
- Frame swapping in motion. The walk and run frames were judged as stills only.
- Held tools in a hand: grip position and axis follow the old stand-ins, but no pose was seen.
- The cart behind a moving mule. `road_traffic.gd` puts the wheels at z = -0.5 voxel; the data has the axle
  at z = 0, so the wheels will sit half a voxel off the axle until that constant is changed.
- The wheel is now centred on its hub plane (it was one voxel to one side), so the cart's wheels sit evenly.
- Draw-call and vertex cost. The models have more voxels than the stand-ins (stag 1,400, pack mule 3,400,
  wagon body 6,500).
- No game code spawns the wagon, crate, barrel, ground basket, scythe, crow, `*_walk_*` frames for deer,
  stag, boar and fox, `rabbit_alert`, `rabbit_hop_b` or `*_peck` yet.
