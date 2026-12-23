# Result idle_trial-s4b_731db32f (part, 00:39 UTC)
- branch: claude/trial-s4b @ 731db32f (idle run of GT4: core and data_tools); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores
- **64 pass, 0 red, 148 to come** of 212; SCRIPT ERROR lines: 0
- leaks at exit: test_door_parking: WARNING: 632 ObjectDB instances were leaked at exit (run with `--verbose` for details).; test_directive_desk_live: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; test_ai_round_three: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; test_grounded_props: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; test_bout_and_guard: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; test_drop_words: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).

- Known before: test_ai_round_three (timing), test_hamlet_resident_lod (ratio, passes alone), test_overhaul_p4_valley_world P4-06 (floor of 8000 trees), test_valley_site_dungeon_mount SM14 and test_valley_mounts PERF (load).
