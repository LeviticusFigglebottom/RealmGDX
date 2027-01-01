# Result 0101_100624_people-p5-d_gt8 (part, 7 to come, 10:17 UTC, by GT8)
- branch: claude/prod-people-p5@451cd799; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_sk_teachers_live | **FAIL** | 1 | 429 | 0 | 1 |

**test_sk_teachers_live** (rc=1, 429 s)
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1068 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1077 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 489 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 975 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:13 (-19, 14)", "trade: maelis_coin 16:08 (12, -17)", "charm: marta_quillfeather 16:15 (-20, -22)", "medicine: edyth_barrow 16:26 (-22, 15)", "stewardship: rowan_ash 17:38 (-12, -24)", "scouting: lyra_fenwick 17:51 (38, 14)", "tactics: torwald_reed 18:06 (-23, -22)", "unarmed: garren_pike 18:14 (4, 4)", "leadership: ser_aldric 18:18 (-9, -8)", "roguery: dain_copper 18:23 (-25, -24)", "athletics: tessa_road 18:23 (-23, -26)", "riding: maud_harrow 18:40 (13, 43)"]; heir 0 -> ]
SK teachers live: 9/11 checks passed
```

**Taken by GT8, 10:09 UTC: test_sk_teachers_live, test_talk_scenes, test_talk_stays, test_orientation_live, test_place_word, test_valley_matters_3, test_every_script_loads, test_n_family_e2e, test_n_household_e2e.** What is not named here is free.

**test_n_household_e2e does not exist on 451cd799,** so it is not run.

