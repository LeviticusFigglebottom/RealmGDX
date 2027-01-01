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

## 2. The cure: first the use, then the people's form of it
- **A house is told what it is used as.** The planner knows the civic type of every building (an inn, a guildhall, an almshouse) before a people gives it a form. `HouseFill.tell` writes the use on the house's site; it goes into
  the prefab's key, so an inn in a villa is another house than a home in one. Ten uses: home, inn, shop, hall, temple, library, beds, store, smithy, watch (`use_of`, `uses` in the table).
- **`HouseFill`** (`game/world/interiors/house_fill.gd`) furnishes the grown form by a table, `data/themes/fantasy/towns/house_fill.json`: the pieces of the use, the one that tells the room first; `instead`: this people's form of
  a piece (cushions for benches in a tent); `rooms`: where a form has more than one room, each is for one thing.
- **Pieces that tell a room:** counter with scales and the wares behind it; bar with casks and mugs; three couches round a low table; an account table with chair, scrolls and scales; hearth of a smith with tub and anvil; berths
  behind a screen; a table along the wall with its bench; a rack of drying fish; a loom.
- **Villa:** left where they eat (couches, mosaic, frescoes), right the master's accounts and behind them where they sleep, at the back the shrine of the house. As an inn: taproom, guests' berths, a place to eat, a store. As a
  library and an almshouse it has rooms of its own too.
- **Insula:** below **the shop**: counter, scales, goods, a stool, a chimney by the wall, no fire on the floor; over it the shopkeeper's family; the top floor is **let to two**, with a wall of boards between them: a seamstress, a
  scribe, a soldier on half pay, a fisherman's widow, two porters, a herb woman, by the house's seed.
- **Roundhouse:** one family round one fire: logs in a ring to sit on, a pot on the hearth, everything else along the wall. One walks round the fire; in the insula one goes up.
- **What never gets worse:** three metres by three of open floor, a way of one metre to everything one could walk to and to the front of every new piece, under the roof where the house has a court; the door, the fire, the places
  of those who work there, the windows.
- **Stairs** where a floor had no way up: insula (two flights), bank house, taberna.
- **A house for sale stays bare** (lane X: its buyer furnishes it).
- **Only in new journeys**: number 4 of `RoomsSwitch` (`LIVED_IN`); 2 is the Flagon's upper floor (ROOMS), 3 its benches. A journey already begun keeps its houses to the voxel.
- **One bake:** the Flagon's hall carries the journey's number in its key, so its shipped prefab is baked once more; it is the same hall.

## 3. Where to look (no house needs swapping)
From New Journey, number 3 of the country, laid as the menu lays it (`game/world/settlement/tools/house_census.gd`); metres from Belorgard's square.
| Form, used as | Preset, seed | Place | House | x, z |
| --- | --- | --- | --- | --- |
| **insula, home** (shop below, two tenants on top) | Old Empire 2 | Keluthas | `settlement_hamlet_1_b24` | 269, -440 |
| **insula, inn** | Old Empire 2 | Keluthas | `settlement_hamlet_1_b1` | 276, -475 |
| insula, guild's hall | Free Cities 2 | Halilmere | `settlement_hamlet_2_b13` | -284, 467 |
| **villa, home** | Old Empire 2 | Keluthas | `settlement_hamlet_1_b28` | 258, -436 |
| **villa, inn** | Free Cities 2 | Halilmere | `settlement_hamlet_2_b11` | -306, 470 |
| villa, library; villa, almshouse | Free Cities 2 | Halilmere | `settlement_hamlet_2_b6`; `_b8` | -220, 531; -279, 547 |
| taberna, shop | Old Empire 2 | Keluthas | `settlement_hamlet_1_b9` | 297, -440 |
| **roundhouse, home** | Old Empire 1 | Fenothas | `settlement_hamlet_3_b82` | -450, 261 |
| blackhouse, inn | Old Empire 1 | Fenothas | `settlement_hamlet_3_b10` | -514, 245 |
| broch, home; broch, council hall | Old Empire 1 | Draunbrook; Fenothas | `settlement_hamlet_1_b19`; `settlement_hamlet_3_b4` | 269, -465; -541, 175 |
| boat longhouse, inn; home | Free Cities 2 | Draarwyn | `settlement_hamlet_1_b1`; `_b25` | 543, 60; 485, 12 |
| stave hall, temple | Free Cities 2 | Draarwyn | `settlement_hamlet_1_b6` | 512, 38 |
| podium temple, court of law | Old Empire 2 | Keluthas | `settlement_hamlet_1_b0` | 285, -461 |

**Why an older census named houses a journey does not have:** it laid the country by `RegionDesign.make_plan(seed)` alone. That is a demonstration country with peoples of its own; the menu's journey is laid from the Chronicle's
settlements. For Old Empire 2 none of the 16 houses it names stands in the journey (`test_house_use_live` HU1, its planted row).

## 4. Proved
`game/world/settlement/tests/test_house_fill.gd` (every kind as its own use and as another, every room that is laid out has the piece that tells it, planted faults) and `game/tests/townlife/test_house_use_live.gd` (New Journey: the
census is the journey's; a body goes into the inn and up its stairs). What ran on which sha stands in `STATUS_CT.md`.
**A trap:** the shared live drivers begin with the OLD rooms. A live test sees none of this without `FD.rooms = RoomsSwitch.NEW_JOURNEYS` or `REALM_ROOMS=4`.

## 5. Not done
- The broch's two upper floors and the stable yard's loft have no way up: a straight flight does not fit in a round tower beside its beds (tried); it wants a stair along the wall, drawn by its own builder.
- The thin upper floors of the old builders' houses (table above).
- A business in an ordinary home of another people (a tailor in a yurt) has a home's rooms: the use comes from the building's civic type, not from the day's list of businesses, which changes with the Chronicle.
- Tree house and hat house are as they were.
- Pictures: `docs/cloud/ct/insides/` (llvmpipe, **NOT GPU-verified**).
