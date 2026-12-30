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

## The rider on her back
`HorseBody._meet_rider` runs every frame after both are posed: the irons go to the balls of his feet, the reins to his grips, and the
stirrup leather (`strap_l`, bone `leather_l` in `data/creatures/horse.json`) runs from the saddle's bar over the outside of his knee
and down his calf to the iron's eye. `CALF` is how far outside his shin it lies. Nothing here names a rider's size.

## Giving another settlement its own stock
A settlement's animals are rows of data, read by `YardAnimals` (`game/ai/yard_animals.gd`); no code names Belorgard.
Belorgard's rows are in `data/ai/yard_animals.json`, which says whose they are (`"settlement": "belorgard"`). Another
settlement makes its own `YardAnimals` and hands it its rows (`SettlementAnimals`, cloud F, does this for every
settlement of the region, only with `REALM_REGION=1`):

```gdscript
var y := YardAnimals.new()
y.setup(world, clock, null, {
	"world_seed": seed, "visuals": true,
	"settlement": "hamlet_3",            # whose animals these are
	"flocks": [                          # given: nothing of Belorgard's is placed or fenced here
		{"id": "fold", "species": "sheep", "n": 6, "coats": ["cream", "grey"], "at": Vector2(812, -340), "radius_m": 5, "habit": "flock", "ring": true},
		{"id": "quay_cat", "species": "cat", "n": 1, "coats": ["black"], "near": "quay", "offset": [3, 2], "radius_m": 5, "habit": "cat"}],
	"pens": [{"id": "green_fold", "near": "market_cross", "offset": [14, -6], "half": [7, 6], "gates": [["s", 0, 2.5]]}],
	"habits": {},                        # merged over the doc's habits
	"keep_out": Callable(),              # func(Vector2) -> bool: walls, streets
	"trunks": []})                       # the trees about it, when the caller has them already
```

- **Where a flock is kept**: `"pen": "<id>"` is a fenced rectangle of `pens` (it needs no offset or radius); `"ring": true` is
  a hard circle at `radius_m` with no fence drawn; with neither it strays about its point and drifts home.
- **`at`** is a point of the world (Vector2 x, z). Without it the flock stands by the landmark `near` plus `offset`.
- **Voices**: every live yard is heard. `AiDirector._yards()` hands Belorgard's and the settlements' yards to the one
  `CreatureVoices`, so there is one budget of calls a minute wherever the player is.
- **A flock** is a species (a file in `data/creatures/`), a number, its coats, a landmark with an offset in metres (x east, z south),
  a radius to stray in, and a habit. With `pen` it lives in that pen instead, and needs no offset or radius.
- **`near`** is a key of the world's `get_landmarks()`. A row whose landmark or species does not exist is left out without an error,
  so one list can serve several layouts. Print `counts["placed"]` to see how many animals found a place.
