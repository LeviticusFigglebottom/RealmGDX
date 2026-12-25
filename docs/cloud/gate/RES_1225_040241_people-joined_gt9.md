# Result 1225_040241_people-joined_gt9 (complete, by GT9)
- branch: claude/prod-people-places @ 6c50e647; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 04:04 UTC: test_we_places, test_hamlet_people_names, test_data_packs.** GT6 named the other five at the same minute; they are GT6's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_places | 6c50e647 | pass | 142 | 2.7 | 0 |
| test_hamlet_people_names | 6c50e647 | pass | 36 | 2.6 | 0 |
| test_data_packs | 6c50e647 | **FAIL** rc=1 | 112 | 3.0 | 0 |

**test_data_packs** @ 6c50e647 (rc=1, 112 s)
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='f99a4584'
```
