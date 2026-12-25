# Result 1225_151707_weapons_gt3 (final, 15:27 UTC, by GT3)
- branch: claude/prod-weapons-cloak @ 309da7301; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**One thing is red, twice: test_cloak_falls CF2, running, with and without mail:** `it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 94 and 254 mm out` (with mail 93 and 251). On 63b780546 (1225_084846, green, this machine too) the same row had 0 times and 200 to 237 mm: so the cloak of a runner now swings over 160 mm and not over 37. Walking 180 to 281 mm and trotting 262 to 388 mm pass. The five other suites are green.

5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_arms_worn | PASS | 30 | 2.5 | 3 |
| test_at_ease | PASS | 174 | 2.6 | 2 |
| test_cloak_falls | **red** | 364 | 2.6 | 0 |
| test_every_script_loads | PASS | 102 | 2.5 | 2 |
| test_figure_bones | PASS | 35 | 2.5 | 1 |
| test_shoulder_closed | PASS | 341 | 2.7 | 2 |

test_cloak_falls:
```
  [FAIL] CF2 cloak, run: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 94 and 254 mm out
  [FAIL] CF2 mail+cloak, run: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 93 and 251 mm out
```
