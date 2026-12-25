# Result 1225_032000_words-join_gt6 (complete, by GT6)
- branch: claude/cloud-t-join @ 01b56312; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 7

taken by GT6: suites test_config_menu_offer, test_data_packs, test_text_fit_largest, test_lands_asked, test_owned_places, 03:24 UTC. **What is not named here is free.**

**test_data_packs, 572 of 573; the one red is a missing bake, no fault seen in the words.** `cache.no_pack_still_hits_the_shipped_files` finds no shipped file for the inn under this tree's key (0ad191ea). The last bake in this tree is ec723966 (24 December); the candidate's newer one, c41e50f6, is not in it. The same row was red on other unbaked trees yesterday. By reading, not by a trial bake: only the lead bakes.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_config_menu_offer | 01b56312 | pass | 58 | 3.1 | 0 |
| test_data_packs | 01b56312 | **FAIL** rc=1 | 141 | 3.2 | 0 |
| test_text_fit_largest | 01b56312 | pass | 102 | 3.1 | 0 |
| test_lands_asked | 01b56312 | pass | 46 | 3.1 | 0 |
| test_owned_places | 01b56312 | pass | 422 | 4.8 | 0 |

**test_data_packs** @ 01b56312 (rc=1, 141 s)
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='0ad191ea'
```
