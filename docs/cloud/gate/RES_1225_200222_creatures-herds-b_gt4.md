# Result 1225_200222_creatures-herds-b_gt4 (final)
- branch: claude/prod-creatures-herds; run on ddb13f8b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

Taken up again, 20:51 UTC, for the gate of cloud-z-final (the lead's word).

test_biome_fauna and test_yard_animals green. **test_creature_voices: the red row is the suite's** (the deer is inside her 4 s silence after the row before); told in RES_1225_205117_final-b-gt4.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_biome_fauna | - | PASS | 121 | 4.0 | 0 | 8 | ddb13f8b |
| test_creature_voices | - | RED (exit 1) | 121 | 4.3 | 0 | 1414 | ddb13f8b |
| test_yard_animals | - | PASS | 96 | 4.3 | 0 | 1414 | ddb13f8b |

test_creature_voices, the failing lines:
```
  [FAIL] EVENTS :: the country's herds are heard: a hind barks once as she bolts, and her hooves (planted: at rest none, and one without a voice says nothing) - 2 calls
SUMMARY 17/18
```
