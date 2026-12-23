# Result 1223_024947_weapons-stone (part, 02:57 UTC)
- branch: claude/fix-barrow-stone @ d32fce20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**NS1 is GREEN, though the request expects it red.** 66 places tried round the bier, none of them safe from the leader. Exit 0, SCRIPT ERROR 0, `--fixed-fps 60`, d32fce20 in its own checkout, nothing mended.
- **It runs on seed 42; the bots of 014358 and 020701 played seed 11,** and the hero's room lies elsewhere there: here the leader's post is cell (159, 24, 239), there (138, 24, 622). So the place where staff1 stood, (8180.2, 1.5, 10.4), is not beside this bier. GT4 runs a scratch copy with `valley_seed = 11` too; its lines come below.

Whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [NS0] the leader at the hoard, and the bier
  bier (8178.5, 1.5, -12.875), stone (8178.531, 2.75, -13.71875), chest (8180.656, 1.8125, -11.96875), leader at home (159.0, 24.0, 239.0) = (8180.438, 1.5, -7.0625)
  [PASS] [NS1] 66 places tried round the bier; it never struck him at 0: 
BARROW_NOWHERE_SAFE_SUMMARY: passed=2 failed=0
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_nowhere_safe | PASS | 115 | 2.3 |  |

To come: test_barrow_nowhere_safe_seed_11
