# Result 1225_062900_people-elb-cured (part, 14 to come, by GT6)
- branch: claude/prod-people-elbows @ 68d040db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 14 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 25 December 06:31 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 68d040db | **FAIL** rc=4 | 88 | 3.2 | 0 |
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
