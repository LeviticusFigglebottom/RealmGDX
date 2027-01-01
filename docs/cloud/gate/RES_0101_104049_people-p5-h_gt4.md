# Result 0101_104049_people-p5-h_gt4 (FINAL)
- branch: claude/prod-people-p5; run on 51622487; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

test_every_script_loads: superseded by 0101_104347_people-p5-i, see there (8da692ce).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_life_regard | - | RED (exit 1) | 884 | 5.2 | 0 | - | 51622487 |
| test_wagon_and_boy | - | RED (exit 1) | 166 | 5.0 | 0 | - | 51622487 |
| test_talk_face | - | PASS | 48 | 3.5 | 0 | - | 51622487 |

test_life_regard, the failing lines:
```
FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 0; room 7; news: People have stopped finishing the sentence when you walk in. You'll have noticed. | brannoc: I still call you by the title. I'm not sure whether I'm being polite or slow. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
```

test_life_regard, the lines asked for:
```
  the journal's rows with "holds a": ["The timber caravan from Belunford reached Belorgard, on time; timber holds at 10 coppers.", "The timber caravan from Belunford reached Belorgard, on time; timber holds at 10 coppers.", "The cloth caravan from Varibrook reached Halafell, on time; cloth holds at 29 coppers.", "The timber caravan from Rosiaholt reached Belunford, late by 1 day because of mud on the road near Belunford; timber holds at 7 coppers."]
FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 0; room 7; news: People have stopped finishing the sentence when you walk in. You'll have noticed. | brannoc: I still call you by the title. I'm not sure whether I'm being polite or slow. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
  the same day, after those twelve talks: { "known": 0, "repeats": 0, "grammar": 12 }
```

test_wagon_and_boy, the failing lines:
```
  [FAIL] WB9 behind his shut door his face is seen while he speaks -- [[true, false, 7], [true, false, 7]]
```
