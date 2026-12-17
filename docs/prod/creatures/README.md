# Animals (lane prod-creatures)

Every animal is a clean box model with a painted pixel coat on real joints: Bramble and her rider's tack, deer,
stags, wolves, boar, foxes, rabbits, songbirds, crows, mules, cows, sheep, goats, pigs, dogs, cats, hens and
cockerels, rats, bats and the barrow spider. They are data; nothing in `game/creatures` knows a species by name.

The look was chosen from `concept.png` (the same horse three ways, in the square): A, the box model, was taken and
written down in `docs/STYLE_RULES.md` section 14.

## How it is put together

| File | What it does |
| --- | --- |
| `data/creatures/<id>.json` | A species: bones, parts, legs, coats, clips |
| `data/creatures/outfits/<id>.json` | Tack and loads: `riding_tack`, `cart_harness`, `pack_load` |
| `tools/creatures/make_species.py`, `species_small.py` | Write every species file but `horse.json`, which is edited by hand |
| `game/creatures/creature_spec.gd` | Reads, inherits and dresses a species |
| `game/creatures/creature_mesh.gd`, `creature_painter.gd` | One mesh, one painted texture per coat |
| `game/creatures/creature_motion.gd` | Clips, gaits and leg IK |
| `game/creatures/creature_library.gd` | Loads the baked model, or builds it when the data is newer |
| `game/creatures/creature_rig.gd` | One animal with a life of its own (Bramble): looks, ears, tail, mane, tack that follows the rider |
| `game/creatures/creature_crowd.gd` | Many animals of one species in one draw call, each in its own clip, phase and coat |
| `game/creatures/beast_draw.gd` | The wolves and stags of the fights, drawn from the encounter's records |
| `game/ai/yard_animals.gd`, `data/ai/yard_animals.json` | The tame animals: who lives where, and how |

## A species file

Lengths are world voxels (1/16 m): x to the animal's left, y up from the ground, z forward. Angles are degrees.

- `texel` size of a painted pixel in voxels; `size` scales the whole animal, strides included.
- `bones` `{name, parent, at, mirror}`. A `mirror` bone `x_l` is written out again as `x_r`. `on` places it in a part's frame.
- `legs` `{name, parent, mirror, joints: [hip ... foot joint, sole], bend, glide}`. `bend` is how far each joint folds;
  `glide` is how much the shoulder or pelvis goes with the foot.
- `parts` a loft (`rings` of `s` along, `v` up, `w` and `h` half sizes, `c` chamfer), a `tube` through points, or a
  `wrap` (a skin laid `grow` voxels over another part: girths, cloths, bridles, barding).
- `mats` the kind of each surface (`coat`, `hair`, `matte`, `leather`, `metal`, `eye`, `glow`); `colors`; `finish`.
- `paint` markings in order, by where a texel is on the animal; `coats` change colours and add markings.
  `"mode": "fringe"` cuts each column of texels off somewhere along z: the ends of manes and tails.
- `life` how it lives on a rig: which bones look, flick, swish and stream, and `life.points`, the named places for the
  game: `seat`, `stirrup_l/r`, `rein_l/r`, `muzzle`.
- `look` for beasts of the dark woods: `rim` (the sky pales the edges that face it, as a share of the light there is)
  and `eye_shine`.
- `clips` a held `pose`, `osc` swings, stepping `legs` with a `stride` in metres, or one-shot `keys`. At most 16.
- `extends` takes another species and changes only what is named; `"drop": true` removes a named thing. The mule is a
  horse with other ears, crest, tail and coat.

## Adding an animal from a mod pack

1. Put `<id>.json` in a folder, and any outfits in `outfits/` inside it.
2. Call `CreatureSpec.add_dir(folder)` before the animal is first drawn. A pack's file wins over the game's.
3. Use it: `CreatureRig.new().setup(id, outfits, coat)` for one, `CreatureCrowd.make(name, id, outfits, cap)` for many,
   or name it in a flock of `yard_animals.json`.

Nothing needs baking: an unbaked species is built on first use. For the game's own, run
`godot --headless --path game --script res://tools/creatures/bake_creatures.gd [-- only=horse,mule]` after a change.
A barding set is an outfit file with `wrap` parts; name it in `data/ai/mounts.json` `tack`.

## Giving another settlement its own stock
A settlement's animals are rows of data, read by `YardAnimals` (`game/ai/yard_animals.gd`); no code names Belorgard.
Belorgard's rows are in `data/ai/yard_animals.json`. Another settlement answers one function on its world object:

```gdscript
func get_stock() -> Dictionary:      # rows as in data/ai/yard_animals.json
	return {
		"pens": [{"id": "green_fold", "near": "market_cross", "offset": [14, -6], "half": [7, 6], "gates": [["s", 0, 2.5]]}],
		"flocks": [
			{"id": "green_sheep", "species": "sheep", "n": 6, "coats": ["cream", "grey"], "near": "market_cross", "pen": "green_fold", "habit": "flock"},
			{"id": "quay_cat", "species": "cat", "n": 1, "coats": ["black"], "near": "quay", "offset": [3, 2], "radius_m": 5, "habit": "cat"},
		]}
```

- **A flock** is a species (a file in `data/creatures/`), a number, its coats, a landmark with an offset in metres (x east, z south),
  a radius to stray in, and a habit. With `pen` it lives in that pen instead, and needs no offset or radius.
