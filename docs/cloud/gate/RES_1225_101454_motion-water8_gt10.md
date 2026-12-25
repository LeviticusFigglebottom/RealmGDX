# Result 1225_101454_motion-water8_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-motion-water @ c2766f79; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 10:17 UTC: test_every_script_loads, test_character_creator, test_hero_voice_place.** What is not named here is free.
**Also taken, 10:19 UTC: test_n_water_e2e, as the second of the three machines; it failed in DROWN on this one (0534d195, RES_1225_075902_motion-drown_gt10.md). A third is still wanted.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c2766f79 | pass | 112 | 3.0 | 0 |
| test_character_creator | c2766f79 | pass | 136 | 5.4 | 0 |
| test_hero_voice_place | c2766f79 | pass | 34 | 3.1 | 0 |

