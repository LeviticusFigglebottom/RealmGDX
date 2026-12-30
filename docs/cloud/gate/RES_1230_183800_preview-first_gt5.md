# Result 1230_183800_preview-first_gt5 (final, 19:02 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-30 18:35 UTC
- **test_first_evening_keys on f777cb9e, final: two runs, one red row in each, not the same one, and both rows known from older builds. Every row of the suite was green in at least one of the two.**
  - Run 1, 14 of 15: FE3 'one place for the lens in each conversation' [1, 0, 0]. Green in run 2 and on e961322be0. GT10 had it once in thirteen runs on 0bf6d04134; nobody has chased it.
  - Run 2, 8 of 9 (the suite stops there): FE5 'he strikes a man dead by the mouse'. Green in run 1, red on e961322be0. GT10 traced it to the test, which looks straight ahead over a fallen man (RES_1230_idle_z-r29-reds_gt10).
  - Run 2 was not quite alone: test_fall ran beside it, on four cores.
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
