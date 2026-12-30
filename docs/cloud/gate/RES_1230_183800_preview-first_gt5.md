# Result 1230_183800_preview-first_gt5 (final, 19:02 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-30 18:35 UTC
- **test_first_evening_keys: 14 of 15, one RED row, and it is seen before: FE3 'one place for the lens in each conversation' [1, 0, 0]** (the camera was set a second time in the first talk, Odile's or whoever was first; the talks themselves open and are read). GT10 had the very same row once in thirteen runs on PEOPLE's 0bf6d04134 (RES_1230_idle_z-r29-reds_gt10), so it comes by chance and is older than this build. Once more alone, and on e961322be0, are on their way.
- branch: claude/cloud-db-preview @ f777cb9e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_first_evening_keys | **red** (exit 1) | 367 | 6.1 | 0 | 0 |
| test_first_evening_keys_on_e961322b | **red** (exit 1) | 336 | 6.3 | 0 | 0 |
| test_first_evening_keys_again | **red** (exit 1) | 365 | 6.0 | 0 | 0 |





### test_first_evening_keys: failing lines
```
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
```

### test_first_evening_keys_on_e961322b: failing lines
```
FAIL FE5 he strikes a man dead by the mouse -- { "swings": 100, "deeds": ["Assault x7", "Defeat x3", "Assault x6", "Defeat x1"] }
```

### test_first_evening_keys_again: failing lines
```
FAIL FE5 he strikes a man dead by the mouse -- { "swings": 100, "deeds": ["Assault x7", "Defeat x3", "Assault x6", "Assault x6", "Assault x7", "Defeat x1"] }
```

## Notes
- test_sk_people_harm and test_quick_save_behind_play: given back at 18:37 UTC, one runner one suite. FREE. **test_new_journey_entry: there is no suite of that name on f777cb9e.**
- On e961322be0: FE3 is green there in this one run; red is another row, FE5 'he strikes a man dead by the mouse' (100 swings over a fallen man), after which the suite stops at 8 of 9. That is the one GT10 has traced to the test, comes and goes, older too (RES_1230_idle_z-r29-reds_gt10). On f777cb9e FE5 was green. So neither red row speaks against this build; the run alone is next.
