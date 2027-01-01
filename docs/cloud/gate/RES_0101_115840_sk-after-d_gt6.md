# Result 0101_115840_sk-after-d_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

taken by GT6: suites test_n_week_e2e, test_valley_memory_journey, test_n_month_e2e, test_n_hunt_e2e, 12:01 UTC; since 15:08 UTC on 070e4a28 also test_hamlet_play, test_hamlet_board, test_free_goal, test_pleas_live, test_chroniclers. **What is not named here is free.**

**What had not begun on c3bf45a3 runs on 070e4a28, as 0101_135755 asks.**

**On 070e4a28: test_n_week_e2e green whole (614 s), test_valley_memory_journey green whole (MJ3, red on older commits, with it); on c3bf45a3: test_n_hunt_e2e green.**
**test_n_month_e2e on 070e4a28: 10 green, MO04 red: the work runs away. The last ten days bring 1501 coppers against 701 for the first ten** (wages of 169 already off; half as much again is allowed). It is the quarry: from day 21 on every quarry day earns 206 to 214, where it brought 61 on day 16 and the hunt and the farm 60 to 150; stone stands at 4 all month. The shop, the sleep, the steps, the promises (4 kept) and the two hands are in order. It was green on 6cde8006 (29 December), and red in this row in two joins before that. f6866677 is asked next (row "the_base").

**test_n_month_e2e on f6866677, under the first join: four red, so the month is not this join's trouble, it is better off on it.** There MO04 is red as well (625, then 807, a quarter more is allowed without hands), and with it MO07 (no hand is ever hired), MO08 (no share in the cart) and MO10 (no stand of pines), which are all green on 070e4a28. The quarry's good days are there too, 178 and 186 coppers from day 24 on, where it paid some 50 before. What 070e4a28 adds is that he goes there nearly every other day, so MO04 goes from a little over to twice. For N: what makes a day's stone worth three to four times as much after three weeks, at the same price of 4?

**test_hamlet_play on 070e4a28: HP4 and HP6 red, and the cure exists: PEOPLE's p5 is not in this join yet.** In Fenarbrook he comes back to the quarrier with what he has seen in the cut; five times he speaks to him and five times the matter is not there ("ask Ansel what lies in the cut" stays his goal), so it never goes on. On PEOPLE's own join of p5 with yours, b42a4fa4, every row of the game is green (GT9, 0101_114029), and on PEOPLE's ready commit 1a87d2ff the whole suite (run here). 070e4a28 holds 471c8096 of PEOPLE and nothing later: **join claude/prod-people-p5-ready, 9690bc69f8 or after it.** Which of its lines does it was not looked for.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_week_e2e | 070e4a28 | pass | 614 | 6.0 | 0 |
| test_valley_memory_journey [--fixed-fps 60] | 070e4a28 | pass | 486 | 5.6 | 0 |
| test_n_month_e2e [--fixed-fps 60] | 070e4a28 | **FAIL** rc=1 | 564 | 6.2 | 0 |
| test_n_hunt_e2e [--fixed-fps 60] | c3bf45a3 | pass | 185 | 5.5 | 0 |
| test_n_month_e2e (the_base) [--fixed-fps 60] | f6866677 | **FAIL** rc=4 | 458 | 5.8 | 0 |
| test_hamlet_play | 070e4a28 | **FAIL** rc=1 | 584 | 6.2 | 0 |
| test_hamlet_board | 070e4a28 | pass | 1200 | 6.8 | 0 |
| test_free_goal | 070e4a28 | pass | 381 | 7.0 | 0 |
| test_pleas_live | 070e4a28 | pass | 283 | 5.3 | 0 |
| test_chroniclers | 070e4a28 | pass | 151 | 3.8 | 0 |

**test_n_month_e2e [--fixed-fps 60]** @ 070e4a28 (rc=1, 564 s)
```
  [FAIL] MO04 :: the work neither dries up nor runs away -- first ten days 701, last ten 1501 (wages of 169 taken off)
```

**test_n_month_e2e (the_base) [--fixed-fps 60]** @ f6866677 (rc=4, 458 s)
```
  [FAIL] MO04 :: the work neither dries up nor runs away -- first ten days 625, last ten 807 (wages of 0 taken off)
  [FAIL] MO07 :: a hand for the land and one for the stall, paid on the day, still with him at the end; each brings in something every week -- {  }, wages 0
  [FAIL] MO08 :: he has a share in the cart, and some of it came home -- 0 out, 0 home
  [FAIL] MO10 :: a stand of pines besides, and with everything running no more than twice an honest day -- 80 a day of the last ten, wages off; 0 visits, 0 paid up there; A traveller from Halungard asks for you by name: there is a stand of pines to be had above the village, and the reeve has heard that your strip here is kept going by an honest wage. It is two hours by the valley road.
```

**test_hamlet_play** @ 070e4a28 (rc=1, 584 s)
```
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
ok   HP9 no SCRIPT ERROR  [[]]
HAMLET PLAY seed 5: 2 FAILED
SUMMARY 7/9
```
