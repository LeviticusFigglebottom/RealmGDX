# Result 1223_070226_perf-music (partial, 07:14 UTC, by GT5; 1 of 7)
- branch: claude/prod-perf-clocks-wip @ f1b25bd0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_muted_music | PASS | 1 | 0.2 | 0 | 0 |

Still to come: test_valley_adaptive_music_backend, test_soundscape_integrated, test_audio_bank, test_audio_buses, test_world_audio_bridge, test_audio_pack_146

## Notes
- Run on the commit asked for, f1b25bd0; the branch has a later one, 49755a11, marked "WIP, never to be merged" (clocks), not run.
