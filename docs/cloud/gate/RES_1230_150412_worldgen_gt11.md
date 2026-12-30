# Result 1230_150412_worldgen_gt11 (part, 1 to come, 17:44 UTC, by GT11)
- branch: claude/prod-worldgen-four-try1 @ 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 16 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 15:12 UTC: test_map_rim, test_wide_country, test_region_sites, test_roadside, test_quarter_edge_places, test_settlement_dress, test_hamlets_whole, test_hamlet_book, test_quarters, test_dress_countries, test_biome_looks, test_post_rail, test_we_settlement_sky, test_db_mouths, test_region_pages, test_we_water_unit, test_walk_smooth.** What is not named here is free.

- test_water_unit is not on this commit; test_we_water_unit is run in its place (the one of 1230_015542).
- test_region_sites: the row left is the one of time (a second design 15.1 s, beside other games), red on 62c9a3d8 too; **the ground round the sites is cured.**
- **New since this morning, one kind: a wall cell on a house's door path.** seed 5 settlement_hamlet_5 at (3225.25, -384.25), on the path of _b5 (quarter_edge_places QP3 and dress_countries), and seed 6 hot settlement_hamlet_3 at (225.75, -647.75), on the path of _b4 (dress_countries).
- test_we_settlement_sky: the same numbers as this morning, when it was repeated alone with the same result; not repeated.

**Then (580f8a80, 1230_015542) and now (3d268baf), red rows:**

| suite | then | now | |
|---|---|---|---|
| test_map_rim | 1 | 1 | the same to the digit |
| test_wide_country | 2 | 0 | **cured** |
| test_region_sites | 2 | 1 | 1 row(s) gone; others as they were or nearly |
| test_roadside | 1 | 1 | the same to the digit |
| test_settlement_dress | 3 | 3 | the same to the digit |
| test_hamlets_whole | 1 | 1 | others as they were or nearly |
| test_quarter_edge_places | 1 | 2 | **1 new**; others as they were or nearly |
| test_hamlet_book | 1 | 1 | the same to the digit |
| test_quarters | - | 5 | not run then |
| test_post_rail | 1 | 1 | the same to the digit |
| test_biome_looks | 2 | 2 | others as they were or nearly |
| test_we_settlement_sky | 2 | 2 | the same to the digit |
| test_dress_countries | 15 | 16 | 1 row(s) gone; **2 new**; others as they were or nearly |
| test_we_water_unit | 2 | 1 | 1 row(s) gone; others as they were or nearly |
| test_db_mouths | 1 | 1 | the same to the digit |
| test_region_pages | 6 | 6 | others as they were or nearly |
| test_walk_smooth | 2 | 2 | the same to the digit |

**Every red row uncut, with the indented lines straight before it:**

test_map_rim
```
CHECK FAIL RI5: batch 9's rim is laid into the one grid [{ "ok": true, "error": "" }, 21, 17]
```

test_region_sites
```
farmstead farmstead_484_-35 at (484.0, -35.5), level 32.75 m, facing -x, road road_26, try 6; 13 pads; design setup 8162 ms
       farmstead_484_-35_house cottage seed 22 at (489.00, -41.00) turn 3
       farmstead_484_-35_byre longhouse seed 32 at (489.50, -29.50) turn 3
       farmstead_484_-35_woodpile woodpile seed 81 at (488.50, -45.75) turn 0
       farmstead_484_-35_trough water_trough seed 1 at (483.50, -26.50) turn 3
       farmstead_484_-35_hay hay_rick_and_wain seed 51 at (478.00, -29.00) turn 3
       door (485.50, -41.00), gateway (474.00, -35.50), track ends on the road at (462.50, -35.50), yard [P: (474.0, -48.5), S: (20.0, 26.0)]
FAIL the same seed and plan give the same sites (digest 200f5557bcba0a7b; a second design 15104 ms, its site plan 10559.0 ms)
```

test_roadside
```
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
```

