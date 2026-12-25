# Result 1225_045006_creatures_gt5 (final, 05:18 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 04:51 UTC
- branch: claude/prod-creatures-bodies @ e594adaf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_place_bodies_stand | **red** (exit 1) | 1549 | 4.6 | 0 | 1 |

### test_place_bodies_stand: failing lines
```
FAIL BS3 fossil_bed respects done at the thing, and seen  [8.2 m short, '[@interact] Read the stones' (his words: 'Pay your respects') | Bones of creatures nobody has seen alive, in stripes of clay. Scholars pay for them. You learn of the monster lair, about 380 m east of here. It is on your map now. / after dark: Bones of creatures nobody has seen alive, in stripes of clay. Scholars pay for them. | changed true]
FAIL BS3 fossil_bed read done at the thing, and seen  [1.1 m short, '[@interact] Read the stones' (his words: 'Read the stones') | Bones of creatures nobody has seen alive, in stripes of clay. Scholars pay for them. | changed false]
FAIL BS3 fossil_bed rob done at the thing, and seen  [10.2 m short, '[@interact] Read the stones' (his words: 'Dig for grave goods') | Bones of creatures nobody has seen alive, in stripes of clay. Scholars pay for them. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 38, "dropped": 36, "make_ms_max": 5885.483, "set_ms_max": 107.774, "faces": 46350 }]
```

## Notes
- test_place_bodies_stand, seven kinds with REALM_REGION=1: all rows green but BS3 of fossil_bed, three times: at the stones 'read' leaves nothing seen as changed, 'respects' and 'rob' are done 8.2 and 10.2 m from the thing, with the key still offering to read the stones.
