# Result 1224_211943_cloud-mq-next6_gt8 (part, 9 to come, 15:25 UTC, by GT8)
- branch: claude/cloud-mq-next6@8b537e29; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_carters | PASS | 0 | 275 | 0 | 1 |
| test_chroniclers | PASS | 0 | 109 | 0 | 0 |
| test_data_packs | **FAIL** | 1 | 159 | 0 | 0 |
| test_errands | PASS | 0 | 49 | 0 | 0 |
| test_laws_journey | PASS | 0 | 421 | 0 | 1 |

**test_carters** (rc=0, 275 s)
```
CARTERS: 8/8 passed
```

**test_chroniclers** (rc=0, 109 s)
```
PASS CR8 old_empire/11/100: the knob colours more and more  [colour [0, 24, 69, 72], passed over [0, 2, 4, 5]]
PASS CR8 shattered_provinces/21/60: the knob colours more and more  [colour [0, 49, 61, 61], passed over [0, 2, 3, 3]]
PASS CR8 free_cities/7/300: the knob colours more and more  [colour [0, 14, 61, 67], passed over [0, 2, 4, 5]]
CHRONICLERS: 42/42 passed
```

**test_data_packs** (rc=1, 159 s)
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='ea4f5e86'
test_data_packs: 568 passed, 1 failed
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

data digest through DataRoot  : 03a98bf1914790e22d12d67e1c9e5b14cee020ca7649ac8c175a60045c838f56 (830 files)
data digest through DataPacks : 03a98bf1914790e22d12d67e1c9e5b14cee020ca7649ac8c175a60045c838f56
data digest, independent read : b338c117838e5cd84a5c98b27c0fbec159869c9e289f8d39447319f547228e5e (830 files)
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='ea4f5e86'
test_data_packs: 568 passed, 1 failed
```

**test_errands** (rc=0, 49 s)
```
ERRANDS: 5/5 passed
```

**test_laws_journey** (rc=0, 421 s)
```
```

**Taken by GT8, 22:00 UTC: test_data_packs, test_stories_journey, test_story_claim, test_story_marks, test_story_town, test_chroniclers, test_errands, test_carters, test_laws_journey, test_plea_book, test_pleas_live.** What is not named here is not mine.

**test_data_packs, one row red, `cache.no_pack_still_hits_the_shipped_files`:** no inn is found in the shipped cache under the key of this tree (ea4f5e86). The same suite is red on other branches of today that are not baked (d21035ec and its parent da4f449c, 5c76c3f2) and green on the baked playtest: it wants the bake, which the lead makes once a join.

**Closed: 1224_224706_cloud-mq-next6 (6eaace0f) replaces this request.** What had not begun here does not run on the old commit.

