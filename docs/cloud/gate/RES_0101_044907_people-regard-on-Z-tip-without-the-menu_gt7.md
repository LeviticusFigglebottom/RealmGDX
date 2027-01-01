# RES 0101_044907_people-regard-on-Z-tip-without-the-menu_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 07:19 UTC. claude/cloud-z-p4 c035ed059. **Taken by GT7, 04:49 UTC: test_life_regard.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**The answer: most of it is not the menu's.** Without the menu, on Z's tip c035ed059, RG3, RG3b, RG4, RG5, RG6 and RG7 are red. Plain fab4e31a8 has RG3b and RG4 alone, so RG3, RG5, RG6 and RG7 came into Z's tip with something else joined since batch 11.
| row | plain fab4e31a8 | Z's tip c035ed059 | with the menu bcfec17e2 |
|---|---|---|---|
| RG1 stranger greeted | green | green | **red** |
| RG3 joined, greeted for it | green | red | red |
| RG3b the bread | red | red | red |
| RG4 spoken to as a Warden | red | red | green |
| RG5 the Warden's room at half | green | red | green |
| RG6 a word in passing | green | red | green |
| RG7 the guard's shift | green | red | red |
| RG8 to RG15 | green | not reached | red: RG8, 9, 10, 11, 15 |
The run was cut by its clock (1800 s) after RG7; it goes slower here than elsewhere (1637 s with the menu, 831 s on the plain base).

## Red
- `test_life_regard` rc 124 (guard: cut for time), 1801 s, 0 SCRIPT ERROR, peak 5173 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Look all you like. I've stopped watching your hands. | brannoc: They say you did right by us. I'd sooner hear it from you, but I'll take it.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
    - FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: There you are. I've heard your name twice this week, and neither time in a curse. | { "guard": "NOT OF THE POOL: Evening, morning, whatever it is. You\'re one who turns up.", "trader": "NOT OF THE POOL: Someone spoke well of you at this very counter. I didn\'t argue." } | brannoc: You'll find folk nod firs
    - FAIL RG6 passing people, a word for the Warden through the bark gate
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: The road watch knows you. That saves us both some questions. | 0 -> 0]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
