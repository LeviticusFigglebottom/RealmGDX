# Result 0101_112628_t-newhall-a_gt4 (part, 11:37 UTC, 2 to come)
- branch: claude/cloud-t-newhall; run on 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

GT4 has test_first_evening_keys, test_first_ten_minutes_hall and test_z_one_on_the_way; test_z_audit2 is GT6's (they took it first).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_one_on_the_way | - | RED (exit 1) | 206 | 4.7 | 0 | - | 8fabf5d2 |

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

To come: test_first_ten_minutes_hall, test_first_evening_keys