- **A pen** is a rectangle of the valley's own post-and-rail (`StockPens`): half sizes in metres and gates as `[side, metres from the
  middle, width]`. It leaves out pieces on a road, in water, at a step of 0.75 m or more, at a trunk and in a wall, so it can close
  against a building. It is built after the world, so no terrain or site plan digest moves.
- **A pen is a closed ring with one gate.** Where a trunk, a wall or a road stands in its line the pieces are left out, and that is
  an opening: move the pen. `test_yard_animals` walks every fence piece to piece and fails on a second opening.
  `pen_map.gd ... find=<pen>,<pen> clear=1.5` prints the nearest place where no tree stands in the pen or within `clear` metres of it.
- **Trunks are read from the flora's collision boxes** (`YardAnimals.flora_solids`), which exist with and without a window. The
  overworld's own tree list is filled only when it draws: a headless check that reads it sees no trees at all.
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

## Wild animals and the settlements

With the region on, every outlying settlement keeps the wilds out (`WildlifeHerds.towns`, `data/ai/wildlife.json`
`placement.settlements`). Its ring reaches `margin_m` past its farthest house, street and centre piece (from the settlement's
plan, never less than the hamlet's radius); no deer, boar, fox or rabbit is placed, grazes, ambles or bolts inside it, and a
bolt does not run through it. Songbirds and crows may come in. The next `edge_m` is the edge: the shy ones may stand there only
between the `twilight_h` hours (dawn and dusk by the AI clock, which `AiDirector` hands it every tick); when day or night comes,
one standing there walks out past it and grazes there. `ai/tests/test_wild_keep_out.gd` checks the rings, the hours and the
walk out (with dawn as the control). Belorgard keeps its own `keep_out` rows as before.

## Lying down

A lying farm animal lies on its belly with its legs folded under it (cow, sheep, goat, pig, dog): the pig used to lie on her
side, which read as dead. On its side is only the `dead` clip.

## The inn's pen kit

The hitching rail every inn has (`VoxelCraft._hitching_rail`), with its trough, bucket, hay and mounting block, and the lone
`water_trough`, in three styles, all on the 1/16 m craft grid:

| Style | Trough | Mounting block |
| --- | --- | --- |
| 0 rustic | a hollowed log on two chocks, bark without | a sawn round before squared timbers |
| 1 planked | two boards a side with dark seams, upright end boards, iron bands, a pale worn rim | rough fieldstone, two steps, knocked corners, moss |
| 2 stone | ashlar on a plinth, chamfered rim, coursed joints, a lead spout, moss at the foot | dressed ashlar, three steps with pale nosings, an iron ring |

Water stands a voxel under the rim, with the sky caught on it and a straw afloat (palette groups `kitwater`, `kitglint`; the
boards' `kitpale`, `kitdark`). The hay is one strapped bale, two stacked crosswise, or a bale opened into a heap with the fork in
it (a rustic yard keeps a haycock), with straw spilled before it; the seed's low bits pick it.
- **Who picks the style:** `SettlementDress._kit` from the settlement's wealth and culture (`data/world/settlement_dress.json`
  `pen_kit`), recorded as `kit` on the dress prop; the build hands VoxelCraft `kit_seed(style, seed)` (a seed from 1000 up).
  Placement, sizes and the `put` call are as they were. Belorgard's rail and trough and the farmsteads' troughs keep their own
  seeds; with a seed under 1000 the style is the seed's (Belorgard's rail is planked, its trough stone).
- **Pictures:** `game/tools/creatures/pen_kit_sheet.gd` (every style and hay from 3 m and 10 m under a noon sun) and
  `game/tools/creatures/settlement_kit_photos.gd` (REALM_REGION=1, the real game: each settlement's rail from 3 m and 10 m,
  its square and a yard, and the wild animals counted in its ring and edge).

## Monsters

A hundred and three monsters (stage four, 2026-12-21), written by `tools/creatures/make_monsters.py` from body plans. `ROSTER.md` lists
each: its size, looks, where it is met, and what was there before.

| File | What it does |
| --- | --- |
| `tools/creatures/monster_kit.py` | The kit; the two-legged plan, faces, twelve clips, eight kinds of attack, weapons; `settle` holds every pose to the ground |
| `tools/creatures/beast_kit.py` | Four legs (over `make_species.quad`), two legs with the body level, wings that fold (skin or feather) |
| `tools/creatures/odd_kit.py` | Serpents, many arms, fliers and hoverers, crawlers, men of stone, and the fair face |
| `tools/creatures/monsters_*.py` | The monsters themselves: goblins, dead, beasts, wild, made, folk |
| `tools/creatures/pymodel.py`, `lineup.py` | The same meshes, paint and poses in numpy: a sheet in seconds, no engine, no slot. For shaping only |
| `game/tools/creatures/monster_sheet.gd` | The sheets that count: a line beside a man, the same in silhouette, every act, faces |
| `game/creatures/monster_look.gd` | What the game asks of a figure: stature, which coat, impact |
| `game/ai/wild_monsters.gd`, `game/world/wilds/wild_bestiary.gd` | Lairs in the open country (region on) |
| `data/monsters/wilds.json` | Where they lie, how many, how far off towns and roads |

- **Clips** every monster has: `stand walk run notice rear strike rear2 strike2 hurt dead rest feed` (fliers also `fly`). `rear` and `rear2` are
  wind-ups played by phase on the fight's clock; the blow lands at 0.58 of `strike`.
- **Looks are coats.** Every look's own pieces (a hood, an axe, a crown) are in the one mesh, and each coat cuts the others' away
  (`Kit.looks`). A mixed band with its leader is one draw call. `leader` names the leader's coat.
- **`stature`** (height, radius, length, metres), **`impact`** and **`voice`** are written into each file; the game reads them and names no species.
- **To add one:** a function in a `monsters_*.py`, `make_monsters.py <id>`, look with `lineup.py`, bake, look with `monster_sheet.gd`.
  `make_monsters.py --check` fails when a file and its maker differ. A mod pack's own file needs none of this (see "Adding an animal").
- **Strength** of a species with no row of its own in `data/combat/encounter_tuning.json` comes from its archetype's row in `barrow.kinds`.
- **Voices**: `data/ai/animal_voices.json` `kin`, pitched by the creature's own `voice`.

- **Human foes are people.** Near a player (38 m) a bandit, raider, pirate, cultist or tyrant's man is drawn on the people's own sculpted
  figure (`PersonFoe`, `game/world/dungeons/person_foe.gd`): one draw call and one for what he holds, cut on a worker, moved by `RigAnimator` on
  the fight's own clock. Who he is and what he wears: `data/monsters/people.json` (41 looks, named as the coats are). His masks and helms:
  `game/rig/figure/figure_foe_gear.gd`. Further off, and where there is no sculptor, the band's kit crowd stands in: one call for all.
- **Ages.** A kind whose maker sets `extra["ages"]` (the drakes, the wyvern) is met young (0.34), grown and ancient (1.3), named so, with
  health and blows to match; never older than its roof is high. A grown drake is 19 to 20 m from nose to tail.
- **Long bodies** (over 3 m) bite from the jaws and are struck at the flank (`DungeonBestiary._girth`).
- **Falls are checked** at thirteen moments: nothing in the floor, nothing hanging over it (`tools/creatures/floor_check.py` in seconds; `test_creatures` FLOOR).
- **One set of bodies**: the dungeon lane's stand-ins are gone; `test_monster_forms` MF3 fails if a second set comes back.

### What each family is made of, and what it does (round two, 2026-12-22)

- **Stuff** (`tools/creatures/stuffs.py`, table `FAMILY`): each family's mats become a kind the shader knows
  (`CreatureLibrary.KINDS`): veil, slime, flame, water, leaf, scale, membrane, chitin, air, ember, crystal, stone. The veils
  (veil, slime, water, air) are a second, blended surface (`creature_veil.gdshader`); all share `creature_body.gdshaderinc`.
- **`smooth: n`** on a part cuts each quad n by n, rounds it and bends it between two bones; `bulge` says how round (0.7 flesh,
  0.22 beaten plate). **`loose: [root, tip]`** frees what hangs. Hard kinds never move of themselves: on an ember, `loose` is only
  how it burns toward its tip.
- **Moments** (`tools/creatures/moments.py`): `idle` (it sniffs, preens, weeps, scratches, now and then while nobody is about) and
  `signature` (shown once, the first time it sees him, in place of `notice`; up to 1.8 s, during which it does not attack).
  `DungeonBestiary` plays both; a species without them does as before. Human bands have neither: they move as people do.
- **Weight and leaves** (`game/world/dungeons/monster_presence.gd`): whatever stands 3 m or more on its feet throws up dust and shakes
  the lens of a player near it at each step, blow and fall (`PlayerController.add_shake`, nothing under motion reduction). `sheds`
  in a species file is the colour of the leaves it drops. One draw call a lair or level, nothing past 42 m.
- **Roosts** (`game/world/wilds/lair_dress.gd`): a beast 8 m long or more keeps a ring of broken trunks, carcasses and its own shed
  scales. Its lair lies on ground level enough and open enough (`RegionDesign.woods`) for the whole ring. A roost underground, for a
  grown dragon in a dungeon, is not built: the dungeons lane has the measures (34 x 34 m clear, 18 m of air).
- **The Vault Warden**: body `tools/creatures/monsters_boss.py`, driver `game/scenes/dungeon/vault_warden_body.gd`, frames
  `game/tools/creatures/warden_frames.gd`. The fight says which moment he is in; it does not pose him.
- **A change to any species file or to `CreatureLibrary.VERSION` makes its bake stale**: run `bake_creatures.gd [-- only=id,id]`.
- `floor_check.py` does not know the rounded skin: for smooth bodies `test_creatures` FLOOR has the last word.

Decisions (one line each): the djinn is a horned storm, not a lamp genie;
deep-water species (`never_ashore`) have bodies but are not placed yet; a body too tall for a dungeon's roof is drawn as a young one.

## The risen skeleton

`skeleton_risen` is the first undead made with the creature kit: a jointed bone figure 1.72 m high with a villager's shoulder
span, written by `tools/creatures/make_skeleton.py` (run it to rewrite `data/creatures/skeleton_risen.json` and the four outfits;
`--check` says whether the files match). Skull with a hinged jaw, brow ridges and a faint cold light deep in the sockets (the only
emission), a rib cage one can see through, spine, pelvis, collar bones, shoulder blades, long bones with knobbed ends, hands closed
round the people's grip (`life.points` `weapon_r`, `weapon_l`: the middle of the fist, the grip along the hand bone's z).

- **Three variants:** bare (coat `bare`); ragged (outfits `skeleton_rags`, `skeleton_sword`, coat `peat`); mailed (`skeleton_mail`,
  `skeleton_axe`, coat `tomb`). Weapons are outfits, so that a whole crowd of them is still one draw.
- **Mail** is painted with the painter's `"kind": "weave"` spots: rows of rings two texels across, every other row set over by
  half a ring, counted in the strip's own texels (a dark gap under each ring, a pale glint on its crown), rust at the hems and
  round the tears. Any species or outfit can use it.
- **Every piece is rigid on one bone**, so the figure can come apart. The heap, the rise, the fall and the reassembly are written in
  the generator as where each piece lies on the floor, and worked back to joint values there (`locals_of`, `sequence`).
- **Clips:** `stand`, `walk`, `rear` and `strike` (one hand), `rear_2h` and `strike_2h`, `hurt`, `dead` (falls apart, 0.9 s),
  `heap` (bones on the floor, skull uppermost), `rise` (1 s, from the ground up, skull last), `reassemble` (from `dead`, 1.2 s).
  One-shots are played by phase, so the fight sets the clock.
- **It is not named `skeleton` on purpose.** `DungeonBestiary` draws any species the kit has, so that name would have swapped the
  look in by itself. The swap is combat-feel's or scenes'; the hook proposed is in the requests note.
- **Cost:** 2064 triangles bare, 2348 ragged, 2448 mailed; 18 bones. The bare figure is baked. A figure with outfits is built when
  its crowd is first made (1 to 2 s on this PC), so make the crowds while the dungeon loads, not when the first one rises.
- **Pictures:** `game/tools/creatures/skeleton_concept.gd` (sheet beside a villager; `clip=`, `phase=`), and
  `game/tools/creatures/skeleton_frames.gd` (in `scenes/dungeon/dungeon.tscn` under a torch and under cool light;
  `only=variants,heap,rise,idle,walk,blow_1h,blow_2h,hit,fall,reassemble,blow_1h_close,blow_2h_close`; on the vault hall's stone floor near the altar, the lens at a player's eye height 3.5 m off, the close rows 1.8 m off). Frames: `skeleton_concept`, `skeleton_dungeon`,
  `skeleton_poses`, `skeleton_heap` (the folded heap under both lights, and a moment of each blow close). The tool hides the
  hall's scale figure (`ScaleFigure_0`) and the hero.

## Who uses what

- **Bramble** (`game/mounts/horse_body.gd`): gait phase comes from the ride's own stride, so `footfall` and the hooves
  agree. The treads go to the balls of the rider's feet and the reins to his grip sockets, in the same frame, wherever his
  limbs are. The sole comes from his own rest pose, so a change of leg or boot needs no change here. The rest places are
  data (`points`). `hoof_dust.gd` throws grit in the colour of the ground; on setts that is stone, with the stone hoof.
- **Wolves**: `prowl` circling with eyes on the quarry; `crouch` through the wind-up on the attack's own clock (he
  drops, sinks back on his haunches with ears flat and hackles up, and rocks back once more before he goes); `lunge`,
  `recover`, `hurt`, `howl`. The rules turn a circling wolf to face its quarry; it is drawn walking the way it goes.
- **Barrow spider**: `rear` through the wind-up (fore legs high, fangs open); the last `OccupantBody.STRIKE_S` of it is
  the first part of `strike` (higher still, then down), so the fangs land as the rules resolve the blow; `hurt`, `lurk`
  on the ceiling, `dead`.
  Its height for hits still comes from `MonsterRigBuilder`.

- **Tame animals**: cattle, goats and sheep keep to grass (`grass_only`), nobody stands in a tree, one dog greets at a
  time, and a rider is greeted from beside the horse (horses are in the group `horses`).

## Voices

`CreatureVoices` (`game/creatures/creature_voices.gd`) listens for the animals near the local player and asks for a sound;
`WorldAudioBridge` plays it at the animal, on the effects bus, and the caption goes through `SoundBank` like every other.

- **Calls are data:** `data/ai/animal_voices.json` has a row per species: `idle`, `clip` (the cockerel's crow goes with its clip),
  `greet`, `alarm`, `foot`, each with its cues, reach, pauses and caption.
- **Quiet by rule:** 4 s at least between any two idle calls, never the same take twice running, no two of one species together, and
  a caption only within 28 m.
- **Level:** `tools/audio_synth/voice_levels.py` sets every `db` from the measured loudness; `--check` fails if one has drifted.
- **Bramble** nickers when her rider comes back to her and neighs when a fight starts within 25 m (`game/mounts/horse_voice.gd`).
- **Dungeon rats and bats** keep the cues they had.
- **In a fight** (`_fight_voice`): a wolf growls as its wind-up begins, yelps when its hp drops (not twice within 0.45 s) and
  whimpers as it dies; a giant spider hisses and shrieks. Rows `windup`, `hurt`, `kill` in `animal_voices.json`; any kind with
  those rows speaks. Wolves come from the valley's encounters; a dungeon's beasts from `voices.fighters` (rows as a
  bestiary's `get_lock_on_candidates` gives them; AiDirector hands it the valley's barrow) or `watch_fighters(rows)`.

## Standing on stepped ground

`CreatureGround.settle` finds the nearest place and heading where all four feet are on one level (the ground goes in
0.25 m steps). Herds and tame animals use it wherever they are placed and wherever they stop.

## Gates (2026-12-18 round five, on integration cd896c90/4881c47a merged in; test_horse_ride, test_valley_mounts, test_valley_soak, world_audio_bridge, dungeon occupants as of 0c73f7d5)

| Gate | Result |
| --- | --- |
| `creatures/tests/test_creatures.gd` (mirror, tack, planted feet, nothing in the ground, hoofbeats, mod pack) | 182/182 |
| `ai/tests/test_yard_animals.gd` (place, pens as closed rings, terrain digest, level feet, greeting, night, draws) | 19/19 |
| `creatures/tests/test_creature_voices.gd` (with the fight hand-over) | 17/17 |
| `ai/tests/test_wild_keep_out.gd` (rings from the plan, edges at dawn and dusk, walking out) | 8/8 |
| datalint, save_audit --check | 0 errors, OK |
| shipped_cache_check | STALE: all 14 keys, from the pen kit in voxel_craft.gd; the lead rebakes |
| `world/settlement/tests/test_settlement_animals.gd` (cloud F's; region on and off) | 41/41 |
| `world/settlement/dress/tests/test_settlement_dress.gd` | PASS |
| `world/canopy/tests/test_canopy_fade.gd` | 14/14 |
| `world/dungeons/tests/test_ws8_dungeon_occupants.gd` | 11/11 |
| test_ride_pose (legs against the horse as drawn, feet on the treads) | 37/37 |
| test_horse_ride, test_valley_mounts | 39/39, 100/100 |
| test_valley_life, test_ai_round_three, test_combat_brains, test_valley_soak | 17/17, 9/9, 17/17, 9/9 |
| test_world_audio_bridge | 83/83 |

Run before that merge, on integration 0df08346: species hooks 10, lurk lock 6, ranged spells 8, valley barrow 5, casters 27, raw RNG 12
(all pass); data_tools_ci 55/55; test_overhaul_p6b_live_combat 8/10 (P6B-08 and P6B-09, older failures listed in
`docs/prod/combat-feel/README.md`).

Draw calls from eye height, mean and worst of eight headings, with the tame animals and their fences and with them hidden:

| Place | With | Hidden |
| --- | --- | --- |
| Square | 167 / 204 | 162 / 197 |
| Stable paddock | 165 / 228 | 160 / 217 |
| Cow field | 157 / 256 | 151 / 242 |
| Sheep fold | 166 / 230 | 159 / 223 |

Counted again on ef298243, after the goat pen and the sheep fold moved and the cow field shrank (`only=draws`).

## Frames

In `frames/`: `before_and_after`, `bramble_turnaround`, `bramble_at_ease`, `irons_and_dust` (feet on the treads from both sides at
halt, walk, trot, gallop; then the dust), `gaits`, `herd`, `wolf_attack`, `barrow_spider`, `village_and_farm`, `pens`,
`rats_bats_mules`. The barrow and some of the dungeon frames are lit by a lamp the tool brings.

`game/tools/creatures/creature_frames.gd` takes them in the live valley, `vermin_frames.gd` in the dungeon:
`godot --path game --fixed-fps 30 --script res://tools/creatures/creature_frames.gd -- out=<dir> only=turn,gaits,feet,herd,wolf,yard,pens,road,pack,barrow`.
Seed 1 has no pack train; take `pack` with `seed=2`. `only=draws` prints the draw counts. `only=lie,root,dead` shows animals on the ground in play, `only=canopy` the crown cut.

