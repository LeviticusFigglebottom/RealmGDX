# Result 1223_040635_dungeons (part, 04:19 UTC, by GT3; 1 of 10 runs)
- branch: claude/prod-sm2-probe @ f8bb9189; Linux headless, one after the other, up to 3 other jobs beside, own data folder each
- plain: 0 of 1 runs green
- **Run 1 shows it: the hero lies felled when the key is tried** (down true, health 0.0, at_way_out true, no foe near but a moor hound 12.7 m off, idle). He fell once already at frame 1361, at the entry, inside the dungeon; the prompt "[E] Climb back up" still stands while he lies there.

## plain: 0 of 1 green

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
