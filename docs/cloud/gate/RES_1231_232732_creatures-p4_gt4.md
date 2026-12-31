# Result 1231_232732_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-b13; run on 8dee2cd0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_arts | - | PASS | 76 | 3.1 | 0 | - | 8dee2cd0 |
| test_light_temper | - | PASS | 134 | 3.5 | 0 | - | 8dee2cd0 |

test_wild_arts, the lines asked for:
```
ok   WA15 whoever tells of him tells of the fire, and truly (40 of 40; planted, without it: 0)
ok   WA15 burnt grass and burnt-out torches lie about his grave (88 pieces)
ok   WA14 the dog and the knock are read at each door, thirty metres off, five seconds after a bird [true, true, true, false, true, true]
ok   WA14 planted, one caption like another: five seconds after a bird nobody reads of the dog or the knock [true, false, false, false, true, false]
```

test_light_temper, the lines asked for:
```
  [PASS] [LT1] It keeps off a burning torch, and comes at him when it is out -- lit { &"near": 3.37482190132141, &"blow": -1.0 }, dark { &"near": 1.52000033855438, &"blow": 1.5 }
  [PASS] [LT2] Its nerve rises: it dares although the torch burns -- { &"near": 1.51999914646149, &"blow": 1.6 }
  [PASS] [LT3] Who hurts it makes it forget the flame -- { &"near": 1.52000045776367, &"blow": 1.0 }
  [PASS] [LT8] By day a torch frightens nobody -- { &"near": 1.52000033855438, &"blow": 1.5 }
  [PASS] [LT4] A torch on the wall between them bars no way -- { &"near": 1.52000033855438, &"blow": 1.5 }
  [PASS] [LT9] Set alight by a blow with a torch in the other hand it gives way and strikes no blow, and does not catch again at once -- { &"lit": true, &"blow": -1.0, &"off": 4.0, &"again": false }
  [PASS] [LT9] planted: who is not of tinder, or struck without a flame, fights on -- { "burns": { &"lit": true, &"blow": -1.0, &"off": 4.0, &"again": false }, "no row": { &"lit": false, &"blow": 1.7, &"off": 1.5, &"again": false }, "no torch": { &"lit": false, &"blow": 1.7, &"off": 1.5, &"again": false } }
  [PASS] [LT5] A seeker at peace goes to the flame, and stays where there is none -- 1.08 m from it, without it 3.00
  [PASS] [LT6] It forgets one who has put his light out, not one who carries it -- [true, false]
  [PASS] [LT7] Every species of the table is one there is, and none is a lord -- 7 rows []
SUMMARY: 10/10 PASS, 0 FAIL
```
