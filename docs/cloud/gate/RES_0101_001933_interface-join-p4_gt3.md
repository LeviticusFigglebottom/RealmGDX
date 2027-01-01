# Result 0101_001933_interface-join-p4_gt3 (part, 1 to come, 00:39 UTC, by GT3)
- branch: claude/cloud-z-p4 @ 5e70e959e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_place_page.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_map_country on 5e70e959e: 70 rows green, three red, none of them new to the join's own work:**

- `CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]` and `CHECK FAIL CM16: on the smallest frame 16 moved; ...`: the same two rows with the same town and the same 16 names as on cf3875d6c and 56c21c6b9 (RES_1231_233713_interface-build4-p4_gt9). So they came in with the interface work that Z took, and are not cured here.
- `CHECK FAIL CM13: the town is told in words, with the quest that leads there`: the row looks for "Your quest leads here: Down the Meadow Road." and the page says, rightly, "Your quest leads here: A Bed for the Night." The first guided line has a new name since QUESTS' work joined. The row is out of date, the page is right.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_life_house_inside, test_map_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_house_inside | PASS | 6 | 5.1 | 2 |
| test_map_country | **red** | 325 | 5.1 | 2 |

test_map_country:
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times 
CHECK FAIL CM13: the town is told in words, with the quest that leads there Where you stand Belorgard. 20 paces north-west of The Smithy. Your quest A Bed for the Night 40 paces north-west of you. Get a bed for the night at the Sunken Flagon. You can see for 60 paces from here. You have seen little of the country yet. Mark this spot Belorgard A quiet town. Your quest leads here: A Bed for the Nigh
TEST map_country FAIL (73 checks, 3 failed)
```
