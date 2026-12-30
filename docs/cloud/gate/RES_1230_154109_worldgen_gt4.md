# Result 1230_154109_worldgen_gt4 (final)
- branch: claude/prod-worldgen-four-try2; run on f32e8a6f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

**GT4 has: the tool zz_9.gd (done, below), test_wall_grain (done, below), test_quarter_edge, test_settlement_looks (to come).** What is not named here is free.

Seen in the tool's lines: seed 1's hamlet_5 (grain, centre a fold) still has neither sheep nor oxen in its flocks, the red row of test_settlement_animals on try1.

zz_9.gd on f32e8a6fbc, all its lines that begin with ZZ, uncut:
```
ZZ rec seed 1 settlement_hamlet_1 trade trade centre market pieces ["hitching_rail", "village_well", "water_trough", "bench", "notice_board", "crates", "lamp_clan", "lamp_clan"] fields [] quarters ["posting_yard/fields/hitching_rail"] inn ["tavern>roundhouse"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "yard_hens x3", "yard_hens x3", "yard_cock x1", "home_cat x1"]
ZZ rec seed 1 settlement_hamlet_2 trade iron centre forge_yard pieces ["forge_yard", "village_well", "water_trough", "bench", "notice_board", "smith_stock"] fields [] quarters ["forge_yard/fields/forge_yard"] inn ["tavern>roundhouse"]
ZZ   flocks ["inn_horses x1", "village_dog x1", "smithy_horse x1", "yard_hens x3", "yard_hens x4", "home_cat x1"]
ZZ seed 1 settlement_hamlet_2_b0 tavern row '' dir (-0.987457, -0.157885): outline 2.02 m off the lane, 0.13 m off the road's edge at (4.7, 4.7) of (4.7, 4.7)
ZZ seed 1 settlement_hamlet_2_b4 blackhouse row '' dir (-0.772062, 0.635547): outline 0.41 m off the lane, 9.73 m off the road's edge at (5.2, 3.0) of (5.2, 3.0)
ZZ rec seed 1 settlement_hamlet_3 trade grain centre green pieces ["mill_stones", "bench", "notice_board", "flail_floor", "lamp_imperial", "lamp_imperial"] fields [[P: (-249.9574, 540.6221), S: (7.92, 7.92)], [P: (-295.6525, 545.8463), S: (7.92, 7.92)]] quarters ["mill_yard/stream/mill_stones"] inn ["tavern>villa"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "granary_oxen x2", "plough_oxen x3", "granary_cat x1", "yard_pigs x1", "yard_hens x3", "yard_hens x3", "yard_cock x1", "home_cat x1"]
ZZ seed 1 settlement_hamlet_3_b1 watermill row '' dir (-0.384639, -0.923067): outline 0.27 m off the lane, 0.83 m off the road's edge at (4.9, -3.8) of (4.9, 3.8)
ZZ rec seed 1 settlement_hamlet_4 trade timber centre timber_yard pieces ["log_pile", "village_well", "water_trough", "bench", "notice_board", "log_pile", "lamp_hedge", "lamp_hedge"] fields [] quarters ["saw_yard/clearing/log_pile"] inn ["tavern>burrow"]
ZZ   flocks ["inn_horses x2", "village_dog x1", "haul_mules x2", "yard_pigs x1", "hill_goats x2", "yard_hens x4", "yard_hens x3", "yard_cock x1", "home_cat x1"]
ZZ seed 1 settlement_hamlet_4_b0 tavern row '' dir (-0.865608, 0.500722): outline 0.64 m off the lane, 0.42 m off the road's edge at (-4.3, 3.8) of (4.3, 3.8)
ZZ seed 1 settlement_hamlet_4_b1 sawmill row '' dir (0.503504, 0.863993): outline 0.58 m off the lane, 0.25 m off the road's edge at (5.0, 4.0) of (5.0, 4.0)
ZZ seed 1 settlement_hamlet_4_b2 burrow_long row '' dir (-0.492919, -0.870075): outline 0.29 m off the lane, 0.25 m off the road's edge at (-5.5, 3.8) of (5.5, 3.8)
ZZ rec seed 1 settlement_hamlet_5 trade grain centre fold pieces ["tree_ring", "village_well", "water_trough", "bench", "notice_board", "beehive_garden", "barrels", "handcart", "lamp_hedge", "lamp_hedge"] fields [] quarters ["orchard_yard/fields/tree_ring"] inn ["tavern>burrow"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "yard_pigs x1", "yard_hens x4", "yard_hens x4", "yard_cock x1"]
ZZ dress seed 2 q0: open at (-500.7, 440.2)
ZZ dress seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
ZZ dress seed 2 q0: open at (-627.7, -766.7)
ZZ rec seed 2 settlement_hamlet_1 trade timber centre timber_yard pieces ["log_pile", "village_well", "water_trough", "bench", "notice_board", "lamp_hedge", "lamp_hedge"] fields [] quarters ["saw_yard/clearing/log_pile"] inn ["tavern>burrow"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "haul_mules x2", "yard_pigs x2", "hill_goats x2", "yard_hens x4", "yard_hens x4", "yard_cock x1"]
ZZ seed 2 settlement_hamlet_1_b1 sawmill row '' dir (0.602746, 0.797933): outline 0.44 m off the lane, 0.53 m off the road's edge at (5.0, 4.0) of (5.0, 4.0)
ZZ seed 2 settlement_hamlet_1_b2 burrow_long row '' dir (-1.0, 0.0): outline 0.17 m off the lane, 3.14 m off the road's edge at (-5.5, -3.8) of (5.5, 3.8)
ZZ seed 2 settlement_hamlet_1_b3 hat_house row '' dir (-0.813439, -0.58165): outline 0.44 m off the lane, 16.96 m off the road's edge at (-3.4, 3.4) of (3.4, 3.4)
ZZ rec seed 2 settlement_hamlet_2 trade grain centre green pieces ["mill_stones", "village_well", "water_trough", "bench", "notice_board", "lamp_fen", "lamp_fen"] fields [[P: (-482.9545, 423.2762), S: (6.48, 6.48)], [P: (-466.9327, 399.6808), S: (7.92, 7.92)]] quarters ["mill_yard/knoll/mill_stones"] inn ["tavern>stilt_long"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "plough_oxen x2", "yard_pigs x2", "yard_hens x3", "yard_hens x4", "yard_cock x1", "home_cat x1"]
ZZ rec seed 2 settlement_hamlet_3 trade cloth centre fold pieces ["shepherd_fold", "village_well", "water_trough", "bench", "notice_board"] fields [] quarters ["fold/goose/shepherd_fold"] inn ["tavern>roundhouse"]
ZZ   flocks ["fold_sheep x6", "inn_horses x1", "village_dog x1", "hill_goats x2", "yard_hens x3", "yard_hens x4", "home_cat x1"]
ZZ rec seed 2 settlement_hamlet_4 trade fish centre well_square pieces ["shepherd_fold", "village_well", "water_trough", "bench", "notice_board", "net_poles", "drying_rack", "lamp_clan", "lamp_clan"] fields [[P: (-663.2129, -1583.218), S: (6.48, 6.48)], [P: (-679.2158, -1578.355), S: (7.92, 7.92)], [P: (-612.0653, -1621.946), S: (7.92, 7.92)]] quarters ["farmyard/fields/shepherd_fold"] inn ["tavern>roundhouse"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "yard_pigs x2", "yard_hens x3", "yard_hens x3", "yard_cock x1"]
ZZ seed 2 settlement_hamlet_4_b3 barn row '' dir (-0.836929, 0.547312): outline 0.27 m off the lane, 1.02 m off the road's edge at (5.2, 3.0) of (5.2, 3.0)
ZZ rec seed 2 settlement_hamlet_5 trade iron centre forge_yard pieces ["spoil_heap", "village_well", "water_trough", "bench", "notice_board", "smith_stock", "lamp_clan", "lamp_clan"] fields [] quarters ["pit_head/clearing/spoil_heap"] inn ["tavern>roundhouse"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "haul_mules x1", "yard_hens x4", "yard_hens x4", "yard_cock x1", "home_cat x1"]
ZZ seed 2 settlement_hamlet_5_b0 tavern row '' dir (-0.82526, 0.564753): outline 0.58 m off the lane, 0.15 m off the road's edge at (4.7, 4.7) of (4.7, 4.7)
ZZ seed 2 settlement_hamlet_5_b2 kiln_works row '' dir (0.536152, -0.844122): outline 0.34 m off the lane, 0.81 m off the road's edge at (-4.5, -4.0) of (4.5, 4.0)
ZZ dress seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in
ZZ dress seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in
ZZ dress seed 3 q0: open at (-41.7, 603.6)
ZZ rec seed 3 settlement_hamlet_1 trade grain centre green pieces ["mill_stones", "bench", "notice_board", "lamp_imperial", "lamp_imperial"] fields [[P: (-56.9228, 520.015), S: (6.48, 6.48)], [P: (-65.5992, 506.0026), S: (7.92, 7.92)]] quarters ["mill_yard/stream/mill_stones"] inn ["tavern>villa"]
ZZ   flocks ["inn_horses x1", "inn_mule x1", "village_dog x1", "granary_oxen x2", "plough_oxen x2", "granary_cat x1", "yard_pigs x2", "yard_hens x3", "yard_hens x4", "yard_cock x1"]
ZZ rec seed 3 settlement_hamlet_2 trade trade centre market pieces ["hitching_rail", "roadside_well", "water_trough", "bench", "notice_board", "crates", "lamp_forge", "lamp_forge"] fields [] quarters ["posting_yard/fields/hitching_rail"] inn ["tavern>vent_house"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "yard_hens x3", "yard_hens x3", "yard_cock x1"]
ZZ seed 3 settlement_hamlet_2_b3 vent_house row '' dir (0.899237, 0.437462): outline 0.45 m off the lane, 8.36 m off the road's edge at (4.4, 4.2) of (4.4, 4.2)
ZZ rec seed 3 settlement_hamlet_3 trade timber centre timber_yard pieces ["log_pile", "village_well", "bench", "notice_board", "log_pile", "plank_stack", "lamp_clan", "lamp_clan"] fields [] quarters ["saw_yard/clearing/log_pile"] inn ["tavern>roundhouse"]
ZZ   flocks ["inn_horses x1", "inn_mule x1", "village_dog x1", "haul_mules x1", "yard_pigs x2", "hill_goats x2", "yard_hens x3", "yard_hens x4", "yard_cock x1"]
ZZ seed 3 settlement_hamlet_3_b1 sawmill row '' dir (0.299628, 0.954056): outline 0.28 m off the lane, 1.97 m off the road's edge at (-5.0, 4.0) of (5.0, 4.0)
ZZ rec seed 3 settlement_hamlet_4 trade cloth centre fold pieces ["shepherd_fold", "village_well", "water_trough", "bench", "notice_board", "lamp_post", "lamp_post"] fields [] quarters ["fold/fields/shepherd_fold"] inn ["tavern>townhouse"]
ZZ   flocks ["fold_sheep x7", "inn_horses x1", "inn_mule x1", "village_dog x1", "hill_goats x2", "yard_hens x4", "yard_hens x3", "yard_cock x1", "home_cat x1"]
ZZ seed 3 settlement_hamlet_4_b1 watchtower row '' dir (0.340536, 0.940232): outline 1.37 m off the lane, 0.42 m off the road's edge at (3.5, 3.5) of (3.5, 3.5)
ZZ seed 3 settlement_hamlet_4_b2 weaver row '' dir (0.948474, -0.316856): outline 2.03 m off the lane, 0.26 m off the road's edge at (-4.7, 4.2) of (4.7, 4.2)
ZZ rec seed 3 settlement_hamlet_5 trade iron centre forge_yard pieces ["spoil_heap", "village_well", "water_trough", "bench", "notice_board", "lamp_clan", "lamp_clan"] fields [] quarters ["pit_head/clearing/spoil_heap"] inn ["tavern>roundhouse"]
ZZ   flocks ["inn_horses x1", "inn_mule x1", "village_dog x1", "haul_mules x1", "smithy_horse x1", "yard_hens x4", "yard_hens x4", "yard_cock x1", "home_cat x1"]
ZZ seed 3 settlement_hamlet_5_b2 smithy row '' dir (0.119895, 0.992787): outline 0.49 m off the lane, 7.96 m off the road's edge at (4.2, 4.0) of (4.2, 4.0)
ZZ seed 3 settlement_hamlet_5_b3 roundhouse row '' dir (0.505767, 0.86267): outline 0.42 m off the lane, 14.47 m off the road's edge at (4.7, 4.7) of (4.7, 4.7)
ZZ dress seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
ZZ rec seed 5 settlement_hamlet_1 trade trade centre market pieces ["hitching_rail", "bench", "notice_board", "crates", "lamp_steppe", "lamp_steppe"] fields [] quarters ["posting_yard/fields/hitching_rail"] inn ["tavern>yurt"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "yard_hens x4", "yard_hens x3", "yard_cock x1", "home_cat x1"]
ZZ seed 5 settlement_hamlet_1_b0 tavern row '' dir (0.698068, 0.716032): outline 1.75 m off the lane, 0.40 m off the road's edge at (-3.5, -3.145) of (3.5, 3.7)
ZZ seed 5 settlement_hamlet_1_b3 yurt row '' dir (-0.681922, 0.731425): outline 0.34 m off the lane, 12.99 m off the road's edge at (-3.5, 3.7) of (3.5, 3.7)
ZZ seed 5 settlement_hamlet_1_b4 wagon_tent row '' dir (-0.698064, -0.716035): outline 0.88 m off the lane, 0.11 m off the road's edge at (2.7, 4.4) of (2.7, 4.4)
ZZ rec seed 5 settlement_hamlet_2 trade cloth centre fold pieces ["hide_frames", "roadside_well", "water_trough", "bench", "notice_board", "handcart", "lamp_fjord", "lamp_fjord"] fields [] quarters ["hide_yard/goose/hide_frames"] inn ["tavern>stabbur"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "hill_goats x2", "yard_hens x3", "yard_hens x3", "yard_cock x1"]
ZZ seed 5 settlement_hamlet_2_b2 tannery row '' dir (-0.203254, -0.979126): outline 0.41 m off the lane, 23.61 m off the road's edge at (5.3, 4.3) of (5.3, 4.3)
ZZ rec seed 5 settlement_hamlet_3 trade stone centre shrine_close pieces ["spoil_heap", "village_well", "water_trough", "bench", "notice_board", "handcart"] fields [] quarters ["pit_head/clearing/spoil_heap"] inn ["tavern>stilt_house"]
ZZ   flocks ["village_dog x1", "haul_mules x2", "hill_goats x2", "yard_hens x3", "yard_hens x4", "home_cat x1"]
ZZ seed 5 settlement_hamlet_3_b0 tavern row '' dir (0.984699, 0.174263): outline 0.19 m off the lane, 1.56 m off the road's edge at (4.3, 4.4) of (4.3, 4.4)
ZZ seed 5 settlement_hamlet_3_b3 stilt_house row '' dir (0.304771, -0.952426): outline 0.34 m off the lane, 19.36 m off the road's edge at (4.3, 4.4) of (4.3, 4.4)
ZZ rec seed 5 settlement_hamlet_4 trade timber centre timber_yard pieces ["log_pile", "roadside_well", "bench", "notice_board", "lamp_fjord", "lamp_fjord"] fields [] quarters ["saw_yard/clearing/log_pile"] inn ["tavern>boat_longhouse"]
ZZ   flocks ["inn_horses x2", "inn_mule x1", "village_dog x1", "haul_mules x1", "yard_pigs x1", "hill_goats x2", "yard_hens x3", "yard_hens x3", "yard_cock x1", "home_cat x1"]
ZZ seed 5 settlement_hamlet_4_b0 tavern row '' dir (0.899759, 0.436387): outline 2.15 m off the lane, 0.07 m off the road's edge at (5.9, 3.4) of (5.9, 3.4)
ZZ seed 5 settlement_hamlet_4_b1 sawmill row '' dir (-0.903103, 0.429424): outline 0.56 m off the lane, 0.23 m off the road's edge at (-5.0, -4.0) of (5.0, 4.0)
ZZ seed 5 settlement_hamlet_4_b2 boat_longhouse row '' dir (-0.9585, 0.285091): outline 0.08 m off the lane, 13.67 m off the road's edge at (-5.9, -3.4) of (5.9, 3.4)
ZZ seed 5 settlement_hamlet_4_b3 stabbur row '' dir (0.205807, 0.978593): outline 3.34 m off the lane, 0.20 m off the road's edge at (-4.0, 3.9) of (4.0, 3.9)
ZZ rec seed 5 settlement_hamlet_5 trade iron centre forge_yard pieces ["forge_yard", "roadside_well", "water_trough", "bench", "notice_board", "smith_stock", "lamp_forge", "lamp_forge"] fields [] quarters ["forge_yard/fields/forge_yard"] inn ["tavern>vent_house"]
ZZ   flocks ["inn_horses x1", "inn_mule x1", "village_dog x1", "smithy_horse x1", "yard_hens x3", "yard_hens x4", "yard_cock x1", "home_cat x1"]
```

