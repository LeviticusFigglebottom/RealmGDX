# Result 0101_075222_people-p5-a_gt8 (part, 6 to come, 08:11 UTC, by GT8)
- branch: claude/prod-people-p5@a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 160 | 0 | 0 |
| test_sk_teachers_live | **FAIL** | 1 | 445 | 0 | 1 |

**test_every_script_loads** (rc=0, 160 s)
```
```

**test_sk_teachers_live** (rc=1, 445 s)
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1068 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1076 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 488 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 974 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:12 (-18, 14)", "trade: maelis_coin 16:07 (12, -17)", "charm: marta_quillfeather 16:14 (-20, -22)", "medicine: edyth_barrow 16:24 (-23, 15)", "stewardship: rowan_ash 17:36 (-9, -29)", "scouting: lyra_fenwick 17:49 (38, 14)", "tactics: torwald_reed 18:05 (-22, -24)", "unarmed: garren_pike 18:13 (5, 4)", "leadership: ser_aldric 18:17 (-8, -7)", "roguery: dain_copper 18:23 (-27, -24)", "athletics: tessa_road 18:24 (-24, -25)", "riding: maud_harrow 18:40 (13, 43)"]; heir 0 -> 1]
SK teachers live: 9/11 checks passed
```

**GT8 has all seven.**

**test_sk_teachers_live on a5ad306e: 9 of 11, the same two rows as on a3292b54** (TL2 and TL6, Marta's charm alone: met, her talk open, no row for the lesson). A probe that prints what her talk offers, press by press, runs next; its output follows here as its own row.

