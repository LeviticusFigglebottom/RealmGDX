# Result 1229_171950_motion-ride86b_gt3 (final, 17:35 UTC, by GT3)
- branch: claude/prod-motion-ride86b @ eceebe8e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

The four rows are red with the same numbers on both builds (the other: RES_1229_171904_motion-r29h_gt3), and they say nothing about the ride: he never gets into the saddle. Where the test puts him (1.2 m beside her, at the stable, (10.5, 3.0, 41.6)) the interact key's prompt is "[@interact] Harrow's Stable", not the mare; RB1 fails, RB2 then presses "forward" on foot and reads the standing horse (97.8 m short, as at the start), and RB3 and RB4 follow from it. A player at that spot meets the same prompt first. To measure the ride: lead her a few metres from the stable's own spot before the key, or wait until `prompt_for` names her.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_ride_to_barrow

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ride_to_barrow | **red** | 347 | 4.5 | 2 |

test_ride_to_barrow:
```
FAIL RB1 up by the key beside her at the stable (10.5, 3.0, 41.6) (saddled true, prompt '[@interact] Harrow's Stable')
FAIL RB2 97.8 m short after 100 s, 65 turns aside, 0.0 s afloat, over the stone bridge: false; refusals {  }
FAIL RB3 down by the key, 99.0 m from the archway, on foot true
FAIL RB4 planted, shut in: 98 m short
RIDE TO BARROW: 4 FAILED
```
