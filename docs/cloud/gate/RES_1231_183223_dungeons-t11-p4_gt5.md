# Result 1231_183223_dungeons-t11-p4_gt5 (final, 18:42 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-31 18:32 UTC; taken: test_db_barrow_king, test_db_barrow_e2e and part b (duel2.gd, four styles); parts a (pause3), c and d (king_film) are FREE
- claude/prod-dungeons-trial11-p4 @ b21b8d14; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| duel2_dodge | exit 0 | 153 | 3.7 | 0 | 0 |
| test_db_barrow_king | **red** (exit 1) | 190 | 3.9 | 0 | 0 |
| duel2_half_the_signs | exit 0 | 151 | 3.7 | 0 | 0 |
| duel2_a_third_of_the_signs | exit 0 | 143 | 3.7 | 0 | 0 |
| test_db_barrow_e2e | **red** (exit 1) | 289 | 4.9 | 0 | 1 |
| duel2_steps_out | exit 0 | 153 | 3.7 | 0 | 0 |



### duel2_dodge: 22 lines
```
DUEL game out1n6 reader new seed 7: WON 65 s king 0% hero 74% phase 2 kit 1 king's { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 36.0, "barrow_skeleton_1": 32.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 52 s king 0% hero 56% phase 2 kit 0 king's { "dodged": 15, "blocked": 2, "hit": 1 } hurt by { "king:": 21.3, "barrow_skeleton_1": 19.6, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 51 s king 0% hero 59% phase 2 kit 0 king's { "dodged": 13, "hit": 1, "blocked": 2, "guard_break": 1 } hurt by { "king:": 16.1, "barrow_skeleton_1": 21.9, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 61 s king 0% hero 75% phase 2 kit 0 king's { "dodged": 18, "blocked": 2, "hit": 1, "guard_break": 1 } hurt by { "king:": 18.5, "barrow_skeleton_1": 3.8, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 53 s king 0% hero 68% phase 2 kit 1 king's { "dodged": 13, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 46.3, "barrow_skeleton_1": 28.2, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 54 s king 0% hero 69% phase 2 kit 2 king's { "dodged": 11, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 65.4, "barrow_skeleton_1": 52.3, "king:heavy": 2.4 } n { "king:": 4, "barrow_skeleton_1": 8, "king:heavy": 1 }
DUEL game out1n6 reader new seed 6: WON 52 s king 0% hero 58% phase 2 kit 1 king's { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 35.9, "barrow_skeleton_1": 17.8, "king:heavy": 32.4 } n { "king:": 3, "barrow_skeleton_1": 3, "king:heavy": 2 }
DUEL game out1n6 reader new seed 8: WON 63 s king 0% hero 48% phase 2 kit 0 king's { "dodged": 17, "blocked": 2, "guard_break": 1, "hit": 1 } hurt by { "king:": 18.8, "barrow_skeleton_1": 30.2, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 46 s king 0% hero 68% phase 2 kit 0 king's { "dodged": 12, "blocked": 2, "guard_break": 1 } hurt by { "king:": 1.4, "barrow_skeleton_1": 27.6, "king:heavy": 2.4 } n { "king:": 1, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: WON 52 s king 0% hero 60% phase 2 kit 1 king's { "dodged": 13, "blocked": 1, "guard_break": 1, "hit": 3 } hurt by { "king:": 55.9, "barrow_skeleton_1": 28.1 } n { "king:": 4, "barrow_skeleton_1": 5 }
TABLE game out1n6 reader new won 10 of 10
DUEL game out1n3 reader new seed 7: WON 65 s king 0% hero 74% phase 2 kit 1 king's { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 36.0, "barrow_skeleton_1": 32.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n3 reader new seed 1: WON 52 s king 0% hero 56% phase 2 kit 0 king's { "dodged": 15, "blocked": 2, "hit": 1 } hurt by { "king:": 21.3, "barrow_skeleton_1": 19.6, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1n3 reader new seed 2: WON 51 s king 0% hero 59% phase 2 kit 0 king's { "dodged": 13, "hit": 1, "blocked": 2, "guard_break": 1 } hurt by { "king:": 16.1, "barrow_skeleton_1": 21.9, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n3 reader new seed 3: WON 61 s king 0% hero 75% phase 2 kit 0 king's { "dodged": 18, "blocked": 2, "hit": 1, "guard_break": 1 } hurt by { "king:": 18.5, "barrow_skeleton_1": 3.8, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 4: WON 53 s king 0% hero 68% phase 2 kit 1 king's { "dodged": 13, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 46.3, "barrow_skeleton_1": 28.2, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n3 reader new seed 5: WON 54 s king 0% hero 69% phase 2 kit 2 king's { "dodged": 11, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 65.4, "barrow_skeleton_1": 52.3, "king:heavy": 2.4 } n { "king:": 4, "barrow_skeleton_1": 8, "king:heavy": 1 }
DUEL game out1n3 reader new seed 6: WON 52 s king 0% hero 58% phase 2 kit 1 king's { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 35.9, "barrow_skeleton_1": 17.8, "king:heavy": 32.4 } n { "king:": 3, "barrow_skeleton_1": 3, "king:heavy": 2 }
DUEL game out1n3 reader new seed 8: WON 63 s king 0% hero 48% phase 2 kit 0 king's { "dodged": 17, "blocked": 2, "guard_break": 1, "hit": 1 } hurt by { "king:": 18.8, "barrow_skeleton_1": 30.2, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n3 reader new seed 9: WON 46 s king 0% hero 68% phase 2 kit 0 king's { "dodged": 12, "blocked": 2, "guard_break": 1 } hurt by { "king:": 1.4, "barrow_skeleton_1": 27.6, "king:heavy": 2.4 } n { "king:": 1, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n3 reader new seed 10: WON 52 s king 0% hero 60% phase 2 kit 1 king's { "dodged": 13, "blocked": 1, "guard_break": 1, "hit": 3 } hurt by { "king:": 55.9, "barrow_skeleton_1": 28.1 } n { "king:": 4, "barrow_skeleton_1": 5 }
TABLE game out1n3 reader new won 10 of 10
```

