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
