# Result 1223_053021_worldgen (final, replaced by 1223_062155 and stopped there; by GT3)
- branch: claude/prod-worldgen-near @ bda6c70a. Only test_country_holds cold=1 came to its end, and memory_walk for home and village; no SCRIPT ERROR up to there.
- **test_country_holds cold: three rows red: C3 (house by house 15408 corners against 15412 in plan order), C5 (2 frames of the ride with a site both whole and as a silhouette, first settlement_hamlet_2_g-1_2 at 570 m), C6 (the second visit holds 27 houses, the first 34).** One run, beside memory_walk.
```
=== cold
ok   C1 every silhouette stands after 62.5 s; at most 37 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 23 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
FAIL C3 house by house it is the one made in plan order (15408 corners, 15412; no colour further off than 0.5234)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
FAIL C5 every site whole or a silhouette, never neither or both, in every frame of the ride (2 frames bad; first: settlement_hamlet_2_g-1_2 both at 570 m)
ok   C5 settlement_hamlet_1_c turned whole 434 m before the rider
FAIL C6 the second visit holds 27 houses at most, the first 34
ok   C6 home again, 19 and 19 houses are held (near home: 38); static memory 3544 and 3516 MB
ok   C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ok   C7 the card says what is being built, in 13 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 8.8 s, and it stands whole
ok   C7 while one is held 3 houses are made at a time (1 in play, planted: held_growers = growers)
ok   C8 made while another plays: 1 houses at a time at most (in play 1), 0 frames with the card's budget
```
memory_walk, lines "M " without "card buffers", up to the stop:
```
=== place=home 06:18
M menu |  | static 709 (peak so far 709) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6525
M before (home) |  | static 1902 (peak so far 1937) video 0 (peak 0) buffers 0 textures 0 | nodes 6856 objects 24581
M    pager keeps (MB): [[278, "pages"], [278, "_all_blocks"], [278, "_near_blocks"], [278, "_quads"], [219, "site_runs"], [219, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[138, "_surfs"], [53, "_prefabs"], [27, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [38, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 158 in the country's plan, 105 within 600 m of the player, 109 grown; growth or cache read median 256 ms, one in ten over 539, worst 790; packed away 0 MB
M    houses held whole now: 109 of 109 known
M    prefabs 109, with their own mesh still 8; live blocks 34
=== place=village:hearthfolk 06:19
M menu |  | static 709 (peak so far 709) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6525
M before (home) |  | static 1903 (peak so far 1904) video 0 (peak 0) buffers 0 textures 0 | nodes 6862 objects 24594
M    pager keeps (MB): [[279, "pages"], [279, "_all_blocks"], [279, "_near_blocks"], [279, "_quads"], [220, "site_runs"], [220, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[138, "_surfs"], [53, "_prefabs"], [27, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 171 in the country's plan, 106 within 600 m of the player, 109 grown; growth or cache read median 76 ms, one in ten over 139, worst 232; packed away 0 MB
M    houses held whole now: 109 of 109 known
M    prefabs 109, with their own mesh still 8; live blocks 34
M place village:hearthfolk hearthfolk village, 34 buildings, 652 m from home
M whole: true
M in the place |  | static 2148 (peak so far 2159) video 0 (peak 0) buffers 0 textures 0 | nodes 7394 objects 28631
M    pager keeps (MB): [[308, "pages"], [308, "_all_blocks"], [308, "_quads"], [217, "_near_blocks"], [190, "site_runs"], [190, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[220, "_surfs"], [66, "_prefabs"], [38, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 171 in the country's plan, 54 within 600 m of the player, 156 grown; growth or cache read median 87 ms, one in ten over 1083, worst 6735; packed away 0 MB
M    houses held whole now: 156 of 156 known
M    prefabs 156, with their own mesh still 12; live blocks 46
M after leaving |  | static 2102 (peak so far 2159) video 0 (peak 0) buffers 0 textures 0 | nodes 7108 objects 27445
M    pager keeps (MB): [[279, "pages"], [279, "_all_blocks"], [279, "_near_blocks"], [279, "_quads"], [220, "site_runs"], [220, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[220, "_surfs"], [66, "_prefabs"], [38, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 171 in the country's plan, 106 within 600 m of the player, 156 grown; growth or cache read median 87 ms, one in ten over 1083, worst 6735; packed away 0 MB
M    houses held whole now: 156 of 156 known
M    prefabs 156, with their own mesh still 12; live blocks 37
=== place=town:fjordfolk 06:22
M menu |  | static 709 (peak so far 709) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6525
M before (home) |  | static 2017 (peak so far 2051) video 0 (peak 0) buffers 0 textures 0 | nodes 6862 objects 24648
M    pager keeps (MB): [[281, "pages"], [281, "_all_blocks"], [281, "_near_blocks"], [281, "_quads"], [222, "site_runs"], [222, "_by_need"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[228, "_surfs"], [63, "_prefabs"], [27, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 200 in the country's plan, 128 within 600 m of the player, 133 grown; growth or cache read median 91 ms, one in ten over 333, worst 1290; packed away 0 MB
M    houses held whole now: 133 of 133 known
M    prefabs 133, with their own mesh still 8; live blocks 34
M place town:fjordfolk fjordfolk town, 92 buildings, 652 m from home
M whole: true
M in the place |  | static 2281 (peak so far 2339) video 0 (peak 0) buffers 0 textures 0 | nodes 7334 objects 32585
M    pager keeps (MB): [[310, "pages"], [310, "_all_blocks"], [310, "_quads"], [219, "_near_blocks"], [192, "site_runs"], [192, "_by_need"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[254, "_surfs"], [81, "_prefabs"], [52, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 200 in the country's plan, 97 within 600 m of the player, 191 grown; growth or cache read median 93 ms, one in ten over 515, worst 1290; packed away 0 MB
M    houses held whole now: 191 of 191 known
M    prefabs 191, with their own mesh still 18; live blocks 46
```
