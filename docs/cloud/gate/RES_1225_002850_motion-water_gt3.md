# Result 1225_002850_motion-water_gt3 (final, 03:34 UTC, by GT3)
- branch: claude/prod-motion-water @ ed3020681; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

GT3 has the first ten, all answered now; the other eight are GT4's (RES_1225_002850_motion-water_gt4.md).

**test_line_climb: 16 of 17, one row, LC5, at its very limit and older than this branch.** "He hangs there with the stick let go": 2.23 m, then 2.43, a rise of 0.20 where less than 0.20 is allowed: he ends the pull he has begun. The hub has the same row red without the ladders' work too (dungeons' ladders-2, dcf7410c3), and it has been green and red by turns since. A limit of a rung (0.25 m) would say what is meant.

**test_out_of_the_water: 6 rows red, no one is held for good (0 of 54 in cloth and in plate; OW3, OW4, OW7 green), but more places than allowed are slow.**
- OW8, steered as a player does: 4 of 54 keep him over 10 s, in cloth (longest 33.1 s) and in plate (38.2 s); none allowed.
- OW5: the shore before him refuses him for ten seconds at 7 places in cloth (4 allowed) and 5 in plate (3 allowed). OW6: low ledges at 3 in cloth and 2 in plate, none allowed (1 on d5905cf0 and on batch 2, in plate).
- **Where to look first:** at five of the seven the test says "the edge lies 0.20 to 0.89 m over the water, within his reach and yet refused", all on the lake's shore between z 165 and 211: the hands find the edge and the climb out is not given. The others are the pier's foot at the bridge (-69, 6 to 16), where a deck is over his head or the ledge ends.
- In plate the same shore again: (-125.9, 165.6), (-127.6, 183.1), (-127.6, 210.4) "within his reach and yet refused"; new (-131.6, 173.9), "no floor within 1.7 m".
- The places in cloth, word for word:
```
     A PLAYER (-65.4, 16.4) to (-73.6, 11.6), 0 kg: 13.2 s, at (-75.84, -1.02, 12.26)
     A PLAYER (-134.9, 190.1) to (-146.1, 188.6), 0 kg: 25.4 s, at (-147.88, -0.99, 196.75)
     A PLAYER (-131.1, 200.9) to (-124.9, 200.9), 0 kg: 24.1 s, at (-123.62, -1.0, 199.53)
     A PLAYER (-69.4, 5.9) to (-74.1, 6.5), 0 kg: 33.1 s, at (-75.83, -1.04, -0.38)
     A PLAYER (-65.4, 16.4) to (-73.6, 11.6), 45 kg: 12.2 s, at (-75.83, -1.02, 12.28)
     A PLAYER (-125.9, 165.6) to (-118.2, 166.6), 45 kg: 17.2 s, at (-116.93, -0.78, 163.3)
     A PLAYER (-127.6, 183.1) to (-121.9, 183.9), 45 kg: 10.1 s, at (-120.94, -0.63, 181.55)
     A PLAYER (-69.4, 5.9) to (-74.1, 6.5), 45 kg: 38.2 s, at (-75.75999, -1.0, 0.21)
     A PLAYER (-131.6, 240.6) to (-130.1, 240.6), 0 kg: held, at (-130.89, -2.0, 241.81)
     LOW LEDGE (-69.9, -134.6) to (-68.7, -134.6), 0 kg, dry after ten seconds but no further that way: at (-68.22, -1.07, -134.68), 0.53 over the water
     IN VAIN (-86.8, 24.5) to (-87.0, 24.4), 0 kg, ten seconds, then another shore: at (-89.8, -2.65, 24.2): he stood on it and slid back
     LOW LEDGE (-65.4, 16.4) to (-73.6, 11.6), 0 kg, dry after ten seconds but no further that way: at (-75.83, -1.2, 10.24), 0.40 over the water
     IN VAIN (-125.9, 165.6) to (-118.2, 166.6), 0 kg, ten seconds, then another shore: at (-118.66, -2.0, 166.41): the edge lies 0.62 over the water, within his reach and yet refused
     IN VAIN (-127.6, 183.1) to (-121.9, 183.9), 0 kg, ten seconds, then another shore: at (-122.22, -1.82, 183.49): the edge lies 0.89 over the water, within his reach and yet refused
     IN VAIN (-134.9, 190.1) to (-146.1, 188.6), 0 kg, ten seconds, then another shore: at (-145.82, -2.0, 188.58): the edge lies 0.69 over the water, within his reach and yet refused
     IN VAIN (-131.1, 200.9) to (-124.9, 200.9), 0 kg, ten seconds, then another shore: at (-125.12, -2.0, 200.9): the edge lies 0.20 over the water, within his reach and yet refused
     IN VAIN (-127.6, 210.4) to (-125.8, 210.4), 0 kg, ten seconds, then another shore: at (-126.16, -1.99, 210.58): the edge lies 0.43 over the water, within his reach and yet refused
     IN VAIN (-69.4, 5.9) to (-74.1, 6.5), 0 kg, ten seconds, then another shore: at (-69.37, -2.59, 6.87): a deck over his head
     LOW LEDGE (-73.8, 9.1) to (-74.0, 9.2), 0 kg, dry after ten seconds but no further that way: at (-75.84, -1.25, 10.42), 0.35 over the water
     LOW LEDGE (-69.9, -134.6) to (-68.7, -134.6), 45 kg, dry after ten seconds but no further that way: at (-68.22, -1.07, -134.67), 0.53 over the water
```

8 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_ladder_in_play, test_out_of_the_water

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_climb_out | PASS | 23 | 2.5 | 2 |
| test_every_script_loads | PASS | 71 | 2.5 | 1 |
| test_hero_way | PASS | 9 | 2.5 | 3 |
| test_ladder_in_play | PASS | 120 | 3.8 | 2 |
| test_leap_out | PASS | 12 | 2.5 | 3 |
| test_ledge | PASS | 64 | 2.5 | 3 |
| test_line_climb | **red** | 91 | 2.5 | 2 |
| test_out_of_the_water | **red** | 2617 | 3.8 | 1 |
| test_site_ladders | PASS | 118 | 3.0 | 3 |
| test_swim_pose | PASS | 65 | 2.5 | 2 |

test_line_climb:
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
```

test_out_of_the_water:
```
  [FAIL] OW8 :: steered as a player does, 0 kg: 4 of 54 places keep him over 10 s, the longest 33.1 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 4 of 54 places keep him over 10 s, the longest 38.2 s
  [FAIL] OW5 :: in cloth the shore before him refuses him for ten seconds at 7 places, 4 at most
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 3 places, 0 at most
  [FAIL] OW5 :: in plate at 5, 3 at most
  [FAIL] OW6 :: in plate at 2, 0 at most
OUT OF THE WATER: 6 FAILED
```

test_site_ladders, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.06377, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.008047, 0.158203, 0.762146), move_dir (0.070905, 0.0, 0.997483); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA3 level 1: takes it true, reaches its end true, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.750196, -0.00293, -0.434326), move_dir (0.000379, 0.0, 1.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA5 level 1: takes it true, reaches its end true, the key there leads to level 0, and out again true
   he stands at (0.000195, 0.0, 1.700195) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.008762, 0.219666, 0.756836), move_dir (-0.995156, 0.0, 0.09831); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA6 level 0: takes it true, reaches its end true, the key there leads to level 1
SUMMARY test_site_ladders: 6 passed, 0 failed
```
