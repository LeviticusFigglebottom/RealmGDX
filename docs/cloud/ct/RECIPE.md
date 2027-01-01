# The recipe: a home gets its life from its people (cloud CT, 1 January)

The lead, 1 January: "every house gets its life from its people ... a table trade x means x family x ONE ODD THING that gives every home something of its own; the twenty commonest trades first, with what stands in the room, what he can do there,
who is at home when. No two neighbours with the same odd thing."

## 1. One source
WORLDGEN's `HouseTrades` (country number 5) says whose house each home is; it is written down with the country. Everything here reads it and adds one field to it, the home's odd thing (`house_odd`), in the same step of the plan. So the people, their
hours, the things in the room and the business that takes the house all say the same, and nothing of it changes under a journey. **A country of number 3 has none of it** (`test_house_recipe` HR5).

| Who | What | Where |
| --- | --- | --- |
| WORLDGEN | the trade, the means, the quarter, the people | `house_trades.gd`, `data/world/house_trades.json` |
| CT | the recipe: what follows from it | `game/world/settlement/house_recipe.gd`, `data/themes/fantasy/towns/house_recipe.json` |
| CT | where there is room for it in a grown house | `game/world/grammar/home_spots.gd` |
| CT | the things, set down in the world, and what he can do with them | `game/world/townlife/home_things.gd`, `home_visits.gd` |
| CT | the models | `tools/ai_props/aip_homes.py` (66, at 1/32 m) |

## 2. The table
A home has up to three things, each on a spot of its own:
- **The work place** (slot `work`): one model for each of thirty-one trades, and three sentences for it: poor, plain, well off.
- **The odd thing** (`odd`): thirty. Twenty belong to trades (the joiner's door to nowhere, the baker's first loaf in its cage, the scribe's chest of letters never sent), ten may be anybody's. `settle` deals them: none beside its like
  within 26 m, its own trade's before anybody's, the one this place has least of first.
- **Who lives there** (`kin`): alone, a pair, children, an old one, many. A table for one; a bench worn to two; a cart with three wheels; a deep chair that looks at the door; boots in a row by size.

**One small thing to do in each home**, at the work place, or at the family's thing where the table does not know the trade: knead the second batch, hold the wheel while the spoke goes in, read a letter back aloud, tell the bees the news. It takes
5 to 30 minutes of his day, once a day, only while the head of the house is in. It pays nothing. **They know him by it at the door from then on** (`again`): "You held that wheel for me. It has not come loose since."

**Who is at home when:** who works at home is at home. Carter, porter, ploughman, boatman and trapper are out at the hours the table gives (`away`), at the houses their trade goes to (`at`: warehouse, granary, market hall ...) or about the middle of the
place, and in at the end of it. It is written into the day of `SettlementPeople.cast`, so the street, the door and the card agree.

**They stand in their own house.** Until now whoever was at home was drawn nowhere. From 16 m before the door the head of the house stands by the work, and up to two others by the odd thing and the family's: the same faces as in the street
(`SettlementCrowd.look_of`), only while their own day has them in and awake (`whereabouts`). Spoken to, the head offers the work, the others have a word of their own. They stand on places the grown house names beside each thing (`HomeSpots`), never in the
way of who comes to look.

**A business in an ordinary home** (TWENTY rows 17 and 18): `TownModel` first takes the home of who does that trade already: the seamstress' house becomes the tailor's. Where the place has no such home it takes the one it always took, and the room
is that trade's all the same (`kinds`). A business keeps its own card and its own things to do.

## 3. Why the things are not grown into the house
The homes of a town are instances of at most a few dozen prefabs (`SettlementPlanner.assign_variants`); a prefab for each odd thing would end that. So the prefab only says **where** something may stand (`meta["spots"]`, for homes of number 5 alone; the
house itself is the same to the voxel), and the things are shared meshes set down from 22 m before the door and taken away at 30 m, one house in half a second.

A spot lies on the floor the door leads to, under the roof, its back to a wall. It keeps off the way in and off every place something is used from, it leaves the open floor of three metres (or as much as there was), and whoever could walk anywhere
before still can. Where three metres and the work place do not both fit, the open floor is two and a half, as upstairs. The home's own things take their places first and its stock furniture goes round them (in a house with stairs of this table, after them). A boat
shed somebody lives in has room for none of it: the boat.

## 4. Two houses that were bare
The tall houses of a clanfolk town (`land_house`, `wynd_house`, number 5) had no row in `house_fill.json`. `land_house` has three furnished floors now, two flights of stairs and two tenants on top. `wynd_house` is too narrow for stairs beside three metres of
floor: its ground floor is furnished, **its upper floors have no way up**.

## 5. How often
Counted in six countries of five presets (1269 homes, `test_house_recipe` prints it): wood carver 108, carter 97, seamstress 74, shepherd 57, scribe 57, spinner 51, baker 49, ploughman 39, weigher 36, net maker 33, herb woman 31, lamp maker 29, saddler 28, rope
maker 27, painter 26, spice seller 25, cloth seller 23, healer 23, boat builder 23, nail maker 22. All twenty are in the table, and eleven more. Three homes in four have a work place of their own; the others have their odd thing and their family's.

## 6. For ROOMS and others
- A new trade: a row in `crafts` and a model of at most 40 x 20 voxels of floor at 1/32 m, its back at -z. `test_house_recipe` says if anything is missing.
- Names, looks and deeds are words of the table, in the theme's data; no code knows a trade.
- **Three homes from within** (spinner, baker, scribe): `docs/cloud/ct/recipe/three_homes_llvmpipe_NOT_GPU.jpg` (llvmpipe, **NOT GPU-verified**, the tool's own lamps). Seen on it: the scribe's shelf stands before half of a woven hanging.
- Pictures of the models: `docs/cloud/ct/recipe/` (the model tool's own drawing, not the game, **NOT GPU-verified**).
