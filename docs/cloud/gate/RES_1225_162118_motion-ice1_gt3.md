# Result 1225_162118_motion-ice1_gt3 (final, 16:59 UTC, by GT3)
- branch: claude/cloud-z-batch10 @ 2ef4cbf08; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The bank at (-88, 24) is open: he goes in by the thin ice and comes out by his own strokes.** test_we_ice_lands 13 of 13. The IL rows whole:
    PASS IL1 a bank with bearing ice before it at home  [{ "from": (-150.0, -1.0, 215.5), "dir": (-0.0, 0.0, 1.0) }]
    PASS IL1 it bears him dry and says so  [(-149.7893, -1.570655, 218.8142), 'The ice is white and thick here. It bears you, though it would not bear a horse.']
    PASS IL1 and no second floor lies on the pond  []
    PASS IL2 a bank with thin ice before it  [{ "from": (-88.22182, -1.5, 24.22182), "dir": (-0.707107, 0.0, 0.707107) }]
    PASS IL2 it carries him while it cracks, says so, and goes  [told [1, 1], 123 frames on it, 5 creaks]
    PASS IL2 and he is in the cold water, once  [1.09 under the ice's top]
    PASS IL2 he comes out by his own strokes  [(-88.49255, -1.56575, 24.46796)]
    PASS IL3 a bank with thin ice before it  [{ "from": (-278.5674, 26.0, -761.0709), "dir": (-0.382683, 0.0, -0.92388) }]
    PASS IL3 it carries him while it cracks, says so, and goes  [told [1, 1], 124 frames on it, 4 creaks]
    PASS IL3 and he is in the cold water, once  [0.65 under the ice's top]
    PASS IL3 he comes out by his own strokes  [(-279.0418, 25.93348, -761.8271)]
    PASS IL4 (planted) an ice that is nobody's: through it without a word  [The ice is white and thick here. It bears you, though it would not bear a horse.]
    PASS IL5 no SCRIPT ERROR  [[]]

**test_out_of_the_water was stopped after 25 minutes** (its room went to the door of batch 10), so what it had not reached is not judged. Two rows red by then:
- `[FAIL] OW4 :: the same 6 with them, 0 kg: 0 hold him, he goes up 5`
- `[FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 27.1 s`
- `[FAIL] OW8 :: steered as a player does, 45 kg: 3 of 54 places keep him over 10 s, the longest 60.0 s`

The places that keep him:
    A PLAYER (-65.4, 16.4) to (-73.6, 11.6), 0 kg: 27.1 s, at (-75.87, -1.03, 12.2)
    A PLAYER (-69.4, 5.9) to (-74.1, 6.5), 0 kg: 20.6 s, at (-75.55, -1.04, 12.83)
    A PLAYER (-131.6, 173.9) to (-120.7, 176.8), 45 kg: 10.5 s, at (-120.21, -1.0, 177.26)
    A PLAYER (-69.4, 5.9) to (-74.1, 6.5), 45 kg: held, at (-67.8, 2.41, 3.18)
    A PLAYER (-73.8, 9.1) to (-74.0, 9.2), 45 kg: 22.4 s, at (-75.84, -1.02, 12.26)
    A PLAYER (-131.6, 240.6) to (-130.1, 240.6), 0 kg: held, at (-130.74, -2.0, 241.82)

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_we_ice_lands

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_out_of_the_water | **red** | 1504 | 4.7 | 1 |
| test_we_ice_lands | PASS | 166 | 4.2 | 1 |

test_out_of_the_water:
```
  [FAIL] OW4 :: the same 6 with them, 0 kg: 0 hold him, he goes up 5
  [FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 27.1 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 3 of 54 places keep him over 10 s, the longest 60.0 s
```
