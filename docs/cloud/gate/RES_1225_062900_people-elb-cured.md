# Result 1225_062900_people-elb-cured (part, 14 to come, by GT6)
- branch: claude/prod-people-elbows @ 68d040db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 14 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 25 December 06:31 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 68d040db | **FAIL** rc=4 | 88 | 3.2 | 0 |

**test_elbows** @ 68d040db (rc=4, 88 s)
```
FAIL EL2 native bones: the sleeve goes into the forearm's end  [least -inf m: hearthfolk f child commoner, standing, r; open on 60 of 60: { "hearthfolk f child commoner": -inf, "hearthfolk f adult farmer": -inf, "hearthfolk f elder guard": -inf, "hearthfolk m child commoner": -inf, "hearthfolk m adult smith": -inf, "hearthfolk m elder healer": -inf, "fjordfolk f child commoner": -inf, "fjordfolk f adult commoner": -inf, "fjordfolk f elder farmer": -inf, "fjordfolk m child commoner": -inf, "fjordfolk m adult merchant": -inf, "fjordfolk m elder smith": -inf, "wellfolk f child commoner": -inf, "w
FAIL EL3 native bones: in the coarser mesh too  [least -inf m: hearthfolk f child commoner, standing, r]
FAIL EL2 script: the sleeve goes into the forearm's end  [least -inf m: hearthfolk f child commoner, standing, r; open on 8 of 8: { "hearthfolk f child commoner": -inf, "hearthfolk f adult farmer": -inf, "hearthfolk m child commoner": -inf, "hearthfolk m adult merchant": -inf, "fjordfolk f child commoner": -inf, "fjordfolk f adult healer": -inf, "fjordfolk m child commoner": -inf, "fjordfolk m adult commoner": -inf }]
FAIL EL3 script: in the coarser mesh too  [least -inf m: hearthfolk f child commoner, standing, r]
```
