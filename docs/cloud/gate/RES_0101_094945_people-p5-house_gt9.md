# Result 0101_094945_people-p5-house_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p5 @ b55b5ee0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 4

1 name(s) not on the branch, not run.

**Taken by GT9, 09:51 UTC: test_n_family, test_n_family_e2e, test_talk_menu.** What is not named here is free.

**test_n_family is not on the branch under that name;** test_n_family_unit runs instead, the one that is there beside the e2e.

**test_n_family_e2e: CHILD "the spouse's talk has the family's row" is still red with this commit.** The topic itself answers (chosen by its id, she names the heir); it is not among the rows of her page. **The cause, from a copy of the test that prints her page (test_n_family_e2e_gt9): her page is a scene, not the menu.** The suitor is Odile Vane, and at this talk the player's own past opens by itself: scene `past_teacher` ("I taught you your letters ... would you read it, and tell me the number?") with its rows accept, refuse, vow and goodbye. So TalkMenu and the new class `house` are not asked at all, and this red says nothing against them; MU21 shows that they work. Two ways out: the test says goodbye to the scene and talks to her again (by TS15 the matter is then one row of the usual page), or a scene of the past does not open by itself with the one he is wed to. That she speaks to the one she is wed to as to a former pupil come home is worth a look of its own.

The eight DEATH rows and "the heir, the lineage, the children and the pet" are the known camp: he stands there and does not fall (GT6, RES_0101_022200). "The family's records come back the same" is new against ea4e952d, not against older runs in which he did not fall either (b4500646, 8d9df6db): before the save there are two children, after it one.

**test_talk_menu, two things:**
- **MU21 "whoever is married": the game's half is green** (her house on the first page, awake and asleep), **the planted half does not bite.** The rows `stake:x` and `stake:y`, meant to push "Our family" off, stand on none of the four pages: `_holds` drops a stake row unless `_at_stake` knows it, and these two are made up. So one matter, a horse and a bed are all that stands before it, and it fits though it is put behind. Two stakes that count, or two more matters or hearts, would make the plant bite.
- **Three SCRIPT ERRORs in the Flagon's room** (part MU11; `age_band`, `npc` and `role` on an empty Dictionary; dialogue_service.gd 250 and 557, dialogue_panel.gd 622): a talk was opened with somebody of whom `c.speaker` is empty. There were none in my runs on 471c8096 and 5c9bd12e, and from 5c9bd12e to here only talk_menu.gd, its table and its test changed, none of which fills `c.speaker`. So probably chance (who sat there), but it is the game's own path, not the test's. Not traced.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family | b55b5ee0 | **NOT RUN** | 0 |  | 0 |
| test_n_family_e2e | b55b5ee0 | **FAIL** rc=11 | 453 | 6.6 | 0 |
| test_talk_menu | b55b5ee0 | **FAIL** rc=1 | 473 | 6.5 | 3 |
| test_n_family_unit | b55b5ee0 | pass | 112 | 4.9 | 0 |
| test_n_family_e2e_gt9 (probe_what_she_offers) | b55b5ee0 | **FAIL** rc=1 | 180 | 5.3 | 0 |

**test_n_family** @ b55b5ee0 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_n_family_e2e** @ b55b5ee0 (rc=11, 453 s)
```
  [FAIL] CHILD :: the spouse's talk has the family's row
  [FAIL] DEATH :: standing in the bandit camp the player falls
  [FAIL] DEATH :: the heir takes up the road (generation 2) -- Maren Tanner
  [FAIL] DEATH :: the parent is in the lineage, dead
  [FAIL] DEATH :: the purse passes on less the tax -- tax=-1 purse 90 -> 90
  [FAIL] DEATH :: the heir stands at home on their feet
  [FAIL] DEATH :: a notice remembers the parent
  [FAIL] DEATH :: the last card names parent and heir
  [FAIL] DEATH :: a resident remarks on the parent -- Marta Quillfeather: "Not bad at all."
  [FAIL] SAVE :: the family's records come back the same
  [FAIL] SAVE :: the heir, the lineage, the children and the pet
```

**test_talk_menu** @ b55b5ee0 (rc=1, 473 s)
```
SCRIPT ERROR: Invalid access to property or key 'age_band' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'npc' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'role' on a base object of type 'Dictionary'.
  [FAIL] MU21 :: whoever is married finds his own house on the first page; planted: behind another -- [["hook:turn_in", "horse:x", "flagon:room", "family:household", "menu:questions", "farewell"], ["hook:turn_in", "horse:x", "flagon:room", "family:household", "farewell"], ["hook:turn_in", "horse:x", "flagon:room", "family:household", "menu:questions", "farewell"], ["hook:turn_in", "horse:x", "flagon:room", "farewell"]]
TALK MENU: FAIL (51 checks, 1 failed; 116 talks, 1456 pages, 18 rows at most)
SUMMARY 0/0
```

**test_n_family_e2e_gt9 (probe_what_she_offers)** @ b55b5ee0 (rc=1, 180 s)
```
  [FAIL] CHILD :: the spouse's talk has the family's row
```