### test_db_barrow_king: 31 lines
```
  [PASS] BK1 his seat in 5 places: open floor of the last room, off the ways in; his book a room before (["10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor"]) -- []
  [PASS] BK2 the barrow king, by name, his row's three phases, no false strokes here -- Beornoth Under-Lord
  [PASS] BK2 he has the weight of the first tier -- health 330, blow 15
  [PASS] BK2 the session knows the same place by its site id, and nobody else's -- {  }
  [PASS] BK2 where his name is spoken takes the key from neither the stone nor the chest (planted: at his seat it would) -- 2.7 m from his seat
  [PASS] BF4 planted: without his row nobody stands there (BK2 would name it)
  [PASS] BK3 the faction's save is the same with him as without -- 9 bodies, 8 in the save
  [PASS] BK3 a state saved before he was there is taken, and he sits there
  [PASS] BF2 planted: counted into the faction, an older save would be refused
  [PASS] BK4 with a hero at his door he keeps his seat -- { &"engaged": false, &"seated": true, &"awake": false, &"went": 0.0, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 when he comes in the king rises and says so -- ["Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. \"Who comes to my hall unbidden?\"", "The dead along the walls draw back. He will have you to himself first."]
  [PASS] BK4 the dead of his hall draw back: he meets the king alone -- 3 of 3
  [PASS] BF3 planted: one who keeps no seat is up with nobody in his hall -- { &"engaged": false, &"seated": false, &"awake": true, &"went": 7.83164262771606, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later -- { &"first": 1, "waiting": 2, "after_fall": 0, "soon": 0, "later": 1 }
  [PASS] BF6 planted: with no number to hold them they all come at once -- { &"first": 3, "waiting": 0, "after_fall": 2, "soon": 2, "later": 2 }
  [PASS] BK5 beaten by one whose answer is the parry: 20 s, 100% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the dodge: 65 s, 74% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the guard: 21 s, 94% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 3, "guard_break": 1 }, flanged_mace
  [PASS] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath", "tell_sweep"]
  [PASS] BF5 planted: a dodger who mostly parried is not one
  [PASS] BK5 one who reads nothing and never raises his guard falls to him in 19 s -- boss at 34%
  [PASS] BF1 planted: with blows that weigh nothing the stranger stands
  [PASS] BK6 his fall is saved; the place is not called cleared for it -- ["0/hero_room/draugr"]
  [PASS] BK6 with him fall the dead of his hall, for good -- 3
  [PASS] BK6 his hoard is the slayer's -- 2 things more
  [PASS] BK6 his name is in the deed history -- Beornoth Under-Lord
  [PASS] BK6 one thing of his lies there to be taken -- The oath-ring of Beornoth Under-Lord
  [PASS] BK6 after save and load the hall is without him, and his thing still lies there -- ["trophy"]
  [PASS] BK6 the key takes it, once -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BK6 a save with no row for the place finds him on his seat
SUMMARY: 29/30 PASS, 1 FAIL
```

