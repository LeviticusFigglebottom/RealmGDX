# Result 1222_184849_dungeons (voice ahead)
- branch: claude/prod-voice-ahead @ cdecf02b691d3eeaa5379b8fdfe92212f7e7a270; Godot 4.8-beta5 Linux headless (no GPU, dummy audio driver), isolated XDG_DATA_HOME

## Part 1 (18:55 UTC): first_blow_perf.gd probe, two fresh processes

### PROBE 1 args='slots=1 cold' rc=1 57s hits=7 script_errors=0
```
  HIT resting frames ms [2.0, 12.6, 1.8, 6.9, 8.5, 4.6, 12.0, 1.8, 7.7, 6.1, 6.9, 12.9, 1.6, 11.0, 2.0, 13.3, 2.4, 7.1, 7.3, 4.5] sounds ready 3
  HIT blow 1: ["hit"], 7.1 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.005, "noise > world_audio_bridge.gd._on_actor_noise": 1.299, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 5.545 }, sounds read now ["disk:hit_flesh", "disk:actor_humanoid_hurt", "disk:hit_leather", "disk:thud_cloth"]
  HIT frames after ms [11.5, 1.7, 2.1, 12.3, 2.1, 9.9, 3.2, 5.9, 11.0, 2.1, 8.0, 9.7, 4.0, 8.0, 4.7, 12.8, 2.2, 9.3, 3.3, 11.7, 2.9, 6.1, 7.9, 7.0, 9.0, 3.7, 12.4, 2.6, 5.7, 14.7, 1.7, 14.3, 1.7, 215.4, 5.6, 2.7, 2.4, 11.1, 2.7, 11.6]
  HIT blow 2: ["hit"], 1.2 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.004, "noise > world_audio_bridge.gd._on_actor_noise": 0.268, "hit_taken > combat_readiness.gd._on_hit": 0.002, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.773 }, sounds read now []
  HIT frames after ms [4.8, 6.9, 7.6, 6.2, 7.7, 6.2, 7.5, 6.3, 6.9, 7.5, 6.3, 7.8, 6.0, 6.9, 7.7, 6.1, 7.7, 6.2, 6.8, 7.8, 6.0, 7.9, 5.9, 7.9, 5.8, 6.9, 8.1, 5.6, 7.7, 6.1, 6.9, 7.8, 6.0, 7.7, 6.1, 7.8, 6.0, 6.9, 7.8, 6.0]
  HIT blow 3: ["hit"], 1.9 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.005, "noise > world_audio_bridge.gd._on_actor_noise": 0.415, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 1.218 }, sounds read now []
  HIT frames after ms [5.7, 5.9, 8.3, 7.4, 8.0, 3.9, 8.1, 8.8, 7.2, 4.5, 6.3, 6.5, 7.8, 6.0, 7.8, 6.1, 7.1, 7.7, 5.9, 7.7, 6.1, 7.9, 5.9, 7.3, 7.4, 5.9, 7.8, 6.0, 6.9, 7.7, 6.1, 7.8, 6.1, 7.8, 6.0, 6.9, 7.7, 6.1, 7.9, 5.9]
```
last line: `SUMMARY: 0/1 PASS, 1 FAIL`

### PROBE 2 args='slots=1' rc=1 59s hits=7 script_errors=0
```
  HIT resting frames ms [7.8, 6.0, 9.5, 8.0, 3.1, 9.6, 4.2, 6.9, 7.8, 6.0, 7.9, 5.9, 6.9, 10.6, 3.2, 7.8, 8.1, 4.9, 7.8, 6.0] sounds ready 124
  HIT blow 1: ["hit"], 1.4 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.004, "noise > world_audio_bridge.gd._on_actor_noise": 0.27, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.876 }, sounds read now []
  HIT frames after ms [5.9, 6.2, 6.9, 9.2, 4.6, 10.9, 2.9, 9.1, 5.4, 11.3, 11.4, 2.1, 17.9, 2.1, 9.9, 2.2, 6.0, 7.9, 100.6, 4.3, 8.5, 2.5, 6.9, 6.1, 4.0, 6.9, 8.0, 5.8, 11.8, 1.9, 6.9, 9.7, 4.2, 6.9, 8.9, 4.9, 8.2, 5.6, 6.9, 11.9]
  HIT blow 2: ["hit"], 2.7 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.003, "noise > world_audio_bridge.gd._on_actor_noise": 1.697, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.765 }, sounds read now []
  HIT frames after ms [2.1, 6.5, 6.1, 9.4, 5.2, 6.1, 6.9, 7.6, 6.2, 7.5, 6.3, 6.9, 11.4, 2.4, 9.6, 4.3, 6.9, 7.9, 8.9, 4.9, 5.9, 9.2, 5.5, 6.0, 7.8, 6.0, 6.9, 7.9, 6.0, 10.1, 3.7, 6.9, 7.8, 9.5, 4.3, 6.0, 9.7, 5.0, 6.0, 7.8]
  HIT blow 3: ["hit"], 1.4 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.005, "noise > world_audio_bridge.gd._on_actor_noise": 0.303, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.81 }, sounds read now []
  HIT frames after ms [8.3, 3.9, 11.4, 2.5, 6.9, 10.7, 3.1, 8.9, 4.9, 6.9, 8.1, 5.7, 10.7, 3.1, 12.6, 1.9, 6.2, 7.9, 7.4, 9.5, 2.8, 6.9, 10.1, 3.7, 11.6, 2.2, 7.8, 6.0, 6.9, 10.1, 3.7, 11.2, 2.5, 6.9, 10.6, 3.2, 12.8, 1.7, 7.1, 6.1]
```
last line: `   at: cleanup (core/object/object.cpp:2609)`

