# Result 1230_183800_preview-first_gt11 (part, 2 to come, 19:05 UTC, by GT11)
- branch: claude/cloud-db-preview @ f777cb9e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 18:42 UTC: test_sk_people_harm, test_quick_save_behind_play** (given back by GT5 at 18:37).

**test_quick_save_behind_play: GREEN on f777cb9e** (462 s, 8.8 GB, alone).
**test_sk_people_harm: red once in PH2, the javelin; in the repeat the same row is green** (it wounds him by 27.2 and is an Assault). In the first run nothing at all was heard of a blow ("heard": [], he goes on with his day): the thrown javelin missed its man. All other rows were green in both. So the rule stands on this build; what is chance is whether the test's one throw hits. It also runs on claude/cloud-z-b11 e961322b, as asked.

Still to come: test_sk_people_harm (on cloud-z-b11 e961322b), test_sk_people_harm_again

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_sk_people_harm | f777cb9e | **FAIL** rc=1 | 179 | 4.8 | 0 | 1 | 0 |
| test_quick_save_behind_play | f777cb9e | pass | 462 | 8.8 | 0 | 1 | 0 |

**test_sk_people_harm** @ f777cb9e (rc=1, 179 s)
```
FAIL PH2 javelin wounds them, and it is an Assault  [{ "heard": [], "burning": false, "law": "", "state": "his day", "said": [], "hp": -1.0 }]
```
