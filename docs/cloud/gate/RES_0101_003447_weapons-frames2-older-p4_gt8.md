# Result 0101_003447_weapons-frames2-older-p4_gt8 (FINAL, 01:34 UTC, by GT8)
- branch: claude/prod-weapons-older-frames@f48bb415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_gear_long_frames | **FAIL** | 1 | 187 | 0 | 0 |

**probe_gear_long_frames** (rc=1, 187 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] LONG runs, hidden for his own eyes, frames of 16 ms, shield_back :: at most 4.5 cm (4.5 behind), mean 0.9 of 113; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 16 ms, arms_hip :: at most 4.5 cm (4.5 behind), mean 0.9 of 226; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 16 ms, stow_hip :: at most 4.5 cm (4.5 behind), mean 0.9 of 113; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 16 ms, arms_hip_r :: at most 4.5 cm (4.5 behind), mean 0.9 of 339; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, shown again, frames of 16 ms, shield_back :: at most 4.5 cm (4.2 behind), mean 1.0 of 114; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, shown again, frames of 16 ms, arms_hip :: at most 4.5 cm (4.2 behind), mean 1.0 of 228; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, shown again, frames of 16 ms, stow_hip :: at most 4.5 cm (4.2 behind), mean 1.0 of 114; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, shown again, frames of 16 ms, arms_hip_r :: at most 4.5 cm (4.2 behind), mean 1.0 of 342; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 60 ms, shield_back :: at most 3.2 cm (-1.7 behind), mean 0.7 of 32; his body is not in the list, 2.1 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 60 ms, arms_hip :: at most 3.2 cm (-1.7 behind), mean 0.7 of 64; his body is not in the list, 2.1 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 60 ms, stow_hip :: at most 3.2 cm (-1.7 behind), mean 0.7 of 32; his body is not in the list, 2.1 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 60 ms, arms_hip_r :: at most 3.2 cm (-1.7 behind), mean 0.7 of 96; his body is not in the list, 2.1 m/s
  [FAIL] LONG runs, shown again, frames of 60 ms, shield_back :: at most 4.7 cm (0.8 behind), mean 1.9 of 33; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, shown again, frames of 60 ms, arms_hip :: at most 4.7 cm (0.8 behind), mean 1.9 of 66; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, shown again, frames of 60 ms, stow_hip :: at most 4.7 cm (0.8 behind), mean 1.9 of 33; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, shown again, frames of 60 ms, arms_hip_r :: at most 4.7 cm (0.8 behind), mean 1.9 of 99; his body is not in the list, 2.8 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 100 ms, shield_back :: at most 3.2 cm (-3.2 behind), mean 0.7 of 21; his body is not in the list, 2.1 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 100 ms, arms_hip :: at most 3.2 cm (-3.2 behind), mean 0.7 of 42; his body is not in the list, 2.1 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 100 ms, stow_hip :: at most 3.2 cm (-3.2 behind), mean 0.7 of 21; his body is not in the list, 2.1 m/s
  [FAIL] LONG runs, hidden for his own eyes, frames of 100 ms, arms_hip_r :: at most 3.2 cm (-3.2 behind), mean 0.7 of 63; his body is not in the list, 2.1 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 16 ms, shield_back :: at most 8.1 cm (7.4 behind), mean 1.2 of 114; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 16 ms, arms_hip :: at most 8.1 cm (7.4 behind), mean 1.2 of 228; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 16 ms, stow_hip :: at most 8.1 cm (7.4 behind), mean 1.2 of 114; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 16 ms, arms_hip_r :: at most 8.1 cm (7.4 behind), mean 1.2 of 342; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, shown again, frames of 16 ms, shield_back :: at most 8.1 cm (7.9 behind), mean 1.2 of 114; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, shown again, frames of 16 ms, arms_hip :: at most 8.1 cm (7.9 behind), mean 1.2 of 228; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, shown again, frames of 16 ms, stow_hip :: at most 8.1 cm (7.9 behind), mean 1.2 of 114; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, shown again, frames of 16 ms, arms_hip_r :: at most 8.1 cm (7.9 behind), mean 1.2 of 342; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 60 ms, shield_back :: at most 8.0 cm (2.5 behind), mean 2.9 of 33; his body is not in the list, 4.9 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 60 ms, arms_hip :: at most 8.0 cm (2.5 behind), mean 2.9 of 66; his body is not in the list, 4.9 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 60 ms, stow_hip :: at most 8.0 cm (2.5 behind), mean 2.9 of 33; his body is not in the list, 4.9 m/s
  [FAIL] LONG sprints, hidden for his own eyes, frames of 60 ms, arms_hip_r :: at most 8.0 cm (2.5 behind), mean 2.9 of 99; his body is not in the list, 4.9 m/s
  [FAIL] LONG sprints, shown again, frames of 60 ms, shield_back :: at most 8.3 cm (7.6 behind), mean 2.4 of 33; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, shown again, frames of 60 ms, arms_hip :: at most 8.3 cm (7.6 behind), mean 2.4 of 66; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, shown again, frames of 60 ms, stow_hip :: at most 8.3 cm (7.6 behind), mean 2.4 of 33; his body is not in the list, 5.0 m/s
  [FAIL] LONG sprints, shown again, frames of 60 ms, arms_hip_r :: at most 8.3 cm (7.6 behind), mean 2.4 of 99; his body is not in the list, 5.0 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 16 ms, shield_back :: at most 10.8 cm (10.7 behind), mean 1.1 of 109; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 16 ms, arms_hip :: at most 10.6 cm (10.5 behind), mean 1.1 of 218; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 16 ms, stow_hip :: at most 10.6 cm (10.5 behind), mean 1.1 of 109; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 16 ms, arms_hip_r :: at most 11.0 cm (10.9 behind), mean 1.1 of 327; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 16 ms, shield_back :: at most 7.8 cm (7.7 behind), mean 1.9 of 112; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 16 ms, arms_hip :: at most 7.7 cm (7.5 behind), mean 1.9 of 224; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 16 ms, stow_hip :: at most 7.6 cm (7.5 behind), mean 1.9 of 112; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 16 ms, arms_hip_r :: at most 8.0 cm (7.8 behind), mean 1.9 of 336; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 60 ms, shield_back :: at most 10.9 cm (10.8 behind), mean 3.8 of 32; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 60 ms, arms_hip :: at most 10.7 cm (10.6 behind), mean 3.7 of 64; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 60 ms, stow_hip :: at most 10.6 cm (10.6 behind), mean 3.7 of 32; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 60 ms, arms_hip_r :: at most 11.0 cm (10.9 behind), mean 3.8 of 96; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 60 ms, shield_back :: at most 10.7 cm (10.6 behind), mean 6.1 of 32; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 60 ms, arms_hip :: at most 10.5 cm (10.4 behind), mean 6.0 of 64; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 60 ms, stow_hip :: at most 10.4 cm (10.4 behind), mean 6.0 of 32; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 60 ms, arms_hip_r :: at most 10.9 cm (10.8 behind), mean 6.2 of 96; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 100 ms, shield_back :: at most 10.0 cm (9.9 behind), mean 6.4 of 21; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 100 ms, arms_hip :: at most 9.9 cm (9.7 behind), mean 6.2 of 42; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 100 ms, stow_hip :: at most 9.8 cm (9.7 behind), mean 6.2 of 21; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, hidden for his own eyes, frames of 100 ms, arms_hip_r :: at most 10.2 cm (10.1 behind), mean 6.5 of 63; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 100 ms, shield_back :: at most 9.1 cm (9.0 behind), mean 6.1 of 21; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 100 ms, arms_hip :: at most 8.9 cm (8.8 behind), mean 5.9 of 42; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 100 ms, stow_hip :: at most 8.8 cm (8.7 behind), mean 5.9 of 21; his body is not in the list, 6.4 m/s
  [FAIL] LONG canters, shown again, frames of 100 ms, arms_hip_r :: at most 9.3 cm (9.2 behind), mean 6.2 of 63; his body is not in the list, 6.4 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 16 ms, shield_back :: at most 17.6 cm (17.5 behind), mean 2.9 of 114; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 16 ms, arms_hip :: at most 17.4 cm (17.3 behind), mean 2.8 of 228; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 16 ms, stow_hip :: at most 17.4 cm (17.3 behind), mean 2.8 of 114; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 16 ms, arms_hip_r :: at most 17.7 cm (17.7 behind), mean 2.9 of 342; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 16 ms, shield_back :: at most 18.0 cm (17.9 behind), mean 3.6 of 114; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 16 ms, arms_hip :: at most 17.8 cm (17.7 behind), mean 3.6 of 228; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 16 ms, stow_hip :: at most 17.8 cm (17.7 behind), mean 3.6 of 114; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 16 ms, arms_hip_r :: at most 18.2 cm (18.1 behind), mean 3.7 of 342; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 60 ms, shield_back :: at most 17.7 cm (17.6 behind), mean 7.1 of 32; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 60 ms, arms_hip :: at most 17.5 cm (17.4 behind), mean 7.0 of 64; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 60 ms, stow_hip :: at most 17.5 cm (17.4 behind), mean 7.0 of 32; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 60 ms, arms_hip_r :: at most 17.8 cm (17.7 behind), mean 7.1 of 96; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 60 ms, shield_back :: at most 18.6 cm (18.5 behind), mean 7.4 of 33; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 60 ms, arms_hip :: at most 18.4 cm (18.3 behind), mean 7.3 of 66; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 60 ms, stow_hip :: at most 18.3 cm (18.3 behind), mean 7.3 of 33; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 60 ms, arms_hip_r :: at most 18.7 cm (18.6 behind), mean 7.4 of 99; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 100 ms, shield_back :: at most 4.8 cm (4.7 behind), mean 3.2 of 21; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 100 ms, arms_hip :: at most 4.7 cm (4.7 behind), mean 3.1 of 42; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 100 ms, stow_hip :: at most 4.7 cm (4.7 behind), mean 3.1 of 21; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, hidden for his own eyes, frames of 100 ms, arms_hip_r :: at most 4.8 cm (4.8 behind), mean 3.2 of 63; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 100 ms, shield_back :: at most 4.8 cm (4.7 behind), mean 3.1 of 21; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 100 ms, arms_hip :: at most 4.7 cm (4.6 behind), mean 3.0 of 42; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 100 ms, stow_hip :: at most 4.7 cm (4.6 behind), mean 3.0 of 21; his body is not in the list, 10.8 m/s
  [FAIL] LONG gallops, shown again, frames of 100 ms, arms_hip_r :: at most 4.8 cm (4.8 behind), mean 3.1 of 63; his body is not in the list, 10.8 m/s
  [FAIL] LONG looked at 212 doings and places, the others within 2 cm
```

**Taken by GT8, 00:40 UTC: probe_gear_long_frames.** What is not named here is free.

**The older code (f48bb415): hidden for his own eyes at the canter, the whole set hangs up to 11 cm behind him** at frames of 16, 60 and 100 ms; every line stands above. On 5b74f67c (1231_235321_weapons-frames-p4) the same probe found nothing over 2 cm in 212 doings and places.