### test_db_barrow_king: failing lines
```
  [FAIL] BK5 beaten by one whose answer is the guard: 21 s, 94% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 3, "guard_break": 1 }, flanged_mace
SUMMARY: 29/30 PASS, 1 FAIL
```

### duel2_half_the_signs: 22 lines
```
DUEL game out1n6 reader new seed 7: WON 41 s king 0% hero 64% phase 2 kit 2 king's { "hit": 5, "dodged": 3, "blocked": 4, "parried": 2 } hurt by { "king:": 69.4, "king:heavy": 4.7, "barrow_skeleton_1": 28.1, "king:sweep": 23.6 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 34 s king 0% hero 41% phase 2 kit 2 king's { "hit": 6, "blocked": 2, "dodged": 3, "parried": 2 } hurt by { "king:": 88.9, "king:heavy": 32.2, "barrow_skeleton_1": 26.9 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 2: WON 31 s king 0% hero 28% phase 2 kit 2 king's { "hit": 6, "parried": 2, "blocked": 1, "dodged": 1 } hurt by { "king:": 67.4, "king:heavy": 32.2, "barrow_skeleton_1": 39.4, "king:sweep": 22.4 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 3: WON 34 s king 0% hero 71% phase 2 kit 2 king's { "parried": 3, "hit": 4, "blocked": 3 } hurt by { "king:": 67.9, "king:heavy": 7.1, "barrow_skeleton_1": 42.9 } n { "king:": 4, "king:heavy": 3, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 31% phase 2 kit 2 king's { "parried": 3, "hit": 7, "blocked": 1, "missed": 1 } hurt by { "king:": 104.6, "king:heavy": 31.0, "barrow_skeleton_1": 7.7, "barrow_skeleton_2": 15.6 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 5: WON 28 s king 0% hero 60% phase 2 kit 1 king's { "parried": 1, "hit": 3, "blocked": 4, "dodged": 2 } hurt by { "king:": 52.8, "king:heavy": 7.1, "barrow_skeleton_1": 24.0 } n { "king:": 4, "king:heavy": 3, "barrow_skeleton_1": 3 }
DUEL game out1n6 reader new seed 6: WON 36 s king 0% hero 23% phase 2 kit 2 king's { "hit": 6, "blocked": 3, "dodged": 2, "parried": 1 } hurt by { "king:": 66.4, "king:heavy": 34.7, "barrow_skeleton_1": 42.0, "king:sweep": 23.6 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: WON 40 s king 0% hero 73% phase 2 kit 2 king's { "parried": 3, "blocked": 4, "hit": 3, "dodged": 1 } hurt by { "king:": 56.5, "king:heavy": 5.0, "barrow_skeleton_1": 55.2 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 9: dead 45 s king 6% hero 0% phase 2 kit 2 king's { "hit": 6, "blocked": 5, "guard_break": 1, "dodged": 1, "parried": 1, "downed": 1 } hurt by { "king:": 86.1, "king:heavy": 8.6, "barrow_skeleton_1": 71.6, "king:sweep": 23.6 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 38 s king 0% hero 54% phase 2 kit 2 king's { "hit": 6, "blocked": 5, "parried": 3, "dodged": 1 } hurt by { "king:": 103.2, "king:heavy": 9.7, "barrow_skeleton_1": 23.1 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 3 }
TABLE game out1n6 reader new won 9 of 10
DUEL game out1n3 reader new seed 7: WON 41 s king 0% hero 64% phase 2 kit 2 king's { "hit": 5, "dodged": 3, "blocked": 4, "parried": 2 } hurt by { "king:": 69.4, "king:heavy": 4.7, "barrow_skeleton_1": 28.1, "king:sweep": 23.6 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 5, "king:sweep": 1 }
DUEL game out1n3 reader new seed 1: WON 34 s king 0% hero 41% phase 2 kit 2 king's { "hit": 6, "blocked": 2, "dodged": 3, "parried": 2 } hurt by { "king:": 88.9, "king:heavy": 32.2, "barrow_skeleton_1": 26.9 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 4 }
DUEL game out1n3 reader new seed 2: WON 31 s king 0% hero 28% phase 2 kit 2 king's { "hit": 6, "parried": 2, "blocked": 1, "dodged": 1 } hurt by { "king:": 67.4, "king:heavy": 32.2, "barrow_skeleton_1": 39.4, "king:sweep": 22.4 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 5, "king:sweep": 1 }
DUEL game out1n3 reader new seed 3: WON 34 s king 0% hero 71% phase 2 kit 2 king's { "parried": 3, "hit": 4, "blocked": 3 } hurt by { "king:": 67.9, "king:heavy": 7.1, "barrow_skeleton_1": 42.9 } n { "king:": 4, "king:heavy": 3, "barrow_skeleton_1": 6 }
DUEL game out1n3 reader new seed 4: WON 41 s king 0% hero 18% phase 2 kit 2 king's { "parried": 3, "hit": 7, "blocked": 2, "missed": 1, "dodged": 1 } hurt by { "king:": 104.6, "king:heavy": 33.6, "barrow_skeleton_1": 7.7, "barrow_skeleton_2": 25.5 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 1, "barrow_skeleton_2": 4 }
DUEL game out1n3 reader new seed 5: WON 28 s king 0% hero 60% phase 2 kit 1 king's { "parried": 1, "hit": 3, "blocked": 4, "dodged": 2 } hurt by { "king:": 52.8, "king:heavy": 7.1, "barrow_skeleton_1": 24.0 } n { "king:": 4, "king:heavy": 3, "barrow_skeleton_1": 3 }
DUEL game out1n3 reader new seed 6: WON 36 s king 0% hero 23% phase 2 kit 2 king's { "hit": 6, "blocked": 3, "dodged": 2, "parried": 1 } hurt by { "king:": 66.4, "king:heavy": 34.7, "barrow_skeleton_1": 42.0, "king:sweep": 23.6 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n3 reader new seed 8: WON 40 s king 0% hero 73% phase 2 kit 2 king's { "parried": 3, "blocked": 4, "hit": 3, "dodged": 1 } hurt by { "king:": 56.5, "king:heavy": 5.0, "barrow_skeleton_1": 55.2 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 7 }
DUEL game out1n3 reader new seed 9: dead 45 s king 6% hero 0% phase 2 kit 2 king's { "hit": 6, "blocked": 5, "guard_break": 1, "dodged": 1, "parried": 1, "downed": 1 } hurt by { "king:": 86.1, "king:heavy": 8.6, "barrow_skeleton_1": 71.6, "king:sweep": 23.6 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n3 reader new seed 10: WON 38 s king 0% hero 54% phase 2 kit 2 king's { "hit": 6, "blocked": 5, "parried": 3, "dodged": 1 } hurt by { "king:": 103.2, "king:heavy": 9.7, "barrow_skeleton_1": 23.1 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 3 }
TABLE game out1n3 reader new won 9 of 10
```