test_n_family_e2e_gt9 (probe_what_she_offers) @ b55b5ee0, lines asked for:
```
  [PASS] CHILD :: a child is born over the nights -- nights=2
  [PASS] CHILD :: the child is the heir
  [PASS] CHILD :: the child is one of the town's people, the player's kin
  [FAIL] CHILD :: the spouse's talk has the family's row
GT9 hour ? key odile_vane lines [{ "who": 72057594037927945, "text": "Stand in the light. Yes. Maren. I taught you your letters, and you held the pen like a spade.", "kind": "scene" }, { "who": 72057594037927945, "text": "You can do something for me with them. My eyes are going, and the board at the granary has my name on it for sacks I never had. Would you read it, and tell me the number?", "kind": "scene" }]
GT9 menu ["scene:row:accept=I\'ll read it for you.", "scene:row:refuse=Ask somebody else.", "scene:row:vow=I made a promise at a grave.", "farewell=Goodbye."]
GT9 scene past_teacher
GT9 ctx { "slot": 0, "npc": 72057594037927945, "key": "odile_vane", "place": "belorgard", "place_name": "Belorgard", "svc": <RefCounted#-9223370221392223258>, "pid": 72057594037927959, "trade": "priest", "world": LivingValley:<Node3D#1618548368185>, "rec": {  }, "folk": [{ "key": "wilkin", "name": "Wilkin", "pos": (8196.281, 2.51875, -0.21875), "role": "", "age": "adult", "activity": "", "placed": true, "reach": 2.5 }, { "key": "orin_forge", "name": "Orin Hartley", "pos": (23.50864, 3.0, 14.11679), "role": "blacksmith", "age": "adult", "activity": "lighting_forge" }, { "key": "tessa_road", "name": "Tessa Merrow", "pos": (22.4, 2.75, -20.6), "role": "merchant", "age": "adult", "activity": "loading_cart" }, { "key": "wendel_marsh", "name": "Wendel Marsh", "pos": (136.5888, 6.670375, 44.0), "role": "farmer", "age": "elder", "activity": "farmer_rows" }, { "key": "harl_tenpenny", "name": "Harl Tenpenny", "pos": (18.6, 2.972222, -20.4), "role": "merchant", "age": "adult", "activity": "hitching_mule" }, { "key": "odile_vane", "name": "Odile Vane", "pos": (88.0, 3.51493, -13.6), "role": "priest", "age": "adult", "activity": "kneeling_prayer" }, { "key": "ser_aldric", "name": "Ser Aldric", "pos": (35.5, 2.75, 16.0), "role": "noble", "age": "adult", "activity": "drilling_alone" }, { "key": "torwald_reed", "name": "Torwald Reed", "pos": (-9.618815, 3.25, -18.66621), "role": "guard", "age": "adult", "activity": "watch_patrol" }, { "key": "garren_pike", "name": "Garren Pike", "pos": (20.24432, 2.
GT9 book { "schema_version": 1, "names": { "Bed": { "how": "read", "by": "", "day": 36196, "seq": 1 }, "Flagon": { "how": "read", "by": "", "day": 36196, "seq": 2 }, "Night": { "how": "read", "by": "", "day": 36196, "seq": 3 }, "Odile": { "how": "read", "by": "", "day": 36196, "seq": 4 }, "Sister": { "how": "read", "by": "", "day": 36196, "seq": 5 }, "Sunken": { "how": "read", "by": "", "day": 36196, "seq": 6 }, "Vane": { "how": "read", "by": "", "day": 36196, "seq": 7 }, "Orin": { "how": "met", "by": "", "day": 36196, "seq": 8 }, "Hartley": { "how": "met", "by": "", "day": 36196, "seq": 9 }, "Belorgard": { "how": "met", "by": "", "day": 36196, "seq": 10 }, "Caelenwyn": { "how": "told", "by": "Orin Hartley", "day": 36196, "seq": 11 }, "Empire": { "how": "told", "by": "Orin Hartley", "day": 36196, "seq": 12 }, "Farewell": { "how": "told", "by": "Orin Hartley", "day": 36196, "seq": 13 }, "Edyth": { "how": "told", "by": "Odile Vane", "day": 36196, "seq": 14 }, "Matron": { "how": "told", "by": "Odile Vane", "day": 36196, "seq": 15 }, "Oh": { "how": "told", "by": "Odile Vane", "day": 36196, "seq": 16 }, "Marta": { "how": "met", "by": "", "day": 36196, "seq": 17 }, "Quillfeather": { "how": "met", "by": "", "day": 36196, "seq": 18 }, "No": { "how": "told", "by": "Marta Quillfeather", "day": 36196, "seq": 19 }, "Wagon": { "how": "read", "by": "", "day": 36197, "seq": 20 }, "Wilkin": { "how": "read", "by": "", "day": 36197, "seq": 21 }, "Yes": { "how": "told", "by": "Odile Vane", "day": 36197, "seq": 22 }, "Maren": { "how": "told", "by": "Odile Vane", "day": 36200, "seq": 23 } }, "asked": {  }, "said": { "belorgard|odile_vane": { "greeted": 36200, "2459182400": 36200, "2311395657": 36200 } }, "kept": { "belorgard|odile_vane": [{ "kind": "matters", "day": 36197, "rank": 24, "lines": [{ "text": "If you want peace, don\'t mention the guild seat near Orin. Or Marta. Or Lyra.", "kind": "matters", "feel": "" }] }] }, "turn": { "first|commoner": 14, "again|commoner": 3, "first|commoner|pious": 6, "known|priest": 2 }, "log": { "orient_bed": 2857893121, "orient_wilkin": 3783494857 }, "tries": {  }, "stood": { "belorgard|orin_forge": "nobody", "belorgard|odile_vane": "nobody" }, "lately": [4125318192, 364884838, 1192742931, 9313004, 4261540814, 2604748705, 2725278928, 1529216092, 843431431, 1004303792, 1293301099], "seq": 23, "today": 36200, "sets": [["Bed", "Flagon", "Night", "Odile", "Sister", "Sunken", "Vane"], ["Caelenwyn", "Empire"], ["Edyth", "Matron"], ["Marta", "No"], ["Marta
  [PASS] CHILD :: and names the heir
```
