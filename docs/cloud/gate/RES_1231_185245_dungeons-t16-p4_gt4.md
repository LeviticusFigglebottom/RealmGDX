# Result 1231_185245_dungeons-t16-p4_gt4 (final)
- branch: claude/prod-dungeons-trial16-p4; run on 8e309001; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

test_db_barrow_e2e with -- --style=dodge --journey=1 and fixed-fps 60, as dungeons-t13 asked. It had begun before 1231_185542 (t17) took its place, and is run to its end.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_pieces | - | PASS | 97 | 3.4 | 0 | - | 8e309001 |
| test_db_barrow_e2e | --fixed-fps 60 --style=dodge --journey=1 | PASS | 394 | 5.0 | 0 | - | 8e309001 |

test_db_barrow_e2e, the lines asked for:
```
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [PASS] BE1 whatever hangs in the barrow is drawn in its own colours, not as bare white boards -- []
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You rem
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 26 s -- health 22 of 100, his blows { "hit": 4, "dodged": 1, "missed": 1 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 12/12 PASS, 0 FAIL
```
