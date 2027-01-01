# The bodies of the 88 kinds of place: how to build one

Branch `claude/cloud-y-bodies`. Worked example: the windmill (`game/world/pois/bodies/w/windmill.gd`, W's from now on).

## One kind is one script and one row, both in your lane's own files
Lanes: `y sk w ct dg db u`, `cr` (creatures). Nobody edits another lane's file, so nothing collides.

1. `game/world/pois/bodies/<lane>/<kind>.gd` (`extends RefCounted`, no class_name):
   - `static func draw(c: PoiCanvas, spec: Dictionary) -> void`: the thing itself, in 1/8 m voxels. +Z is its front, `c.gy` the first layer over its floor. `c.vi(x) c.vk(z) c.vy(y)` turn metres into voxels; the primitives are PoiCanvas's (`fill, bands, courses, disc, ring, cone, blob, beam, post`), the ready things PoiSymbols' (`PoiSetpieceGrammar._symbols().draw("tent", c, x, z, rot, {...})`: 70 of them).
   - Shades by role, never by colour: `stone timber plank wall roof door cloth ground path sand snow bone lamp ...` (`data/themes/fantasy/lands/pois/_style.json`). The land and the people choose what a role is: that is how it belongs where it stands.
   - `static func parts(spec) -> Array` and `static func draw_part(id, c, spec) -> void`: what moves, each on its own canvas round its pivot. A part: `{id, at: Vector3 (pivot, metres), axis, half: Vector3, motion: "wind" | "turn" | "sway" | "bob" | "still", rate, amp, when: "always" | "day" | "night" | "work", yaw, solid}`. Sails gather and run down with the wind of the weather.
     Also `flow` (runs along its axis and begins again after `travel` metres: falling water, steam; let its pattern repeat at that length), `toll` (`on: "<choice>"`, `swing_deg`: swings when that act is done and dies away) and `gate` (`travel` metres along its axis while `open`: set `open` from `spec`). A canvas that is not even about its pivot: `half: Vector2` (x, z), `height` over it, `footing` under it. `shown: "night"` or `"day"`: drawn only then. `name` and `drive` are read as `id` and `motion`.
   - What is no voxel (rising water, a mirage's lake): a part `{id, at, node: true, ...}` and `static func node_part(id, spec) -> Node3D`, called on the main thread when it is set down with a display. It must be cheap and bar nobody.
   - A shade no role has: `c.pal.register_group(&"tilework", ["#..."])` in `draw`, then `c.roles["tilework"] = &"tilework"`; 96 shades in all.
   - It runs on a worker: read `spec` and data only, no nodes, no RNG but `c.h c.r01 c.rrange c.rint` or `VoxelVolume.hash3(seed, ...)`.
2. `data/surfacing/bodies/<lane>.json`, a row in `kinds`:

| key | what |
|---|---|
| `half` | [x, z] half extents in metres, 24 at most (wider: parts of a place are several bodies; ask Y) |
| `height` | metres over the floor; no limit under 24 |
| `lay` | `level`: a floor at one height, foundations under it. `open`: things follow the land; ask `c.ground_at(i, k)` for the first free layer of each |
| `ground` | worldgen's word (`rise bank shore cliff roadside ...`); keep it the same as in `data/world/place_ground.json` |
| `spot` | [x, z] where one stands to use it: the place's own point. Keep the way to it from the front open |
| `seen`, `found` | how far off it is drawn, and how far off it counts as found (default: half of `seen`, 160 at most) |
| `people` | `[{hook: "person:miller", look: {role, sex, age_band}, holds, does, hours: [from, to], states, mark}]`; `mark: "tended"`: only while that holds |
| `beasts` | `[{hook: "beast:hen", species, clip}]` |
| `by_card` | choices of its card that are only talk or thought, with no thing to do them at |
| `lean_to` | what a lean-to of CT's yard kit is for there: lambing, herbs, oil, tack, spades, apples, sacks, bunks (`ct_outbuildings.gd`); without it: wood and saws |
| `passes` | default `["state", "land"]`: the ruin cut, moss, snow, drifts laid over what you drew; `[]` if you do it yourself |
| `bands` | hours in which it is another: `[[6, 7], [18, 19]]`; `spec.band` is which one it is, -1 none, and it is grown again when that changes, but never round somebody who stands in it |
| `deep` | foundations deeper than 1 m, for a pit or a cellar |
| `sod` | (Nature) `false`: its earth stays voxels. By itself every place's turf, soil, sand and path become one smooth skin joined to the land's (`PoiSod`), with the country's own grass and flowers on it. Go on drawing them in voxels: the canvas is what tests and hooks read |
| `earth` | more roles that are ground here and nothing built (`["chalk"]`): they join that skin |
| `crag` | roles that are living rock here (`["rubble", "moss"]`): grown as one broken surface like the country's boulders (`PoiCrag`), no cubes. Dressed stone, walls and steps keep their voxels: draw them in another role |
| `crag_soft` | the same, round and not broken: the bark of a great tree |
| `rock` | `true`: what `crag` names is the hill's own stone and is drawn in the ground's material (SLOPES' RockBody: its edges, snow, rain), its shape grown from the voxels |
| `roofs` | `false`: its roofs stay stairs. By itself whatever is drawn in the role `roof` and slopes gets a skin from step to step, in courses, with a cut edge (`PoiRoof`) |
| `tents` | the roles of its tent cloth, e.g. `["canvas", "hide"]`: what slopes in them higher than 0.3 m gets the same skin, without courses |
| `wet` | `false`: no water laid on it. By itself the country's own moving water lies on every open face of the role `water` (`PoiWater.skin`); the voxels are its bed. Falls and rills: `PoiWater.fall`, `PoiWater.sheet` in a `node` part (see `y/waterfall_grotto.gd`) |

Crystals and blades of glass: draw them with `K.prism` (sk/shapes.gd) or tell `PoiGem.told` what was meant and which voxels it took; the voxels stay on the canvas, and what is seen and walked against is the true prism or blade.


Trees, bushes, reeds, flowers and tufts are plants of the country and no voxels: `PoiGreen.put(c, role, x, z, high)`, `PoiGreen.small(c, role, x, z, size)`; roles in `lands/place_greens.json`.

## What you are told (`spec`)
`kind seed biome culture state wear marks facts band extras ground water back_m way relief cause era`
- `state`: intact, occupied, abandoned, ruined. `wear`: 0 new to 1 old, by the seed.
- `marks`: `tended laid looted cleared` (true while they last) and `did`. `PoiBody.did(spec, "help")`: that choice of its card was taken here in the last eight days. **Draw it:** more sacks, an open chest, a filled grave. When a mark changes, the body is grown again and exchanged.
- `facts`: `war famine prosperity`. `PoiBody.land_at(spec, x, z)`: the land over or under the floor there. `PoiBody.steps(c, spec, from, to, wide)`: steps where the ground falls away. **Round every `level` body an earth bank goes down to the land by itself**, on all sides, six metres out at the most, over whatever you left empty; draw steps only where you want stone.
- `water` (its height over the floor), `back_m`, `way`: worldgen's, once its branch is joined; until then NAN, 0, empty.

## Hooks: `c.hook(name, pos, yaw)`
| name | what it does |
|---|---|
| `act:<choice>` | the choice of its card can be done here: within 1.7 m the key says the choice's own words, and E does it |
| `person:<x>`, `beast:<x>` | where a row's person or beast stands |
| `smoke`, `steam` (and `smoke:2` ...) | the game's own chimney smoke rises there, white and lower for `steam`; it leans with the wind. Never build either of blocks |
| `inside`, `way` | the middle of a room, and the points that lead into it (foot of the stair, door): the journey test walks them by keys |
| any other (`mouth`, `chest`, `fire`) | nothing by itself: ask `ValleyPlaces.bodies.hooks_of(place_id, "mouth")`, world position and yaw. DB: hang the dungeon's entrance on `mouth` |

Lamps: `c.lamp_light(role, pos, energy, range)`, role `lamp`, `ember`, `glow` or `crystal`: they burn by night. **Where somebody lives, a window glows:** after you cut the opening, `c.pane(i0, y0, k0, i1, y1, k1)` (a layer one voxel thick) sets the towns' own leaded glass in it, dim by day, lit from dusk; in an abandoned or ruined house it does nothing, so call it always. No colour literal in a script (`theme_lint` counts them).

## What the first look on a real card asked for (lead, 24 December)
- **Two builds are two places.** Seed, land, people, wealth and wear make the plan: wings, floors, which side the yard lies, what stands about and where, one thing of its own. `test_place_bodies` PB13 builds 20 seeds and compares outlines and heights metre by metre; `-- kinds=<kind> layouts=1` asks only that.
- **No rug.** Earth, sand, ash or turf no more than two voxels high frays out at its rim by itself (`"fray": false` in the row leaves it). Lay it thin, let the land show through.
- **No snow in voxels.** The overworld's material lays it, by land and weather; the pass no longer does.
- **Round walls show their courses** (`c.ring`), by themselves. Sails and cloth: plain or in broad stripes.
- **Light:** `lamp_light` burns from half past six; its reach says how far off it still lights (a range of 26 m: over 230 m). Voxels of the roles `lamp`, `ember`, `glow` shine in the far body too.
- **What moves, moves:** steam, drops and smoke as a `node` part (particles, a shader), never as hanging blocks.

## Steps
A riser is **one voxel (0.125 m)**, at least one voxel deep, better 1.5. Two voxels (0.25 m) are his limit on paper and hold him in the living physics. A gap to walk through is 0.75 m wide and 1.75 m high.

## Look at it, prove it
```
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --script res://world/pois/bodies/tools/body_studio.gd \
  -- kinds=windmill out=<dir> n=3 lands=taiga:fjordfolk,fen:fenfolk did=help state=ruined hour=dusk slope=0.08 far=1
godot --headless --path game --script res://tests/wild/test_place_bodies.gd -- kinds=windmill      (or lane=w; without: all)
godot --headless --fixed-fps 60 --path game --script res://tests/wild/test_place_bodies_walk.gd -- kinds=windmill   (the hero's own body: to the spot, each thing, inside, round it; 15 s a kind)
godot --headless --path game --script res://tests/wild/test_place_bodies_stand.gd    (env Y_BODIES=windmill: by keys in the living country; minutes, 4 GB)
```
The studio draws three quarters, a man's eyes at the spot, and 80 m off (can one tell what it is?). `lands=own sheet=1 hours=day,dusk`: one contact sheet a kind, on two lands that name it, sun, sky and lamps as the game's own rig has them at that hour (dusk is 19:30). `lands=own seeds=8`: eight seeds on one land from the same side, the sheet the lead judges by: eight plans, not one plan in eight colours. The test holds each body to: its row; bounds of size; same seed the same, three seeds three bodies; a man can walk up and stand at each thing; every choice of its card has its thing or stands in `by_card`; what is done is seen; people and beasts have their place; on a slope nothing hangs; it lies off the road. Its own planted faults are caught (PB10).

## How it stands in the world
`PoiBody.site` lays it on the ground (sixteen ways tried, the evenest, its back to the wild), `PoiBodyStand` grows it on a worker as a player comes near: its own mesh to 110 m, half-metre cells beyond, solid within 160 m, the same with no display. It tells the ground it holds as the design's sites do (`PoiBody.keep_of`: `keep_rects`, `keep_clear`), and the woods and nature's set pieces keep off it. A place within 20 m of a dungeon's mouth (`design.entrances`) gets none: DB's mouth is its body. Kept by a save through what it is grown from: the seed, the store's marks, the days.
**On worldgen's ground** (`claude/prod-worldgen-places`, PLACES_GROUND.md) a row of `RegionDesign.places` is taken as it lies: middle, floor and yaw are worldgen's, and `spec` tells `ground`, `water`, `back_m`, `way` and in `extras` `span_half lane_half drop_m deck_y edge_z` (heights over your floor). Read, tested on a made-up row, not run on a real country yet.
The four landmarks of Belorgard's own valley (shrine, stones, falls, crag camp) stay what they are.

## Not done yet
`c.flame` is kept but nobody draws a flame yet: use lamps. No body has been seen on a GPU.