### duel2_a_third_of_the_signs: 22 lines
```
DUEL game out1n6 reader new seed 7: WON 37 s king 0% hero 52% phase 2 kit 2 king's { "hit": 5, "dodged": 2, "blocked": 3, "parried": 1 } hurt by { "king:": 69.4, "king:heavy": 2.2, "barrow_skeleton_1": 42.4, "king:sweep": 23.6 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 39 s king 0% hero 0% phase 2 kit 2 king's { "hit": 9, "blocked": 1, "dodged": 2, "parried": 2 } hurt by { "king:": 117.9, "king:heavy": 32.2, "king:sweep": 23.6, "barrow_skeleton_1": 16.3 } n { "king:": 7, "king:heavy": 2, "king:sweep": 1, "barrow_skeleton_1": 2 }
DUEL game out1n6 reader new seed 2: dead 33 s king 14% hero 0% phase 2 kit 2 king's { "hit": 6, "parried": 2, "blocked": 1, "dodged": 1 } hurt by { "king:": 67.4, "king:heavy": 32.2, "barrow_skeleton_1": 68.1, "king:sweep": 22.4 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 3: dead 41 s king 6% hero 0% phase 2 kit 2 king's { "parried": 3, "hit": 5, "blocked": 2, "dodged": 1, "downed": 1 } hurt by { "king:": 87.5, "king:heavy": 33.5, "barrow_skeleton_1": 68.9 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 4: dead 33 s king 4% hero 0% phase 2 kit 2 king's { "parried": 2, "hit": 8, "blocked": 1 } hurt by { "king:": 106.9, "king:heavy": 32.2, "barrow_skeleton_1": 15.4, "king:sweep": 22.9, "barrow_skeleton_2": 12.5 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 5: WON 38 s king 0% hero 20% phase 2 kit 2 king's { "parried": 3, "hit": 4, "blocked": 2, "dodged": 1 } hurt by { "king:": 35.8, "king:heavy": 61.0, "barrow_skeleton_1": 72.7 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 6: dead 32 s king 24% hero 0% phase 2 kit 2 king's { "hit": 9, "dodged": 2, "blocked": 1 } hurt by { "king:": 112.4, "king:heavy": 29.2, "barrow_skeleton_1": 15.9, "king:sweep": 23.8, "barrow_skeleton_2": 9.0 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 8: dead 44 s king 4% hero 0% phase 2 kit 2 king's { "hit": 4, "parried": 4, "blocked": 3, "dodged": 1, "downed": 1 } hurt by { "king:": 65.1, "king:heavy": 34.7, "barrow_skeleton_1": 90.2 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 12 }
DUEL game out1n6 reader new seed 9: dead 40 s king 14% hero 0% phase 2 kit 2 king's { "hit": 6, "blocked": 5, "guard_break": 1, "dodged": 1, "parried": 1 } hurt by { "king:": 86.1, "king:heavy": 4.6, "barrow_skeleton_1": 75.6, "king:sweep": 23.6 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 10, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 36 s king 18% hero 0% phase 2 kit 2 king's { "hit": 7, "parried": 2, "dodged": 1 } hurt by { "king:": 83.7, "king:heavy": 56.7, "barrow_skeleton_1": 16.0, "barrow_skeleton_2": 33.9 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5 }
TABLE game out1n6 reader new won 3 of 10
DUEL game out1n3 reader new seed 7: WON 37 s king 0% hero 52% phase 2 kit 2 king's { "hit": 5, "dodged": 2, "blocked": 3, "parried": 1 } hurt by { "king:": 69.4, "king:heavy": 2.2, "barrow_skeleton_1": 42.4, "king:sweep": 23.6 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n3 reader new seed 1: WON 39 s king 0% hero 0% phase 2 kit 2 king's { "hit": 9, "blocked": 1, "dodged": 2, "parried": 2 } hurt by { "king:": 117.9, "king:heavy": 32.2, "king:sweep": 23.6, "barrow_skeleton_1": 16.3 } n { "king:": 7, "king:heavy": 2, "king:sweep": 1, "barrow_skeleton_1": 2 }
DUEL game out1n3 reader new seed 2: dead 33 s king 14% hero 0% phase 2 kit 2 king's { "hit": 6, "parried": 2, "blocked": 1, "dodged": 1 } hurt by { "king:": 67.4, "king:heavy": 32.2, "barrow_skeleton_1": 68.1, "king:sweep": 22.4 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n3 reader new seed 3: dead 41 s king 6% hero 0% phase 2 kit 2 king's { "parried": 3, "hit": 5, "blocked": 2, "dodged": 1, "downed": 1 } hurt by { "king:": 87.5, "king:heavy": 33.5, "barrow_skeleton_1": 68.9 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 10 }
DUEL game out1n3 reader new seed 4: WON 45 s king 0% hero 4% phase 2 kit 2 king's { "parried": 3, "hit": 6, "blocked": 2, "dodged": 1 } hurt by { "king:": 87.1, "king:heavy": 34.8, "barrow_skeleton_1": 15.4, "barrow_skeleton_2": 48.5 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 6 }
DUEL game out1n3 reader new seed 5: WON 38 s king 0% hero 20% phase 2 kit 2 king's { "parried": 3, "hit": 4, "blocked": 2, "dodged": 1 } hurt by { "king:": 35.8, "king:heavy": 61.0, "barrow_skeleton_1": 72.7 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 10 }
DUEL game out1n3 reader new seed 6: dead 31 s king 25% hero 0% phase 2 kit 2 king's { "hit": 9, "dodged": 2, "blocked": 1 } hurt by { "king:": 112.4, "king:heavy": 29.2, "barrow_skeleton_1": 15.9, "king:sweep": 23.8, "barrow_skeleton_2": 9.0 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 2 }
DUEL game out1n3 reader new seed 8: dead 44 s king 4% hero 0% phase 2 kit 2 king's { "hit": 4, "parried": 4, "blocked": 3, "dodged": 1, "downed": 1 } hurt by { "king:": 65.1, "king:heavy": 34.7, "barrow_skeleton_1": 90.2 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 12 }
DUEL game out1n3 reader new seed 9: dead 40 s king 14% hero 0% phase 2 kit 2 king's { "hit": 6, "blocked": 5, "guard_break": 1, "dodged": 1, "parried": 1 } hurt by { "king:": 86.1, "king:heavy": 4.6, "barrow_skeleton_1": 75.6, "king:sweep": 23.6 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 10, "king:sweep": 1 }
DUEL game out1n3 reader new seed 10: dead 36 s king 18% hero 0% phase 2 kit 2 king's { "hit": 7, "parried": 2, "dodged": 1 } hurt by { "king:": 83.7, "king:heavy": 56.7, "barrow_skeleton_1": 16.0, "barrow_skeleton_2": 33.9 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5 }
TABLE game out1n3 reader new won 4 of 10
```