Both exit 1. The suites are queued next.

Every FAIL/SUMMARY line of the two probes (why they exit 1):
```
probe1:   [FAIL] [FC4] planted, without the paths 0 of 0 stood behind their wall
probe1: SUMMARY: 0/1 PASS, 1 FAIL
probe2:   [FAIL] [FC4] planted, without the paths 0 of 0 stood behind their wall
probe2: SUMMARY: 0/1 PASS, 1 FAIL
```

## GT3 (19:02 UTC): the same two probe runs with NOTHING else on the box (4 cores); both exit 1 as GT's did (FC4); SCRIPT ERROR 0
```
=== run [slots=1 cold]
  HIT resting frames ms [8.3, 5.4, 7.0, 8.3, 5.5, 8.0, 5.7, 7.0, 8.0, 5.7, 8.3, 5.4, 8.1, 5.9, 6.9, 8.0, 5.7, 8.0, 5.9, 6.8] sounds ready 3
  HIT blow 1: ["hit"], 3.7 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.005, "noise > world_audio_bridge.gd._on_actor_noise": 1.224, "hit_taken > combat_readiness.gd._on_hit": 0.004, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 2.179 }, sounds read now ["disk:hit_flesh", "disk:actor_humanoid_hurt", "disk:hit_leather", "disk:thud_cloth"]
  HIT frames after ms [4.2, 5.6, 7.7, 6.0, 8.6, 5.2, 6.9, 7.7, 6.1, 8.5, 13.7, 4.2, 7.1, 3.3, 7.6, 5.6, 8.4, 5.4, 6.9, 8.2, 5.5, 8.4, 5.6, 6.7, 8.6, 5.3, 11.0, 2.7, 8.8, 5.1, 110.4, 4.9, 4.4, 2.7, 5.7, 8.3, 7.8, 4.7, 8.4, 5.4]
  HIT blow 2: ["hit"], 2.0 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.006, "noise > world_audio_bridge.gd._on_actor_noise": 0.437, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 1.275 }, sounds read now []
  HIT frames after ms [3.4, 6.5, 8.1, 5.8, 8.1, 5.6, 7.8, 5.9, 6.9, 8.2, 5.7, 8.2, 5.5, 7.0, 8.2, 5.6, 8.3, 5.4, 8.4, 5.4, 7.1, 8.4, 5.3, 8.7, 5.1, 6.8, 8.6, 5.1, 8.5, 5.3, 8.3, 5.5, 6.9, 8.7, 5.2, 8.5, 5.4, 7.0, 8.3, 5.9]
  HIT blow 3: ["hit"], 1.7 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.006, "noise > world_audio_bridge.gd._on_actor_noise": 0.473, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.918 }, sounds read now []
  HIT frames after ms [3.3, 8.0, 5.8, 6.9, 8.0, 5.8, 8.4, 5.5, 8.2, 5.4, 6.9, 8.5, 5.3, 8.4, 5.3, 6.9, 8.8, 4.9, 8.7, 5.3, 8.4, 5.3, 7.0, 9.0, 4.7, 8.8, 5.0, 7.0, 8.4, 5.2, 8.5, 5.4, 8.3, 5.4, 6.9, 8.3, 5.5, 8.6, 5.2, 6.9]
=== run [slots=1]
  HIT resting frames ms [7.1, 7.7, 5.8, 8.1, 5.7, 6.9, 10.8, 3.2, 7.6, 5.8, 6.9, 8.4, 5.3, 8.2, 5.7, 7.0, 8.0, 6.5, 7.1, 5.8] sounds ready 124
  HIT blow 1: ["hit"], 1.6 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.004, "noise > world_audio_bridge.gd._on_actor_noise": 0.416, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.948 }, sounds read now []
  HIT frames after ms [4.9, 11.5, 2.5, 7.7, 5.9, 8.4, 5.3, 9.9, 8.1, 2.7, 8.9, 5.0, 7.0, 8.7, 5.1, 8.8, 5.0, 8.4, 5.3, 6.9, 8.4, 5.9, 7.7, 5.6, 6.9, 8.3, 5.5, 8.4, 5.5, 6.9, 8.5, 5.3, 8.7, 169.5, 7.7, 4.0, 3.7, 3.3, 8.2, 5.5]
  HIT blow 2: ["hit"], 2.1 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.007, "noise > world_audio_bridge.gd._on_actor_noise": 0.433, "hit_taken > combat_readiness.gd._on_hit": 0.004, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 1.301 }, sounds read now []
  HIT frames after ms [4.5, 8.2, 5.5, 7.7, 6.1, 7.0, 7.7, 5.9, 8.0, 5.9, 8.5, 5.3, 6.8, 8.6, 5.3, 8.6, 5.2, 7.0, 8.4, 5.3, 8.7, 5.2, 8.8, 5.0, 6.8, 8.1, 5.7, 8.3, 5.5, 6.9, 8.2, 5.6, 8.2, 5.5, 8.0, 5.8, 6.9, 8.3, 5.3, 8.2]
  HIT blow 3: ["hit"], 1.8 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.006, "noise > world_audio_bridge.gd._on_actor_noise": 0.378, "hit_taken > combat_readiness.gd._on_hit": 0.003, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 1.13 }, sounds read now []
  HIT frames after ms [4.8, 9.3, 4.4, 8.7, 5.3, 8.0, 5.6, 6.9, 8.3, 5.6, 8.6, 5.3, 6.8, 8.2, 5.5, 8.1, 5.6, 8.8, 5.0, 6.8, 8.5, 5.3, 8.3, 5.5, 6.9, 8.3, 5.4, 8.2, 5.7, 6.9, 8.4, 5.4, 8.6, 5.2, 8.5, 5.3, 6.9, 8.2, 5.5, 8.5]
```
- The first blow: 3.7 ms cold, 1.6 ms warm. In all four runs of GT and GT3, cold and warm, ONE long frame follows the first blow only (110, 170, 215, 101 ms; frames 31, 34, 34, 19 after it), none after blows 2 and 3. What it is the probe does not say.