test_settlement_dress
```
settlement_hamlet_1  (trade, scatter): 6 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 12 props, 13 trees, 15 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_2  (iron, street): 6 buildings, 3 homes, 2 ringed yards, 0 paddocks, 2 rings built, 15 props, 13 trees, 13 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_3  (grain, green): 6 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 14 props, 22 trees, 17 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_4  (timber, green): 5 buildings, 3 homes, 0 ringed yards, 1 paddocks, 1 rings built, 10 props, 43 trees, 23 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_5  (grain, cross): 5 buildings, 2 homes, 0 ringed yards, 0 paddocks, 0 rings built, 10 props, 44 trees, 31 pads, rails 1, stalls 0, model repeats 0; rings {  }
     q0: open at (-500.7, 440.2)
     settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     q0: open at (-627.7, -766.7)
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
     settlement_hamlet_1  (timber, green): 5 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 8 props, 42 trees, 18 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_2  (grain, street): 6 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 12 props, 21 trees, 19 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_3  (cloth, scatter): 7 buildings, 4 homes, 0 ringed yards, 0 paddocks, 0 rings built, 9 props, 13 trees, 15 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_4  (fish, scatter): 7 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 14 props, 13 trees, 35 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_5  (iron, street): 6 buildings, 3 homes, 2 ringed yards, 2 paddocks, 4 rings built, 14 props, 13 trees, 25 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in
     settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in
     q0: open at (-41.7, 603.6)
     settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in
     q0: open at (326.2, 1671.1)
FAIL seed 3: the rule holds on 5 settlements (5 breaches)
     door path of settlement_hamlet_1_b1 at (177.5089, -734.1817): height 26.25 -> 26.25, ground 4 -> -1
     door path of settlement_hamlet_1_b1 at (176.5214, -734.3394): height 26.25 -> 26.25, ground 4 -> -1
     door path of settlement_hamlet_1_b2 at (177.2702, -749.7827): height 26.25 -> 26.25, ground 4 -> -1
       dress pad at (181.75, -753.5) r 1.66 y 26.25 ground 17 half (0.0, 0.0) apron 1.0, 5.82 m away
     door path of settlement_hamlet_1_b2 at (176.2818, -749.6308): height 26.25 -> 26.25, ground 4 -> -1
       dress pad at (181.75, -753.5) r 1.66 y 26.25 ground 17 half (0.0, 0.0) apron 1.0, 6.70 m away
     door path of settlement_hamlet_1_b3 at (173.4614, -761.2693): height 26.25 -> 26.25, ground 4 -> -1
       dress pad at (178.75, -759.25) r 1.69 y 26.25 ground 4 half (0.0, 0.0) apron 1.0, 5.66 m away
     door path of settlement_hamlet_1_b4 at (148.5105, -727.8931): height 26.50 -> 26.25, ground 4 -> -1
     door path of settlement_hamlet_1_b4 at (148.0973, -726.9824): height 26.50 -> 26.26, ground 4 -> -1
     door path of settlement_hamlet_1_b4 at (147.6841, -726.0718): height 26.50 -> 26.27, ground 4 -> -1
     door path of settlement_hamlet_1_b4 at (147.2709, -725.1611): height 26.50 -> 26.29, ground 4 -> -1
     door path of settlement_hamlet_1_b4 at (146.8577, -724.2505): height 26.50 -> 26.32, ground 4 -> -1
     door path of settlement_hamlet_1_b5 at (163.3919, -763.5034): height 26.25 -> 26.25, ground 4 -> -1
     door path of settlement_hamlet_1_b5 at (163.4393, -762.5045): height 26.25 -> 26.25, ground 4 -> -1
     street point (170.314, -728.0522): height 26.25 -> 26.25, ground 4 -> -1
     street point (169.3151, -728.0049): height 26.25 -> 26.25, ground 4 -> -1
     street point (168.3162, -727.9576): height 26.25 -> 26.25, ground 4 -> -1
     street point (167.3173, -727.9103): height 26.25 -> 26.25, ground 4 -> -1
     street point (166.3184, -727.863): height 26.25 -> 26.25, ground 4 -> -1
FAIL the planner's streets and door paths keep their level and ground under the dressing (985 points, 17 changed)
```

test_hamlets_whole
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
```

test_quarter_edge_places
```
seed 2 q0: open at (-500.7, 440.2)
     seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     seed 2 q0: open at (-627.7, -766.7)
     seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in
     seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in
     seed 3 q0: open at (-41.7, 603.6)
     seed 3 settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in
     seed 3 q0: open at (326.2, 1671.1)
     seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1)
     seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in
     seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in
     seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6)
     seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3)
     seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
     seed 7 settlement_hamlet_4: q0: street 0 crosses its edge at (-699.4, 1537.2) and is no way in
     seed 7 q0: open at (-702.0, 1538.0)
     seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
