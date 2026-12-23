# Result 1223_015353_worldgen, all but test_finished_houses (in parts, by GT3; that one is GT4's)
- branch: claude/prod-worldgen-near @ cbc5deff; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 other jobs beside
- It compiles: region_pager.gd and the 427 other scripts of game/world, scenes, ui, ai and combat (without tests and tools) load and can be instantiated, 47 s in one process.

## test_finished_houses (it had run here too): 20 of 21, 28 s; every line
```
ok   F1 a grown house goes to disk (2709 KB)
ok   F1 it comes back in 243 ms (grown: 3616) and asks nothing of the card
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
ok   F7 a prop's surfaces are its mesh's, and no mesh stays
ok   F7 planted, not on disk: it stays
ok   F7 it is named once for the disk, and goes there
ok   F7 planted, asked for just now: it stays
ok   F7 idle and on disk: it goes
FAIL F7 asked for again it comes from disk, the same
ok   F3 under its size nothing goes, however many files
ok   F3 over it the longest unused go; the oldest of all stays, this journey uses it
ok   F3 planted, not marked as used: it goes
FINISHED HOUSES: FAIL (20/21)
```
