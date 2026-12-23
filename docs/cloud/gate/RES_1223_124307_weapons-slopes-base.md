# Result 1223_124307_weapons-slopes-base (final)
- branch: claude/cloud-z-trial5 @ 5bd352fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 red; SCRIPT ERROR 0

**Batch 1 (5bd352fb, without the natural slopes) has none of the five reds of batch 3 (31a91c20, 1223_113208_people-batch3b).** One run each.

| row | 5bd352fb, here | 31a91c20, GT6 |
|---|---|---|
| OW7 QA's place 7 toward (-54, 43), 45 kg | green (held, "a deck over his head", which the row allows) | red: held, "the edge lies 0.60 over the water, within his reach and yet refused" |
| OW6 in cloth, dry on a low ledge and no further | 0 places | red: 1 |
| OW5 in plate, refused for ten seconds | 4 places | red: 5 |
| OW6 in plate | 0 places | red: 1 |
| OW2 54 places in plate | 0 hold him, longest 35.8 s | red: 1 holds him, 60.0 s |
| OW4 planted, 0 kg, without the jump | **red: 4 of 10 banks hold him, the row wants 5** | green |

So those five came between batch 1 and batch 3; the natural slopes (9037f89c) are among the merges there, but this run alone does not single them out. The one red here is a planted row one bank short of its count; with the jump the same four hold nobody. All 54 places let him out, in cloth and in plate.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_out_of_the_water | - | RED (exit 1) | 946 | 3.3 | 0 | 122 | 5bd352fb |

test_out_of_the_water, the failing lines:
```
  [FAIL] OW4 :: planted, 0 kg, without the jump: 4 of 10 upright banks hold him
```
