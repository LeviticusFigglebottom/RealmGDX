# Result 1223_040635_dungeons (final, 04:24 UTC, by GT3; 3 of 10 runs)
- branch: claude/prod-sm2-probe @ f8bb9189; Linux headless, one after the other, up to 3 other jobs beside, own data folder each
- plain: 1 of 3 runs green
- **Run 1 shows it: the hero lies felled when the key is tried** (down true, health 0.0, at_way_out true, no foe near but a moor hound 12.7 m off, idle). He fell once already at frame 1361, at the entry, inside the dungeon; the prompt "[E] Climb back up" still stands while he lies there.
- **Stopped after three runs by the lane's word (1223_042320); sm2=asleep and sm2=down were not run.** In all three runs he fell at the entry (8181.4, 1.5, 1013.3) before the way out was tried. Runs 2 and 3: he stands again with 25.5 and 9.9 health, two deserters at 1.3 to 2.1 m strike at him, and SM2 is green. So the row depends on whether they fell him again before the key.
- Run 3's red is SM14, 177 ms on the main thread while going down: a time, taken beside other jobs.

## plain: 1 of 3 green

run 1 plain 04:14:55, rc 1
```
  [PASS] SM2 the entry is the entry room's centre in slot 1, with floor 0.02 m under it
ValleyWorld arrival: Actor1001 held at (-880.00, 53.42, 69.80) until the ground there is live
  [PASS] SM2 the mouth's key takes the player into slot 1's level (dungeon_mouth, 0.02 m from the entry)
     SM2X he fell: frame 1361 at (8181.383, 1.509373, 1013.291), in the dungeon true
     SM2X before the key (frame 2429): down true, health 0.0 of 100.0, downed_t 1.42, held false, in_dungeon true, slot 1, at (8184.561, 1.509054, 533.024), at_way_out true, heap {  }, use {  }, descent false, fell before: frame 1361 at (8181.383, 1.509373, 1013.291), awake: ["site_0/L0R00/moor_hound#0 12.7 m, blows 0, state idle"]
     SM2X right after it (frame 2429): down true, health 0.0 of 100.0, downed_t 1.42, held false, in_dungeon true, slot 1, at (8184.561, 1.509054, 533.024), at_way_out true, heap {  }, use {  }, descent false, fell before: frame 1361 at (8181.383, 1.509373, 1013.291), awake: ["site_0/L0R00/moor_hound#0 12.7 m, blows 0, state idle"]
     SM2X five frames on (frame 2434): down true, health 0.0 of 100.0, downed_t 1.52, held false, in_dungeon true, slot 1, at (8184.561, 1.509054, 533.024), at_way_out true, heap {  }, use {  }, descent false, fell before: frame 1361 at (8181.383, 1.509373, 1013.291), awake: ["site_0/L0R00/moor_hound#0 12.7 m, blows 0, state idle"]
     SM2X at the check (frame 2439): down true, health 0.0 of 100.0, downed_t 1.60, held false, in_dungeon true, slot 1, at (8184.561, 1.509054, 533.024), at_way_out true, heap {  }, use {  }, descent false, fell before: frame 1361 at (8181.383, 1.509373, 1013.291), awake: ["site_0/L0R00/moor_hound#0 12.7 m, blows 0, state idle"]
  [FAIL] SM2 at the entry the key is the way out (prompt '[E] Climb back up', out at (8184.561, 1.509054, 533.024))
SUMMARY: 20/21 PASS, 1 FAIL
```

