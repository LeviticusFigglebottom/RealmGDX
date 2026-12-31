# What is behind the doors (cloud CT, 31 December)

The lead, from a play of the first preview: "many town buildings and upper floors are empty shells". Measured first, then cured.

## 1. Measured
`game/world/settlement/tools/house_floors.gd` reads the grown voxels: how much floor one reaches from the front door on every storey, and how much of it has something on it
(what stands lower than the ceiling; walls are not counted). Batch 11, wealth 1:

| Houses | On the ground floor | Upstairs |
| --- | --- | --- |
| the hearthfolk's homes (cottage, longhouse) | 38 to 40 m2, 16 to 18 % covered | 33 to 38 m2, 11 to 12 % |
| the old builders' public houses (tavern, guildhall, apothecary, bakery ...) | 7 to 37 m2, 12 to 38 % | 3 to 29 %; **thin: dyeworks, watch house, library, market hall, exchange, theatre** (3 to 5 %) |
| the shops and halls of `culture_halls.gd` | 12 to 60 m2, 8 to 28 % | bank house 45 m2 and taberna 31 m2 with **no way up** |
| **the peoples' own homes, temples and halls** (`culture_forms.gd`) | **8 to 64 m2, 2 to 7 % for the large ones**: a fire, a bed, a chest and a stool, whatever the size | insula 33 and 31 m2, broch 16 and 13: **no way up** (what the probe calls a floor in the dome house and the wind house is the space under the dome and the scoop: no rooms) |

These forms are the inns, guildhalls, courthouses and almshouses of nine peoples too (`settlement_rules.json`, `swap`), so nearly every town but the hearthfolk's was empty inside.

## 2. The cure
- **`HouseFill`** (`game/world/interiors/house_fill.gd`) furnishes a grown form by a table, `data/themes/fantasy/towns/house_fill.json`: for each kind its pieces in order, and by wealth how much of the floor they may
  take (9 to 17 %). A new kind or another theme is a row in the table.
- **What never gets worse:** three metres by three of open floor, a way of one metre to everything one could walk to and to the front of every new piece, the door, the fire, the places of those who work there, the windows.
  What the builder drew stays where it was.
- **Stairs** where a floor had no way up: insula (two flights), bank house, taberna. A metre wide, along a wall, with a rail round the hole; the rooms over them are furnished too.
- **One bake:** the Flagon's hall carries the journey's number in its key (`tavern_hall ... rooms4`), so its shipped prefab is baked once more; it is the same hall.
- **Only in new journeys.** It is number 4 of `RoomsSwitch` (`LIVED_IN`); 2 is the Flagon's upper floor (ROOMS), 3 is kept for the seats at their tables (ROOMS, `prod-rooms-shell`). A journey already begun keeps its houses to
  the voxel, and so do all other kinds of house: only the kinds of the table carry the number in their cache's key.

## 3. Proved
`game/world/settlement/tests/test_house_fill.gd`, every kind of the table, with planted faults. What ran on which sha stands in `STATUS_CT.md`.

## 4. Not done
- The broch's two upper floors and the stable yard's loft still have no way up. A straight flight does not fit in a round tower beside its beds (tried): it wants a stair along the wall, drawn by its own builder.
- The thin upper floors of the old builders' houses (table above).
- A house does not know yet what it is used as: an inn in a villa has a villa's rooms.
- Pictures: `docs/cloud/ct/insides/insula_roundhouse_villa_llvmpipe_NOT_GPU.jpg` (llvmpipe, **NOT GPU-verified**; left from above with the roof cut off, right from the door). For the PC: the same three in the game, by day and at eight in the evening, and the insula's stairs from below and above.
