# Result 1230_132037_worldgen_gt4 (final)
- branch: claude/prod-country-b11-mend; run on 169f7714, 1d6a9896; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 3 not green; SCRIPT ERROR 0

**FINAL. Six runs in turn, nothing beside them: the new one is NOT dearer by more than the spread. This box's own speed swings by a factor of two between runs of the same commit, and the row is red or green by that.**

| run | commit | ms a settlement (the row's number) | design setup with settlements | whole suite |
|---|---|---|---|---|
| 1 | new 169f771489 | 240.0 | 3310 ms | 362 s |
| 2 | old 1d6a9896d9 | **437.2** | 4068 ms | 486 s |
| 3 | new | **455.9** | 3790 ms | 447 s |
| 4 | old | 288.5 | 3448 ms | 414 s |
| 5 | new | **439.3** | 4644 ms | 502 s |
| 6 | old | 224.5 | 3235 ms | 419 s |

- Best of three: new 240.0, old 224.5. Mean: new 378, old 317. Spread inside one commit: new 216, old 213 ms. So a difference of some tens of ms can neither be shown nor ruled out by these six; one of the size seen between green and red (200 ms) is the machine's.
- Over the gate of 400: two of three new, one of three old, all on an empty box. The 463.6 ms of 1230_124538 is of the same kind.
- **Why the row jumps:** the test takes the WORST world (test_settlement_planner.gd:306, `maxf`), so a single slow moment decides it. The fastest or the middle of its worlds would hold still, and could keep a tighter gate.
- No per-stage times are printed. The pair with 3918ab2173 was not run: the condition for it (dearer by more than the spread) is not met.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_planner run 1, new | - | PASS | 362 | 3.1 | 0 | - | 169f7714 |
| test_settlement_planner run 2, old | - | RED (exit 1) | 486 | 3.1 | 0 | - | 1d6a9896 |
| test_settlement_planner run 3, new | - | RED (exit 1) | 447 | 3.1 | 0 | - | 169f7714 |
| test_settlement_planner run 4, old | - | PASS | 414 | 3.1 | 0 | - | 1d6a9896 |
| test_settlement_planner run 5, new | - | RED (exit 1) | 502 | 3.1 | 0 | - | 169f7714 |
| test_settlement_planner run 6, old | - | PASS | 419 | 3.1 | 0 | - | 1d6a9896 |

test_settlement_planner run 2, old, the failing lines:
```
FAIL the planner costs 437.2 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```

test_settlement_planner run 3, new, the failing lines:
```
FAIL the planner costs 455.9 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```

test_settlement_planner run 5, new, the failing lines:
```
FAIL the planner costs 439.3 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```
