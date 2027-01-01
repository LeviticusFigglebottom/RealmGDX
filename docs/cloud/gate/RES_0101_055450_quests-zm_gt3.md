# Result 0101_055450_quests-zm_gt3 (FINAL, 06:21 UTC, by GT3)
- branch: claude/prod-quests-p4 @ ac61d0504; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL for GT3's two on ac61d05045: test_task_card_live green; test_pad_first_hour red in three rows.** Against 8b7731098c (GT8, 0101_035656): "X mounts" is green now; "RB + A calls the horse" is red as then; the left stick's ride out of the yard is a red row that did not stand there; the quick load (H11) sets him 1.7 m off again, as in all runs of GT7 and GT8 (1.6 to 1.9 m).
```
PASS [H09] the horse is the player's
. at the stable: 11.6 m left, Maud's yard answers {  }
PASS [H09] steered by the sticks to Maud's rail, X opens the stable's card
FAIL [H09] RB + A calls the horse ('') -- [[], false, [], { 0: { "bramble": "bought" } }, "bramble", Horse_bramble_0:<Node3D#2597415051301>, false, false, <Object#null>]
. the key H calls her: true ('You whistle for Bramble.')
. by the horse: prompt '' cap 'X', target { "kind": "mount", "horse": "bramble", "distance_m": 0.16863660514355 }
PASS [H09] X mounts
FAIL [H09] the left stick rides her out of the yard (0.9 m; 1.8 m short of where he came from; gait walk) -- hero at (12.81032, 3.400034, 30.51004)
PASS [H09] X gets down
PASS [H11] View + Menu quick saves (quick.rlmsav; 'Journey saved.'), the pause menu stays shut
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 2.4 m on, 1.7 m off after the load; 'Journey restored.') --
PASS [H00] no script error in the hour
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_pad_first_hour

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_pad_first_hour | **red** | 663 | 5.6 | 1 |
| test_task_card_live | PASS | 127 | 4.7 | 1 |

test_pad_first_hour:
```
  FAIL [H09] RB + A calls the horse ('') -- [[], false, [], { 0: { "bramble": "bought" } }, "bramble", Horse_bramble_0:<Node3D#2597415051301>, false, false, <Object#null>]
  FAIL [H09] the left stick rides her out of the yard (0.9 m; 1.8 m short of where he came from; gait walk) -- hero at (12.81032, 3.400034, 30.51004)
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 2.4 m on, 1.7 m off after the load; 'Journey restored.') -- 
```
