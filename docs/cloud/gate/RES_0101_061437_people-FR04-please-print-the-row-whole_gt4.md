# Result 0101_061437_people-FR04-please-print-the-row-whole_gt4 (part, 06:37 UTC, 1 to come)
- branch: claude/prod-people-p4-join; run on 18e1775b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_fallen_ruler_told on 18e1775b: 8 of 9, and the red row has found something in the GAME (QUESTS' / X's town_kin.gd), not in the menu.** After "later" Marta opens `past_slate` again and says **"It's still no coppers. The slate says what it said."** No coppers, because in this journey his past is not with her at all. By the code: all five scenes of a past (past_slate, past_kin, past_teacher, past_rival, past_compass) begin on `raised == true` alone, and `TownKin.talk_fact` (world/townlife/parts/town_kin.gd:621, `_person_key` unused) answers "raised" for whoever is asked. So as soon as the one matter of his past is due, **all five people claim him at once**, each with their own story: that is why Marta, Damaris Marsh and Odile Vane stood in scenes in the same journey here on c624268b. And there is only one record, so what he answers to the wrong one is written on the right one's matter. The same code stands on cloud-z-p4 (ca4d09f9, line 615), prod-quests-p4 and prod-people-p4-join. test_own_past OP6 asks only the right person, so it is green.
**PEOPLE has mended it meanwhile: 2f45ef0f8e, in prod-people-p4-join** (the other four get no answer from `talk_fact` and none from `talk_act`, planted in test_own_past; read, and run by me at 0101_062851_people-later-p4). **Z: cloud-z-p4 has the fault until PEOPLE is joined.** A probe on Z's tip ca4d09f9 shows it as it is; its lines follow here.
**Proven on cloud-z-p4's tip ca4d09f9** (my own probe: a journey whose past is with Wendel Marsh, the first line let go, then each of the five spoken to once):
- **All five open their scene:** past_slate, past_kin, past_teacher, past_rival, past_compass.
- **The wrong ones have holes in their sentences:** Marta "You drank here last winter, and it's on the slate: ." and Maelis Pryor "I gave  for it, to a man in a hurry. Give me  and it goes home with you."
- **A "no" to Odile Vane closes Wendel's matter: due before, refused after.** So the wrong answer also costs him his own past.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_fallen_ruler_told | - | RED (exit 1) | 301 | 5.1 | 0 | - | 18e1775b |

test_fallen_ruler_told, the failing lines:
```
CHECK FAIL FR04 whoever has a matter of their own can be asked as soon as he has put it off ["Marta Quillfeather", "scene:row:later", false, ["past_slate", ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"], ["It\'s still no coppers. The slate says what it said."]], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"]]
```

test_fallen_ruler_told, the lines asked for:
```
after the scene of Marta Quillfeather (scene:row:later): news true, the question ["Marta Quillfeather", "scene:row:later", false, ["past_slate", ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"], ["It\'s still no coppers. The slate says what it said."]], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"]]
CHECK ok   FR04 not told twice [true, ["The gods frown on idle talk. So I\'ll be quick.", "You can burn your old map. The Empire of Osuric finished off the Principality of Uliador last year.", "I\'ve only the one, and you\'ve had it: something haunts the elder tree.", "Sailors say Nerys of the Low Tide lost an eye to a gaff and won\'t own it. She always turns the same way first. Watch which, and go the other. A fat little ledger is strapped under her arm."]]
CHECK ok   FR04 while there is news the question stands there, with two at least [2, 2]
CHECK FAIL FR04 whoever has a matter of their own can be asked as soon as he has put it off ["Marta Quillfeather", "scene:row:later", false, ["past_slate", ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"], ["It\'s still no coppers. The slate says what it said."]], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"]]
```

To come: gt4_whose_past (my own probe, on Z tip ca4d09f9)
