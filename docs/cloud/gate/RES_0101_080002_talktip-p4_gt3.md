# Result 0101_080002_talktip-p4_gt3 (part, 1 to come, 08:17 UTC, by GT3)
- branch: claude/cloud-qa-p4e @ a4116080d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_thief_country.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**On Z's tip a4116080da. test_town_voices_live: TV1 and TV2 are red there too, with the same people and words as on INTERFACE's 65c32f75ef (GT6, 0101_070938) and on MQ's branch (GT10, 0101_012600)**: Petra of Kelaemund and Hilde of Moruric in Draunbrook and Rhona Torbane in Ithenholt have no sentence of their own. So it is the tip's, older than both branches; on PEOPLE's c624268b0f, with the menu, the suite was green (GT4, 0101_045929). Both suites still run.
```
FAIL TV1 in 3 places each says a thing of their own, once a day  [["Draunbrook day 0: Petra of Kelaemund: ", "Draunbrook day 0: Hilde of Moruric: ", "Draunbrook day 1: Petra of Kelaemund: ", "Draunbrook day 1: Hilde of Moruric: ", "Ithenholt day 0: Rhona Torbane: "]]
FAIL TV2 one in three names something one can go and see  [["Draunbrook day 1: 6 of 20"]]
```

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_town_voices_live

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_town_voices_live | **red** | 721 | 5.8 | 0 |

test_town_voices_live:
```
FAIL TV1 in 3 places each says a thing of their own, once a day  [["Draunbrook day 0: Petra of Kelaemund: ", "Draunbrook day 0: Hilde of Moruric: ", "Draunbrook day 1: Petra of Kelaemund: ", "Draunbrook day 1: Hilde of Moruric: ", "Ithenholt day 0: Rhona Torbane: "]]
FAIL TV2 one in three names something one can go and see  [["Draunbrook day 1: 6 of 20"]]
TOWN VOICES: 2 FAILED
```
