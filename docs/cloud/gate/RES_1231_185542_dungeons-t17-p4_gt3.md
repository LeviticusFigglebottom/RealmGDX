# Result 1231_185542_dungeons-t17-p4_gt3 (FINAL, 19:03 UTC, by GT3)
- branch: claude/prod-dungeons-trial17-p4 @ 2ade24e63; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**It is not the merge: on this commit both runs are 12 of 12 here.** Default journey (his answer the parry): beaten in 23 s, health 82 of 100. `--style=dodge --journey=1`: beaten in 28 s, health 39, three blows dodged. BE2 is reached and read in both (0.6 m from the bundle, learnt true), the new BE1 row about the colours is green in both, and there is no "stood still" line in either.

What this box has other than the PC: no window, no GPU, and `--fixed-fps 60`, so every frame is 1/60 s however long it took. If the PC ran without it, slow frames (or a window without focus: keys that never arrive) are the first things to look at.

**Every line, whole, of the runs that have ended:**

test_db_barrow_e2e_default
```
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Eadwulf Under-Lord sits in its hall
  [PASS] BE1 whatever hangs in the barrow is drawn in its own colours, not as bare white boards -- []
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Eadwulf Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You reme
  [PASS] BE4 he is beaten by keys, by one whose answer is the parry, in 23 s -- health 82 of 100, his blows { "parried": 4, "missed": 1 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Eadwulf Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Eadwulf Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather glo
SUMMARY: 12/12 PASS, 0 FAIL
```

test_db_barrow_e2e_dodge_journey1
```
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [PASS] BE1 whatever hangs in the barrow is drawn in its own colours, not as bare white boards -- []
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You rem
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 28 s -- health 39 of 100, his blows { "hit": 4, "dodged": 3, "missed": 1 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 12/12 PASS, 0 FAIL
```

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_db_barrow_e2e_dodge_journey1

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e_default | PASS | 161 | 5.0 | 1 |
| test_db_barrow_e2e_dodge_journey1 | PASS | 167 | 5.0 | 1 |