### GT3: suites, cdecf02b (final; 3 other jobs beside; SCRIPT ERROR 0)
| suite | verdict | seconds |
|---|---|---|
| test_combat_feedback_vfx | **FAIL 29/30**, 3 of 3 runs, always the same number | 2 |
| test_combat_impact_feel | PASS | 4 |
| test_audio_bank | PASS | 8 |
| test_audio_buses | PASS | 24 |
| test_ws8c_lurk_lock | PASS | 28 |
| test_character_creator | PASS | 151 |
| test_overhaul_p6b_live_combat | PASS | 165 |
| test_vault_fight | PASS, no engine error this time | 58 |
| test_foes_come | PASS | 373 |
```
x a landed blow's star from 0.95 to 2 m before the lens is at most 10.2% of the screen height across (limit 10%; planted, as it was: 14.5%)
```
- That check is new on this branch: trial-s4b 12539b2e and trial-stage3 4822f529 have 29 checks, all green. Not a matter of load.
- test_foes_come on the older 171f16e8 (from 184104): PASS, 378 s.

## Part 2: the suites (cdecf02b)
| suite | verdict | seconds | notes |
|---|---|---|---|
| test_audio_bank | PASS | 8 | |
| test_audio_buses | PASS, leaks at exit | 29 | `WARNING: 8 ObjectDB instances were leaked at exit` |
| test_combat_feedback_vfx | **FAIL 29/30** | 1 | `x a landed blow's star from 0.95 to 2 m before the lens is at most 10.2% of the screen height across (limit 10%; planted, as it was: 14.5%)` |
| test_combat_impact_feel | PASS | 3 | direct |
| test_character_creator | PASS, **leaks at exit** | 89 | direct; `WARNING: 122 ObjectDB instances were leaked at exit` |
| test_ws8c_lurk_lock | PASS | 17 | |
| test_vault_fight | PASS | 39 | direct |
| test_overhaul_p6b_live_combat | PASS, **leaks at exit** | 90 | `WARNING: 122 ObjectDB instances were leaked at exit` (its own P6B-10 orphan check passes) |
| test_foes_come | PASS, **leaks at exit** | 329 | `WARNING: 122 ObjectDB instances were leaked at exit` (none on prod-weapons ff18795d) |

- SCRIPT ERROR: 0
