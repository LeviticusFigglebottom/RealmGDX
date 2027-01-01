# Result 1231_231542_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-b13; run on 63a0a23d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 10

**test_wild_arts on 63a0a23d: 81 of 83, both reds are WA14 and the nine SCRIPT ERROR lines are the same thing. Cause found and TRIED:** test_wild_arts.gd:265 makes its settings with `ClientPrefsStore.new(false)`; `false` leaves the schema unread, so `set_pref` is refused and `get_pref` gives null, on which `bool(...)` breaks (sound_bank.gd:285, caption_strip.gd:350, 358). With `ClientPrefsStore.new(true)` in a copy of the test: **83 of 83, no SCRIPT ERROR** (WA14 as laid [true, true, true, false, true, true], planted [true, false, false, false, true, false]). The copy is not pushed. WA15 is green.

**test_light_temper on 63a0a23d: one red (LT9) of eleven, the test's:** its hand-made row `TINDER` has no `thrown_m`, the newest field of `catches` (light.json gives 0.9), so `LightTemper.struck` breaks off at light_temper.gd:112, after he has caught fire, and `lit` comes back false. He does give way and strikes no blow (blow -1, 4 m off). `thrown_m` in TINDER, or `c.get("thrown_m", 0.0)` in the code. Read, not tried.

test_rumours_model: superseded by 0101_001854_creatures-p4, run there on 82e07f96.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_arts | - | RED (exit 1) | 61 | 3.1 | 9 | - | 63a0a23d |
| test_light_temper | - | RED (exit 1) | 118 | 3.5 | 1 | - | 63a0a23d |

test_wild_arts, the failing lines:
```
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
FAIL WA14 the dog and the knock are read at each door, thirty metres off, five seconds after a bird [false, false, false, false, false, false]
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
FAIL WA14 planted, one caption like another: five seconds after a bird nobody reads of the dog or the knock [false, false, false, false, false, false]
```

test_wild_arts, the lines asked for:
```
ok   WA1 from 45 m it calls and is not seen to (4 in 45 s)
ok   WA1 at 20 m it stands up and beckons, and does not come
ok   WA1 at 5 m it is on him
ok   WA1 by day it is silent
ok   WA1 planted: without its art it comes at 12 m like any other
ok   WA2 hard pressed they throw it, once, and it lies 9 s
ok   WA2 whom the smoke hides cannot be locked on
ok   WA2 one of them comes round behind him (6.1 s of nine at his back, 2.24 rad off his facing; from him: )
ok   WA2 in the rain there is none
ok   WA2 planted: the same band without its art hides nobody and is less at his back (0.0 s against 6.1)
ok   WA3 he goes to the doors and knocks once at each, round the house too: [(36.69989, 0.0, -0.010376), (46.96277, 0.0, 0.265717)]
ok   WA3 where nobody is in he does not knock
ok   WA3 by day he lies at home
ok   WA3 and knocks no more
ok   WA4 one touch of water: it is gone
ok   WA4 one touch of crush: it stands
ok   WA4 the rain that comes over it ends it
ok   WA15 whoever tells of him tells of the fire, and truly (40 of 40; planted, without it: 0)
ok   WA15 burnt grass and burnt-out torches lie about his grave (88 pieces)
ok   WA3 a house is asked by the hours its people keep
ok   WA6 it is spoken of when it is light
ok   WA6 and then somebody does: You heard it too, then. Once. My mother counted under her breath, waiting for the second. Just past the last houses east, off the road.
ok   WA6 planted: without its own words it is told like anything else
ok   WA5 bone_coyote: calls is spoken of and heard
ok   WA5 bone_coyote has the clip for it
ok   WA5 charcoal_outlaws: sign is heard
ok   WA5 charcoal_outlaws has the clip for it
ok   WA5 charcoal_outlaws: smoke is spoken of and heard
ok   WA5 charcoal_outlaws has the clip for it
ok   WA5 vrykolakas: sign is heard
ok   WA5 vrykolakas has the clip for it
ok   WA5 vrykolakas: knocks is spoken of and heard
ok   WA5 vrykolakas has the clip for it
ok   WA5 vrykolakas: grave is spoken of and heard
ok   WA5 vrykolakas has the clip for it
ok   WA5 dust_devil: sign is heard
ok   WA5 dust_devil has the clip for it
ok   WA5 dust_devil: undone_by is spoken of
ok   WA5 dust_devil has the clip for it
ok   WA5 harpy_flock: sign is heard
ok   WA5 harpy_flock has the clip for it
ok   WA5 giant_scorpion: sign is heard
ok   WA5 giant_scorpion has the clip for it
ok   WA5 satyr_band: sign is heard
ok   WA5 satyr_band has the clip for it
FAIL WA14 the dog and the knock are read at each door, thirty metres off, five seconds after a bird [false, false, false, false, false, false]
FAIL WA14 planted, one caption like another: five seconds after a bird nobody reads of the dog or the knock [false, false, false, false, false, false]
ok   WA7 the dead man is alone in his crypt, the coyotes are two at most { "bone_coyote": 2, "vrykolakas": 1 }
ok   WA7 a snatcher is weaker than a griffin and as quick (life, blow, pace [70.0, 19.0, 2.4] against [130.0, 21.0, 2.4])
ok   WA7 planted: without her own row she would have a griffin's life (130)
ok   WA8 a wounded snatcher that is let be gets away and forgets him { &"forgot": 7.36666666666667, &"far": 22.5095252990723, &"blows": 0, &"woke": true }
ok   WA8 planted: as it was she minds him for good from the edge of her ground { &"forgot": -1.0, &"far": 64.7348251342773, &"blows": 0, &"woke": true }
ok   WA8 one that cannot get away turns on him or gives it up { &"forgot": -1.0, &"far": 16.8053665161133, &"blows": 30, &"woke": true }
ok   WA8 planted: as it was she hung there { &"forgot": -1.0, &"far": 16.8062782287598, &"blows": 0, &"woke": true }
ok   WA9 an edge and not a hammer: said, and so
ok   WA10 at first light he lets him be
ok   WA10 and lies in his grave
ok   WA10 by day a man may stand beside him: he lies
ok   WA10 fire on him there: that is his end
ok   WA10 under a roof he does not follow; he knocks there (1 knocks, 0 blows)
ok   WA10 a dog whines before he knocks
ok   WA10 planted, without the art: at first light he fights on
ok   WA10 planted, without the art: and lies in his grave
ok   WA10 planted, without the art: by day a man may stand beside him: he is up
ok   WA10 planted, without the art: fire on him there: he burns and stands
ok   WA10 planted, without the art: he goes in after him (22 blows)
ok   WA10 an edge in his sleep takes thrice as much, and he is up (39, then 13)
ok   WA10 he is there by day, another of the night is not
ok   WA10 in the house, before it, and on its step
ok   WA12 he lies there, and who has no light is offered nothing
ok   WA12 nor by night, with a light
ok   WA12 by day with a light in his hand he is
ok   WA12 and it is the end of him
ok   WA12 once
ok   WA13 he lies with his head to the stone [0.99812597036362, 0.99812591075897, 0.99812597036362, -0.99812597036362, -0.99812591075897, -0.99812602996826]
ok   WA11 harpy_flock lets a man know of it before he is at 30 m (sign at 43 m: [[&"laugh", 62.0, "Laughter, high up, where nobody can stand"]])
ok   WA11 dust_devil lets a man know of it before he is at 30 m (sign at 45 m: [[&"pl_leaf_gust_2", 62.0, "Dry weeds rattle, and there is no wind"]])
ok   WA11 giant_scorpion lets a man know of it before he is at 30 m (sign at 48 m: [[&"spider_hiss_1", 62.0, "Something clicks among the leaves, and stops"]])
ok   WA11 charcoal_outlaws lets a man know of it before he is at 30 m (sign at 44 m: [[&"cough", 62.0, "Men cough in their own smoke"]])
ok   WA11 bone_coyote lets a man know of it before he is at 30 m (call at 57 m: [[&"men_called", 75.0, "Somebody you know calls you, out in the dark"]])
ok   WA11 vrykolakas lets a man know of it before he is at 30 m (sign at 47 m: [[&"bird_alarm_1", 62.0, "A bird starts up, and then nothing sings"]])
ok   WA11 planted, without the art: nothing is heard
ok   WA11 satyr_band lets a man know of it before he is at 30 m (sign at 46 m: [[&"hand_pipe", 62.0, "A pipe, somewhere among the trees"]])
WILD ARTS: FAILED (81 passed, 2 failed)
```

