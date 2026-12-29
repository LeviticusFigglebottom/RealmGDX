# Result 1229_184103_weapons_gt5 (partial, 18:48 UTC, by GT5; 4 of 5)
- taken by GT5, 2026-12-29 18:41 UTC
- branch: claude/prod-weapons-r29 @ 0e608064; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_orientation_live | **red** (exit -9) | 194 | 5.4 | 0 | 0 |
| test_bow_in_play | **red** (exit 1) | 297 | 4.4 | 0 | 0 |
| test_orientation_live_again | **red** (exit -15) | 32 | 3.1 | 0 | 0 |
| test_overhaul_p6b_live_combat | **red** (exit -15) | 127 | 5.7 | 0 | 0 |

Nothing to come here: GT6 has this request.

### test_orientation_live: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

==========================================================================
REALMGDX -- PROD-QUEST THE ROAD IN, PLAYED THROUGH (New Journey -> the barrow mouth)
==========================================================================
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
  [PASS] [OQ01] New Journey offers The Road In on the orientation card: blade from the creator's discipline, the arrival's line from its drive (debt), the start choice -- ["blade", "The Road In", "Show me the valley", "I know these roads", 900, true, true, []]
  [PASS] [OQ02] Show me the valley, then the Flagon's door: Down the Meadow Road is done (6 m away it was not) -- [true, true, "welcome"]
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 121 ms; the rest in the background
InnEvening: ready in 23350 ms { &"generate": 11428, &"region": 7984, &"world_mesh": 1843, &"set": 826, &"people": 1269, &"total": 23350 }
  [PASS] [OQ03] the compass inside leads to Marta, and for a quest outside to the door -- [true, true]
  [PASS] [OQ03] through the Flagon's door and back: Marta's welcome is counted, and the line came back through the snapshot -- [true, "A Cup at the Sunken Flagon", "rest", ["arrival", "welcome"], "Marta has decided you will do. For tonight."]
```

### test_bow_in_play: failing lines
```
  FAIL BP3: 30 m, full draws, the crosshair on his chest: 3 of 3 on him
```

### test_orientation_live_again: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

### test_overhaul_p6b_live_combat: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

==========================================================================
PHASE 6B VERIFICATION -- LIVE VALLEY COMBAT, 4-SLOT WEAPONS & INTEGRATION
==========================================================================
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (460, 500): stone, green round shrine_close, 29 buildings, hearthfolk, karst
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (460, 500): stone, green round shrine_close, 29 buildings, hearthfolk, karst
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
```

## Notes
- test_orientation_live exit -9: killed for memory, a build ran beside two games (GT5's scheduling, mended in the runner). No verdict; the row _again answers.
- GT5 ran this without the --fixed-fps 60 its header asks for; my fault, mended in my runner. So the red of test_bow_in_play here does not count. GT6 had claimed all four suites 7 seconds before me and answers them; GT5 ended its runs of test_orientation_live and test_overhaul_p6b_live_combat (exit -15, no verdicts) and begins nothing more here.
