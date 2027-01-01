# RES 0101_022201_t-player2-lives-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:59 UTC. claude/cloud-t-as-player-p4 eb1142ca4. **Taken by GT7, 02:24 UTC: test_life_family_home, test_life_law, test_w_ledger_law, test_life_skills, test_life_factions, test_fix_crime, test_fix_forge, test_fix_lessons.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 6 suites.

**test_life_skills SK10 is the forecourt again, not the save:** every saved value comes back as it was; red is only "moved", the next morning's shift. To get there the test sleeps by E two metres out from the Flagon's door (test_life_skills.gd:316 to 321), where a player's journey offers no bed now, so no morning comes. With REALM_TEST_AS_BEFORE=1 it is green. Of my lists the same place to mend: test_n_time_e2e `to_flagon`, test_life_skills SK10; **by a search, not run: test_n_battle_rest_e2e.gd:93, test_sk_grit.gd:233, test_enlist_journey.gd:200, test_n_weave_e2e.gd:398 and test_n_rv_words_e2e.gd:336 stand there too** (the last two are green on your commits all the same).
**test_life_factions F5n** (1 night, prompt 'Ask for a bed for the night'): the nights between are rooms at the Flagon, counted by the old prompt; T's 7250ded84 has every suite ask at the bar, and GT8 plays it there (0101_032501).

## Red
- `test_life_skills` rc 1, 209 s, 0 SCRIPT ERROR, peak 5168 MB, 1 beside at start
    - FAIL SK10 quick load puts back skills, smithing, purse and lessons as saved; no toasts from the load; the felt numbers are back  [moved=false bound_back=true toasts_after_load=[] saved={ "blade_xp": 1170, "short_xp": 27, "craft": 41.5, "coin": 96, "taken": 1, "spent": 60 } back={ "blade_xp": 1170, "short_xp": 27, "craft": 41.5, "coin": 96, "taken": 1, "spent": 60 }]
- `test_life_factions` rc 1, 1358 s, 0 SCRIPT ERROR, peak 5611 MB, 1 beside at start
    - FAIL F5n the nights between were rooms at the Flagon: its door's prompt names the rest and E takes it  [1 night(s), prompt '[@interact] Ask for a bed for the night']

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_life_family_home | eb1142ca4 | pass | 312 | 5.2 | yes |
| test_life_law | eb1142ca4 | pass | 479 | 5.3 | yes |
| test_w_ledger_law | eb1142ca4 | pass | 368 | 5.3 | 0 |
| test_life_skills -- REALM_TEST_AS_BEFORE=1 | eb1142ca4 | pass | 173 | 5.1 | yes |
| test_fix_crime | eb1142ca4 | pass | 269 | 5.0 | yes |
| test_fix_forge | eb1142ca4 | pass | 143 | 5.0 | 0 |
| test_fix_lessons | eb1142ca4 | pass | 205 | 5.2 | 0 |
