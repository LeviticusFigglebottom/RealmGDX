# Result 1229_171950_motion-ride86b_gt4 (final)
- branch: claude/prod-motion-ride86b; run on eceebe8e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ride_to_barrow | - | RED (exit 4) | 421 | 4.5 | 0 | 1414 | eceebe8e |

test_ride_to_barrow, the failing lines:
```
FAIL RB1 up by the key beside her at the stable (10.5, 3.0, 41.6) (saddled true, prompt '[@interact] Harrow's Stable')
FAIL RB2 97.8 m short after 100 s, 65 turns aside, 0.0 s afloat, over the stone bridge: false; refusals {  }
FAIL RB3 down by the key, 99.0 m from the archway, on foot true
FAIL RB4 planted, shut in: 98 m short
```
