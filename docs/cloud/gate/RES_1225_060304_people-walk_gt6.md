# Result 1225_060304_people-walk_gt6 (complete, by GT6)
- branch: claude/prod-people-walk @ 9e03991f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_elbows, test_worn_tools, test_headgear, test_body_rules, test_prop_solids, and test_place_bodies_stand parts 1 (lighthouse to wayshrine) and 2 (shepherd_hut to peat_cuttings), 06:05 UTC. **What is not named here is free.**

**test_elbows, EL2 red (native and script alike, the same as GT10's row on 89209f1f): the gap is real, and it is on more people than the row names.** Measured along the arm, on the test's own eight, standing (walking is the same within 1 cm; right and left too), in cm from the joint towards the shoulder. A centimetre counts as open when no face of the upper arm or the forearm crosses it:

| who | forearm's skin goes up to | upper arm's skin begins at | open between |
|---|---|---|---|
| hearthfolk, girl | 1.1 | 10.6 | **8 to 9 cm** of an upper arm of 22 |
| hearthfolk, woman | 3.0 | 9.4 | **5 to 6 cm** |
| hearthfolk, boy | 2.3 | 8.7 | **5 cm** |
| hearthfolk, man | 4.3 | 8.2 | **3 cm** |
| fjordfolk, man | 3.5 | 6.2 | **2 cm** |
| fjordfolk elder woman, wellfolk woman, clanfolk elder man | 2.4 to 4.2 | 1.7 to 3.2 | closed |

- The bones are right (EL1 green, 1.1 cm at most): it is the upper arm's skin that stops short, not a joint pulled apart.
- Nothing is overlooked: each of them is one mesh with one surface, and counting shared corners changes no number.
- `SKIN_M` = 0.075 lets the fjordfolk man through (0.064) though 2 cm are open on him. The row could ask for the open stretch itself instead of the nearest corner.
- What stops it I have not found. By reading, `figure_body.gd:450` lays the upper arm down to 0.2 over the elbow for everybody, and the rolled sleeve (lines 470 to 478) paints its lower 55 % as skin; the open stretch lies within that part. Whether all five wear rolled sleeves I did not check; that is where I would look first.

test_worn_tools, test_body_rules, test_headgear and test_prop_solids are answered in the table.

**Free for all again, 06:57 UTC (not begun here):** test_place_bodies_stand `REALM_REGION=1 Y_BODIES=shepherd_hut,mushroom_hollow,mausoleum_row,mirage_shrine,salt_pans,peat_cuttings`

**Free for all again, 08:05 UTC (not begun here):** test_place_bodies_stand on 9e03991f `REALM_REGION=1 Y_BODIES=lighthouse,nomad_camp,battlefield,mirage_pool,floodgate,beehive_garden,wayshrine`

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 9e03991f | **FAIL** rc=2 | 50 | 3.2 | 0 |
| test_worn_tools | 9e03991f | pass | 38 | 3.1 | 0 |
| test_headgear | 9e03991f | pass | 94 | 3.1 | 0 |
| test_body_rules | 9e03991f | pass | 46 | 3.1 | 0 |
| test_prop_solids | 9e03991f | pass | 32 | 3.1 | 0 |
| test_elbows (traced) | 9e03991f | **FAIL** rc=2 | 48 | 3.2 | 0 |
| test_elbows (along_the_arm) | 9e03991f | **FAIL** rc=2 | 48 | 3.2 | 0 |
| test_elbows (every_surface) | 9e03991f | **FAIL** rc=2 | 50 | 3.2 | 0 |

**test_elbows** @ 9e03991f (rc=2, 50 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

**test_elbows (traced)** @ 9e03991f (rc=2, 48 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

test_elbows (traced) @ 9e03991f, lines asked for:
```
  GT6 hearthfolk f child, standing, r bone 3: as tested 0.106 | any share 0.106 | half share 0.106 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 121, "1": 197, "3": 31, "4": 252 }
  GT6 hearthfolk f child, standing, r bone 4: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 121, "1": 197, "3": 31, "4": 252 }
  GT6 hearthfolk f child, standing, l bone 6: as tested 0.106 | any share 0.106 | half share 0.106 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 133, "1": 197, "6": 31, "7": 252 }
  GT6 hearthfolk f child, standing, l bone 7: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 133, "1": 197, "6": 31, "7": 252 }
  GT6 hearthfolk f child, walking, r bone 3: as tested 0.110 | any share 0.110 | half share 0.110 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 55, "1": 106, "3": 25, "4": 252 }
  GT6 hearthfolk f child, walking, r bone 4: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 55, "1": 106, "3": 25, "4": 252 }
  GT6 hearthfolk f child, walking, l bone 6: as tested 0.105 | any share 0.105 | half share 0.105 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 91, "1": 137, "6": 31, "7": 252 }
  GT6 hearthfolk f child, walking, l bone 7: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 91, "1": 137, "6": 31, "7": 252 }
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

**test_elbows (along_the_arm)** @ 9e03991f (rc=2, 48 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

test_elbows (along_the_arm) @ 9e03991f, lines asked for:
```
  GT6 hearthfolk f adult, standing, r: tested 0.094 | shoulder is 27.7 cm up | upper arm's skin from 9.4 to 25.4 | forearm's from -24.8 to 3.0 | centimetres with no skin of either: [3, 4, 5, 6, 7, 8]
  GT6 hearthfolk f adult, standing, l: tested 0.094 | shoulder is 27.6 cm up | upper arm's skin from 9.4 to 25.3 | forearm's from -25.1 to 2.9 | centimetres with no skin of either: [3, 4, 5, 6, 7, 8]
  GT6 hearthfolk f adult, walking, r: tested 0.097 | shoulder is 28.4 cm up | upper arm's skin from 9.6 to 26.1 | forearm's from -24.5 to 3.1 | centimetres with no skin of either: [4, 5, 6, 7, 8]
  GT6 hearthfolk f adult, walking, l: tested 0.094 | shoulder is 27.6 cm up | upper arm's skin from 9.4 to 25.3 | forearm's from -23.7 to 3.2 | centimetres with no skin of either: [4, 5, 6, 7, 8]
  GT6 hearthfolk m adult, standing, r: tested 0.082 | shoulder is 27.2 cm up | upper arm's skin from 8.2 to 27.1 | forearm's from -25.9 to 4.3 | centimetres with no skin of either: [5, 6, 7]
  GT6 hearthfolk m adult, standing, l: tested 0.082 | shoulder is 27.1 cm up | upper arm's skin from 8.1 to 27.0 | forearm's from -26.2 to 4.3 | centimetres with no skin of either: [5, 6, 7]
  GT6 hearthfolk m adult, walking, r: tested 0.084 | shoulder is 27.9 cm up | upper arm's skin from 8.4 to 27.9 | forearm's from -25.6 to 4.2 | centimetres with no skin of either: [5, 6, 7]
  GT6 hearthfolk m adult, walking, l: tested 0.082 | shoulder is 27.1 cm up | upper arm's skin from 8.1 to 27.0 | forearm's from -24.7 to 4.1 | centimetres with no skin of either: [5, 6, 7]
  GT6 hearthfolk f child, standing, r: tested 0.106 | shoulder is 22.0 cm up | upper arm's skin from 10.6 to 19.8 | forearm's from -20.6 to 1.1 | centimetres with no skin of either: [2, 3, 4, 5, 6, 7, 8, 9]
  GT6 hearthfolk f child, standing, l: tested 0.106 | shoulder is 21.9 cm up | upper arm's skin from 10.5 to 19.8 | forearm's from -20.8 to 1.0 | centimetres with no skin of either: [1, 2, 3, 4, 5, 6, 7, 8, 9]
  GT6 hearthfolk f child, walking, r: tested 0.110 | shoulder is 22.9 cm up | upper arm's skin from 11.0 to 20.7 | forearm's from -20.6 to 1.1 | centimetres with no skin of either: [2, 3, 4, 5, 6, 7, 8, 9, 10]
  GT6 hearthfolk f child, walking, l: tested 0.105 | shoulder is 21.8 cm up | upper arm's skin from 10.5 to 19.7 | forearm's from -19.2 to 1.5 | centimetres with no skin of either: [2, 3, 4, 5, 6, 7, 8, 9]
  GT6 hearthfolk m child, standing, r: tested 0.087 | shoulder is 23.0 cm up | upper arm's skin from 8.7 to 21.2 | forearm's from -22.3 to 2.3 | centimetres with no skin of either: [3, 4, 5, 6, 7]
  GT6 hearthfolk m child, standing, l: tested 0.087 | shoulder is 23.0 cm up | upper arm's skin from 8.7 to 21.2 | forearm's from -22.6 to 2.2 | centimetres with no skin of either: [3, 4, 5, 6, 7]
  GT6 hearthfolk m child, walking, r: tested 0.090 | shoulder is 23.9 cm up | upper arm's skin from 9.0 to 22.1 | forearm's from -22.3 to 2.3 | centimetres with no skin of either: [3, 4, 5, 6, 7, 8]
  GT6 hearthfolk m child, walking, l: tested 0.087 | shoulder is 22.9 cm up | upper arm's skin from 8.6 to 21.0 | forearm's from -20.9 to 2.6 | centimetres with no skin of either: [3, 4, 5, 6, 7]
  GT6 fjordfolk f elder, standing, r: tested 0.034 | shoulder is 28.4 cm up | upper arm's skin from 3.2 to 25.6 | forearm's from -24.2 to 2.6 | centimetres with no skin of either: []
  GT6 fjordfolk f elder, standing, l: tested 0.034 | shoulder is 28.3 cm up | upper arm's skin from 3.2 to 25.5 | forearm's from -24.5 to 2.7 | centimetres with no skin of either: []
  GT6 fjordfolk f elder, walking, r: tested 0.035 | shoulder is 29.1 cm up | upper arm's skin from 3.3 to 26.2 | forearm's from -23.9 to 2.6 | centimetres with no skin of either: []
  GT6 fjordfolk f elder, walking, l: tested 0.034 | shoulder is 28.3 cm up | upper arm's skin from 3.2 to 25.5 | forearm's from -23.3 to 2.6 | centimetres with no skin of either: []
  GT6 fjordfolk m adult, standing, r: tested 0.064 | shoulder is 29.2 cm up | upper arm's skin from 6.2 to 31.7 | forearm's from -27.5 to 3.5 | centimetres with no skin of either: [4, 5]
  GT6 fjordfolk m adult, standing, l: tested 0.063 | shoulder is 29.1 cm up | upper arm's skin from 6.2 to 31.6 | forearm's from -27.8 to 3.5 | centimetres with no skin of either: [4, 5]
  GT6 fjordfolk m adult, walking, r: tested 0.065 | shoulder is 29.9 cm up | upper arm's skin from 6.4 to 32.4 | forearm's from -27.0 to 3.6 | centimetres with no skin of either: [4, 5]
  GT6 fjordfolk m adult, walking, l: tested 0.063 | shoulder is 29.1 cm up | upper arm's skin from 6.2 to 31.6 | forearm's from -26.4 to 3.6 | centimetres with no skin of either: [4, 5]
  GT6 wellfolk f adult, standing, r: tested 0.021 | shoulder is 29.6 cm up | upper arm's skin from 1.9 to 27.3 | forearm's from -25.5 to 4.2 | centimetres with no skin of either: []
  GT6 wellfolk f adult, standing, l: tested 0.021 | shoulder is 29.5 cm up | upper arm's skin from 1.9 to 27.2 | forearm's from -25.8 to 4.3 | centimetres with no skin of either: []
  GT6 wellfolk f adult, walking, r: tested 0.021 | shoulder is 30.3 cm up | upper arm's skin from 1.9 to 28.0 | forearm's from -25.2 to 4.2 | centimetres with no skin of either: []
  GT6 wellfolk f adult, walking, l: tested 0.021 | shoulder is 29.5 cm up | upper arm's skin from 1.9 to 27.2 | forearm's from -24.6 to 4.1 | centimetres with no skin of either: []
  GT6 clanfolk m elder, standing, r: tested 0.023 | shoulder is 27.1 cm up | upper arm's skin from 1.7 to 26.9 | forearm's from -25.5 to 2.4 | centimetres with no skin of either: []
  GT6 clanfolk m elder, standing, l: tested 0.023 | shoulder is 27.0 cm up | upper arm's skin from 1.7 to 26.8 | forearm's from -25.8 to 2.4 | centimetres with no skin of either: []
  GT6 clanfolk m elder, walking, r: tested 0.023 | shoulder is 27.8 cm up | upper arm's skin from 1.7 to 27.6 | forearm's from -25.3 to 2.5 | centimetres with no skin of either: []
  GT6 clanfolk m elder, walking, l: tested 0.023 | shoulder is 27.0 cm up | upper arm's skin from 1.7 to 26.8 | forearm's from -24.3 to 2.5 | centimetres with no skin of either: []
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

**test_elbows (every_surface)** @ 9e03991f (rc=2, 50 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

test_elbows (every_surface) @ 9e03991f, lines asked for:
```
  GT6 hearthfolk f adult, standing, r: tested 0.094 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [9.40211191773415, 25.3770917654037, 408] }
  GT6 hearthfolk m adult, standing, r: tested 0.082 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [8.16537886857986, 27.089861035347, 576] }
  GT6 hearthfolk f child, standing, r: tested 0.106 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [10.5611644685268, 19.8436811566353, 224] }
  GT6 hearthfolk m child, standing, r: tested 0.087 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [8.70778113603592, 21.2127849459648, 272] }
  GT6 fjordfolk f elder, standing, r: tested 0.034 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [3.23468036949635, 25.5617409944534, 528] }
  GT6 fjordfolk m adult, standing, r: tested 0.064 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [6.23094700276852, 31.6701650619507, 1128] }
  GT6 wellfolk f adult, standing, r: tested 0.021 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [1.87587216496468, 27.2959738969803, 592] }
  GT6 clanfolk m elder, standing, r: tested 0.023 | skins 1 | Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Mesh:1 surfaces hidden, Skin:1 surfaces | upper arm's corners by mesh and surface [from, to, how many] { "Skin/0": [1.68965440243483, 26.8722951412201, 600] }
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```
