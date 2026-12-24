# DG: digging

What a player does, how it works, what is proved and what is not. Code: `game/world/earth/`, `game/scenes/valley/dg/valley_earth*.gd`; numbers and words: `data/ai/earth.json`.

## What he does
- The foreman at the old quarry sells a pick (30) and a spade (14). `[` (pad LB + L3) takes one in hand, again the other, again none.
- Attack is a stroke at the cell he looks at, within 2.6 m. Turf and earth go fast with a spade; stone wants the pick and three blows a cell. A heavy blow takes up to three cells of loose ground.
- Earth is carried as clods (at most 60) and Block puts one back. Twenty-eight cells of stone are a measure of stone, five of iron ore one of iron, thirteen of silver ore one of luxury goods, straight into the one pack; the line on the HUD counts them ("Pick: iron ore (3 of 5)"). A cell takes a minute of the world's time in earth, eight in rock, fourteen in iron ore, twenty-two in silver.
- Ore lies in veins through the stone. The stone beside a vein is stained red, so it can be found and followed.
- Roads, water, a building's ground, anything a wall or trunk stands on, and the story's places are refused in words. The town's ground and the farmer's fields can be dug and are a deed (`Dig`) with whoever saw it, once for every dozen cells.
- In a hole he cannot climb out of, [E] helps him out.

## Where the ore is
- **Iron** by the old quarry, **silver** on the slope past the watchtower crag: two lodes (`EarthLode`, rows `lodes` in the data). A lode is a few steep sheets of ore, thickest in the middle, bent, with barren pockets and stained (iron) or bleached (silver) stone round them. Where a sheet comes to the day the turf over it is gone, so a stripe of coloured stone can be seen from the grass. It is a pure function of the seed: only what was dug is saved.
- The foreman, asked, tells of both (it goes into the journal). E at the bare stone, with no tool in hand, says what it is and how much of it is gone. Lane N's shift card is as it was.
- Thin wild veins of iron, seldom silver, still run through ordinary stone.
- An outcrop's columns are drawn by their cells (`EarthSnap.o`); the floor under them stays nature's, so nobody's feet notice. Its plots are opened when somebody comes within 150 m, behind other work: opened at once with the world, they held the country's loading back (`test_region_safety` R1 went red).

**What it pays** (`test_dg_ore_e2e` PAY, default journey of 24 December, whose board opens near fair prices; ten hours a day for five days, sold each evening, by a digger who never misses and needs no room for his body, so nobody does better). Honest mixed work: 98 copper a day (`test_n_mixed_week_e2e` on the same tree).

| Where | Copper a day | An hour at the first measure |
|---|---|---|
| Iron seam | 80 | 12 |
| Silver seam | 105 | 13 |
| Plain ground | 25 | 3 |

Until 23 December the board opened at about four times base (honest work 166, iron 280 at twelve cells a measure, silver 286 at twenty); when prices are so dear again, ore pays with them. Before the yields were set, plain ground alone paid 756 on the first day. Cells to a measure and minutes a cell are the two knobs, both in the data.

## The open country
With the country on (`REALM_REGION=1`) every page can be dug. A pit's plots close when their block is let go and open again before anybody is set down there. One may not dig as deep there: the far ground drawn under every page (`RegionPager.far_ground_arrays`) lies 1.5 m and more below the lowest ground of each 8 m square, and must not show in a pit.

## How it works
- The world's ground stays a height table. `EarthStrata` says what lies under it as a function of the seed, so only changed cells are stored (`EarthLedger`).
- Where somebody digs, the 8 m plot is opened: cut out of the terrain's mesh, its height-map nodes sunk 60 m, and its own mesh and collision put in its place (`EarthMesher`). A plot next to a stroke within 0.75 m opens too, so no height map is ever in the way of a hole.
- Whole columns keep the terrain mesher's own faces, so untouched ground in an open plot is drawn as before.
- One worker job at a time makes meshes and shapes; the main thread puts a finished job in place step by step (a plot, a piece of height map, the cut tile), at most 1.5 ms a frame, a plot's own floor before the height map under it sinks. What a worker is given (`EarthLedger.plot_copy`) is kept up to date cell by cell, so starting a job costs the same however much is dug.
- `ValleyWorld.ground_y_at` answers with the dug ground, so all who walk by it do. Workers ask it too: the table behind it is locked.
- Belorgard's height map is in 128 pieces (it was one of a million nodes), so that a hole changes a small one.

**What it costs the main thread** (`test_dg_hold_e2e` HO4, two hundred strokes with 14 plots open, headless): on a quiet box 2.1 ms at the longest, 95 frames in 100 under 2.0 ms; it was 22.9 ms when first measured with many plots (crowded box). A plot's collision lies in sixteen parts and a stroke replaces one or two. On a crowded box handing a task to the pool can alone take 4 to 5 ms, because the woken worker takes the core; the same call took 0.05 ms on the quiet one. `DG_HITCH_MS` sets a wider bound there.

## What a hole is to the rest
Shots stop in its walls and floor. The horse will not go over an edge of more than 1.1 m; from a dug pit she scrambles out over a ledge of that height, as out of water. A pit beside the river stays dry until the bank is cut; then it is swum in, and its floor holds. A man more than two metres down in dug ground is no longer "under the ground" to the net that catches those who fall out of the world (he used to be thrown back up).

## Not in this version
- The country's cut in the drawn ground is checked by node names only; nothing of it has been seen.
- No collapse (the brief).
- A tool in hand strikes a person with the damage of the weapon he carries, not the tool's own.
- Nobody but the player digs.

## A picture
`game/world/earth/tools/earth_picture.gd` draws a pit and a passage on a made-up page. Seen once under Xvfb (llvmpipe / NOT GPU-verified): the cut is clean and no seam shows against the whole ground. The light in the pit cannot be judged there: the bare scene is too dark throughout.

## Proved on the joined branch
`test_earth_ground` 19 of 19, `test_dg_earth_e2e` 36 of 36 (twice), and `test_dg_bot_e2e` 10 of 10: from New Journey a man buys a pick, follows a seam, sells the iron, raises a hut, sleeps in it, and finds hut and diggings as he left them after ninety days, a save and Continue. Given by code there: coin, timber, where he stands and looks.