FAIL QP1 50 quarters, 33 with a line, 4788 m of it, 76 ways in, 27 open on a side; 19 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in; seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in; seed 3 q0: open at (-41.7, 603.6); seed 3 settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in; seed 3 q0: open at (326.2, 1671.1); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in; seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in; seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6); seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3); seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4); seed 7 settlement_hamlet_4: q0: street 0 crosses its edge at (-699.4, 1537.2) and is no way in; seed 7 q0: open at (-702.0, 1538.0)
FAIL QP3 1 breaches of the dressing's rule: seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
```

test_hamlet_book
```
seed 2  Demo East      iron    night_hammer  Demo East Tanyard, by village: Daghild Svartung [7, 18, "work", "settlement_hamlet_1_b2"], Brandvard Grofing [8, 12, "queue", "settlement_hamlet_1_b11"], Vigbjorn Grofing [8, 12, "queue", "settlement_hamlet_6_b5"]
     seed 2  Demo North-west grain   black_rye     Demo North-west Hearths, by village: Ysolilda Marshcroft [7, 18, "work", "settlement_hamlet_2_b3"], Elfith Cheeseman [7, 18, "work", "settlement_hamlet_2_b7"], Domhnall Duneck [8, 12, "queue", "settlement_hamlet_8_b3"]
     seed 2  Demo South-west fish    cut_nets      Demo East, by hamlet: Jelt van Liswold [7, 18, "work", "settlement_hamlet_3_b2"], Wieline Ruuinga [8, 12, "queue", "settlement_hamlet_3_b6"], Brynborg Grofing [8, 12, "queue", "settlement_hamlet_1_b11"]
     seed 2  Demo South-east timber  hung_saw      Demo South-east Forge, by town: Rosswen Bramblebell [7, 18, "work", "settlement_hamlet_4_b14"], Tamette Tumbledown [8, 12, "queue", "settlement_hamlet_4_b61"], Yarrow Mossdown [7, 18, "work", "settlement_hamlet_9_b0"]
     seed 2  Demo Far       trade   no_driver     Demo Far Pit, by city: Heskwyn Ironbrow [7, 18, "work", "settlement_hamlet_5_b21"], Ostdis Tinshoulder [8, 12, "queue", "settlement_hamlet_5_b93"], Barral Anvilhammer [8, 12, "queue", "settlement_hamlet_11_b5"]
     seed 2  Demo East Tanyard cloth   eleven_sheep  Demo East, by hamlet: Arnbjorn Ormung [7, 18, "work", "settlement_hamlet_6_b0"], Asthild Halling [8, 12, "queue", "settlement_hamlet_6_b4"], Brynborg Grofing [8, 12, "queue", "settlement_hamlet_1_b11"]
     seed 2  Demo North-west Grange grain   black_rye     Demo North-west, by hamlet: Aelia Minuconius [7, 18, "work", "settlement_hamlet_7_b2"], Marcania Curtonius [8, 12, "queue", "settlement_hamlet_7_b5"], Wat Berrics [7, 19, "queue", "settlement_hamlet_2_b0"]
     seed 2  Demo North-west Hearths timber  hung_saw      Demo North-west, by hamlet: Alastal Torbeg [7, 18, "work", "settlement_hamlet_8_b0"], Lilea Drumlie [8, 12, "queue", "settlement_hamlet_8_b4"], Perkin Longshanks [7, 18, "work", "settlement_hamlet_2_b1"]
     seed 2  Demo South-east Forge iron    night_hammer  Demo South-east, by hamlet: Patience Owlshank [7, 18, "work", "settlement_hamlet_9_b1"], Wren Gallhollow [8, 12, "queue", "settlement_hamlet_9_b5"], Fitchia Mosswick [7, 19, "queue", "settlement_hamlet_4_b8"]
     seed 2  Demo South-east Tanyard cloth   eleven_sheep  Demo South-east, by hamlet: Mottie Fiddlewood [7, 18, "work", "settlement_hamlet_10_b0"], Lobbia Hollowwhistle [8, 12, "queue", "settlement_hamlet_10_b5"], Hyssop Fiddlewood [8, 12, "queue", "settlement_hamlet_4_b70"]
     seed 2  Demo Far Pit   stone   sent_back     Demo Far, by hamlet: Iskwyn Bellowsbeard [7, 18, "work", "settlement_hamlet_11_b1"], Barral Anvilhammer [8, 12, "queue", "settlement_hamlet_11_b5"], Dural Flinthand [8, 12, "queue", "settlement_hamlet_5_b70"]
     seed 2  Demo Far Forge iron    night_hammer  Demo Far, by hamlet: Hammdar Bellowsborn [7, 18, "work", "settlement_hamlet_12_b0"], Grunek Quenchhand [8, 12, "queue", "settlement_hamlet_12_b6"], Magdis Tinhand [7, 19, "queue", "settlement_hamlet_5_b15"]
     seed 3  Demo East      iron    night_hammer  Demo East Cross, by village: Mairead Ardbeg [7, 18, "work", "settlement_hamlet_1_b2"], Niallan Achbane [8, 12, "queue", "settlement_hamlet_1_b11"], Ceitag Inverruadh [7, 18, "work", "settlement_hamlet_6_b1"]
     seed 3  Demo North-west timber  hung_saw      Demo North-west Forge, by village: Alastor Dungowan [7, 18, "work", "settlement_hamlet_2_b2"], Ceitean Achbrae [7, 18, "work", "settlement_hamlet_2_b4"], Sorchith Inverbrae [7, 18, "work", "settlement_hamlet_8_b0"]
     seed 3  Demo South-west grain   black_rye     Demo South-east Landing, by hamlet: Spurius Licanius [7, 18, "work", "settlement_hamlet_3_b2"], Tiberius Fulvinius [8, 12, "queue", "settlement_hamlet_3_b4"], Battai Seven Hares [7, 19, "queue", "settlement_hamlet_9_b1"]
     seed 3  Demo South-east cloth   eleven_sheep  Demo South-east Mill, by town: Ulangul Black Foxes [7, 18, "work", "settlement_hamlet_4_b0"], Jalur Nine Mares [7, 19, "queue", "settlement_hamlet_4_b7"], Kedbek Black Foxes [8, 12, "queue", "settlement_hamlet_10_b4"]
     seed 3  Demo Far       trade   no_driver     Demo Far Grange, by city: Ganai White Bulls [7, 18, "work", "settlement_hamlet_5_b17"], Borlun Nine Cranes [8, 12, "queue", "settlement_hamlet_5_b107"], Khultai Nine Hares [8, 12, "queue", "settlement_hamlet_11_b5"]
     seed 3  Demo East Cross trade   no_driver     Demo East, by hamlet: Coinneach Strathross [7, 18, "work", "settlement_hamlet_6_b0"], Deirdre Strathross [7, 18, "work", "settlement_hamlet_6_b2"], Ailsa Achbane [8, 12, "queue", "settlement_hamlet_1_b11"]
     seed 3  Demo North-west Pit stone   sent_back     Demo North-west, by hamlet: Seumas Kindhu [7, 18, "work", "settlement_hamlet_7_b1"], Rannas Drumgowan [8, 12, "queue", "settlement_hamlet_7_b4"], Sianel Kinbrae [7, 19, "queue", "settlement_hamlet_2_b0"]
     seed 3  Demo North-west Forge iron    night_hammer  Demo North-west, by hamlet: Caelal Inverbrae [7, 18, "work", "settlement_hamlet_8_b1"], Domhnall Strathruadh [8, 12, "queue", "settlement_hamlet_8_b4"], Sianel Kinbrae [7, 19, "queue", "settlement_hamlet_2_b0"]
     seed 3  Demo South-east Landing fish    cut_nets      Demo South-east, by hamlet: Sesgul Seven Hares [7, 18, "work", "settlement_hamlet_9_b0"], Tuylun Nine Foxes [8, 12, "queue", "settlement_hamlet_9_b4"], Argtur Three Hawks [8, 12, "queue", "settlement_hamlet_4_b43"]
     seed 3  Demo South-east Mill grain   black_rye     Demo South-east, by hamlet: Khul Nine Bulls [7, 18, "work", "settlement_hamlet_10_b0"], Kedbek Black Foxes [8, 12, "queue", "settlement_hamlet_10_b4"], Jalur Nine Mares [7, 19, "queue", "settlement_hamlet_4_b7"]
     seed 3  Demo Far Grange grain   black_rye     Demo Far, by hamlet: Ulanbek Three Hares [7, 18, "work", "settlement_hamlet_11_b1"], Yes Nine Hares [8, 12, "queue", "settlement_hamlet_11_b5"], Subtur Seven Mares [7, 19, "queue", "settlement_hamlet_5_b13"]
     seed 3  Demo Far Fold  cloth   eleven_sheep  Demo Far, by hamlet: Borlun Seven Rams [7, 18, "work", "settlement_hamlet_12_b0"], Ochir Blue Mares [8, 12, "queue", "settlement_hamlet_12_b5"], Odoene Nine Bulls [8, 12, "queue", "settlement_hamlet_5_b133"]
     seed 5  Demo East      cloth   eleven_sheep  Demo East Landing, by village: Chagtur Seven Foxes [7, 18, "work", "settlement_hamlet_1_b1"], Subtur Nine Bulls [7, 19, "queue", "settlement_hamlet_1_b0"], Sartai Seven Bulls [8, 12, "queue", "settlement_hamlet_6_b4"]
     seed 5  Demo North-west timber  hung_saw      Demo North-west Shrine, by village: Muirag Dunlie [7, 18, "work", "settlement_hamlet_2_b2"], Torquil Strathross [8, 12, "queue", "settlement_hamlet_2_b12"], Bilgai White Hawks [7, 18, "work", "settlement_hamlet_7_b0"]
     seed 5  Demo South-west cloth   eleven_sheep  Demo North-west Shrine, by hamlet: Khultur Blue Hawks [7, 18, "work", "settlement_hamlet_3_b2"], Mertur Nine Cranes [7, 19, "queue", "settlement_hamlet_3_b0"], Khulkei White Hares [8, 12, "queue", "settlement_hamlet_7_b4"]
     seed 5  Demo South-east grain   black_rye     Demo South-east Mill, by town: Temira Nine Mares [7, 18, "work", "settlement_hamlet_4_b0"], Yesjin Three Rams [8, 12, "queue", "settlement_hamlet_4_b46"], Odogul Seven Foxes [8, 12, "queue", "settlement_hamlet_8_b4"]
     seed 5  Demo Far       trade   no_driver     Demo Far Pit, by city: Hakesh Laylani [7, 18, "work", "settlement_hamlet_5_b20"], Yasir Nakhawi [8, 12, "queue", "settlement_hamlet_5_b122"], Feneth Zahrawi [8, 12, "queue", "settlement_hamlet_9_b5"]
     seed 5  Demo East Landing fish    cut_nets      Demo East, by hamlet: Chagjin Seven Hawks [7, 18, "work", "settlement_hamlet_6_b0"], Yes Seven Bulls [8, 12, "queue", "settlement_hamlet_6_b4"], Battai Three Rams [8, 12, "queue", "settlement_hamlet_1_b10"]
     seed 5  Demo North-west Shrine trade   no_driver     Demo North-west, by hamlet: Sarlun White Hawks [7, 18, "work", "settlement_hamlet_7_b1"], Yesene White Hares [8, 12, "queue", "settlement_hamlet_7_b4"], Sinead Strathross [8, 12, "queue", "settlement_hamlet_2_b12"]
     seed 5  Demo South-east Mill grain   black_rye     Demo South-east, by hamlet: Ariene Blue Rams [7, 18, "work", "settlement_hamlet_8_b0"], Odogul Seven Foxes [8, 12, "queue", "settlement_hamlet_8_b4"], Ochirbek Seven Rams [7, 19, "queue", "settlement_hamlet_4_b7"]
     seed 5  Demo Far Pit   stone   sent_back     Demo Far, by hamlet: Raim Jawwi [7, 18, "work", "settlement_hamlet_9_b1"], Samir Zahrawi [8, 12, "queue", "settlement_hamlet_9_b5"], Jabim Ziri [8, 12, "queue", "settlement_hamlet_5_b128"]
     seed 7  Demo East      grain   black_rye     Demo East Cross, by village: Mabbelle Wainwright [7, 18, "work", "settlement_hamlet_1_b3"], Tedard Mason [7, 18, "work", "settlement_hamlet_1_b4"], Yrhild Bjorning [8, 12, "queue", "settlement_hamlet_6_b4"]
     seed 7  Demo North-west fish    cut_nets      Demo North-west Shrine, by village: Godo Honeysett [7, 18, "work", "settlement_hamlet_2_b1"], Perkin Crumb [8, 12, "queue", "settlement_hamlet_2_b11"], Batkei Nine Arrows [8, 12, "queue", "settlement_hamlet_8_b4"]
     seed 7  Demo South-west iron    night_hammer  Demo East Cross, by hamlet: Tetline ter Rietmere [7, 18, "work", "settlement_hamlet_3_b1"], Tjerk van Wilgwerd [8, 12, "queue", "settlement_hamlet_3_b4"], Yrhild Bjorning [8, 12, "queue", "settlement_hamlet_6_b4"]
     seed 7  Demo South-east timber  hung_saw      Demo South-east Tanyard, by town: Aldkin Woodwell [7, 18, "work", "settlement_hamlet_4_b14"], Ethie Mosscombe [8, 12, "queue", "settlement_hamlet_4_b66"], Brandmund Ketung [7, 18, "work", "settlement_hamlet_9_b0"]
     seed 7  Demo Far       trade   no_driver     Demo Far Forge, by city: Maecia Licellius [7, 18, "work", "settlement_hamlet_5_b21"], Gellenia Rutilius [8, 12, "queue", "settlement_hamlet_5_b78"], Sicinania Sabinidius [8, 12, "queue", "settlement_hamlet_11_b6"]
     seed 7  Demo East Cross trade   no_driver     Demo East, by hamlet: Asa Orvung [7, 18, "work", "settlement_hamlet_6_b0"], Yrhild Bjorning [8, 12, "queue", "settlement_hamlet_6_b4"], Hettie Ashfield [7, 19, "queue", "settlement_hamlet_1_b0"]
     seed 7  Demo North-west Fold cloth   eleven_sheep  Demo North-west, by hamlet: Elfa Ashworth [7, 18, "work", "settlement_hamlet_7_b0"], Tib Godmunds [8, 12, "queue", "settlement_hamlet_7_b5"], Lettie Mason [8, 12, "queue", "settlement_hamlet_2_b12"]
     seed 7  Demo North-west Shrine trade   no_driver     Demo North-west, by hamlet: Jaldai Seven Hawks [7, 18, "work", "settlement_hamlet_8_b0"], Batkei Nine Arrows [8, 12, "queue", "settlement_hamlet_8_b4"], Col Mason [8, 12, "queue", "settlement_hamlet_2_b12"]
     seed 7  Demo South-east Tanyard cloth   eleven_sheep  Demo South-east, by hamlet: Asa Ketung [7, 18, "work", "settlement_hamlet_9_b1"], Arnkel Ingling [8, 12, "queue", "settlement_hamlet_9_b5"], Ethie Potter [8, 12, "queue", "settlement_hamlet_4_b70"]
     seed 7  Demo Far Pit   stone   sent_back     Demo Far, by hamlet: Pinaridia Gellonius [7, 18, "work", "settlement_hamlet_10_b0"], Appius Atilius [8, 12, "queue", "settlement_hamlet_10_b5"], Gellia Curtius [8, 12, "queue", "settlement_hamlet_5_b76"]
     seed 7  Demo Far Forge iron    night_hammer  Demo Far, by hamlet: Apulonia Semius [7, 18, "work", "settlement_hamlet_11_b0"], Sextus Sabinidius [8, 12, "queue", "settlement_hamlet_11_b6"], Cluentia Julellius [7, 19, "queue", "settlement_hamlet_5_b16"]
     seed 11  Demo East      fish    cut_nets      Demo East Forge, by village: Branmund Aldkins [7, 18, "work", "settlement_hamlet_1_b1"], Wynric Brookworth [8, 12, "queue", "settlement_hamlet_1_b12"], Wat Tedberts [8, 12, "queue", "settlement_hamlet_6_b5"]
     seed 11  Demo North-west timber  hung_saw      Demo North-west Pit, by village: Asa Fisking [7, 18, "work", "settlement_hamlet_2_b2"], Asa Langing [8, 12, "queue", "settlement_hamlet_2_b11"], Ingia Fiskung [7, 18, "work", "settlement_hamlet_7_b1"]
     seed 11  Demo South-west grain   black_rye     Demo East Forge, by hamlet: Harley Fletcher [7, 18, "work", "settlement_hamlet_3_b2"], Hal Mossworth [8, 12, "queue", "settlement_hamlet_3_b6"], Mab Tedberts [8, 12, "queue", "settlement_hamlet_6_b5"]
     seed 11  Demo South-east iron    night_hammer  Demo South-east Tanyard, by town: Alder Willowby [7, 18, "work", "settlement_hamlet_4_b9"], Kippkin Fiddlewood [8, 12, "queue", "settlement_hamlet_4_b52"], Wimet Nettleroot [8, 12, "queue", "settlement_hamlet_9_b5"]
     seed 11  Demo Far       trade   no_driver     Demo Far Fold, by city: Samir Tarawi [7, 18, "work", "settlement_hamlet_5_b23"], Aman Dhabi [8, 12, "queue", "settlement_hamlet_5_b97"], Postumus Calvonius [8, 12, "queue", "settlement_hamlet_10_b4"]
     seed 11  Demo East Forge trade   no_driver     Demo East, by hamlet: Ysolly Simrics [7, 18, "work", "settlement_hamlet_6_b0"], Radmund Elderford [8, 12, "queue", "settlement_hamlet_6_b4"], Pru Hedgecroft [8, 12, "queue", "settlement_hamlet_1_b11"]
     seed 11  Demo North-west Pit stone   sent_back     Demo North-west, by hamlet: Grimbjorn Hrafnung [7, 18, "work", "settlement_hamlet_7_b2"], Ari Ragnung [8, 12, "queue", "settlement_hamlet_7_b5"], Askel Langing [8, 12, "queue", "settlement_hamlet_2_b11"]
     seed 11  Demo North-west Forge iron    night_hammer  Demo North-west, by hamlet: Dearith Lochandhu [7, 18, "work", "settlement_hamlet_8_b0"], Somhal Achross [8, 12, "queue", "settlement_hamlet_8_b5"], Thrandald Kaldung [7, 19, "queue", "settlement_hamlet_2_b0"]
     seed 11  Demo South-east Tanyard cloth   eleven_sheep  Demo South-east, by hamlet: Wimette Fiddlewood [7, 18, "work", "settlement_hamlet_9_b0"], Wimet Nettleroot [8, 12, "queue", "settlement_hamlet_9_b5"], Kippia Bramblethorn [8, 12, "queue", "settlement_hamlet_4_b62"]
     seed 11  Demo Far Fold  cloth   eleven_sheep  Demo Far, by hamlet: Julinia Flavilius [7, 18, "work", "settlement_hamlet_10_b0"], Postumus Mamilinius [8, 12, "queue", "settlement_hamlet_10_b5"], Fenamir Sabrawi [8, 12, "queue", "settlement_hamlet_5_b89"]
