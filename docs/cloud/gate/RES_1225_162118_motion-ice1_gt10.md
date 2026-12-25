# Result 1225_162118_motion-ice1_gt10 (part, 1 to come, by GT10)
- branch: claude/cloud-z-batch10 @ 2ef4cbf0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 16:27 UTC, whole.** An import comes first.

**test_we_ice_lands: green. The bank at (-88, 24) is open: IL2, he comes out by his own strokes at (-88.48, -1.56, 24.46).** All IL rows stand below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_ice_lands | 2ef4cbf0 | pass | 130 | 4.5 | 0 |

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
