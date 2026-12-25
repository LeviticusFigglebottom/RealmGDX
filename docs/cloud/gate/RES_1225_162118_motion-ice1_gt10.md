# Result 1225_162118_motion-ice1_gt10 (complete, by GT10)
- branch: claude/cloud-z-batch10 @ 2ef4cbf0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 16:27 UTC, whole.** An import comes first.

**test_we_ice_lands: green. The bank at (-88, 24) is open: IL2, he comes out by his own strokes at (-88.48, -1.56, 24.46).** All IL rows stand below.

**test_out_of_the_water: 5 rows red, 2194 s; the table's row is set by hand from the log's own last line ("5 FAILED"), because the game outlived the runner that began it.** Nobody is held for good (OW1, OW2: 0 of 54 places, cloth and plate). The places told under the red rows:
```
  [FAIL] OW4 :: the same 6 with them, 0 kg: 0 hold him, he goes up 5
  [FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 21.2 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 1 of 54 places keep him over 10 s, the longest 35.2 s
     LOW LEDGE (-65.4, 16.4) to (-73.6, 11.6), 0 kg, dry after ten seconds but no further that way: at (-75.82, -1.2, 10.23), 0.40 over the water
     IN VAIN (-127.6, 183.1) to (-121.9, 183.9), 0 kg, ten seconds, then another shore: at (-122.21, -1.68, 183.79): the edge lies 0.87 over the water, within his reach and yet refused
     IN VAIN (-69.4, 5.9) to (-74.1, 6.5), 0 kg, ten seconds, then another shore: at (-69.37, -2.59, 6.87): a deck over his head
     LOW LEDGE (-73.8, 9.1) to (-74.0, 9.2), 0 kg, dry after ten seconds but no further that way: at (-75.84, -1.24, 10.42), 0.36 over the water
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 2 places, 0 at most
     IN VAIN (-131.6, 173.9) to (-120.7, 176.8), 45 kg, ten seconds, then another shore: at (-120.6, -0.97, 177.07): no floor within 1.7 m
     IN VAIN (-127.6, 183.1) to (-121.9, 183.9), 45 kg, ten seconds, then another shore: at (-122.21, -1.69, 183.77): the edge lies 0.87 over the water, within his reach and yet refused
     IN VAIN (-69.4, 5.9) to (-74.1, 6.5), 45 kg, ten seconds, then another shore: at (-69.37, -2.67, 6.78): a deck over his head
     LOW LEDGE (-73.8, 9.1) to (-74.0, 9.2), 45 kg, dry after ten seconds but no further that way: at (-75.85, -1.25, 10.44), 0.35 over the water
  [FAIL] OW6 :: in plate at 1, 0 at most
     IN VAIN (-131.6, 240.6) to (-130.1, 240.6), 0 kg, ten seconds, then another shore: at (-131.2, -2.06, 240.62): the edge lies 2.50 over the water, too high
     LOW LEDGE (-131.6, 240.6) to (-130.1, 240.6), 0 kg, dry after ten seconds but no further that way: at (-130.39, -1.24, 240.6), 0.36 over the water
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_ice_lands | 2ef4cbf0 | pass | 130 | 4.5 | 0 |
| test_out_of_the_water | 2ef4cbf0 | **FAIL** rc=1 | 2194 | 5.0 | 0 |

test_we_ice_lands @ 2ef4cbf0, lines asked for:
```
PASS IL1 a bank with bearing ice before it at home  [{ "from": (-150.0, -1.0, 215.5), "dir": (-0.0, 0.0, 1.0) }]
PASS IL1 it bears him dry and says so  [(-149.7893, -1.570655, 218.8142), 'The ice is white and thick here. It bears you, though it would not bear a horse.']
PASS IL1 and no second floor lies on the pond  []
PASS IL2 a bank with thin ice before it  [{ "from": (-88.22182, -1.5, 24.22182), "dir": (-0.707107, 0.0, 0.707107) }]
PASS IL2 it carries him while it cracks, says so, and goes  [told [1, 1], 123 frames on it, 5 creaks]
PASS IL2 and he is in the cold water, once  [1.09 under the ice's top]
PASS IL2 he comes out by his own strokes  [(-88.4753, -1.561305, 24.45643)]
PASS IL3 a bank with thin ice before it  [{ "from": (-278.5674, 26.0, -761.0709), "dir": (-0.382683, 0.0, -0.92388) }]
PASS IL3 it carries him while it cracks, says so, and goes  [told [1, 1], 124 frames on it, 4 creaks]
PASS IL3 and he is in the cold water, once  [0.66 under the ice's top]
PASS IL3 he comes out by his own strokes  [(-279.0425, 25.93317, -761.8276)]
PASS IL4 (planted) an ice that is nobody's: through it without a word  [The ice is white and thick here. It bears you, though it would not bear a horse.]
PASS IL5 no SCRIPT ERROR  [[]]
WE ICE LANDS: 13/13 passed
```

**test_out_of_the_water** @ 2ef4cbf0 (rc=1, 2194 s)
```
  [FAIL] OW4 :: the same 6 with them, 0 kg: 0 hold him, he goes up 5
  [FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 21.2 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 1 of 54 places keep him over 10 s, the longest 35.2 s
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 2 places, 0 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
OUT OF THE WATER: 5 FAILED
```
