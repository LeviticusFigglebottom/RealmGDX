# Result 1225_062900_people-elb-cured (complete, by GT6)
- branch: claude/prod-people-elbows @ 68d040db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **13 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

Taken by GT6 whole, 25 December 06:31 UTC.

**The cure holds: sleeve and forearm meet on 60 of 60 people. test_elbows as pushed cannot see it, it measures nothing.**
- As pushed it is red with "least -inf m, open on 60 of 60" (the 24 December build gives the same words). `_ends` fills its lists with `(out[on[i * 4]] as PackedVector3Array).append(v[i])`: the cast hands back a copy, so the four lists stay empty and `_lap` gives minus infinity for everybody. EL4 is green then for the same reason ("inf, inf m open").
- **Without the cast (`out[on[i * 4]].append(v[i])`, tried here, rows "lists_written_back"):**

| | 68d040db, the cure | 30411222, build of 24 December |
|---|---|---|
| EL2, native bones | **open on 0 of 60, the least lap 3.0 cm** | open on 40 of 60, up to 9.7 cm |
| EL2, the script's | open on 0 of 8, least 3.7 cm | open on 6 of 8, up to 9.7 cm |
| EL3, the coarser mesh | native: least -0.000 m (hedgefolk boy, standing, r), red by less than half a millimetre; script 0.4 cm, green | red, up to 8.9 cm open |
| EL4, the planted faults | red: -3.2 and -1.1 cm (native), -3.3 and 1.9 (script) | red: -1.0 and -1.1, -0.2 and 1.9 |

- **EL4 then says the plants are too small:** a forearm 9 cm lower still meets the sleeve on somebody whose lap is over 12 cm, and one whose forearm reaches 10 cm up is not caught by a sleeve cut 9 cm above the joint. 14 cm for both would catch these.
- EL3 for the one boy: allow a millimetre, or look at why the coarser mesh ends there.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 68d040db | **FAIL** rc=4 | 88 | 3.2 | 0 |
| test_figure_sculpt | 68d040db | pass | 38 | 3.1 | 0 |
| test_cover | 68d040db | pass | 90 | 3.1 | 0 |
| test_body_rules | 68d040db | pass | 42 | 3.1 | 0 |
| test_shoulder_closed | 68d040db | pass | 339 | 3.2 | 0 |
| test_shoulder_attach | 68d040db | pass | 42 | 3.1 | 0 |
| test_open_shoulder [--fixed-fps 60] | 68d040db | pass | 118 | 4.4 | 0 |
| test_arm_clear | 68d040db | pass | 42 | 3.1 | 0 |
| test_arms_worn [--fixed-fps 60] | 68d040db | pass | 34 | 3.1 | 0 |
| test_figures | 68d040db | pass | 32 | 3.1 | 0 |
| test_hand_bars | 68d040db | pass | 2 | 0.0 | 0 |
| test_bow_draw_pose | 68d040db | pass | 32 | 3.2 | 0 |
| test_npc_kits | 68d040db | pass | 32 | 3.1 | 0 |
| test_cloak_falls [--fixed-fps 60] | 68d040db | pass | 34 | 3.1 | 0 |
| gt6_elbows_mended (lists_written_back) | 68d040db | **FAIL** rc=3 | 82 | 3.2 | 0 |

**test_elbows** @ 68d040db (rc=4, 88 s)
```
FAIL EL2 native bones: the sleeve goes into the forearm's end  [least -inf m: hearthfolk f child commoner, standing, r; open on 60 of 60: { "hearthfolk f child commoner": -inf, "hearthfolk f adult farmer": -inf, "hearthfolk f elder guard": -inf, "hearthfolk m child commoner": -inf, "hearthfolk m adult smith": -inf, "hearthfolk m elder healer": -inf, "fjordfolk f child commoner": -inf, "fjordfolk f adult commoner": -inf, "fjordfolk f elder farmer": -inf, "fjordfolk m child commoner": -inf, "fjordfolk m adult merchant": -inf, "fjordfolk m elder smith": -inf, "wellfolk f child commoner": -inf, "w
FAIL EL3 native bones: in the coarser mesh too  [least -inf m: hearthfolk f child commoner, standing, r]
FAIL EL2 script: the sleeve goes into the forearm's end  [least -inf m: hearthfolk f child commoner, standing, r; open on 8 of 8: { "hearthfolk f child commoner": -inf, "hearthfolk f adult farmer": -inf, "hearthfolk m child commoner": -inf, "hearthfolk m adult merchant": -inf, "fjordfolk f child commoner": -inf, "fjordfolk f adult healer": -inf, "fjordfolk m child commoner": -inf, "fjordfolk m adult commoner": -inf }]
FAIL EL3 script: in the coarser mesh too  [least -inf m: hearthfolk f child commoner, standing, r]
```

**gt6_elbows_mended (lists_written_back)** @ 68d040db (rc=3, 82 s)
```
FAIL EL3 native bones: in the coarser mesh too  [least -0.000 m: hedgefolk m child commoner, standing, r]
FAIL EL4 native bones: the check bites on everybody: a forearm 9 cm lower, a sleeve that ends 9 cm above the joint  [-0.032, -0.011 m open]
FAIL EL4 script: the check bites on everybody: a forearm 9 cm lower, a sleeve that ends 9 cm above the joint  [-0.033, 0.019 m open]
```

gt6_elbows_mended (lists_written_back) @ 68d040db, lines asked for:
```
  GT6 corners by bone [1472, 1232, 1472, 1232]
PASS EL1 native bones: the upper arm ends at the forearm's joint  [60 of 60 drawn, most 0.012 m off: fjordfolk m adult merchant, arm raised, r]
PASS EL2 native bones: the sleeve goes into the forearm's end  [least 0.030 m: forgefolk f elder smith, standing, l; open on 0 of 60]
FAIL EL3 native bones: in the coarser mesh too  [least -0.000 m: hedgefolk m child commoner, standing, r]
FAIL EL4 native bones: the check bites on everybody: a forearm 9 cm lower, a sleeve that ends 9 cm above the joint  [-0.032, -0.011 m open]
PASS EL1 script: the upper arm ends at the forearm's joint  [8 of 8 drawn, most 0.012 m off: hearthfolk m adult merchant, standing, l]
PASS EL2 script: the sleeve goes into the forearm's end  [least 0.037 m: hearthfolk f child commoner, standing, l; open on 0 of 8]
PASS EL3 script: in the coarser mesh too  [least 0.004 m: hearthfolk m child commoner, standing, l]
FAIL EL4 script: the check bites on everybody: a forearm 9 cm lower, a sleeve that ends 9 cm above the joint  [-0.033, 0.019 m open]
```
