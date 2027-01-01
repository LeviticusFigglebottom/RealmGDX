# RES 0101_045911_people-ready-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:44 UTC. claude/prod-people-p4-join c624268b0. **Taken by GT7, 05:16 UTC: test_life_regard, test_town_pride_journey.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_life_regard on c624268b0 was ended after 23 minutes, superseded by 0101_054239_people-regard2 (cdab76d3e), which wants it longer.** Until then red: RG3, RG3b, RG4, RG5, the same as on Z's tip without the menu (RES_0101_044907).
**test_town_pride_journey PJa3, PJb3, PJc3** as on bcfec17e2; its run on plain fab4e31a8 stands in RES_0101_040223_people-final3-p4_gt7.
**05:50 UTC, town_pride on plain fab4e31a8: green, but by a hair** (1, 1 and 2 of eight people speak of it; the row wants one). With the menu 0, 0 and 0, twice the same. Three hamlets at nought in two runs is more than chance would easily give, and still each row hangs on one person; twenty people asked instead of eight would settle it.

## Red
- `test_town_pride_journey` rc 1, 616 s, 0 SCRIPT ERROR, peak 5926 MB, 1 beside at start
    - FAIL PJa3 Draunbrook: of 8 people 0 speak of it, 1 of a neighbour's
    - FAIL PJb3 Ithenholt: of 8 people 0 speak of it, 1 of a neighbour's
    - FAIL PJc3 Fenothas: of 8 people 0 speak of it, 0 of a neighbour's
    - TOWN PRIDE: 3 FAILED
- `test_life_regard` rc -15, 1328 s, 0 SCRIPT ERROR, peak 5046 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Look all you like. I've stopped watching your hands. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
    - FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: Back again? Good. We were running short of useful people. | { "guard": "NOT OF THE POOL: Evening, morning, whatever it is. You\'re one who turns up.", "trader": "NOT OF THE POOL: Look all you like. I\'ve stopped watching your hands." } | brannoc: You're the one who lends a hand. Sit, stand, as you like. | 

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
