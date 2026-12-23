# Result 1223_040810_dungeons (final, 04:24 UTC, by GT3; 2 of 4 runs)
- branch: claude/prod-wide-bodies @ f657733e; Linux headless, one after the other, up to 3 other jobs beside, own data folder each
- plain: 1 of 2 runs green
- Run 1 is red in three rows. The prompt at "the way out" is the one for going DOWN ("Go down into Fenunmere Court"), so by then he no longer was in the dungeon; that also fits the row "while he lies there" (down true, words '': of its conditions only "in the dungeon", or no foes there, is left to fail) and perhaps SM13 before it (kept false). Read from the rows, not measured: he may have fallen earlier and been carried out before the foes are held.
- Stopped by the lane's word (1223_042320) after two runs: run 2 is green, 22 of 22.

## plain: 1 of 2 green

run 1 plain 04:14:23, rc 1
```
  [PASS] SM2 the entry is the entry room's centre in slot 1, with floor 0.02 m under it
ValleyWorld arrival: Actor1001 held at (-880.00, 53.42, 69.80) until the ground there is live
  [PASS] SM2 the mouth's key takes the player into slot 1's level (dungeon_mouth, 0.02 m from the entry)
  [FAIL] SM13 a player saved where the level has rock now stands at its entrance; on a floor he stays (kept false, moved false)
  [FAIL] SM2 while he lies there the key does nothing, and the HUD shows no words (down true, words '')
  [FAIL] SM2 at the entry the key is the way out (prompt '[@interact] Go down into Fenunmere Court
Old bones scattered at the threshold, chalk signs daubed over the lintel: a haunted manor; a hold, one level down: under the half hour; a fair match for you', out at (8199.406, 1.500977, 541.5312))
SUMMARY: 19/22 PASS, 3 FAIL
```

run 2 plain 04:18:25, rc 0
```
  [PASS] SM2 the entry is the entry room's centre in slot 1, with floor 0.02 m under it
ValleyWorld arrival: Actor1001 held at (-880.00, 53.42, 69.80) until the ground there is live
  [PASS] SM2 the mouth's key takes the player into slot 1's level (dungeon_mouth, 0.02 m from the entry)
  [PASS] SM2 while he lies there the key does nothing, and the HUD shows no words (down true, words '')
  [PASS] SM2 at the entry the key is the way out (prompt '', out at (12.0, 3.259167, 17.5))
SUMMARY: 22/22 PASS, 0 FAIL
```
