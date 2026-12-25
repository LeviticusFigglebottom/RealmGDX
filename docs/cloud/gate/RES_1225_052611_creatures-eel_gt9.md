# Result 1225_052611_creatures-eel_gt9 (complete, by GT9)
- branch: claude/prod-creatures-eel @ a59ff9ec; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 05:28 UTC: test_player_words.** What is not named here is free.

**test_player_words, one row red, PW1: the eel's thin page is mended, three others stand.** 929 entries, 0 words, 3 thin: biome:olive_terraces, biome:laurel_forest and biome:cactus_scrub have nothing under "What lives there". bestiary:storm_eel, the one thin page seen before (1 of 926), is no longer among them. The base was not run, so I cannot say whether the three come with this branch or with the tree it stands on.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_player_words | a59ff9ec | **FAIL** rc=1 | 179 | 4.1 | 0 |

**test_player_words** @ a59ff9ec (rc=1, 179 s)
```
  [FAIL] [PW1] every page of the codex in plain words -- 929 entries, 12 about the program left out, 0 words, 3 thin
```
