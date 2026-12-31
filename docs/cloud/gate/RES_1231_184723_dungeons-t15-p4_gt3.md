# Result 1231_184723_dungeons-t15-p4_gt3 (FINAL, 18:57 UTC, by GT3)
- branch: claude/prod-dungeons-trial15-p4 @ ef5785fb7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**28 of 28 rows pass, but 5 SCRIPT ERRORs: "Ask Marta at the Flagon" can never be offered.** `HoweKeeper.marta_lives` (howe_keeper.gd:167, the same on t17 2ade24e63) casts the person store's `persons` to an Array; it is a Dictionary by id everywhere else (person_store.gd, people_ties.gd, dialogue_context.gd). Each time a talk asks for the fact `marta_lives` it breaks off there and counts as false, so the answer `marta` of howe_berend_rest.json does not appear. No row sees it: HK4 calls `talk_act("ask_marta")` straight away, past the talk.

By reading, not tried: the last line of it as `return pid > 0 and store is Object and ((store as Object).get(&"persons") as Dictionary).has(pid) and int(((store as Object).get(&"persons") as Dictionary)[pid].flags) & ...P_ALIVE != 0`; and a row that asks for the answer in the talk itself with her alive, and again with her dead.

**Every line, whole, of the runs that have ended:**

test_howe_keeper
```
  [PASS] HK1 he stands in the room of the horses, by its wall, 2.5 m from the nearest door -- L0R06 { &"at": (353, 40, 540), &"wall": (353, 40, 524), &"into": (0, 0, 1) }
  [PASS] HK2 beside him the key reads what is scratched into the wall -- { &"kind": "k", &"id": "k|wall", &"pos": (8188.744, 2.51875, 523.9062) }
  [PASS] HK2 planted: from four metres off it does not
  [PASS] HK2 it is the king's own name, and whoever has read it knows him -- One name, over and over, in three different hands: Hrodgar.
  [PASS] HK3 while the king is up his first talk is due, and no other
  [PASS] HK1 and on the floor below nobody of him stands
  [PASS] HP1 planted: another place has no keeper
  [PASS] HK6 nobody has met him: the howe is as it is -- 1/L1R03/barrow_wight
  [PASS] HK4 he owns to the oil, and that is known from then on
  [PASS] HK3 laid to rest: the first talk gives way to the last -- ["howe_berend"]
  [PASS] HK4 a season's oil is his to pay, and the light stands again -- 284 of 320
  [PASS] HK4 and it is not paid twice
  [PASS] HK4 when the season's oil is burnt he asks again -- { "oil": ["About the oil for the howe.", "howe_berend_rest"] }
  [PASS] HK8 a lantern hangs before its mouth while the oil is paid, and none when it is burnt -- [true, false]
  [PASS] HK4 what Marta buys goes on by itself
  [PASS] HK3 cut down: that talk is due
  [PASS] HK5 the same day he is still there
  [PASS] HK5 days later he is at the Flagon, and the name is still on the wall
  [PASS] HK7 all his talks ask or do, he answers -- []
  [PASS] HK7 his name is in none of 18 lists of names -- []
  [PASS] HK9 TalkScenes finds no fault in his files -- []
  [PASS] HK9 he speaks first, and with those words -- { "scene": "howe_berend", "call": "Was that you?", "how": "calls_then_opens", "within_m": 6.0, "opens_m": 2.5 }
  [PASS] HK9 every row of the first talk is answered -- Was that you? I saw the light come in under the door. All four, and in the right order. Who taught you that? Berend. I light the lamps. My father did it, and his mother before him. There's nobody after me. Because he lies still in it. Put it out and he sits up. The other night he put it out himself. When he puts out the four in his hall, light them again, the smallest first. He can't bear it. You 
  [PASS] HK9 and the king's name is learnt from him
  [PASS] HK9 how to stop him can be asked again
  [PASS] HK9 with the king cut down he says that it is done -- { "npc": -5, "player": 1, "speaker": "Berend", "lines": [{ "who": -5, "text": "Then that\'s done.", "kind": "scene" }, { "who": -5, "text": "I don\'t know what people do in the evening.", "kind": "scene" }], "menu": [{ "id": "scene:row:fire", "label": "There\'s a fire at the Flagon. They sit by it."
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
  [PASS] HK9 with the king at rest he asks for the oil -- { "npc": -5, "player": 1, "speaker": "Berend", "lines": [{ "who": -5, "text": "Six barrels a winter, honestly bought. I\'ve four coppers. Who buys the oil now?", "kind": "scene" }], "menu": [{ "id": "scene:row:i_will", "label": "I will. (36 coppers for this season)" }, { "id": "scene:row:nobody", "label": "Nobody will." }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "",
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
  [PASS] HK9 nobody pays: he makes it last, and can be asked about it later -- { "npc": -5, "player": 1, "speaker": "Berend", "lines": [{ "who": -5, "text": "Then I\'ll make it last.", "kind": "scene" }], "menu": [], "closed": false, "outcome": "", "scene_over": true }
SUMMARY: 28/28 PASS, 0 FAIL
```

1 pass, 0 not; SCRIPT ERROR lines 5; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_howe_keeper | PASS | 108 | 4.1 | 1 |

test_howe_keeper:
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
SUMMARY: 28/28 PASS, 0 FAIL
```
