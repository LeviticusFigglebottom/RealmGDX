# Result 1225_083715_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-cloak @ c7cdf90b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_cloak_falls, test_at_ease, 08:38 UTC. **What is not named here is free.**

**test_cloak_falls, 43 of 50. CF0 to CF7 are green, CF5 and CF6 too; all seven red rows are the new CF8, the shield on his back over the cloak:**

| he | a boot through the cloth (1.0 cm allowed) | the board behind the cloth (1.0 cm allowed) |
|---|---|---|
| walks | 0.0 | **3.3** |
| trots | 0.0 | **3.3** |
| runs | 0.0 | **3.3** |
| steps back | **32.7**, in 21 of 90 looks, worst at frame 204 at (-2.9, -10.9, -10.3) | **3.4** |
| to the left | 0.0 | **4.1** |
| to the right | 0.1 | **3.5** |

- **The board goes with the cloth, but some 3.3 cm too deep, the same in every way he goes.** Planted (the board stays) it is 23.1 cm, so the cure works for the most part, and what is left looks like a fixed offset and not like a lag: walking and running give the same 3.3.
- **Stepping back is another matter:** with the shield in hand no boot comes through that way (CF5 back: 0.0 of 90), with it on his back in 21 looks of 90. The board holds the cloak closer to him, and there his heels go. Whether the 32.7 cm is the true depth or the measure catching a fold I did not look into.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_falls [--fixed-fps 60] | c7cdf90b | **FAIL** rc=1 | 187 | 2.7 | 0 |
| test_at_ease [--fixed-fps 60] | c7cdf90b | pass | 257 | 2.7 | 0 |

**test_cloak_falls [--fixed-fps 60]** @ c7cdf90b (rc=1, 187 s)
```
  [FAIL] CF8 ... and the board is 3.3 cm behind the cloth at most (239500 of its corners were looked at)
  [FAIL] CF8 ... and the board is 3.3 cm behind the cloth at most (238896 of its corners were looked at)
  [FAIL] CF8 ... and the board is 3.3 cm behind the cloth at most (238430 of its corners were looked at)
  [FAIL] CF8 shield on his back, back: a boot 32.7 cm through the cloth at (-2.9, -10.9, -10.3), frame 204, in 21 of 90 looks; 35687 corners met cloth
  [FAIL] CF8 ... and the board is 3.4 cm behind the cloth at most (231089 of its corners were looked at)
  [FAIL] CF8 ... and the board is 4.1 cm behind the cloth at most (249394 of its corners were looked at)
  [FAIL] CF8 ... and the board is 3.5 cm behind the cloth at most (223475 of its corners were looked at)
```
