# Result 1223_062155_worldgen (06:41 UTC, by GT3)
- branch: claude/prod-worldgen-near @ f108f742; Godot 4.8-beta5 Linux headless (no GPU), up to 3 other jobs beside; SCRIPT ERROR 0
- test_country_holds, empty: **green**, 0 SCRIPT ERROR
- test_country_holds, warm: **green**, 0 SCRIPT ERROR

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_region_far | PASS | 116 | 3.8 |
| test_town_variants | PASS | 8 | 0.6 |
| test_region_safety | PASS | 167 | 3.3 |
| test_finished_houses | PASS | 20 | 0.8 |
| test_settlement_build | PASS | 88 | 4.0 |
| test_region_sites | PASS | 101 | 2.2 |
| test_region_sweep | PASS | 261 | 2.2 |
| data_tools | PASS | 525 | 1.8 |

test_country_holds, empty:
```
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     53 sites, 68 kinds of house in the country, 38 of them near home; the largest place settlement_hamlet_1_c, 12 kinds, 677 m off
ok   C1 every silhouette stands after 61.8 s; at most 38 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 22 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
ok   C3 house by house it is the one made in plan order (15412 corners, 15412; no colour further off than 0.0000)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
ok   C5 every site whole or a silhouette, never neither or both, in every frame of the ride (0 frames bad; first: )
     turned whole at (m): { "poi_shipwreck_319_-477": 505.784859730109, "settlement_hamlet_1_g0_2": 482.659532804049, "poi_waystation_-155_-564": 434.319830855915, "settlement_hamlet_2_c": 481.921512780671, "settlement_hamlet_2_g-1_-1": 541.431976881408, "settlement_hamlet_1_g1_0": 434.997043932855, "settlement_hamlet_1_g-1_0": 445.324898166897, "settlement_hamlet_1_c": 434.352066277331, "settlement_hamlet_1_g0_0": 452.194141776384, "settlement_hamlet_1_g0_-1": 466.097219917043, "settlement_hamlet_1_g1_-1": 467.653299639114, "settlement_hamlet_1_g-1_-1": 481.625137329102, "settlement_hamlet_1_
ok   C5 settlement_hamlet_1_c turned whole 434 m before the rider
ok   C6 the second visit holds 27 houses at most, the first 34
ok   C6 home again, 19 and 19 houses are held (near home: 38); static memory 3521 and 3544 MB
ok   C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ValleyWorld arrival: @CharacterBody3D@12198 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12198 set down at (60.00, 26.75, -700.00) after 8.7 s
     the card said: What stands close by is being raised: 0 of 12 kinds of building have their timbers up. / What stands close by is being raised: 1 of 12 kinds of building have their timbers up. / What stands close by is being raised: 2 of 12 kinds of building have their timbers up. / What stands close by is being raised: 3 of 12 kinds of building have their timbers up. / What stands close by is being raised: 4 of 12 kinds of building have their timbers up. / What stands close by is being raised: 5 of 12 kinds of building have their timbers up. / What stands close by is being raised: 6 of 12 
ok   C7 the card says what is being built, in 12 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 8.7 s, and it stands whole
ok   C7 while one is held 3 houses are made at a time (1 in play, planted: held_growers = growers)
ValleyWorld arrival: @CharacterBody3D@12198 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12198 set down at (60.00, 26.75, -700.00) after 10.9 s
ok   C8 made while another plays: 1 houses at a time at most (in play 1), 0 frames with the card's budget
ok   C5 planted, each house four seconds slow to read: whole only 0 m off, and its silhouette till then
COUNTRY HOLDS: PASS (20/20)
```

test_country_holds, warm:
```
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     53 sites, 68 kinds of house in the country, 38 of them near home; the largest place settlement_hamlet_1_c, 12 kinds, 677 m off
ok   C1 every silhouette stands after 28.2 s; at most 38 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 36 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
ok   C3 house by house it is the one made in plan order (15412 corners, 15412; no colour further off than 0.0000)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
ok   C5 every site whole or a silhouette, never neither or both, in every frame of the ride (0 frames bad; first: )
     turned whole at (m): { "poi_shipwreck_319_-477": 502.165745449063, "settlement_hamlet_1_g0_2": 481.164528172578, "poi_waystation_-155_-564": 433.066899389029, "settlement_hamlet_2_c": 483.220950843235, "settlement_hamlet_2_g-1_-1": 543.461372538114, "settlement_hamlet_1_g1_0": 434.318125812511, "settlement_hamlet_1_g-1_0": 442.818030347138, "settlement_hamlet_1_c": 423.061118283729, "settlement_hamlet_1_g0_0": 440.805211865886, "settlement_hamlet_1_g0_-1": 454.616400754101, "settlement_hamlet_1_g1_-1": 456.27592714407, "settlement_hamlet_1_g-1_-1": 469.653213500977, "settlement_hamlet_1_g
ok   C5 settlement_hamlet_1_c turned whole 423 m before the rider
ok   C6 the second visit holds 27 houses at most, the first 34
ok   C6 home again, 19 and 19 houses are held (near home: 38); static memory 3449 and 3449 MB
ok   C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ValleyWorld arrival: @CharacterBody3D@12197 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12197 set down at (60.00, 26.75, -700.00) after 9.0 s
     the card said: What stands close by is being raised: 0 of 12 kinds of building have their timbers up. / What stands close by is being raised: 1 of 12 kinds of building have their timbers up. / What stands close by is being raised: 2 of 12 kinds of building have their timbers up. / What stands close by is being raised: 3 of 12 kinds of building have their timbers up. / What stands close by is being raised: 4 of 12 kinds of building have their timbers up. / What stands close by is being raised: 5 of 12 kinds of building have their timbers up. / What stands close by is being raised: 6 of 12 
ok   C7 the card says what is being built, in 13 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 9.0 s, and it stands whole
ok   C7 while one is held 3 houses are made at a time (1 in play, planted: held_growers = growers)
ValleyWorld arrival: @CharacterBody3D@12197 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12197 set down at (60.00, 26.75, -700.00) after 14.0 s
ok   C8 made while another plays: 1 houses at a time at most (in play 1), 0 frames with the card's budget
ok   C5 planted, each house four seconds slow to read: whole only 0 m off, and its silhouette till then
COUNTRY HOLDS: PASS (20/20)
```

## Notes
- **All green: test_country_holds with an empty folder and warm in the same one, and every other suite so far.** On bda6c70a C3, C5 and C6 were red (1223_053021).
- The memory rounds (late_ground, held 8, 1, 3, three times) run alone on the box after the motion suites; they stand here as they come.
- data_tools: 78 of 78 gates.