FAIL HB3 54 hamlets of 5 seeds have their matter, each its own; every end by word is reached, every step has a goal  [["seed 2: black_rye twice", "seed 2: hung_saw twice", "seed 2: night_hammer twice", "seed 2: eleven_sheep twice", "seed 2: night_hammer twice", "seed 3: no_driver twice", "seed 3: night_hammer twice", "seed 3: black_rye twice", "seed 3: black_rye twice", "seed 3: eleven_sheep twice", "seed 5: eleven_sheep twice", "seed 5: no_driver twice", "seed 5: black_rye twice", "seed 7: no_driver twice", "seed 7: no_driver twice", "seed 7: eleven_sheep twice", "seed 7: night_hammer twice", "seed 11: no_driver twice", "seed 11: night_hammer twice", "seed 11: eleven_sheep twice"]]
```

test_quarters
```
FAIL seed 1 hamlet_5 is one quarter: []
FAIL seed 1 hamlet_9: no fault ["hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL seed 3 hamlet_3: no fault ["hamlet_3 quarter q0 pens: its middle is a water_trough, not its great_pens"]
FAIL seed 3 hamlet_5 is one quarter: []
FAIL seed 4 hamlet_5 is one quarter: []
```

test_post_rail
```
FAIL Y 2 yards and paddocks: 29 posts, 27 bays, 47 m: 0 rails without two posts, 0 pairs of posts nearer than half a bay, 0 bays too long, 0 left out on a steep step, 0 posts alone, 0 places buried, 0 hanging high; 0 of them begin or end elsewhere than their cells
```

test_biome_looks
```
FAIL the map builds on workers in 44882 ms
FAIL every border changes colour over >= 20 m ([6, 10, 11, 13, 21, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 51, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

test_we_settlement_sky
```
FAIL SS1 seed 4: fair: everybody by their own day  [12 people, 3 out at 11:00]
FAIL SS2 seed 4: a storm: they leave one by one, and within two hours all are under a roof  [3 out as it breaks, 0 at 12:59]
```

test_dress_countries
```
FAIL seed 1 hot: 1 breaches in 5 settlements ["settlement_hamlet_2: pine_a at (-581.25, 44.5) stands on the spoil_heap"]
FAIL seed 2 : 3 breaches in 5 settlements ["q0: open at (-500.7, 440.2)", "settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in", "q0: open at (-627.7, -766.7)"]
FAIL seed 2 frozen: 2 breaches in 5 settlements ["q0: open at (-500.7, 440.0)", "settlement_hamlet_5: thicket at (-2879.0, -1792.5) stands on the spoil_heap"]
FAIL seed 3 : 5 breaches in 5 settlements ["settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in", "settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in", "q0: open at (-41.7, 603.6)", "settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in", "q0: open at (326.2, 1671.1)"]
FAIL seed 4 : 1 breaches in 5 settlements ["q0: nobody comes from its middle to the way in at (532.0, 60.1)"]
FAIL seed 4 frozen: 1 breaches in 5 settlements ["settlement_hamlet_4: birch_a at (920.25, 1503.75) stands on the hide_frames"]
FAIL seed 5 : 1 breaches in 5 settlements ["settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5"]
FAIL seed 5 frozen: 4 breaches in 5 settlements ["settlement_hamlet_2: birch_a at (734.75, -242.0) stands on the spoil_heap", "settlement_hamlet_5: q0: street 1 crosses its edge at (3222.6, -389.5) and is no way in", "settlement_hamlet_5: q0: street 1 crosses its edge at (3257.8, -376.8) and is no way in", "q0: open at (3223.2, -398.3)"]
FAIL seed 6 : 2 breaches in 5 settlements ["settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in", "settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in"]
FAIL seed 6 hot: 2 breaches in 5 settlements ["settlement_hamlet_3: wall cell at (225.75, -647.75) stands on the door path of settlement_hamlet_3_b4", "settlement_hamlet_3: thicket at (201.75, -637.25) stands on the spoil_heap"]
FAIL seed 7 : 8 breaches in 5 settlements ["settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in", "settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in", "settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in", "q0: nobody comes from its middle to the way in at (650.0, -193.6)", "q0: nobody comes from its middle to the way in at (642.5, -199.3)", "q0: nobody comes from its middle to the way in at (641.1, -201.4)"]
FAIL seed 8 frozen: 1 breaches in 5 settlements ["q0: open at (941.0, 3221.3)"]
FAIL seed 8 hot: 2 breaches in 5 settlements ["settlement_hamlet_5: q0: street 2 crosses its edge at (948.0, 3234.4) and is no way in", "q0: open at (940.8, 3217.3)"]
FAIL seed 11 : 2 breaches in 5 settlements ["settlement_hamlet_1: bench at (-348.75, 548.25) stands in what the plot of settlement_hamlet_1_b0 keeps free", "settlement_hamlet_4: pine_a at (1087.75, -1316.25) stands on the spoil_heap"]
FAIL seed 11 hot: 2 breaches in 5 settlements ["settlement_hamlet_3: q0: street 0 crosses its edge at (231.8, 602.8) and is no way in", "q0: open at (226.4, 608.1)"]
FAIL seed 12 hot: 1 breaches in 5 settlements ["q0: open at (1201.9, 1260.0)"]
```

test_we_water_unit
```
FAIL H (fault) a horse that does not scramble up a bank is caught in the river at 0 places
```

test_db_mouths
```
[FAIL] MO8 2 of 1 stand in a country, no piece in them, the way out leads out -- []
```

test_region_pages
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_af763ab024d38e7446a9214e.bin and user:voxel_field_af763ab024d38e7446a9214e.bin)
FAIL hamlet pads are level (12694 of 236732 cells off their pad's height)
FAIL water lies in its bed: 821953 wet cells, 0 with no ground under the water, 19 standing more than 0.5 m over a dry neighbour; along the river's middle the water is 0.55 m deep at least (0 of 4508 places dry or under 0.5 m)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [5.0, 12.3, 6.9, 11.1, 5.7, 4.7] m; shoulders that end sheer are found (20.2 m)
FAIL the bounds are closed by a rise: at 0 of 1726 places round them (134 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 31 m inside the bounds on average and up to 90 m; mean climb from the foot to the wall 73 m; steepest 2 m climbs 9.2 m at (-304.0, 3698.0) in laurel_forest (a slope, not a wall of blocks)
FAIL each of the 2 highroads that leave the valley runs up a pass: the bed climbs at least -0.1 m in its first 120 m past the bounds, never steeper than 8%
```

test_walk_smooth
```
[FAIL] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.54 of the body's speed, 0 frames a foot jumps
  [FAIL] load@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.56 of the body's speed, 0 frames a foot jumps
```

Still to come: test_walk_smooth (again)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_map_rim | 3d268baf | **FAIL** rc=1 | 71 | 3.3 | 0 | 0 | 0 |
| test_wide_country | 3d268baf | pass | 182 | 3.1 | 0 | 0 | 1 |
| test_region_sites | 3d268baf | **FAIL** rc=1 | 258 | 4.1 | 0 | 0 | 2 |
| test_roadside | 3d268baf | **FAIL** rc=1 | 194 | 3.9 | 0 | 0 | 2 |
| test_settlement_dress | 3d268baf | **FAIL** rc=1 | 319 | 3.2 | 0 | 0 | 2 |
| test_hamlets_whole | 3d268baf | **FAIL** rc=1 | 418 | 3.2 | 0 | 0 | 2 |
| test_quarter_edge_places | 3d268baf | **FAIL** rc=1 | 678 | 3.2 | 0 | 0 | 2 |
| test_hamlet_book | 3d268baf | **FAIL** rc=1 | 401 | 3.2 | 0 | 0 | 2 |
| test_quarters | 3d268baf | **FAIL** rc=1 | 323 | 3.3 | 0 | 0 | 2 |
| test_post_rail | 3d268baf | **FAIL** rc=1 | 113 | 3.8 | 0 | 0 | 2 |
| test_biome_looks | 3d268baf | **FAIL** rc=1 | 222 | 3.1 | 0 | 0 | 2 |
| test_we_settlement_sky | 3d268baf | **FAIL** rc=1 | 112 | 3.2 | 0 | 1 | 2 |
| test_dress_countries | 3d268baf | **FAIL** rc=1 | 699 | 3.2 | 0 | 0 | 2 |
| test_we_water_unit | 3d268baf | **FAIL** rc=1 | 172 | 3.9 | 0 | 0 | 2 |
| test_db_mouths | 3d268baf | **FAIL** rc=1 | 975 | 3.2 | 0 | 0 | 2 |
| test_region_pages | 3d268baf | **FAIL** rc=1 | 1017 | 5.1 | 0 | 1 | 2 |
| test_biome_looks (again) | 3d268baf | **FAIL** rc=1 | 219 | 3.1 | 0 | 0 | 2 |
| test_walk_smooth | 3d268baf | **FAIL** rc=2 | 1068 | 9.3 | 0 | 0 | 0 |

**test_map_rim** @ 3d268baf (rc=1, 71 s)
```
CHECK FAIL RI5: batch 9's rim is laid into the one grid [{ "ok": true, "error": "" }, 21, 17]
TEST map_rim FAIL (11 checks, 1 failed)
```

**test_region_sites** @ 3d268baf (rc=1, 258 s)
```
FAIL the same seed and plan give the same sites (digest 200f5557bcba0a7b; a second design 15104 ms, its site plan 10559.0 ms)
REGION SITES: 1 FAILED
```

**test_roadside** @ 3d268baf (rc=1, 194 s)
```
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
ROADSIDE: 1 FAILED
```

**test_settlement_dress** @ 3d268baf (rc=1, 319 s)
```
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
FAIL seed 3: the rule holds on 5 settlements (5 breaches)
FAIL the planner's streets and door paths keep their level and ground under the dressing (985 points, 17 changed)
SETTLEMENT DRESS: 3 FAILED
```

**test_hamlets_whole** @ 3d268baf (rc=1, 418 s)
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
SUMMARY 1 FAILED
```

**test_quarter_edge_places** @ 3d268baf (rc=1, 678 s)
```
FAIL QP1 50 quarters, 33 with a line, 4788 m of it, 76 ways in, 27 open on a side; 19 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in; seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in; seed 3 q0: open at (-41.7, 603.6); seed 3 settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in; seed 3 q0: open at (326.2, 1671.1); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in; seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in; seed 7 settlement_hamle
FAIL QP3 1 breaches of the dressing's rule: seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
```

**test_hamlet_book** @ 3d268baf (rc=1, 401 s)
```
FAIL HB3 54 hamlets of 5 seeds have their matter, each its own; every end by word is reached, every step has a goal  [["seed 2: black_rye twice", "seed 2: hung_saw twice", "seed 2: night_hammer twice", "seed 2: eleven_sheep twice", "seed 2: night_hammer twice", "seed 3: no_driver twice", "seed 3: night_hammer twice", "seed 3: black_rye twice", "seed 3: black_rye twice", "seed 3: eleven_sheep twice", "seed 5: eleven_sheep twice", "seed 5: no_driver twice", "seed 5: black_rye twice", "seed 7: no_driver twice", "seed 7: no_driver twice", "seed 7: eleven_sheep twice", "seed 7: night_hammer twice", "seed 11: no_driver twice", "seed 11: night_hammer twice", "seed 11: eleven_sheep twice"]]
HAMLET BOOK: 1 FAILED
```

**test_quarters** @ 3d268baf (rc=1, 323 s)
```
FAIL seed 1 hamlet_5 is one quarter: []
FAIL seed 1 hamlet_9: no fault ["hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL seed 3 hamlet_3: no fault ["hamlet_3 quarter q0 pens: its middle is a water_trough, not its great_pens"]
FAIL seed 3 hamlet_5 is one quarter: []
FAIL seed 4 hamlet_5 is one quarter: []
QUARTERS: 5 FAILED
```

**test_post_rail** @ 3d268baf (rc=1, 113 s)
```
FAIL Y 2 yards and paddocks: 29 posts, 27 bays, 47 m: 0 rails without two posts, 0 pairs of posts nearer than half a bay, 0 bays too long, 0 left out on a steep step, 0 posts alone, 0 places buried, 0 hanging high; 0 of them begin or end elsewhere than their cells
```

**test_biome_looks** @ 3d268baf (rc=1, 222 s)
```
FAIL the map builds on workers in 44882 ms
FAIL every border changes colour over >= 20 m ([6, 10, 11, 13, 21, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 51, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

**test_we_settlement_sky** @ 3d268baf (rc=1, 112 s)
```
FAIL SS1 seed 4: fair: everybody by their own day  [12 people, 3 out at 11:00]
FAIL SS2 seed 4: a storm: they leave one by one, and within two hours all are under a roof  [3 out as it breaks, 0 at 12:59]
```

**test_dress_countries** @ 3d268baf (rc=1, 699 s)
```
FAIL seed 1 hot: 1 breaches in 5 settlements ["settlement_hamlet_2: pine_a at (-581.25, 44.5) stands on the spoil_heap"]
FAIL seed 2 : 3 breaches in 5 settlements ["q0: open at (-500.7, 440.2)", "settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in", "q0: open at (-627.7, -766.7)"]
FAIL seed 2 frozen: 2 breaches in 5 settlements ["q0: open at (-500.7, 440.0)", "settlement_hamlet_5: thicket at (-2879.0, -1792.5) stands on the spoil_heap"]
FAIL seed 3 : 5 breaches in 5 settlements ["settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in", "settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in", "q0: open at (-41.7, 603.6)", "settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in", "q0: open at (326.2, 1671.1)"]
FAIL seed 4 : 1 breaches in 5 settlements ["q0: nobody comes from its middle to the way in at (532.0, 60.1)"]
FAIL seed 4 frozen: 1 breaches in 5 settlements ["settlement_hamlet_4: birch_a at (920.25, 1503.75) stands on the hide_frames"]
FAIL seed 5 : 1 breaches in 5 settlements ["settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5"]
FAIL seed 5 frozen: 4 breaches in 5 settlements ["settlement_hamlet_2: birch_a at (734.75, -242.0) stands on the spoil_heap", "settlement_hamlet_5: q0: street 1 crosses its edge at (3222.6, -389.5) and is no way in", "settlement_hamlet_5: q0: street 1 crosses its edge at (3257.8, -376.8) and is no way in", "q0: open at (3223.2, -398.3)"]
FAIL seed 6 : 2 breaches in 5 settlements ["settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in", "settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in"]
FAIL seed 6 hot: 2 breaches in 5 settlements ["settlement_hamlet_3: wall cell at (225.75, -647.75) stands on the door path of settlement_hamlet_3_b4", "settlement_hamlet_3: thicket at (201.75, -637.25) stands on the spoil_heap"]
FAIL seed 7 : 8 breaches in 5 settlements ["settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in", "settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in", "settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in", "q0: nobody comes from its middle to the way in at (650.0, -193.6)", "q0: nobody comes from its middle to the way in at (642.5, -199.3)", "q0: nobody comes from its middle to the way in at (641.1, -201.4)"]
FAIL seed 8 frozen: 1 breaches in 5 settlements ["q0: open at (941.0, 3221.3)"]
FAIL seed 8 hot: 2 breaches in 5 settlements ["settlement_hamlet_5: q0: street 2 crosses its edge at (948.0, 3234.4) and is no way in", "q0: open at (940.8, 3217.3)"]
FAIL seed 11 : 2 breaches in 5 settlements ["settlement_hamlet_1: bench at (-348.75, 548.25) stands in what the plot of settlement_hamlet_1_b0 keeps free", "settlement_hamlet_4: pine_a at (1087.75, -1316.25) stands on the spoil_heap"]
FAIL seed 11 hot: 2 breaches in 5 settlements ["settlement_hamlet_3: q0: street 0 crosses its edge at (231.8, 602.8) and is no way in", "q0: open at (226.4, 608.1)"]
FAIL seed 12 hot: 1 breaches in 5 settlements ["q0: open at (1201.9, 1260.0)"]
SUMMARY FAILED (38 breaches in 180 settlements of 36 countries)
```

**test_we_water_unit** @ 3d268baf (rc=1, 172 s)
```
FAIL H (fault) a horse that does not scramble up a bank is caught in the river at 0 places
```

**test_db_mouths** @ 3d268baf (rc=1, 975 s)
```
  [FAIL] MO8 2 of 1 stand in a country, no piece in them, the way out leads out -- []
SUMMARY: 21/22 PASS, 1 FAIL
```

**test_region_pages** @ 3d268baf (rc=1, 1017 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_af763ab024d38e7446a9214e.bin and user:voxel_field_af763ab024d38e7446a9214e.bin)
FAIL hamlet pads are level (12694 of 236732 cells off their pad's height)
FAIL water lies in its bed: 821953 wet cells, 0 with no ground under the water, 19 standing more than 0.5 m over a dry neighbour; along the river's middle the water is 0.55 m deep at least (0 of 4508 places dry or under 0.5 m)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [5.0, 12.3, 6.9, 11.1, 5.7, 4.7] m; shoulders that end sheer are found (20.2 m)
FAIL the bounds are closed by a rise: at 0 of 1726 places round them (134 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 31 m inside the bounds on average and up to 90 m; mean climb from the foot to the wall 73 m; steepest 2 m climbs 9.2 m at (-304.0, 3698.0) in laurel_forest (a slope, not a wall of blocks)
FAIL each of the 2 highroads that leave the valley runs up a pass: the bed climbs at least -0.1 m in its first 120 m past the bounds, never steeper than 8%
REGION PAGES: 6 FAILED
```

**test_biome_looks (again)** @ 3d268baf (rc=1, 219 s)
```
FAIL the map builds on workers in 41813 ms
FAIL every border changes colour over >= 20 m ([6, 10, 11, 13, 21, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 51, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

**test_walk_smooth** @ 3d268baf (rc=2, 1068 s)
```
  [FAIL] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.54 of the body's speed, 0 frames a foot jumps
  [FAIL] load@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.56 of the body's speed, 0 frames a foot jumps
```
