# Result 1231_233507_quests-ss_gt3 (part, 1 to come, 00:04 UTC, by GT3)
- branch: claude/prod-quests-p4 @ f39758779; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_to_the_crag.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_hurt_on_the_way: 16 of 18; the hurt man, Maud and the mare are all green. The two reds are places without room to get off, and few:**

- `[FAIL] RR1 from sixteen sides there is room to get off wherever the word can come -- [[[225, "oooxoooooooooo"]], { "under or over her": 8, "not walkable": 2 }]`: one place of 224, at 225 degrees from the wagon, 39 m from it. All ten spots tried round the mare there are refused, eight for height, two for ground.
- `[FAIL] RR2 nor on the hillside by the stable's straight way, seven paces by seven -- [2, []]`: 2 places of 49 round (-18.2, 119.7). The list of refusals printed is that of the last place tried, a good one, so it is empty; it does not say which two fail.

**test_orientation_live: its one SCRIPT ERROR (valley_fireside.gd:80, `get_script_constant_map` on null) is no fault in play, but it hollows out a green row.** `OrientationLine._keeper()` loads howe_keeper.gd, which is on the dungeons branch and not on this one, and gives null here. The OL11 row "Wilkin has one face ... and it is not the buyer's" asks `_person("howe_berend")` directly; the error makes the answer null, "not equal" is then always true, and the row is green without having compared the buyer. It counts only on a tree that holds both branches (the quests-dungeons trial); or the row may ask `_keeper() != null` first.


1 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hurt_on_the_way | **red** | 140 | 4.4 | 2 |
| test_orientation_live | PASS | 310 | 4.8 | 2 |

test_hurt_on_the_way:
```
  [FAIL] RR1 from sixteen sides there is room to get off wherever the word can come -- [[[225, "oooxoooooooooo"]], { "under or over her": 8, "not walkable": 2 }]
  [FAIL] RR2 nor on the hillside by the stable's straight way, seven paces by seven -- [2, []]
```

test_orientation_live:
```
SCRIPT ERROR: Cannot call method 'get_script_constant_map' on a null value.
```
