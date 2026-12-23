# Result 1223_020322_worldgen (02:29 UTC, 3 of 3, by GT3)
- branch: claude/prod-worldgen-near @ 5a25641f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_finished_houses | PASS | 22 | 0.8 |
| test_settlement_dress | PASS | 28 | 0.6 |
| test_region_sweep~2 | PASS | 267 | 2.2 |

test_finished_houses:
```
ok   F1 a grown house goes to disk (2709 KB)
ok   F1 it comes back in 175 ms (grown: 2407) and asks nothing of the card
ok   F1 the same house: surfaces, collision, lights, door and far mesh
ok   F1 its surfaces are held once, where they can be put away
ok   F1 what came from disk is not written again
ok   F2 planted, a file cut short: grown anew, the same house
ok   F2 planted, a file one byte changed: grown anew, the same house
ok   F2 planted, a file empty: grown anew, the same house
ok   F2 planted, a file another version: grown anew, the same house
ok   F4 kept without a far mesh: a town grows it again with one
ok   F5 another build does not find it
ok   F6 two places of one kind and seed told differently are two files
ok   F7 a prop's surfaces make what its mesh made in a town's merged dressing, and no mesh stays
ok   F7 planted, not on disk: it stays
ok   F7 it is named once for the disk, and goes there
ok   F7 planted, asked for just now: it stays
ok   F7 idle and on disk: it goes
ok   F7 asked for again it comes from disk, the same
ok   F3 under its size nothing goes, however many files
ok   F3 over it the longest unused go; the oldest of all stays, this journey uses it
ok   F3 planted, not marked as used: it goes
FINISHED HOUSES: PASS (21/21)
```

test_settlement_dress:
```

```

test_region_sweep~2:
```
ok   static memory is back where it began: 1079 MB before, 1545 MB at the peak of the sweep, 1121 MB after
```
