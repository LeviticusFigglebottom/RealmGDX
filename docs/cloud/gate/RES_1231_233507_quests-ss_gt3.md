# Result 1231_233507_quests-ss_gt3 (part, 1 to come, 00:13 UTC, by GT3)
- branch: claude/prod-quests-p4 @ f39758779; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_to_the_crag.again.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_hurt_on_the_way: 16 of 18; the hurt man, Maud and the mare are all green. The two reds are places without room to get off, and few:**

- `[FAIL] RR1 from sixteen sides there is room to get off wherever the word can come -- [[[225, "oooxoooooooooo"]], { "under or over her": 8, "not walkable": 2 }]`: one place of 224, at 225 degrees from the wagon, 39 m from it. All ten spots tried round the mare there are refused, eight for height, two for ground.
- `[FAIL] RR2 nor on the hillside by the stable's straight way, seven paces by seven -- [2, []]`: 2 places of 49 round (-18.2, 119.7). The list of refusals printed is that of the last place tried, a good one, so it is empty; it does not say which two fail.

**test_orientation_live: its one SCRIPT ERROR (valley_fireside.gd:80, `get_script_constant_map` on null) is no fault in play, but it hollows out a green row.** `OrientationLine._keeper()` loads howe_keeper.gd, which is on the dungeons branch and not on this one, and gives null here. The OL11 row "Wilkin has one face ... and it is not the buyer's" asks `_person("howe_berend")` directly; the error makes the answer null, "not equal" is then always true, and the row is green without having compared the buyer. It counts only on a tree that holds both branches (the quests-dungeons trial); or the row may ask `_keeper() != null` first.

**test_to_the_crag: red in TC3 and at the stop "he has got off" (8 of 10); green on 730889661.** What the numbers say: word 39 m ahead, pace 10.1 m/s, he stands 31 m before the camp, unseen, the aim right; so what fails in TC3 can only be `mo.is_mounted(0)`: **he is already off his horse** when the row asks (he stands at (-19.5, 120.1), the horse at (-18.2, 119.7)). The test's next E then puts him back in the saddle, and "he has got off" waits in vain (its prompt: "[@interact] Dismount"). On 730889661 that hillside refused the dismount; on f39758779 it is allowed (`_even_slope`). **Second look (00:15 UTC): it is not the same every time.** A copy of the test (not pushed; prints, and two seconds more of waiting after the E) on the same commit: 10 of 10, TC3 and TC6 green. There the E comes at 8.5 m/s with the prompt "Rein in at the bandit camp", is taken as rein_in, and she stands within half a second, her rider in the saddle with the prompt "Dismount". She stands at the same place in both runs, so in the red run she was reined in too and he got off afterwards without the test asking for it: one key press that is taken twice would look like this (first "Rein in", then, once she stands, "Dismount"); before this commit the hillside refused the second one. That is a guess. The unchanged test runs once more now.


2 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_to_the_crag

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_crag | PASS | 326 | 5.3 | 2 |
| test_hurt_on_the_way | **red** | 140 | 4.4 | 2 |
| test_orientation_live | PASS | 310 | 4.8 | 2 |
| test_to_the_crag | **red** | 306 | 5.3 | 1 |

test_hurt_on_the_way:
```
  [FAIL] RR1 from sixteen sides there is room to get off wherever the word can come -- [[[225, "oooxoooooooooo"]], { "under or over her": 8, "not walkable": 2 }]
  [FAIL] RR2 nor on the hillside by the stable's straight way, seven paces by seven -- [2, []]
```

test_orientation_live:
```
SCRIPT ERROR: Cannot call method 'get_script_constant_map' on a null value.
```

test_to_the_crag:
```
FAIL TC3 the words to rein in come in time, and nobody has seen him -- [(15.44554, 3.071354, 41.9969), (-19.48887, 4.07706, 120.0865), (-44.48744, 20.50531, 178.0052), 39.2149429321289, 10.1488937926761, 31.3854598999023, false, "Find Wilkin\'s wagon at the Watchtower Crag.", { "keys": 18, "step": 2, "tp": 0, "code": 0 }]
FAIL STOP the driver waits for: he has got off -- ["Find Wilkin\'s wagon at the Watchtower Crag.", "", "[@interact] Dismount", (-18.19396, 5.300898, 119.703), "crag"]
```
