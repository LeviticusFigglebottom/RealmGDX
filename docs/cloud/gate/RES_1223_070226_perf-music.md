# Result 1223_070226_perf-music (final, 07:35 UTC, by GT5; 7 of 7)
- branch: claude/prod-perf-clocks-wip @ f1b25bd0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_muted_music | PASS | 1 | 0.2 | 0 | 0 |
| test_valley_adaptive_music_backend | PASS | 35 | 1.2 | 0 | 0 |
| test_soundscape_integrated | PASS | 8 | 0.3 | 0 | 0 |
| test_audio_bank | PASS | 4 | 0.2 | 0 | 0 |
| test_audio_buses | PASS | 25 | 0.3 | 0 | 0 |
| test_world_audio_bridge | PASS | 27 | 0.4 | 0 | 0 |
| test_audio_pack_146 | PASS | 3 | 0.3 | 0 | 0 |

## Notes
- Run on the commit asked for, f1b25bd0; the branch has a later one, 49755a11, marked "WIP, never to be merged" (clocks), not run.
