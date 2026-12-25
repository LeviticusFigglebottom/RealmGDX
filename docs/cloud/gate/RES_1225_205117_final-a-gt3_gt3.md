# Result 1225_205117_final-a-gt3_gt3 (part, 2 to come, 21:42 UTC, by GT3)
- branch: claude/cloud-z-final @ 86ae59887; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: data_tools, test_closed_in_the_valley.** Whoever takes one of these: name it in your RES file, and it leaves this list.

test_place_worth: the "SCRIPT ERROR 1" is only the wording of its row WO7, 0 real ones. test_country_settings, test_quit_while_loading and test_closed_in_the_valley are GT8's.
test_closed_in_the_valley: GT8 has one red row (CV3, the plant) and runs the base 2671836802; GT3 repeats it here on 86ae5988 with little beside it.

data_tools: gate "audio_audit tests" is red in the full run only because this fresh box had no scipy (ModuleNotFoundError at import). With scipy installed the same gate on the same tree: 25 passed. Not the game's.

4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_country_kept, test_place_worth

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_kept | PASS | 723 | 4.7 | 0 |
| test_every_script_loads | PASS | 169 | 3.1 | 1 |
| test_place_worth | PASS | 246 | 4.5 | 1 |
| test_wide_bodies | PASS | 622 | 3.5 | 2 |
