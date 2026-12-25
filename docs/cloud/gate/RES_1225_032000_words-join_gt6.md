# Result 1225_032000_words-join_gt6 (part, 4 to come, by GT6)
- branch: claude/cloud-t-join @ 01b56312; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_config_menu_offer, test_data_packs, test_text_fit_largest, test_lands_asked, test_owned_places, 03:24 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_data_packs | 01b56312 | **FAIL** rc=1 | 141 | 3.2 | 0 |

**test_data_packs** @ 01b56312 (rc=1, 141 s)
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='0ad191ea'
```
