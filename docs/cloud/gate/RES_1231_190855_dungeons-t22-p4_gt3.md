# Result 1231_190855_dungeons-t22-p4_gt3 (final, 19:19 UTC, by GT3)
- branch: claude/prod-dungeons-trial22-p4 @ e5aff6f9d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**The two e2e runs are on t23 4788cc6b7** (it differs from t22 by this test, which skips the colours without a window, and by duel2.gd); trial_tide_cage on t22 itself.

**The e2e: default 12 of 12, dodge on journey 1 12 of 12 (beaten in 23 s, health 59); BE0 green in both:** the road's question stands open after 96 frames, is answered by its key, and he can go. The dodge key again: 10 presses, 5 without a roll, all five in RECOVER (breath 85, 74, 30, 20, 10).

**trial_tide_cage: the tide (WT1 to WT6, WF) all green; the cage red in CT1, CT2, CT3.** Nobody is ever off it (`off` 0) and no step is smoothed (`smooth` 0.0). What fails is the trembling (`shake`, 0.003 allowed) and in two of three the play of the feet (`gap` from lowest to highest, 0.022 allowed):

| row | shake | gap, span |
|---|---|---|
| CT1 up | 0.0059 | 0.019 (within) |
| CT2 after the load | 0.0085 | 0.029 |
| CT3 down | 0.0085 | 0.029 |

**CF passes for another reason than it says:** "without its gate one who walks about steps out into the shaft" has `off` 0 as well: nobody stepped out. It is green only because the trembling (0.0106) fails there too. As long as CT1 is red by the shake, CF shows nothing; it should ask for `off` > 0.

**Every line, whole, of the runs that have ended:**

test_db_barrow_e2e_default
```
  [PASS] BE0 the road's first question is answered by its key, and he can go
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Eadwulf Under-Lord sits in its hall
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Eadwulf Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You reme
    the dodge key pressed 1 times, no roll came of 0: []
  [PASS] BE4 he is beaten by keys, by one whose answer is the parry, in 20 s -- health 82 of 100, his blows { "parried": 3, "missed": 1 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Eadwulf Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Eadwulf Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather glo
SUMMARY: 12/12 PASS, 0 FAIL
```

test_db_barrow_e2e_dodge_journey1
```
  [PASS] BE0 the road's first question is answered by its key, and he can go
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You rem
    the dodge key pressed 10 times, no roll came of 5: ["2.9 s: RECOVER, breath 85", "4.6 s: RECOVER, breath 74", "12.7 s: RECOVER, breath 30", "14.3 s: RECOVER, breath 20", "16.1 s: RECOVER, breath 10"]
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 23 s -- health 59 of 100, his blows { "hit": 3, "missed": 2 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 12/12 PASS, 0 FAIL
```

trial_tide_cage
```
  [PASS] WT1 it comes up 2 m in 30 s: he wades, and then he and his companion are lifted -- floor 0.50, water 2.00, he 1.43, she 1.43
  [PASS] WT2 it comes slowly enough that nobody is held under -- 0.0 s with the eyes below it, both together
  [PASS] WT3 it lifts them without a jerk -- at most 0.002 m in a tick
  [PASS] WT4 at its highest he gets out by the stair -- after 5.4 s, at (8.89058, 3.133279, 3.845765)
  [PASS] WT5 saved halfway: the water stands where it stood, and he with it -- 1.00 m, he moved 0.00 m in a second
  [PASS] WT5 and it goes on rising
  [PASS] WT6 below the room's floor nobody is wet -- -inf
  [PASS] WF planted: when what is drawn is not what is asked he stands on the floor, and WT1 would fail
  [FAIL] CT1 going up both stand on it in every tick, and he walks about in it -- { &"gap": [-0.01722240447998, 0.00211107730865], &"off": 0, &"shake": 0.00585103034973, &"smooth": 0.0, &"ticks": 152 }
  [FAIL] CT2 saved halfway: it stands where it stood with both in it, and goes on to the top -- from 3.41, { &"gap": [-0.0197606086731, 0.00934267044067], &"off": 0, &"shake": 0.0085334777832, &"smooth": 0.0, &"ticks": 168 }
  [FAIL] CT3 and down again -- { &"gap": [0.00038981437683, 0.02949333190918], &"off": 0, &"shake": 0.008544921875, &"smooth": 0.0, &"ticks": 320 }
  [PASS] CT4 neither was put through its rails
  [PASS] CF planted: without its gate one who walks about steps out into the shaft, and CT1 would fail -- { &"gap": [-0.03841400146484, 0.00934267044067], &"off": 0, &"shake": 0.01059579849243, &"smooth": 0.0, &"ticks": 320 }
SUMMARY: 10/13 PASS, 3 FAIL
```

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_db_barrow_e2e_dodge_journey1

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e_default | PASS | 176 | 4.8 | 1 |
| test_db_barrow_e2e_dodge_journey1 | PASS | 163 | 5.0 | 1 |
| trial_tide_cage | **red** | 104 | 3.3 | 1 |

trial_tide_cage:
```
  [FAIL] CT1 going up both stand on it in every tick, and he walks about in it -- { &"gap": [-0.01722240447998, 0.00211107730865], &"off": 0, &"shake": 0.00585103034973, &"smooth": 0.0, &"ticks": 152 }
  [FAIL] CT2 saved halfway: it stands where it stood with both in it, and goes on to the top -- from 3.41, { &"gap": [-0.0197606086731, 0.00934267044067], &"off": 0, &"shake": 0.0085334777832, &"smooth": 0.0, &"ticks": 168 }
  [FAIL] CT3 and down again -- { &"gap": [0.00038981437683, 0.02949333190918], &"off": 0, &"shake": 0.008544921875, &"smooth": 0.0, &"ticks": 320 }
SUMMARY: 10/13 PASS, 3 FAIL
```
