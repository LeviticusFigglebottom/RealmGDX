# Result 0101_112628_t-newhall-a_gt4 (part, 11:41 UTC, 1 to come)
- branch: claude/cloud-t-newhall; run on 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

GT4 has test_first_evening_keys, test_first_ten_minutes_hall and test_z_one_on_the_way; test_z_audit2 is GT6's (they took it first).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_one_on_the_way | - | RED (exit 1) | 206 | 4.7 | 0 | - | 8fabf5d2 |
| test_first_ten_minutes_hall | - | RED (exit 1) | 299 | 5.4 | 0 | - | 8fabf5d2 |

test_z_one_on_the_way, the failing lines:
```
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "pets": 17 }]
ONE ON THE WAY: 8/9 passed
```

test_z_one_on_the_way, the lines asked for:
```
PASS OW2 and the same one after a load -- [["companion comp_alden"], { "companions#comp_alden": 1, "companions": 1 }, { "ok": true, "path": "xdg/0101_112628_t-newhall-a_gt4__test_z_one_on_the_way/godot/app_userdata/Realm/life_tmp_z_one_way/z_one_way_saves/world-000000000000000b/quick.rlmsav", "format_version": 3, "theme_id": "fantasy", "chunks": ["KNOB", "PERS", "HOUS", "SETL", "BLDG", "PROV", "FCTN", "PRTY", "SITE", "EVNT", "INFO", "RELN", "SITU", "ANML", "PSLT", "SCHD", "JRNL", "KEYF", "VOXD", "BUBL", "LDGR", "PLYR", "QDIR", "DUNG", "GATH", "LAIR", "NOTB", "CRIM", "PROG", "TRVL", "ECON", "RSCH"], "chronicle_state_hash": "0x9dd1d999802985f5", "tick": 2875140, "date": "y  5 m07", "envelope": { "format_version": 3, "cont
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "pets": 17 }]
```

test_first_ten_minutes_hall, the failing lines:
```
FAIL HT1 half a minute in the hall at dusk, and two of them have said something -- {  }
FIRST TEN MINUTES IN THE HALL: 5/6 passed
```

test_first_ten_minutes_hall, the lines asked for:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO at the bar at 15:38: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
FAIL HT1 half a minute in the hall at dusk, and two of them have said something -- {  }
INFO page dice: 'card:Bone dice at the Flagon', 15 texts
INFO page songs: 'card:The performer's barrel', 12 texts
INFO engine errors: 0 []
```

To come: test_first_evening_keys
