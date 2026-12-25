# Result 1225_114336_dungeons_gt8 (final, 12:00 UTC, by GT8)
- branch: claude/prod-mouths-ten@1af306a7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths | PASS | 0 | 166 | 0 | 0 |
| test_mouth_pads | no verdict (killed) | 143 | 446 | 1 | 0 |
| test_mouths_walked_SEED_2_COUNTRY_3 | no verdict (killed) | 143 | 307 | 0 | 0 |

**test_db_mouths** (rc=0, 166 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] MO1 27 pieces in their later look stand on the ground of their row
  [PASS] F1 planted: a later look a metre and a half wider than its row is caught
  [PASS] F1 planted: a row one voxel out is caught
  [PASS] MO2 48 mouths know what lies below them
  [PASS] F2 planted: a mouth of another kind than its dungeon is caught
  [PASS] MO3 48 mouths, each with the piece of its own place
  [PASS] MO4 48 ways in are walked from the mouth to the foot of the stair
  [PASS] F3 planted: land left uncut over a stair is caught
  [PASS] F4 planted: a stair with its floor out is caught
  [PASS] MO5 the prompt is at the mouth and at the foot of the stair, not on the road
  [PASS] MO6 9 states of a place, each seen at its mouth
  [PASS] F6 planted: a crate in the way in, and a thing nobody has drawn, are caught
  [PASS] MO6 they change with the place, and are taken down when he is far -- [0, 2, 4, 4], wanted [0, 2, 4, 4], left 0
SUMMARY: 15/15 PASS, 0 FAIL
```

**test_mouth_pads** (rc=143, 446 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Invalid access to property or key 'mouth' on a base object of type 'Dictionary'.
          at: _run (res://world/region/tests/test_mouth_pads.gd:133)
          GDScript backtrace (most recent call first):
              [0] _run (res://world/region/tests/test_mouth_pads.gd:133)
Terminated
```

**test_mouths_walked_SEED_2_COUNTRY_3** (rc=143, 307 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Bramunstead" at (520, -120): timber, green round timber_yard, 24 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Halarven" at (-560, 200): stone, street round shrine_close, 22 buildings, clanfolk, karst
region settlement hamlet_3 "Osemar" at (-280, -580): fish, strand round well_square, 7 buildings, hearthfolk, fen
--- seed 2, the country of number 3, 12 mouths
ValleyWorld arrival: Actor1001 held at (-841.66, 52.89, -202.31) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-841.66, 52.89, -202.31) after 2.0 s
     haunted_manor entrance_site_1: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (861.40, 65.74, -159.47) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (861.40, 65.74, -159.47) after 5.5 s
     barrow entrance_site_2: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-821.50, 35.78, 300.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-821.50, 35.78, 300.00) after 0.6 s
ValleyWorld arrival: Actor1001 held at (-823.52, 35.55, 300.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-823.52, 35.55, 300.00) after 1.1 s
     cave_mouth entrance_site_3: PROMPT at the foot of the way the key picks 'nothing'; longest held up 1.15 s at (-823.53, 35.42, 300.0)
ValleyWorld arrival: Actor1001 held at (-860.00, 57.15, -501.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-860.00, 57.15, -501.50) after 1.1 s
     ruined_tower entrance_site_4: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (880.00, 61.95, 521.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (880.00, 61.95, 521.50) after 4.4 s
     abandoned_mine entrance_site_5: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-521.90, 27.52, -440.78) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-521.90, 27.52, -440.78) after 0.5 s
ValleyWorld arrival: Actor1001 held at (-524.00, 27.55, -439.98) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-524.00, 27.55, -439.98) after 0.4 s
     sacrificial_altar entrance_site_6: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.35 s at (-524.03, 27.38, -439.97)
ValleyWorld arrival: Actor1001 held at (-600.68, 37.65, -778.45) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-600.68, 37.65, -778.45) after 0.5 s
     sunken_temple entrance_site_7: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (-701.63, 29.65, 557.77) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-701.63, 29.65, 557.77) after 1.0 s
     sinkhole entrance_site_8: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (818.50, 85.30, -480.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (818.50, 85.30, -480.00) after 7.1 s
     abandoned_mine entrance_site_9: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (520.00, 41.65, 181.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (520.00, 41.65, 181.50) after 0.5 s
     crypt entrance_site_10: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (859.72, 48.65, 118.53) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (859.72, 48.65, 118.53) after 0.5 s
     barrow entrance_site_11: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-318.50, 13.79, 0.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-318.50, 13.79, 0.00) after 1.2 s
     cave_mouth entrance_site_12: in: 2.23 m short of point 3 of 3, at (-312.92, 13.49, -0.17); longest held up 3.02 s at (-312.92, 13.49, -0.17)
FAIL W1 11 of 12 mouths walked in and out by the forward key: haunted_manor entrance_site_1: PROMPT at the foot of the way the key picks 'nothing' | barrow entrance_site_2: PROMPT at the foot of the way the key picks 'nothing' | cave_mouth entrance_site_3: PROMPT at the foot of the way the key picks 'nothing' | ruined_tower entrance_site_4: PROMPT at the foot of the way the key picks 'nothing' | abandoned_mine entrance_site_5: PROMPT at the foot of the way the key picks 'nothing' | sacrificial_altar entrance_site_6: PROMPT at the foot of the way the key picks 'nothing' | sunken_temple entrance_site_7: PROMPT at the foot of the way the key picks 'nothing' | sinkhole entrance_site_8: PROMPT at the foot of the way the key picks 'nothing' | abandoned_mine entrance_site_9: PROMPT at the foot of the way the key picks 'nothing' | crypt entrance_site_10: PROMPT at the foot of the way the key picks 'nothing' | barrow entrance_site_11: PROMPT at the foot of the way the key picks 'nothing' | cave_mouth entrance_site_12: in: 2.23 m short of point 3 of 3, at (-312.92, 13.49, -0.17)
FAIL W1 never held up more than 3.02 s
FAIL W2 at the foot of 0 of 12 the key picks the mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
Terminated
```

**Taken by GT8, 11:46 UTC: test_mouth_pads, test_db_mouths.** What is not named here is not mine.

test_mouths_walked was not asked for on this sha; it runs with SEED=2 and SEED=3, REALM_COUNTRY=3, because on a2b317d6 the key picked no mouth at all (RES_1225_110636_dungeons_gt8).

**test_mouth_pads on 1af306a7 stops at its first entrance:** `SCRIPT ERROR: Invalid access to property or key 'mouth' on a base object of type 'Dictionary'` (test_mouth_pads.gd, `st["mouth"]`), and then hangs; stopped by me, no verdict. The two walks were stopped by me too: 1225_115822 replaces what is left here, and GT8 runs it.