run 2 plain 04:17:32, rc 0
```
  [PASS] SM2 the entry is the entry room's centre in slot 1, with floor 0.02 m under it
ValleyWorld arrival: Actor1001 held at (-880.00, 53.42, 69.80) until the ground there is live
  [PASS] SM2 the mouth's key takes the player into slot 1's level (dungeon_mouth, 0.02 m from the entry)
     SM2X he fell: frame 1146 at (8181.383, 1.509373, 1013.291), in the dungeon true
     SM2X before the key (frame 1910): down false, health 25.5 of 100.0, downed_t -1.00, held false, in_dungeon true, slot 1, at (8184.758, 1.500977, 532.9193), at_way_out true, heap {  }, use {  }, descent false, fell before: frame 1146 at (8181.383, 1.509373, 1013.291), awake: ["site_0/L0R00/moor_hound#0 12.6 m, blows 0, state idle", "site_0/L0R01/deserters#0 1.3 m, blows 4, state attack", "site_0/L0R01/deserters#1 2.1 m, blows 0, state stalk"]
     SM2X right after it (frame 1910): down false, health 25.5 of 100.0, downed_t -1.00, held true, in_dungeon false, slot -1, at (-880.0, 53.3, 70.05), at_way_out false, heap {  }, use {  }, descent false, fell before: frame 1146 at (8181.383, 1.509373, 1013.291), awake: []
     SM2X five frames on (frame 1915): down false, health 25.5 of 100.0, downed_t -1.00, held true, in_dungeon false, slot -1, at (-880.0, 53.3, 70.05), at_way_out false, heap {  }, use {  }, descent false, fell before: frame 1146 at (8181.383, 1.509373, 1013.291), awake: []
     SM2X at the check (frame 2157): down false, health 25.5 of 100.0, downed_t -1.00, held false, in_dungeon false, slot -1, at (-880.0, 53.00058, 70.05), at_way_out false, heap {  }, use {  }, descent false, fell before: frame 1146 at (8181.383, 1.509373, 1013.291), awake: []
  [PASS] SM2 at the entry the key is the way out (prompt '[E] Climb back up', out at (-880.0, 53.00058, 70.05))
SUMMARY: 21/21 PASS, 0 FAIL
```

run 3 plain 04:20:13, rc 1
```
  [PASS] SM2 the entry is the entry room's centre in slot 1, with floor 0.02 m under it
ValleyWorld arrival: Actor1001 held at (-880.00, 53.42, 69.80) until the ground there is live
  [PASS] SM2 the mouth's key takes the player into slot 1's level (dungeon_mouth, 0.02 m from the entry)
     SM2X he fell: frame 1240 at (8181.383, 1.509373, 1013.291), in the dungeon true
  [FAIL] SM14 the level behind the stair was built ahead of him; going down took 177 ms on the main thread
     SM2X before the key (frame 2160): down false, health 9.9 of 100.0, downed_t -1.00, held false, in_dungeon true, slot 1, at (8184.656, 1.509054, 532.5957), at_way_out true, heap {  }, use {  }, descent false, fell before: frame 1240 at (8181.383, 1.509373, 1013.291), awake: ["site_0/L0R00/moor_hound#0 12.3 m, blows 0, state idle", "site_0/L0R01/deserters#0 1.7 m, blows 6, state telegraph", "site_0/L0R01/deserters#1 2.1 m, blows 0, state stalk"]
     SM2X right after it (frame 2160): down false, health 9.9 of 100.0, downed_t -1.00, held true, in_dungeon false, slot -1, at (-880.0, 53.3, 70.05), at_way_out false, heap {  }, use {  }, descent false, fell before: frame 1240 at (8181.383, 1.509373, 1013.291), awake: []
     SM2X five frames on (frame 2165): down false, health 9.9 of 100.0, downed_t -1.00, held true, in_dungeon false, slot -1, at (-880.0, 53.3, 70.05), at_way_out false, heap {  }, use {  }, descent false, fell before: frame 1240 at (8181.383, 1.509373, 1013.291), awake: []
     SM2X at the check (frame 2415): down false, health 9.9 of 100.0, downed_t -1.00, held false, in_dungeon false, slot -1, at (-880.0, 53.00058, 70.05), at_way_out false, heap {  }, use {  }, descent false, fell before: frame 1240 at (8181.383, 1.509373, 1013.291), awake: []
  [PASS] SM2 at the entry the key is the way out (prompt '[E] Climb back up', out at (-880.0, 53.00058, 70.05))
SUMMARY: 20/21 PASS, 1 FAIL
```
