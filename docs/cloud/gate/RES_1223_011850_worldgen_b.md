# Result 1223_011850_worldgen, GT3's part (closed 02:05 UTC: replaced by 1223_015353_worldgen on cbc5deff)
- 06fad1b3 with GT4's rename in region_pager.gd (the commit does not compile without it), Godot 4.8-beta5 Linux headless (no GPU), 3 other jobs beside. Only test_country_holds with cold=1 came to its end; the others were stopped for the newer commit.

test_country_holds cold=1: **13 of 18**, every line:
```
ERROR: Couldn't open directory at path "user://cache".
   at: get_files_at (core/io/dir_access.cpp:574)
   GDScript backtrace (most recent call first):
       [0] _run (res://world/region/tests/test_country_holds.gd:107)
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     53 sites, 68 kinds of house in the country, 38 of them near home; the largest place settlement_hamlet_1_c, 12 kinds, 677 m off
ok   C1 every silhouette stands after 158.3 s; at most 36 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 26 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
FAIL C3 house by house it is the one made in plan order (15412 corners; no colour further off than 0.6953)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
FAIL C5 every site whole or a silhouette, never neither or both, in every frame of the ride (11 frames bad; first: settlement_hamlet_3_g-1_-2 both at 583 m)
     turned whole at (m): { "poi_shipwreck_319_-477": 496.303924003646, "settlement_hamlet_1_g0_2": 425.891260726875, "poi_waystation_-155_-564": 352.563874243708, "settlement_hamlet_2_c": 479.945821762085, "settlement_hamlet_2_g-1_-1": 527.154253446438, "settlement_hamlet_1_g1_0": 339.667201616411, "settlement_hamlet_1_g-1_0": 343.753601074219, "settlement_hamlet_1_c": 292.376251220703, "settlement_hamlet_1_g0_0": 309.895567237927, "settlement_hamlet_1_g0_-1": 323.051212220163, "settlement_hamlet_1_g1_-1": 324.838579005068, "settlement_hamlet_1_g-1_-1": 335.39599609375, "settlement_hamlet_1_g2_-1": 350.197902444823, "settlement_hamlet_1_g-1_-2": 333.496678761131, "poi_hermit_hut_-84_-762": 351.988038164098, "poi_outlying_farm_-159_-647": 270.675299969043, "settlement_hamlet_1_g-1_-3": 342.084014892578, "poi_monster_nest_169_-770": 328.187304258468 }
ok   C5 settlement_hamlet_1_c turned whole 292 m before the rider
FAIL C6 the second visit holds 36 houses at most, the first 42
ok   C6 home again, 30 and 30 houses are held (near home: 38); static memory 3534 and 3571 MB
FAIL C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ValleyWorld arrival: @CharacterBody3D@11940 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@11940 set down at (60.00, 26.75, -700.00) after 29.8 s
     the card said: What stands close by is being raised: 0 of 12 kinds of building have their timbers up. / What stands close by is being raised: 1 of 12 kinds of building have their timbers up. / What stands close by is being raised: 2 of 12 kinds of building have their timbers up. / What stands close by is being raised: 3 of 12 kinds of building have their timbers up. / What stands close by is being raised: 4 of 12 kinds of building have their timbers up. / What stands close by is being raised: 5 of 12 kinds of building have their timbers up. / What stands close by is being raised: 6 of 12 kinds of building have their timbers up. / What stands close by is being raised: 7 of 12 kinds of building have their timbers up. / What stands close by is being raised: 8 of 12 kinds of building have their timbers up. / What stands close by is being raised: 9 of 12 kinds of building have their timb
ok   C7 the card says what is being built, in 14 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 29.8 s, and it stands whole
FAIL C5 planted, each house four seconds slow to read: whole only 0 m off, and its silhouette till then
COUNTRY HOLDS: FAIL (13/18)
```
