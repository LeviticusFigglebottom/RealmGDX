# Result 1225_061542_people-elb9_gt10 (complete, by GT10)
- branch: claude/prod-people-elbows @ 8f0d6d17; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:19 UTC: test_elbows.** What is not named here is free.

**test_elbows: EL2 is red as before (0.110 m, hearthfolk f child, native bones and script alike), and the trace tells why. It is a real gap, and it comes from one number in figure_body.gd `_arms`:**
```
o.cone(up, sleeve, sh + ..., 1.0 * r, el + Vector3(0, 0.2, 0), 0.77 * r, op)
```
- The 0.2 is a height on the drawing board, and the board stretches the upper arm very differently from one build to the next. The arm's third and fourth knots are the elbow and the shoulder: for five of the eight people they lie only **0.35** apart on the board, for the other three 1.35.
- So the sleeve ends 0.2 / 0.35 = **57 %** of the upper arm above the elbow for those five, and 0.2 / 1.35 = 15 % for the three. Worked out from the knots this gives the very ends the trace prints: 17.77, 13.18, 16.80 and 15.95 for the four I put in.

| who | knots apart | elbow | sleeve's lowest | short by |
|---|---|---|---|---|
| hearthfolk f adult | 0.35 | -0.273 | -0.184 | 8.9 cm |
| hearthfolk m adult | 0.35 | -0.268 | -0.191 | 7.7 cm |
| hearthfolk f child | 0.35 | -0.216 | -0.146 | 7.0 cm |
| hearthfolk m child | 0.35 | -0.227 | -0.160 | 6.7 cm |
| fjordfolk m adult | 0.35 | -0.288 | -0.196 (under his cloak -0.227) | 6.1 cm |
| fjordfolk f elder, wellfolk f, clanfolk m elder | 1.35 | | | 0.2 cm at most |

- The rolled sleeve a few lines below already counts "as shares of the upper arm" for this reason (`seg`); the 0.2 here, and the +0.05 to +0.95 of the two `_fold` calls in the crook, are board heights still. A share of `seg` should cure it; not tried here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 8f0d6d17 | **FAIL** rc=2 | 58 | 3.2 | 0 |

