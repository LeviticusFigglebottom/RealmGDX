# Result 1224_210459_cloud-y-bodies-country_gt10 (part, 4 to come, by GT10)
- branch: claude/cloud-y-bodies-country @ 61661e52; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 21:06 UTC: test_place_bodies_stand part 3 and part 4, test_places_apart (Y_SEEDS=1,5,11), test_wild_places_data, test_sk_bodies, test_ct_bodies.** What is not named here is not mine.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_places_data | 61661e52 | pass | 40 | 2.6 | 0 |
| test_places_apart | 61661e52 | **FAIL** rc=1 | 213 | 2.7 | 0 |

**test_places_apart** @ 61661e52 (rc=1, 213 s)
```
FAIL PA3 no set piece of nature's stands on one of them (untold, 4 would)  [["seed 5 wc:necromancer_tower:625_-35 under nature\'s shrine"]]
```
