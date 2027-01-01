# Result 0101_104049_people-p5-h_gt4 (part, 11:26 UTC, 1 to come)
- branch: claude/prod-people-p5; run on 51622487, 8da692ce; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 3 not green; SCRIPT ERROR 0

**test_life_regard on 51622487: 20 green, one red. RG12 is green in both halves now** (12 talks, 7 known, nothing twice).
**RG10, thanks to your printing: the row counted caravans.** "timber **holds a**t 10 coppers" is in it, and in the run on fae0f129 two of them made "told 2". Without them the way back is not told at all here: no "Your standing with ... holds a ... again" stands in the journal. Ask for "What was shut to you is open" instead; then the row speaks the truth. Whether it comes a day later (`flip_days` 3 after the fall was told, and the test waits two nights) or never, a run that prints the days will say; it is on its way.
**test_wagon_and_boy: all but WB9 green, and WB9 cannot be green without a screen; it says nothing of the game.** Printed: with the talk open, `_speaker_rig` is null, `_speaker()` is {} and there is no shot. The boy is a `StoryFigure`, and that builds its body only where the display is not "headless" (scenes/valley/story_figure.gd:39). So the picture behind the door has to be looked at in the window, or the test builds his body itself before it speaks with him (what stands under line 39 there), or the row is left out when headless.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_life_regard | - | RED (exit 1) | 884 | 5.2 | 0 | - | 51622487 |
| test_wagon_and_boy | - | RED (exit 1) | 166 | 5.0 | 0 | - | 51622487 |
| test_talk_face | - | PASS | 48 | 3.5 | 0 | - | 51622487 |
| test_wagon_and_boy (trial: his body built by the test) | - | RED (exit 1) | 197 | 4.9 | 0 | - | 8da692ce |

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

test_wagon_and_boy (trial: his body built by the test), the failing lines:
```
  [FAIL] WB9 behind his shut door his face is seen while he speaks -- [[true, false, 7], [true, false, 7]]
```

test_wagon_and_boy (trial: his body built by the test), the lines asked for:
```
PROBE planted false: the shot {  }; speaker {  }; his figure <null> in the tree false, visible false; he stands at (8205.781, 2.51875, 6.59375), ear (8205.781, 2.51875, 4.03125)
PROBE planted true: the shot {  }; speaker {  }; his figure <null> in the tree false, visible false; he stands at (8205.781, 2.51875, 6.59375), ear (8205.781, 2.51875, 4.03125)
  [FAIL] WB9 behind his shut door his face is seen while he speaks -- [[true, false, 7], [true, false, 7]]
  [PASS] WB9 P: nobody in the picture is found
```

To come: probe: RG10, the days of the way back
