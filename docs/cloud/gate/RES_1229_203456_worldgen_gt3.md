# Result 1229_203456_worldgen_gt3 (final, 21:45 UTC, by GT3)
- branch: claude/prod-worldgen-r29 @ 95ae770b1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Are old journeys' countries the same, bit for bit, on B = 95ae770b1 and A = 86ae59887? YES, all six** (seeds 1 and 6, numbers 0, 1, 2): 0 sums differ, none stands on A only, and on B only there are the expected `shape` and `own_houses` of every place.

```
s1 r0: A 2461, B 2467 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
s1 r1: A 5229, B 5241 sums; differ 0, only A 0, only B 0 beside 12 shape/own_houses {}
s1 r2: A 2670, B 2676 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
s6 r0: A 1659, B 1665 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
s6 r1: A 6470, B 6490 sums; differ 0, only A 0, only B 0 beside 20 shape/own_houses {}
s6 r2: A 1908, B 1914 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
```
0 SCRIPT ERROR, no number refused. The comparison can be red: with the same tool and the same sums of A it found 81 to 300 differing sums a country on f0ba2d745 and 31 to 289 on 9da8f3e34; and on B, s1 r2 against s6 r2 differ in 1,262 of 1,835 common names. Since nothing differs, no dressing was dumped and SettlementAnimals.plan was not compared apart; its rows are not among the sums by name, so if you want that proved by itself, ask.

**Suites:** test_every_script_loads, test_settlement_dress (its planted ring bites again), test_settlement_planner, test_parish: green. **test_settlement_doors: red on seed 2 alone, 30 of 39 doorways: the nine are all `stilt_long`**, the hero 1.16 m before the door and 1.18 m under its floor. These are the numbers of the last build's fault of HeroWay (RES_1229_181311_worldgen_gt3: he is led off open steps), and your branch does not hold its cure (d487f9c61 on claude/prod-motion-r29, by now in cloud-z-r29). PROVED: with `HeroWay.on = false` and nothing else changed the suite is green, 30 of 30, on 95ae770b1. Nothing to mend at the houses; the cure comes with cloud-z-r29.

11 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| country_sums_B_s1_r0 | PASS | 102 | 3.3 | 1 |
| country_sums_B_s1_r1 | PASS | 175 | 3.3 | 2 |
| country_sums_B_s1_r2 | PASS | 109 | 3.3 | 1 |
| country_sums_B_s6_r0 | PASS | 90 | 3.3 | 1 |
| country_sums_B_s6_r1 | PASS | 192 | 3.3 | 2 |
| country_sums_B_s6_r2 | PASS | 107 | 3.3 | 1 |
| test_every_script_loads | PASS | 139 | 3.1 | 2 |
| test_parish | PASS | 163 | 3.1 | 2 |
| test_settlement_doors | **red** | 262 | 6.4 | 1 |
| test_settlement_dress | PASS | 114 | 3.2 | 2 |
| test_settlement_planner | PASS | 316 | 3.2 | 2 |
| zz_gt3_doors.HeroWay_off | PASS | 256 | 6.3 | 0 |

test_settlement_doors:
```
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
SETTLEMENT DOORS: 1 FAILED
```
