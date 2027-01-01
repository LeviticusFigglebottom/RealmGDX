# Result 0101_033235_rooms-walls5-p4_gt3 (FINAL, 03:55 UTC, by GT3)
- branch: claude/prod-rooms-inside-p4 @ 0110c22ac; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_life_house_inside green on 0110c22acc. test_life_home_country: HC11 is red at the village house (hamlet_3_b53), in two runs of two and in the same words.** Both were stopped by GT3 (exit -15) when ROOMS sent cd23bdbe31, whose test waits for the walls: it runs in 0101_035008_rooms-country-p4, GT3. Every other row they had come to was green, the town house's HC11 among them.

**FINAL here; test_town_home_journey, test_sk_teachers_live, test_life_inheritance are GT5's.**

```
FAIL HC11 s216172782113783841:settlement_hamlet_3_b53: at 1836 places round it he is not in it, at 1836 within he is  [told in [(-1.5, -0.0625, 0.25), (-1.5, -0.0625, 0.5), (-1.5, -0.0625, 0.75), (-1.5, -0.0625, 1.0), (-1.5, -0.0625, 1.25), (-1.5, -0.0625, 1.5)], offered { "room": (-1.25, -0.0625, 0.25), "hearth": (-1.25, -0.0625, 0.75), "out": (-0.75, -0.0625, 0.75), "piece": (0.25, -0.0625, 1.5), "chest": (0.25, -0.0625, 3.25), "bed": (1.25, -0.0625, 3.0) }, lost within [(-0.5, -0.0625, 3.5), (-0.5, -0.0625, 3.75), (-0.5, -0.0625, 4.0), (-0.5, -0.0625, 4.25), (-0.5, -0.0625, 4.5), (-0.5, -0.0625, 4.75)]]
```
Read from it: both walks of the test, the one from outside the door and the one from within, count the same 1836 places. So the walk from outside came into the house by some other way than the doorway (told in, from 0.25 m behind the door inwards), and the one from within came out. Either a wall of this house lets a body through, or its walls did not stand yet when the test walked. `in_house` itself answers by the house's box here as it should.

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_life_house_inside

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_home_country | **red** | 891 | 6.3 | 1 |
| test_life_home_country.again | **red** | 490 | 5.7 | 1 |
| test_life_house_inside | PASS | 225 | 5.2 | 1 |

test_life_home_country:
```
FAIL HC11 s216172782113783841:settlement_hamlet_3_b53: at 1836 places round it he is not in it, at 1836 within he is  [told in [(-1.5, -0.0625, 0.25), (-1.5, -0.0625, 0.5), (-1.5, -0.0625, 0.75), (-1.5, -0.0625, 1.0), (-1.5, -0.0625, 1.25), (-1.5, -0.0625, 1.5)], offered { "room": (-1.25, -0.0625, 0.25), "hearth": (-1.25, -0.0625, 0.75), "out": (-0.75, -0.0625, 0.75), "piece": (0.25, -0.0625, 1.5)
```

test_life_home_country.again:
```
FAIL HC11 s216172782113783841:settlement_hamlet_3_b53: at 1836 places round it he is not in it, at 1836 within he is  [told in [(-1.5, -0.0625, 0.25), (-1.5, -0.0625, 0.5), (-1.5, -0.0625, 0.75), (-1.5, -0.0625, 1.0), (-1.5, -0.0625, 1.25), (-1.5, -0.0625, 1.5)], offered { "room": (-1.25, -0.0625, 0.25), "hearth": (-1.25, -0.0625, 0.75), "out": (-0.75, -0.0625, 0.75), "piece": (0.25, -0.0625, 1.5)
```