### test_db_barrow_e2e: 12 lines
```
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [FAIL] BE3 the HUD has his name and his words -- The dead along the walls draw back. He will have you to himself first.
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 27 s -- health 58 of 100, his blows { "hit": 3, "missed": 3, "dodged": 1 }, he has 0 left
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 9/11 PASS, 2 FAIL
```

### test_db_barrow_e2e: failing lines
```
  [FAIL] BE3 the HUD has his name and his words -- The dead along the walls draw back. He will have you to himself first.
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
SUMMARY: 9/11 PASS, 2 FAIL
```

### duel2_steps_out: 22 lines
```
DUEL game out1n6 reader new seed 7: WON 36 s king 0% hero 67% phase 2 kit 2 king's { "hit": 4, "dodged": 4, "guard_break": 1, "parried": 2 } hurt by { "king:": 67.9, "king:sweep": 30.0, "barrow_skeleton_1": 24.1 } n { "king:": 3, "king:sweep": 1, "barrow_skeleton_1": 3 }
DUEL game out1n6 reader new seed 1: WON 32 s king 0% hero 17% phase 2 kit 2 king's { "hit": 5, "dodged": 3, "parried": 1 } hurt by { "king:": 85.2, "barrow_skeleton_1": 57.7, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 30 s king 0% hero 58% phase 2 kit 2 king's { "hit": 4, "dodged": 2, "parried": 1 } hurt by { "king:": 89.6, "barrow_skeleton_1": 41.6 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 3: dead 36 s king 29% hero 0% phase 2 kit 2 king's { "dodged": 3, "hit": 4, "missed": 1, "guard_break": 1, "parried": 2 } hurt by { "king:": 42.8, "king:heavy": 60.0, "barrow_skeleton_1": 43.1, "barrow_skeleton_2": 44.3 } n { "king:": 2, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 4: WON 36 s king 0% hero 61% phase 2 kit 2 king's { "dodged": 6, "hit": 4, "parried": 1 } hurt by { "king:heavy": 26.7, "king:": 52.6, "barrow_skeleton_1": 49.6 } n { "king:heavy": 1, "king:": 3, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 5: WON 45 s king 0% hero 26% phase 2 kit 2 king's { "dodged": 8, "hit": 4, "blocked": 1, "parried": 2 } hurt by { "king:": 76.1, "barrow_skeleton_1": 57.0, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n6 reader new seed 6: WON 33 s king 0% hero 64% phase 2 kit 2 king's { "hit": 4, "dodged": 2, "parried": 4 } hurt by { "king:": 93.7, "barrow_skeleton_1": 31.9 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 8: WON 34 s king 0% hero 51% phase 2 kit 1 king's { "dodged": 4, "hit": 3, "guard_break": 1, "parried": 2 } hurt by { "king:": 60.0, "barrow_skeleton_1": 33.9 } n { "king:": 3, "barrow_skeleton_1": 3 }
DUEL game out1n6 reader new seed 9: WON 38 s king 0% hero 20% phase 2 kit 2 king's { "hit": 5, "dodged": 4, "parried": 1 } hurt by { "king:": 102.6, "barrow_skeleton_1": 67.1 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 10: WON 34 s king 0% hero 26% phase 2 kit 2 king's { "hit": 6, "dodged": 3, "parried": 2 } hurt by { "king:": 100.9, "barrow_skeleton_1": 33.0, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 3, "king:heavy": 1 }
TABLE game out1n6 reader new won 9 of 10
DUEL game out1n3 reader new seed 7: WON 36 s king 0% hero 67% phase 2 kit 2 king's { "hit": 4, "dodged": 4, "guard_break": 1, "parried": 2 } hurt by { "king:": 67.9, "king:sweep": 30.0, "barrow_skeleton_1": 24.1 } n { "king:": 3, "king:sweep": 1, "barrow_skeleton_1": 3 }
DUEL game out1n3 reader new seed 1: WON 32 s king 0% hero 17% phase 2 kit 2 king's { "hit": 5, "dodged": 3, "parried": 1 } hurt by { "king:": 85.2, "barrow_skeleton_1": 57.7, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n3 reader new seed 2: WON 30 s king 0% hero 58% phase 2 kit 2 king's { "hit": 4, "dodged": 2, "parried": 1 } hurt by { "king:": 89.6, "barrow_skeleton_1": 41.6 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1n3 reader new seed 3: dead 32 s king 25% hero 0% phase 2 kit 2 king's { "dodged": 3, "hit": 4, "missed": 1, "guard_break": 1, "parried": 1, "downed": 1 } hurt by { "king:": 61.6, "king:heavy": 60.0, "barrow_skeleton_1": 43.1, "barrow_skeleton_2": 25.5 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n3 reader new seed 4: WON 36 s king 0% hero 61% phase 2 kit 2 king's { "dodged": 6, "hit": 4, "parried": 1 } hurt by { "king:heavy": 26.7, "king:": 52.6, "barrow_skeleton_1": 49.6 } n { "king:heavy": 1, "king:": 3, "barrow_skeleton_1": 5 }
DUEL game out1n3 reader new seed 5: WON 45 s king 0% hero 26% phase 2 kit 2 king's { "dodged": 8, "hit": 4, "blocked": 1, "parried": 2 } hurt by { "king:": 76.1, "barrow_skeleton_1": 57.0, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n3 reader new seed 6: WON 33 s king 0% hero 64% phase 2 kit 2 king's { "hit": 4, "dodged": 2, "parried": 4 } hurt by { "king:": 93.7, "barrow_skeleton_1": 31.9 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1n3 reader new seed 8: WON 34 s king 0% hero 51% phase 2 kit 1 king's { "dodged": 4, "hit": 3, "guard_break": 1, "parried": 2 } hurt by { "king:": 60.0, "barrow_skeleton_1": 33.9 } n { "king:": 3, "barrow_skeleton_1": 3 }
DUEL game out1n3 reader new seed 9: WON 38 s king 0% hero 20% phase 2 kit 2 king's { "hit": 5, "dodged": 4, "parried": 1 } hurt by { "king:": 102.6, "barrow_skeleton_1": 67.1 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n3 reader new seed 10: WON 34 s king 0% hero 26% phase 2 kit 2 king's { "hit": 6, "dodged": 3, "parried": 2 } hurt by { "king:": 100.9, "barrow_skeleton_1": 33.0, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 3, "king:heavy": 1 }
TABLE game out1n3 reader new won 9 of 10
```

## Notes
- **test_db_barrow_king, 29 of 30: BK4 is mended. BK5 (the guard) is red only by a tie in its own rule:** he wins in 21 s with 94% of his health, in the last phase, but his answers are 3 parried and 3 blocked, and answered_by (line 424) asks for more blocked than parried. The same row was red with the same figures on a5b071bf.
