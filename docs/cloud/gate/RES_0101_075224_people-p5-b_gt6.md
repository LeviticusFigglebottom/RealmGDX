# Result 0101_075224_people-p5-b_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p5 @ a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_first_evening_keys, test_evening_by_mouse, test_first_evening_hall, test_orientation_live, 07:54 UTC. **What is not named here is free.**

**test_orientation_live on a5ad306e: RED, 11 rows, NEW (green on a3292b54). It comes from your new rule of the scene put by, and the test does not know it yet.**
The test first opens Marta's talk and leaves it by Escape (OL10, green). Since a5ad306e a goodbye puts her scene by (`put_by`, wilkin_marta.json), so at the next talk her usual page opens, with `scene:keep:wilkin_marta` as its first row. The test looks for the rows of the scene itself ("who"), does not find them, Wilkin's line never gets its yes, and OL2, OL3, OL5, OL6 and OL8 fall after it. Nothing says so far that the line itself is broken.
To see that, a copy of the test which takes the kept row up again runs here next (row "takes_the_kept_row").

**The copy is GREEN, all rows: the line itself is whole on a5ad306e, only the test wants mending.** With one step added, that he picks the kept row (`scene:keep:wilkin_...`) when he comes back to somebody he left by Escape, Wilkin's line runs from Marta's word to the fire as before. What the player has now: who leaves Marta's first scene with Escape finds her usual page, with the scene as its first row, and must press that row; the line does not go on by itself.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | a5ad306e | pass | 275 | 6.8 | 0 |
| test_evening_by_mouse | a5ad306e | pass | 337 | 5.8 | 0 |
| test_first_evening_hall | a5ad306e | pass | 341 | 5.8 | 0 |
| test_orientation_live | a5ad306e | **FAIL** rc=1 | 253 | 5.3 | 0 |
| test_orientation_live_gt6copy (takes_the_kept_row) | a5ad306e | pass | 235 | 5.3 | 0 |

**test_orientation_live** @ a5ad306e (rc=1, 253 s)
```
  [FAIL] OL1 Marta's own scene, and he will go -- [{ "first": ["scene:keep:wilkin_marta", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "flagon:room", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "rumours:map", "rumours:tales", "rumours:other_side", "teach:charm", "farewell"], "missing": "who of [\"scene:keep:wilkin_marta\", \"topic:rumours\", \"matters:claim\", \"topic:people\", \"topic:self\", \"topic:smalltalk\", \"weather:ask\", \"topic:ruler\", \"top
  [FAIL] OL1 after his promise she has a bed for him and a goodbye, and no small talk -- ["scene:keep:wilkin_marta", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "flagon:room", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "rumours:map", "rumours:tales", "rumours:other_side", "teach:charm", "farewell"]
  [FAIL] OL2 both questions stand there and are answered -- [false, false]
  [FAIL] OL2 in the Flagon he speaks of the crag, and the axe waits for the yard -- [false, true, ["scene:keep:wilkin_course", "scene:keep:aldric_bout", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:reasons", "hook:ask", "hook:accept", "hook:later", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "teach:leadership", "farewell"]]
  [FAIL] OL2 Ser Aldric has told him of the crag -- { "spoke": 1 }
  [FAIL] OL2 the row about the axe stays with him -- [{ "id": "scene:keep:wilkin_course", "label": "Will you teach me properly?" }, { "id": "scene:keep:aldric_bout", "label": "Will you cross swords with me?" }]
  [FAIL] OL10 Escape at maud_harrow settles nothing -- [true, "", "ask", {  }, {  }]
  [FAIL] OL3 Bramble is lent -- [{ "first": ["maud:horse", "maud:road", "maud:family", "maud:tack", "maud:earn", "maud:heard", "maud:trade", "maud:breeds", "maud:rails", "teach:riding", "farewell"], "missing": "both of [\"maud:horse\", \"maud:road\", \"maud:family\", \"maud:tack\", \"maud:earn\", \"maud:heard\", \"maud:trade\", \"maud:breeds\", \"maud:rails\", \"teach:riding\", \"farewell\"]", "scene": "", "last": ["maud:horse", "maud:road", "maud:family", "maud:tack", "maud:earn", "maud:heard", "maud:trade", "maud:breeds", "maud:rails", "teach:riding", "farewell"] }, { "owned": false, "horse_
  [FAIL] OL5 he waits while the way is not clear, and then he runs (his door) -- [{ "first": ["scene:row:wagon", "scene:row:oil", "scene:row:down", "scene:row:not_yet", "farewell"], "missing": "marta of [\"scene:row:wagon\", \"scene:row:oil\", \"scene:row:down\", \"scene:row:not_yet\", \"farewell\"]", "scene": "wilkin_shut_in", "last": ["scene:row:wagon", "scene:row:oil", "scene:row:down", "scene:row:not_yet", "farewell"] }, true, { "first": ["scene:row:wagon", "scene:row:oil", "scene:row:down", "scene:row:run", "farewell"], "missing": "", "scene": "wilkin_shut_in", "last": ["farewell"] }, { "
  [FAIL] OL6 home: 100 coppers, the bed for nothing, Bramble is his, the entry is closed -- [{ "first": ["scene:row:buyer_plain", "scene:row:boy", "scene:row:glad", "farewell"], "missing": "", "scene": "wilkin_home_marta", "last": ["farewell"] }, 100, { "owned": false, "horse_id": "bramble", "name": "Bramble", "state": "none", "pos": (14.06547, 3.0, 41.5314), "stamina": 100.0 }, "completed"]
  [FAIL] OL8 nothing is said twice, and no name is left open (14 sentences) -- { "Twice in one day.": 1, "I\'ll save you asking. Big as it is, the Empire of Caeliabrook has never sent us a mason. The bridge we mended ourselves.": 1, "Harrow\'s Stable. You\'ll want something, or you\'d not have come this far down the road.": 1, "Is that you? Say it\'s you.": 2, "You got him? The one outside? I\'ve been listening to him breathe.": 1, "Then I\'m running.": 1, "Sit down, will you.": 1, "Thin. He won\'t have the lamp put out. I\'ve let him.": 1, "So am I. I\'ll say it once, so listen. Thank you.": 
TEST orientation_live FAIL (11)
```

test_orientation_live_gt6copy (takes_the_kept_row) @ a5ad306e, lines asked for:
```
  TAKEN UP AGAIN marta_quillfeather :: { "id": "scene:keep:wilkin_marta", "label": "You took me for somebody." }
```
