# Result 0101_061437_people-FR04-please-print-the-row-whole_gt4 (final)
- branch: claude/prod-people-p4-join; run on 18e1775b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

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
