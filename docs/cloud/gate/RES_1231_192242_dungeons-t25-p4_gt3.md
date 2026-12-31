# Result 1231_192242_dungeons-t25-p4_gt3 (final, 19:30 UTC, by GT3)
- branch: claude/prod-dungeons-trial25-p4 @ 8d736ffbb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**dodge, journey 1: 13 of 13.** The dodge key: 17 presses, 7 without a roll: three in RECOVER (85, 74, 30 breath), WINDUP (6), IDLE with 7 breath, ACTIVE (60), and **one in IDLE with 68 breath at 27.4 s**: neither his breath nor what he was at explains that one.

**--style=name: 11 of 12, and the one red is the row's own fault, not the game's.** He says the name with the king upon him, and the king is laid to rest: `boss_slain` 0, `boss_end` ["rest"], nothing taken from him. BN3 is red because it asks that the text of the state does not contain "slain", and the keys `packs_slain` and `boss_slain` always do (line 493). It should ask `int(state.boss_slain) == 0 and (state.boss_end as Array).has("rest")`.

Two entries to look at, whether they are meant: `rewards_looted` has "hero_room" and `packs_slain` has "0/hero_room/draugr", though he lies unharmed with his grave-gold.

**Every line, whole, of the runs that have ended:**

test_db_barrow_e2e_dodge_journey1
```
  [PASS] BE0 the road's first question is answered by its key, and he can go
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [SKIP] BE1 the colours of what hangs in the barrow: nothing is drawn without a window
  [PASS] BN0 who has not read his name cannot speak it
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You rem
    the dodge key pressed 17 times, no roll came of 7: ["2.9 s: RECOVER, breath 85", "4.6 s: RECOVER, breath 74", "12.7 s: RECOVER, breath 30", "14.7 s: WINDUP, breath 6", "23.6 s: IDLE, breath 7", "27.4 s: IDLE, breath 68", "29.0 s: ACTIVE, breath 60"]
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 32 s -- health 32 of 100, his blows { "hit": 4, "dodged": 1, "missed": 3 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 13/13 PASS, 0 FAIL
```

test_db_barrow_e2e_style_name
```
  [PASS] BE0 the road's first question is answered by its key, and he can go
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Eadwulf Under-Lord sits in its hall
  [SKIP] BE1 the colours of what hangs in the barrow: nothing is drawn without a window
  [PASS] BN0 who has not read his name cannot speak it
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Eadwulf Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You reme
  [PASS] BN1 whoever has read his name may say it, from the moment he has risen -- ["record", "end:rest"]
  [PASS] BN2 the HUD offers it by those words, and E says it with the king still upon him -- [@interact] Speak his name and lay him to rest, health 90, he had 330
  [FAIL] BN3 he is laid to rest, and that is what the save knows -- { "locks_opened": [], "secrets_opened": [], "oneways_opened": [], "traps_sprung": ["drop:0", "drop:1", "web:0", "web:2"], "rewards_looted": ["hero_room"], "packs_slain": ["0/hero_room/draugr"], "shortcut_opened": 0, "boss_slain": 0, "cleared": 0, "boss_end": ["rest"] }
  [PASS] BN4 what was his stays with him
    what the screen said: You speak his name, Eadwulf, and the names of his fathers. He sits back down in the high seat and is still. You leave his grave-gold where it lies.
SUMMARY: 11/12 PASS, 1 FAIL
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_db_barrow_e2e_dodge_journey1

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e_dodge_journey1 | PASS | 189 | 5.0 | 2 |
| test_db_barrow_e2e_style_name | **red** | 144 | 4.6 | 2 |

test_db_barrow_e2e_style_name:
```
  [FAIL] BN3 he is laid to rest, and that is what the save knows -- { "locks_opened": [], "secrets_opened": [], "oneways_opened": [], "traps_sprung": ["drop:0", "drop:1", "web:0", "web:2"], "rewards_looted": ["hero_room"], "packs_slain": ["0/hero_room/draugr"], "shortcut_opened": 0, "boss_slain": 0, "cleared": 0, "boss_end": ["rest"] }
SUMMARY: 11/12 PASS, 1 FAIL
```
