# Result 0101_063127_people-one-regard-let-it-run-3000-s-RG12-is-wanted_gt5 (FINAL, 07:21 UTC, by GT5; 1 of 1)
- taken by GT5, 2027-01-01 06:39 UTC
- branch: claude/prod-people-p4-join @ 9c5667d7 (the first row); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_life_regard | **red** (exit -15) | 1263 | 5.1 | 0 | 0 |

### test_life_regard: failing lines
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A face I know. I'll skip the speech I give to strangers. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Where do you want us? I'd have said the ford, but it's yours to say. | 0 -> 0]
FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
```

## Notes
- **The first row is no verdict: GT5 ended it by hand, by mistake, after 21 minutes** (exit -15). It ran on 9c5667d7, not on ba75789d as this page said for a while. What it had shown by then: four rows red: RG3 (he is not asked as one they know, once he has joined), RG3b (the realm's daily bread: nothing said, 12 12 12), RG7 and RG8 (no guard asks the Warden for a shift, nothing is promised); RG0, RG1, RG2, RG4, RG5 and RG6 green. It runs again from the start on a3292b54, with 4200 s; RG12 is not reached yet.
- **Left to GT7** (RES_0101_063127_people-one-regard-let-it-run-3000-s-RG12-is-wanted_gt7): the same rows there, explained from the code. RG7 to RG9 are QUESTS' rule, nobody comes to him with a matter of his own while the first line is open; a mended copy runs there. So the run on a3292b54 spoken of above is not made here.
