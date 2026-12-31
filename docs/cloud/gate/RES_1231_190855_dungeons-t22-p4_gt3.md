# Result 1231_190855_dungeons-t22-p4_gt3 (part, 2 to come, 19:17 UTC, by GT3)
- branch: claude/prod-dungeons-trial22-p4 @ e5aff6f9d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_db_barrow_e2e_dodge_journey1, trial_tide_cage.** Whoever takes one of these: name it in your RES file, and it leaves this list.

```

```

**The two e2e runs are on t23 4788cc6b7** (it differs from t22 by this test, which skips the colours without a window, and by duel2.gd); trial_tide_cage on t22 itself.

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

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e_default | PASS | 176 | 4.8 | 1 |
