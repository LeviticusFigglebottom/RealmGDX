# Result 0101_123447_t-newhall-c_gt4 (part, 12:53 UTC, 7 to come)
- branch: claude/cloud-t-newhall; run on ab2dc55a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**Green on ab2dc55a: first_ten_minutes_hall 6/6, z_one_on_the_way 9/9, n_hall_keys.**
**first_ten_minutes: one row, TM01, and it is the suite's:** it wants 18:00 after "until dusk", the clock says 20:00. Dusk is the sun's now (`ValleyRest.dusk_minute()`), and the journey stands in the seventh month. Ask for `ValleyRest.dusk_minute()` instead of 1080.
GT4 has besides: test_first_evening_keys twice, and the three of cloud-t-close 26435220 (test_close_settles_loads, test_region_close, test_flagon_door).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_first_ten_minutes_hall | - | PASS | 252 | 5.6 | 0 | - | ab2dc55a |
| test_z_one_on_the_way | - | PASS | 216 | 5.0 | 0 | - | ab2dc55a |
| test_n_hall_keys | - | PASS | 221 | 6.3 | 0 | - | ab2dc55a |
| test_first_ten_minutes | - | RED (exit 1) | 455 | 6.0 | 0 | - | ab2dc55a |

test_first_ten_minutes_hall, the lines asked for:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO at the bar at 15:26: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO page dice: 'card:Bone dice at the Flagon', 15 texts
INFO page songs: 'card:The performer's barrel', 10 texts
INFO engine errors: 0 []
```

test_z_one_on_the_way, the lines asked for:
```
PASS OW2 and the same one after a load -- [["companion comp_alden"], { "companions#comp_alden": 1, "companions": 1 }, { "ok": true, "path": "xdg/0101_123447_t-newhall-c_gt4__test_z_one_on_the_way/godot/app_userdata/Realm/life_tmp_z_one_way/z_one_way_saves/world-000000000000000b/quick.rlmsav", "format_version": 3, "theme_id": "fantasy", "chunks": ["KNOB", "PERS", "HOUS", "SETL", "BLDG", "PROV", "FCTN", "PRTY", "SITE", "EVNT", "INFO", "RELN", "SITU", "ANML", "PSLT", "SCHD", "JRNL", "KEYF", "VOXD", "BUBL", "LDGR", "PLYR", "QDIR", "DUNG", "GATH", "LAIR", "NOTB", "CRIM", "PROG", "TRVL", "ECON", "RSCH"], "chronicle_state_hash": "0x9dd1d999802985f5", "tick": 2875140, "date": "y  5 m07", "envelope": { "format_version": 3, "cont
```

test_n_hall_keys, the lines asked for:
```
INFO to the door: keys; the prompt: [@interact] Enter the Sunken Flagon
INFO set down at turn 0
INFO to the post: set down (1.6 m short); it offers { &"kind": "inn_activity", &"station_id": "inn_bounty_post", &"name": "Bounty Post", &"prompt_label": "Read Flagon Bounty & Rumour Post", &"verb": "Read the bou
INFO he reads: "An answer has come from the capital" (3 days until it is settled, with you or without). It is nailed over the plate of the column, for all to read. Those who can read have gone quiet. Ask Bette Furrow, on the green. / "The Ledger" (3 days left). Leofric owes Delia 28 coppers, and Delia will have it, or the loom. Somebody with a cool head is asked for. Ask for Leofric, at the jetty, by day. / "Stone for the walls" (8 days left). There is stone enough for now. The walls always want more. Bring 3 loads of stone here to the board. The town pays 51 coppers.
INFO he takes it: You take down "An answer has come from the capital", fold it and put it away. It is in your journal.
```

test_first_ten_minutes, the failing lines:
```
  [FAIL] [TM01] the wait until dusk brings the valley to 18:00 -- 20:00
SLICE_WS2_FIRST_TEN_MINUTES_SUMMARY: passed=9 failed=1 total=10
```

test_first_ten_minutes, the lines asked for:
```
  [FAIL] [TM01] the wait until dusk brings the valley to 18:00 -- 20:00
  FAILURE: [TM01] the wait until dusk brings the valley to 18:00 -- 20:00
```

To come: test_first_evening_keys, test_no_template_words, test_inn_purse, test_first_evening_keys (second), test_close_settles_loads (26435220), test_region_close (26435220), test_flagon_door (26435220)
