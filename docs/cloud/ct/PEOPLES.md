# Ten peoples by eight uses: what stands in their houses (cloud CT, 1 January)

Grown on `claude/cloud-ct-recipe` as a town grows them (`test_house_kinds`, which prints every row with its pieces, poor, plain and rich). Forms from `settlement_rules.json`: a people's homes at plain means, else the form it gives the civic type (shop: the apothecary's). A cell: form, **kinds of pieces / pieces** at plain means. *b*: its builder's own room, the table does not reach it.

| | home | inn | smithy | shop | temple | hall | keep | store |
|---|---|---|---|---|---|---|---|---|
| **hearthfolk** | cottage **8/9** *b*<br>croft **12/13** *b*<br>townhouse **9/12** *b*<br>shop_house **10/13** *b* | inn **5/8** *b* | smithy **6/8** *b* | apothecary **6/6** | temple **5/8** | council_hall **11/13** | palace **2/3** *b* | warehouse **7/16** |
| **clanfolk** | roundhouse **12/16**<br>blackhouse **5/8** | blackhouse **4/5** | smithy **6/8** *b* | apothecary **6/6** | temple **5/8** | broch **6/7** | broch **6/7** | warehouse **7/16** |
| **fenfolk** | stilt_house **9/9**<br>stilt_long **7/10** | stilt_long **5/6** | smithy **6/8** *b* | apothecary **6/6** | eel_house **3/3** | eel_house **3/4** | palace **2/3** *b* | warehouse **7/16** |
| **imperial** | insula **15/25**<br>villa **11/19** | villa **11/22** | smithy **6/8** *b* | apothecary **6/6** | podium_temple **5/8** | council_hall **11/13** | palace **2/3** *b* | warehouse **7/16** |
| **fjordfolk** | boat_longhouse **6/8**<br>stabbur **5/6** *b*<br>naust **4/5** | boat_longhouse **5/7** | smithy **6/8** *b* | apothecary **6/6** | stave_hall **5/8** | stave_hall **5/8** | stave_hall **5/8** | naust **5/7** |
| **wellfolk** | court_house **9/13**<br>dome_house **8/10**<br>wind_house **7/8** | caravanserai **5/7** *b* | smithy **6/8** *b* | apothecary **6/6** | dome_temple **5/7** | court_house **9/12** | dome_temple **5/6** | warehouse **7/16** |
| **steppe_riders** | yurt **7/9**<br>wagon_tent **4/5** | yurt_great **6/6** | smithy **6/8** *b* | apothecary **6/6** | khan_tent **7/11** | khan_tent **8/9** | khan_tent **8/9** | warehouse **7/16** |
| **canopy_kin** | tree_house **2/2** *b*<br>saddle_house **7/7** | saddle_house **4/5** | smithy **6/8** *b* | apothecary **6/6** | spirit_house **2/2** | saddle_house **5/6** | saddle_house **5/6** | warehouse **7/16** |
| **hedgefolk** | burrow **6/6**<br>burrow_long **7/8**<br>hat_house **4/4** *b* | burrow_long **4/5** | smithy **6/8** *b* | apothecary **6/6** | grove_sanctuary **5/9** *b* | burrow_long **5/5** | burrow_long **5/5** | warehouse **7/16** |
| **forgefolk** | hold_house **6/6**<br>vent_house **7/9** | vent_house **3/3** | vent_house **3/4** | apothecary **6/6** | hold_hall **3/11** | hold_hall **4/7** | hold_hall **4/7** | warehouse **7/16** |

## Misses first

| people | use | form | what stands there, plain means |
|---|---|---|---|
| canopy_kin | home | tree_house (its builder alone) | bed 1, chest 1 |
| canopy_kin | temple | spirit_house | candles 1, stool 1 |
| fenfolk | keep | palace (its builder alone) | pallet_bed 1, table 2 |
| hearthfolk | keep | palace (its builder alone) | pallet_bed 1, table 2 |
| imperial | keep | palace (its builder alone) | pallet_bed 1, table 2 |
| fenfolk | temple | eel_house | barrel 1, candles 1, stool 1 |
| forgefolk | inn | vent_house | barrel 1, interior_hearth 1, stool 1 |
| fenfolk | hall | eel_house | lampstand 1, peg_rail 1, stool 2 |
| forgefolk | smithy | vent_house | interior_hearth 1, stool 2, weapon_rack 1 |
| forgefolk | temple | hold_hall | lampstand 8, stool 1, tapestry 2 |
| hedgefolk | home | hat_house (its builder alone) | bed 1, block 1, chest 1, interior_hearth 1 |
| canopy_kin | inn | saddle_house | interior_hearth 1, peg_rail 1, stocked_shelf 1, stool 2 |
| clanfolk | inn | blackhouse | counter 1, interior_hearth 1, stool 2, table 1 |
| fjordfolk | home | naust | boat 1, peg_rail 1, sack 1, stool 2 |
| hedgefolk | inn | burrow_long | bed 1, interior_hearth 1, peg_rail 1, stool 2 |
| steppe_riders | home | wagon_tent | bed 1, chest 2, peg_rail 1, stool 1 |

**Why, and whose:**
- **palace, inn, caravanserai, noble_mansion** (older builders): what one reaches from the door is a court under the open sky, where nothing may be set. They want a plan of their rooms (ROOMS offered plans for inns; the first two are the hearthfolk's).
- **tree_house, hat_house:** no floor is free beside the three metres that stay open. Their own builder's pieces are all there is.
- **smithy** (M4, seven peoples): an open forge, full as it stands; the same room for all seven. Its people's form of it is not built.
- **stabbur, tavern (M4), granary:** left as they are (raised storehouse; full; RoomFit leaves it alone).
- **The cottages** (hearthfolk's croft, cottage, townhouse, shop house) are ROOMS' and CottageInterior's: full, but use and means change little there. Not touched.

## What holds it (each with its planted fault)

| | |
|---|---|
| HK1 | every people has a house for every use, and it can be grown |
| HK2 | the poor's rooms are not the rich's (for what the table furnishes) |
| HK3 | of six homes of one form no two are the same to the piece, and there are four lists or more among them |
| HK4 | a house used for something is another room than a home |
| HF13 | an inn of more floors than one has two guest rooms under its roof, a bed in each, a wall with a door between. **Today that is the imperial insula and the clans' tall house alone**; a one-floor inn has berths or beds in its one room |

Picture: `recipe/inn_shop_guest_room_llvmpipe_NOT_GPU.jpg` (software, the tool's own light, **NOT GPU-verified**): a clan inn, an imperial inn's upper floor, a roundhouse shop, each from above and from the door.
