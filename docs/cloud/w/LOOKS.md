# Cloud W looks (part `looks`, branch `claude/cloud-w-looks`)

The owner's binding note (INBOX_W, 2026-12-21 night): "Voxels are the base, not a limit. Where your work defines how
something looks, moves or sounds, describe or build the form that conveys the feeling: finer cells, shaped or smoothed
meshes, secondary motion, light, materials that differ. One family look through palette, light and proportion; detail
follows importance and distance; measure the cost. Nothing should look or play the same as its neighbour."

Nothing here was rendered. This box has no GPU; every look below is **llvmpipe / NOT GPU-verified** at best and in
fact only measured headless (mesh vertices, draw calls by `game/tools/perf/draw_call_count.gd`, tick cost). The PC
judges it: see the Photograph list at the end.

## What changed

| Look | Before | Now | Files |
| --- | --- | --- | --- |
| Siege camp: tents | 7 grey prisms | 7 tents of 5 cuts (4 ridge tents of different length, sag and tied flap; a bell tent; the commander's striped bell tent with a swallow-tailed pennant) and 3 lean-tos; doors turned to the fire. The canvas is a **shaped mesh**: sagging between the poles and in every panel, end walls, the door with one flap rolled and tied, the other let down, a dark inside; bell tents belly between their seams over a scalloped valance; guy lines are thin taut ropes to pegs. Poles, ridge pole, groundsheet, bedding and the lord's chest and helm are voxels | `tools/ai_props/aip_siege.py` (`tent_ridge`, `tent_bell`, `lean_to`, each with a `canvas` spec), `game/scenes/valley/valley_canvas.gd` |
| Siege camp: palisade | 18 cylinders | 8 runs of 3 variants along an arc with a gap for the ram: faceted split stakes (each its own height and lean, cut to a point with the fresh wood showing; shaped), rammed into a thrown-up bank, two rails on bracing posts, rope lashings, shore props (voxels) | `aip_siege.palisade`, `ValleyCanvas.stake` |
| Trebuchet | 4 boxes | sole beams on four solid spoked wheels, raking A-frames to iron bearings, braces, tie beam, a windlass with its spokes and the rope wound on, the sling trough, a pile of stone shot; the **arm throws** every 48 s (the counterweight drops, the long end whips over in about a second, rocks to rest) and is **winched back** slowly; the counterweight hangs plumb from its hinge throughout | `aip_siege.trebuchet_frame/arm/cw`, `valley_siege_props.gd` `arm_angle` |
| Ram | prism + cylinder | a "cat": a timber frame on four solid wheels, rafters, king posts and a ridge beam, under a steep roof of **wet hides in lapped courses, laced down** (shaped); the bark-on log with iron bands and an iron-shod head hangs on two chains and **sways** | `aip_siege.ram_shed/ram_log`, `ValleyCanvas._hide_roof` |
| Camp fire | none | a ring of fire-blackened stones, split logs in a star, glowing embers (glow voxels), a tripod with a pot on its chain, a sitting log, stacked wood; a **warm omni light that flickers** (15 Hz) and is dim by day (0.35) and full at night (the atmosphere rig's night factor); **smoke** (the chimneys' `voxel_smoke.gdshader`) | `aip_siege.camp_fire`, `valley_camp_life.gd` |
| Banners | a flat box | a pole and a **cloth that streams downwind** (the shared `wind` global), ripples harder in a gust and droops in a calm; painted on a coarse grid (a band, a chevron, quarterly, a cross, a wavy fess) in the field and charge colours given per banner. One mesh and one material for every banner in the valley (instance uniforms), so they draw instanced. The sellswords' and the muster field's banners use it too | `valley_cloth.gdshader`, `ValleyCampLife.banner`, `ValleySiegeProps.banner` |
| Breach rubble | 4 boxes per breach | fallen ashlar: blocks lying whole, broken across, one tipped on its edge, a fragment of the coursed facing still bonded, mortar dust, a scorched split beam; three different falls; all breaches one mesh | `aip_siege.rubble`, `ValleySiegeProps.set_breaches` |
| Sellswords' / muster tents | grey prisms | the camp's tents, the cut chosen by name and place so neighbours differ, each with its canvas | `ValleySiegeProps.tent` |
| Yard kitchen | table, barrel, crate, bench | a waist-high **stone hearth** in courses with a fire well, burning split logs and embers, an iron crane swung over with the pot, a griddle with a loaf, a daubed wattle **smoke hood** on two posts, a bucket and stacked wood; the barrel and a crate of stores either side; a **fire light** (flicker, night) and **smoke out of the hood** | `aip_siege.yard_hearth`, `aip_stations.PLACED["flagon_kitchen"]`, `valley_grounded_props.gd` `_add_life` |
| Wise-woman's bench | table, basket, crate, stool | the table, crate and stool and beside them a **still**: a brick furnace with an ember-lit stoke mouth under an iron lintel, the worm tub of staves and iron hoops brimming with water; and its copper in **fine cells (1/32 m)**: the onion-shaped pot (riveted seams, verdigris at the foot, the cap sealed with dough), the swan neck, the coil spiralling down through the tub (its turns show above the water) and out to a spout over an earthen jar; a small **furnace glow** and a **faint steam** over the tub | `aip_siege.still/still_copper` (meta `cell: 0.5`, `rests_on: still`), `AiVoxelModels.cell_m` |
| The stocks | a standing rig sunk 0.35 m into the ground | a **real kneel** (the hips sunk by the rig's own leg length), bent forward from the hips over the board, the head lifted through the neck hole turning slowly to the passers-by, both arms through the wrist holes; a breath and now and then a tug at the board | `valley_court.gd` `stocks_pose` |
| Road parties' people | all facing back down the road, frozen | each its own way at its own task: the merchant calls to the traveller, the carters tend the load and the wheel (turned to the cart), guards and the road watch stand guard a little turned across the road, the priest kneels, the pilgrims look about; all **breathe and shift their weight**, and turn their heads to the player within 8 m | `valley_road_travel.gd` `folk_task`, `folk_pose`, `_look_yaw` |

Pipelines: voxel props through `tools/ai_props` (`python -I -B tools/ai_props/ai_props.py export|check`) into
`data/ai/voxel_props.json`, meshed by `AiVoxelModels` (the rig material, baked AO) and merged per place with
`AiVoxelModels.merged`; shaped canvas through `ValleyCanvas` (faceted, painted per panel in the same palette, vertex
colours, both sides lit, one material); light and smoke as `SettlementDress` does (no-shadow omni lights faded with
distance, the chimneys' smoke shader on one MultiMesh). New in the pipeline: a model may ask for finer cells (`cell`,
e.g. 0.5) and a placed part that does not touch the ground may rest on its base (`rests_on`; `aip_check` placed rule).

## Cost (measured headless by `game/scenes/valley/tests/test_w_looks.gd`)

| What | Draw calls | Vertices | Notes |
| --- | --- | --- | --- |
| Siege camp, worst of four views from 34 m | 8 (budget 12 of the view's 350; the placeholder camp was some 40) | voxel mesh 270 648 + canvas 21 387 | one merged voxel mesh, one canvas mesh, the arm, the counterweight, the log, banner cloths (instanced) + poles (instanced), the smoke; one omni light (no shadow). Built in about 270 ms once when the siege starts (llvmpipe box). Drawn piece by piece the same camp is 21 calls |
| The camp's moving parts | - | - | 2.3 us a frame for the arm, counterweight, log and light (budget 200 us); asleep past 140 m from the camera |
| Tents as voxel shells (rejected) | - | about 75 000 a tent | why the canvas is shaped: a shaped tent's canvas is about 1 500 |
| Breaches (3) | 1 | 42 248 | three different heaps in one mesh |
| Yard kitchen | 1 + smoke 1, 1 light | 41 296 | the hearth is 31 300 of it |
| Wise-woman's bench with the still | 1 + steam 1, 1 light | 42 320 | the copper in fine cells is 21 456 (detail where it is looked at; the furnace and tub stay at 1/16 m) |

Vertex counts are the voxel mesher's (four per exposed face, no greedy merge). If the PC finds the camp heavy at a
distance, the next step is a far mesh at 1/8 m cells swapped by `visibility_range` (not done).

## Photograph (PC, GPU)

Judge on each: does it read at a glance (tents, engine, fire, still), does the motion feel right (the throw's weight,
the cloth in the wind, the flicker), does it sit in the family (palette, AO, proportion next to the people), and does
anything look the same as its neighbour.

1. **Siege camp by day.** New Journey, "A Land at War", seed 3, Quick Begin. Open the Atlas and travel to the town it
   marks besieged (seed 3: Ulobrook) on day 0. From the notice board walk about 44 m toward the camp to the siege
   lines' banner (the `[E]` siege prompt). 10:00. Frame the lines banner with the palisade, the tents behind and the
   trebuchet to one side, the ram to the other. Then walk to the camp (about 70 m from the board) among the tents.
   Judge: canvas sag and guy lines, the five tent cuts, the stakes' points, the hides on the ram.
2. **The throw.** Same place; watch the trebuchet for a full minute: the arm whipping over, the counterweight
   dropping and hanging plumb, the slow winch back. Judge weight and timing (THROW_PERIOD 48 s; `arm_angle`).
3. **Banners in the wind.** Same place, a windy hour and a calm one (the weather); the lines banner, the camp banner
   and the engine banner should stream the same way and ripple each in its own time.
4. **Camp at night.** Same place at 22:00: the fire's light on the tents nearby, its flicker, the smoke against the
   sky, the embers glowing; nothing else in the camp lit.
5. **Breach rubble.** After choosing ATTACK and winning (or DEFEND and losing) at the siege card: the heap about 26 m
   from the notice board toward the camp; with three breaches the three heaps should differ.
6. **Sellswords' camp.** "A Land at War", seed 7, Quick Begin; from the training yard's centre walk to centre +
   (-9, 0, +7.5) m: the company's tents (different cuts) and its banner streaming.
7. **Yard kitchen.** Belorgard, a fresh New Journey (old_empire, seed 11), next morning 09:00 and again 19:00: the
   Flagon's yard kitchen at about (-16.5, -22) (the prop is placed near there): the hearth, crane and pot, the hood,
   the smoke from it, the fire's light on the cook's face at dusk; the `[E]` cooking prompt still offered in front.
8. **The still.** Belorgard, the wise-woman's bench at about (-22, 15), 09:00 and 21:00: the copper pot, neck and coil
   (fine cells: should read finer than the furnace bricks but in the same palette), the faint steam over the tub, the
   furnace mouth's glow at night.
9. **The stocks.** Lord play (docs/cloud/w/reach: court): sentence a case to the stocks at the bench, then walk to the
   stocks on the green: the prisoner kneeling, bent over the board, head and wrists through it, the head turning;
   from the front and from the side. Judge the hands meet the holes (the board is at 0.62-0.94 m).
10. **Road parties.** A trip with the encounter rate raised (New Journey wizard, travel.encounter_rate 3) until a
    caravan and a pilgrim party are met: the merchant calling, the carters at the wagon, the guards turned across the
    road, the priest kneeling; walk within 8 m and see the heads turn.