- **`near`** is a key of the world's `get_landmarks()`. A row whose landmark or species does not exist is left out without an error,
  so one list can serve several layouts. Print `counts["placed"]` to see how many animals found a place.
- **A pen** is a rectangle of the valley's own post-and-rail (`StockPens`): half sizes in metres and gates as `[side, metres from the
  middle, width]`. It leaves out pieces on a road, in water, at a step of 0.75 m or more, at a trunk and in a wall, so it can close
  against a building. It is built after the world, so no terrain or site plan digest moves.
- **The world object** must answer `get_landmarks()` and `ground_y_at(x, z)`. `is_walkable(pos)`, `landscape.voxel_field` (grass and
  roads) and `overworld` (trunks and the fence pieces) are used when they are there; pens need both of the last two.
- **Habits** (speeds, what they do, how shy, how they sleep) and **voices** (`data/ai/animal_voices.json`) belong to the species and are
  shared by every settlement. A pack adds a species as described above, and its voice as a row there.
- **Choosing stock from the settlement:** trade and culture pick the rows (a mill: cats and hens; a wool village: two folds of sheep).
  That choice is the settlement planner's; keep it deterministic. Ids must be unique in a settlement, because an animal's random
  stream comes from its id and the world seed.
- **Cost:** one draw call per species in view, one more while that species casts a shadow (near only), and one per pen. Forty animals of
  eight species cost the same draws as eight animals.
- **To place them:** `game/tools/creatures/pen_map.gd` draws the ground round a landmark from above, headless.

## Who uses what

- **Bramble** (`game/mounts/horse_body.gd`): gait phase comes from the ride's own stride, so `footfall` and the hooves
  agree. The irons are drawn to the rider's soles and the reins to his hands wherever his limbs are, so a change of leg
  length needs no change here. The rest places are data (`points`).
- **Wolves**: `prowl` circling with eyes on the quarry; `crouch` through the wind-up on the attack's own clock (he
  drops, sinks back on his haunches with ears flat and hackles up, and rocks back once more before he goes); `lunge`,
  `recover`, `hurt`, `howl`. The rules turn a circling wolf to face its quarry; it is drawn walking the way it goes.
- **Barrow spider**: `rear` through the wind-up (fore legs high, fangs open); the last `OccupantBody.STRIKE_S` of it is
  the first part of `strike` (higher still, then down), so the fangs land as the rules resolve the blow; `hurt`, `lurk`
  on the ceiling, `dead`.
  Its height for hits still comes from `MonsterRigBuilder`.

- **Tame animals**: cattle, goats and sheep keep to grass (`grass_only`), nobody stands in a tree, one dog greets at a
  time, and a rider is greeted from beside the horse (horses are in the group `horses`).

## Standing on stepped ground

`CreatureGround.settle` finds the nearest place and heading where all four feet are on one level (the ground goes in
0.25 m steps). Herds and tame animals use it wherever they are placed and wherever they stop.

## Gates (2026-12-17, with integration aa8059c2 merged in)

| Gate | Result |
| --- | --- |
| `creatures/tests/test_creatures.gd` (mirror, tack, planted feet, hoofbeats, mod pack) | 157/157 |
| `ai/tests/test_yard_animals.gd` (grass, level feet, greeting, night, draws) | 13/13 |
| test_horse_ride, test_valley_mounts | 39/39, 98/98 |
| test_valley_life, test_ai_round_three, test_combat_brains, test_valley_soak | 17/17, 9/9, 17/17, 9/9 |
| ws8 occupants, species hooks, lurk lock, ranged spells, valley barrow; ws9b casters | 11, 10, 6, 8, 5; 27, all pass |
| raw RNG suite (12/12), player singleton lint, shipped caches (4/4) | pass |
| raw RNG lint, input lint on `game`, save audit, ai_props (run on 38342b39) | clean |
| test_overhaul_p6b_live_combat | 8/10: P6B-08 and P6B-09, listed as older failures in `docs/prod/combat-feel/README.md` |
| data_tools_ci (run on 38342b39) | 54/55: the count in `docs/FORK_DRIFT.md` needs `fork_drift.py --write-doc`, left to the merge |

Draw calls, mean and worst of eight headings, on foot (integration 38342b39, then with this lane and its 35 tame animals; not
measured again after the aa8059c2 merge):

| Place | Before | Now |
| --- | --- | --- |
| Square | 224 / 260 | 223 / 259 |
| Farm | 229 / 293 | 227 / 294 |
| Smithy | 234 / 296 | 230 / 297 |
| Deer wood | 217 / 293 | 199 / 277 |
| South road | 230 / 277 | 219 / 264 |

## Frames

In `frames/`: `before_and_after`, `bramble_turnaround`, `bramble_at_ease`, `gaits`, `herd`, `wolf_attack`, `barrow_spider`,
`village_and_farm`. The barrow is lit by a lamp the tool brings.

`game/tools/creatures/creature_frames.gd` takes them in the live valley:
`godot --path game --fixed-fps 30 --script res://tools/creatures/creature_frames.gd -- out=<dir> only=turn,gaits,herd,wolf,yard,road,barrow`

## Still open

- The rider is the old one; prod-people's longer legs come in a second merge (notes in the lane's requests file).
- Rats and bats are on the kit and pass its tests, but were not photographed in play. No pack mule was caught on the road.
- The tame animals have no voices yet.