## Where I stopped (round six, 2026-12-18)

Pushed at 138a7b93 (integration 6453f306 merged): pen kit seeded per inn, neat bale stack, pale plank mounting
block, tail locks, lying pig head up with a lighter belly, irons under the boot along the horse's down
(`HorseBody._ball_of`), ride frames with irons close-ups and `ride_measure`. Combat-anim has the seat measurements.
Full state and the next steps: `realm_claude/requests/lead_creatures_6.md`. Still to look at: the rider frames
(`.userdata/ride4`, run under `tools/perf/crash_catch.py`) and the in-game kit photos (`.userdata/kitrun6`), whose
`record:` lines decide the note to cloud F about every settlement sharing one wealth and culture.

## Still open

- **Canopies**: the rule is written (`game/world/canopy/canopy_fade.gd`, `game/shaders/canopy_cut.gdshaderinc`, tested, and seen
  in the valley with `only=canopy`). It is not in the game yet: the tree material is cloud D's and the camera is combat-feel's. The
  patch for the first is in the requests folder; the second calls `CanopyFade.follow` once a frame.
- **The rider's seat** is combat-anim's (now in integration). Seen again 2026-12-18 at walk, trot and gallop from both sides
  and behind (`creature_frames.gd only=ride`): the leather hangs from the saddle to the iron by the boot at every gait; from
  behind the irons sit a hand wide of the boots and the boots ride high (a short, jockey-like leather). The horse's tail at
  the gallop now streams back level (`tail_stream` 0.55) but from straight behind it reads as a dark disc on the rump.
- **Rustic pen kit**: the timber mounting block reads as a dark box at 10 m; the crosswise stacked bales are lumpy.
- **Farm animals have no pain calls in play**, because nothing can hurt them. The takes exist.
- **The skeleton's heap** keeps thigh and shin joined (one chain); the knees are folded flat so the legs lie in the pile.
- **skeleton_risen in play** is combat-feel's mapping in DungeonBestiary (asked 2026-12-18); scenes retakes the vault frames after.