test_wall_grain on f32e8a6fbc, RED in WG2 and WG3 (the cottage of the imperial is the one that got worse, 0.1 to 0.4 %; six others lost nearly all their specks), all its lines:
```
     townhouse of the hearthfolk        specks: 3.2 % before, 0.1 % now
     cottage of the imperial            specks: 0.1 % before, 0.4 % now
     tavern of the hearthfolk           specks: 2.1 % before, 0.3 % now
     boat_longhouse of the fjordfolk    specks: 6.9 % before, 0.3 % now
     smithy of the hearthfolk           specks: 2.1 % before, 0.3 % now
     market_hall of the imperial        specks: 7.4 % before, 0.1 % now
     barn of the clanfolk               specks: 3.1 % before, 0.1 % now
ok   WG1 the same buildings but for shades []
FAIL WG2 no speckle up a wall ["cottage of the imperial: 0.004 of 0.001"]
FAIL WG3 without the pass 4 of 7 kinds are speckled
ok   WG4 asked for by the style alone
     it costs at most 1525 ms a building
WALL GRAIN: 2 FAILED
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_9 tool | - | PASS | 359 | 3.2 | 0 | - | f32e8a6f |
| test_wall_grain | - | RED (exit 1) | 198 | 3.0 | 0 | - | f32e8a6f |
| test_quarter_edge | - | PASS | 100 | 3.0 | 0 | - | f32e8a6f |
| test_settlement_looks | - | RED (exit -15) | 12 | 1.1 | 0 | - | f32e8a6f |

test_wall_grain, the failing lines:
```
FAIL WG2 no speckle up a wall ["cottage of the imperial: 0.004 of 0.001"]
FAIL WG3 without the pass 4 of 7 kinds are speckled
```

test_settlement_looks, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```
