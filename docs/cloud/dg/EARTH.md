# DG: digging

What a player does, how it works, what is proved and what is not. Code: `game/world/earth/`, `game/scenes/valley/dg/valley_earth*.gd`; numbers and words: `data/ai/earth.json`.

## What he does
- The foreman at the old quarry sells a pick (30) and a spade (14). `[` (pad LB + L3) takes one in hand, again the other, again none.
- Attack is a stroke at the cell he looks at, within 2.6 m. Turf and earth go fast with a spade; stone wants the pick and three blows a cell. A heavy blow takes up to three cells of loose ground.
- Earth is carried as clods (at most 60) and Block puts one back. Twelve cells of stone are a measure of stone, four of iron ore one of iron, five of silver ore one of luxury goods, straight into the one pack. A cell takes one minute of the world's time in earth, three in rock.
- Ore lies in veins through the stone. The stone beside a vein is stained red, so it can be found and followed.
- Roads, water, a building's ground, anything a wall or trunk stands on, and the story's places are refused in words. The town's ground and the farmer's fields can be dug and are a deed (`Dig`) with whoever saw it, once for every dozen cells.
- In a hole he cannot climb out of, [E] helps him out.

## How it works
- The world's ground stays a height table. `EarthStrata` says what lies under it as a function of the seed, so only changed cells are stored (`EarthLedger`).
- Where somebody digs, the 8 m plot is opened: cut out of the terrain's mesh, its height-map nodes sunk 60 m, and its own mesh and collision put in its place (`EarthMesher`). A plot next to a stroke within 0.75 m opens too, so no height map is ever in the way of a hole.
- Whole columns keep the terrain mesher's own faces, so untouched ground in an open plot is drawn as before.
- One worker job at a time makes meshes and shapes; the main thread puts them in place in one step.
- `ValleyWorld.ground_y_at` answers with the dug ground, so all who walk by it do. Workers ask it too: the table behind it is locked.
- Belorgard's height map is in 128 pieces (it was one of a million nodes), so that a hole changes a small one.

## Not in this version
- No collapse (the brief).
- A tool in hand strikes a person with the damage of the weapon he carries, not the tool's own.
- Nobody but the player digs.

## A picture
`game/world/earth/tools/earth_picture.gd` draws a pit and a passage on a made-up page. Seen once under Xvfb (llvmpipe / NOT GPU-verified): the cut is clean and no seam shows against the whole ground. The light in the pit cannot be judged there: the bare scene is too dark throughout.

## Proved on the joined branch
`test_earth_ground` 19 of 19, `test_dg_earth_e2e` 36 of 36 (twice), and `test_dg_bot_e2e` 10 of 10: from New Journey a man buys a pick, follows a seam, sells the iron, raises a hut, sleeps in it, and finds hut and diggings as he left them after ninety days, a save and Continue. Given by code there: coin, timber, where he stands and looks.