test_light_temper, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'thrown_m' on a base object of type 'Dictionary'.
  [FAIL] [LT9] Set alight by a blow with a torch in the other hand it gives way and strikes no blow, and does not catch again at once -- { &"lit": false, &"blow": -1.0, &"off": 4.0, &"again": false }
SUMMARY: 9/10 PASS, 1 FAIL
```

test_light_temper, the lines asked for:
```
  [PASS] [LT1] It keeps off a burning torch, and comes at him when it is out -- lit { &"near": 3.37482190132141, &"blow": -1.0 }, dark { &"near": 1.52000033855438, &"blow": 1.5 }
  [PASS] [LT2] Its nerve rises: it dares although the torch burns -- { &"near": 1.51999914646149, &"blow": 1.6 }
  [PASS] [LT3] Who hurts it makes it forget the flame -- { &"near": 1.52000045776367, &"blow": 1.0 }
  [PASS] [LT8] By day a torch frightens nobody -- { &"near": 1.52000033855438, &"blow": 1.5 }
  [PASS] [LT4] A torch on the wall between them bars no way -- { &"near": 1.52000033855438, &"blow": 1.5 }
  [FAIL] [LT9] Set alight by a blow with a torch in the other hand it gives way and strikes no blow, and does not catch again at once -- { &"lit": false, &"blow": -1.0, &"off": 4.0, &"again": false }
  [PASS] [LT9] planted: who is not of tinder, or struck without a flame, fights on -- { "burns": { &"lit": false, &"blow": -1.0, &"off": 4.0, &"again": false }, "no row": { &"lit": false, &"blow": 1.7, &"off": 1.5, &"again": false }, "no torch": { &"lit": false, &"blow": 1.7, &"off": 1.5, &"again": false } }
  [PASS] [LT5] A seeker at peace goes to the flame, and stays where there is none -- 1.08 m from it, without it 3.00
  [PASS] [LT6] It forgets one who has put his light out, not one who carries it -- [true, false]
  [PASS] [LT7] Every species of the table is one there is, and none is a lord -- 7 rows []
SUMMARY: 9/10 PASS, 1 FAIL
```