**test_elbows** @ 8f0d6d17 (rc=2, 58 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

test_elbows @ 8f0d6d17, lines asked for:
```
  hearthfolk f adult: elbow at -0.273; rolled false, garb dress, over , wide false, arms knots [[12.0, 9.94738085540122], [14.0, 11.9473808554012], [16.0, 15.8174381153193], [16.35, 19.2409503067853], [19.0, 21.3744434116119]]
    shape 2.00, 3.00, 20.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -2.11, 19.36, 0.04, 0.73, -2.76, 17.77, 0.30, 0.56, 1.00, 1.00 -> lowest -0.184
    drawn (bone, 3 cm of height: corners) { "3 -5": 92, "3 -6": 39, "3 -4": 77, "3 -3": 85, "3 -2": 83, "3 -7": 12, "3 -1": 20, "4 -9": 20, "4 -8": 24, "4 -7": 36, "4 -6": 48, "4 -5": 63, "4 -4": 65, "4 -3": 64, "4 -2": 48, "4 -1": 78, "4 0": 50 }
  hearthfolk m adult: elbow at -0.268; rolled false, garb tunic, over , wide false, arms knots [[11.0, 9.71181346615062], [13.0, 11.7118134661506], [15.0, 15.513135665611], [15.35, 18.8758437651336], [18.0, 20.9714444648362]]
    shape 2.00, 3.00, 21.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -3.60, 18.99, 0.04, 0.94, -4.25, 17.43, 0.30, 0.73, 1.00, 1.00 -> lowest -0.191
    drawn (bone, 3 cm of height: corners) { "3 -6": 60, "3 -5": 85, "3 -4": 96, "3 -3": 120, "3 -2": 107, "3 -7": 12, "3 -1": 96, "4 -6": 96, "4 -5": 65, "4 -7": 32, "4 -1": 89, "4 -2": 73, "4 0": 49, "4 -8": 64, "4 -4": 67, "4 -3": 49, "4 -9": 24, "4 1": 32 }
  hearthfolk f child: elbow at -0.216; rolled false, garb dress, over , wide false, arms knots [[7.0, 6.56404170926505], [9.0, 8.56404170926505], [10.0, 11.6291021669447], [10.35, 14.3405018025843], [13.0, 16.0302146189975]]
    shape 2.00, 3.00, 19.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -1.97, 14.44, 0.06, 0.57, -2.56, 13.18, 0.30, 0.44, 1.00, 1.00 -> lowest -0.146
    drawn (bone, 3 cm of height: corners) { "3 -4": 77, "3 -3": 72, "3 -2": 43, "3 -1": 32, "4 -3": 84, "4 -2": 64, "4 -4": 24, "4 -1": 52, "4 -7": 3, "4 -6": 32, "4 -8": 9, "4 -5": 16, "4 0": 28 }
  hearthfolk m child: elbow at -0.227; rolled false, garb tunic, over , wide false, arms knots [[8.0, 7.2121853740843], [10.0, 9.2121853740843], [11.0, 12.4281568940203], [11.35, 15.2730547770407], [14.0, 17.0459621534157]]
    shape 2.00, 3.00, 20.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -1.96, 15.37, 0.06, 0.65, -2.57, 14.05, 0.30, 0.50, 1.00, 1.00 -> lowest -0.160
    drawn (bone, 3 cm of height: corners) { "3 -5": 34, "3 -4": 97, "3 -3": 61, "3 -2": 48, "3 -1": 32, "4 -3": 51, "4 -2": 105, "4 -1": 66, "4 -8": 12, "4 -7": 16, "4 -6": 32, "4 -4": 16, "4 0": 38 }
  fjordfolk f elder: elbow at -0.280; rolled false, garb dress, over , wide false, arms knots [[11.0, 10.3067257603925], [13.0, 12.3067257603925], [15.0, 16.2816345188491], [16.35, 19.7978999590222], [19.0, 21.9891958130431]]
    shape 2.00, 3.00, 21.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -2.37, 19.92, 0.06, 0.69, -2.96, 16.80, 0.30, 0.53, 1.00, 1.00 -> lowest -0.282
    drawn (bone, 3 cm of height: corners) { "3 -9": 36, "3 -8": 48, "3 -7": 63, "3 -6": 62, "3 -5": 71, "3 -4": 81, "3 -3": 81, "3 -2": 78, "3 -1": 8, "4 -6": 72, "4 -5": 45, "4 -9": 12, "4 -8": 16, "4 -7": 24, "4 -4": 35, "4 -3": 49, "4 -2": 67, "4 -1": 67, "4 0": 53 }
  fjordfolk m adult: elbow at -0.288; rolled false, garb tunic, over cloak, wide false, arms knots [[12.0, 10.6875032373838], [14.0, 12.6875032373838], [16.0, 16.7735172001099], [16.35, 20.3880680132907], [19.0, 22.6406141722294]]
    shape 2.00, 3.00, 21.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -3.32, 20.52, 0.03, 0.91, -3.99, 18.84, 0.30, 0.70, 1.00, 1.00 -> lowest -0.196
    shape 1.00, 3.00, 4.00, 3.00, 0.00, 0.00, 10.00, 9.00, 0.35, 0.12, -1.00, 0.42, -1.00, 10.00, 0.00, 22.31, -1.80, 10.85, 6.06, 10.85, -0.45, 0.00, 0.00, 0.00 -> lowest -0.227
    drawn (bone, 3 cm of height: corners) { "3 -6": 129, "3 -5": 148, "3 -7": 66, "3 -4": 128, "3 -3": 168, "3 -2": 170, "3 -1": 146, "3 -8": 54, "3 0": 119, "4 -7": 65, "4 -6": 66, "4 -5": 58, "4 -4": 76, "4 -3": 72, "4 -2": 56, "4 -1": 88, "4 0": 80, "4 -10": 12, "4 -9": 24, "4 -8": 35, "4 1": 8 }
  wellfolk f adult: elbow at -0.292; rolled false, garb robe, over , wide true, arms knots [[11.0, 10.8658602660138], [13.0, 12.8658602660138], [15.0, 17.0039161568902], [16.35, 20.6645040603577], [19.0, 22.9457400001999]]
    shape 2.00, 3.00, 22.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -2.12, 20.79, 0.03, 0.77, -2.79, 17.55, 0.30, 0.59, 1.00, 1.00 -> lowest -0.292
    drawn (bone, 3 cm of height: corners) { "3 -10": 28, "3 -9": 60, "3 -8": 56, "3 -7": 70, "3 -6": 65, "3 -5": 73, "3 -4": 66, "3 -3": 94, "3 -2": 48, "3 -1": 32, "4 -7": 112, "4 -6": 139, "4 -5": 83, "4 -4": 68, "4 -8": 66, "4 -3": 72, "4 -2": 69, "4 -9": 44, "4 -1": 51, "4 0": 52, "4 1": 12 }
  clanfolk m elder: elbow at -0.267; rolled false, garb kilt, over plaid, wide false, arms knots [[11.0, 9.66937303409264], [13.0, 11.6693730340926], [15.0, 15.4583117467188], [16.35, 18.8100652232727], [19.0, 20.8988391289512]]
    shape 2.00, 3.00, 22.00, 0.00, 0.00, 0.00, 0.00, 1.00, 0.00, 0.00, -1.00, 0.00, -1.00, 10.00, -3.33, 18.93, 0.07, 0.77, -3.90, 15.95, 0.30, 0.59, 1.00, 1.00 -> lowest -0.265
    drawn (bone, 3 cm of height: corners) { "3 -9": 40, "3 -8": 54, "3 -7": 64, "3 -6": 63, "3 -5": 71, "3 -4": 86, "3 -3": 85, "3 -2": 75, "3 -1": 62, "4 -6": 37, "4 -7": 38, "4 -5": 73, "4 -1": 92, "4 0": 48, "4 -9": 12, "4 -8": 40, "4 -4": 36, "4 -2": 69, "4 -3": 59 }
PASS EL1 native bones: the upper arm ends at the forearm's joint  [8 of 8 drawn, most 0.011 m off: fjordfolk m adult, standing, r]
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
PASS EL3 native bones: the check bites: a forearm drawn 6 cm lower is found
PASS EL1 script: the upper arm ends at the forearm's joint  [8 of 8 drawn, most 0.011 m off: fjordfolk m adult, standing, r]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
PASS EL3 script: the check bites: a forearm drawn 6 cm lower is found
```
