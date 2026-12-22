# Result 1222_190449_dungeons (first blow)
- branch: claude/prod-first-blow @ 52d47e4348f814198c69dad38bda54b5cadae2c6; Godot 4.8-beta5 Linux headless (no GPU, dummy audio), isolated XDG_DATA_HOME
- the box was not free (a core run and 2 test jobs beside it: load 4.5-7.0 on 4 cores); so the times below are under load

## Part 1 (19:10 UTC): first_blow_perf.gd probe, two fresh processes

### PROBE 1 args='slots=1 name' rc=1 56s hits=8 script_errors=0 load=5.66
```
  HIT resting frames ms [9.5, 8.0, 2.4, 9.5, 8.0, 3.1, 7.5, 6.3, 6.9, 12.2, 2.1, 10.5, 2.8, 6.9, 9.7, 4.1, 7.5, 8.3, 4.9, 7.6] sounds ready 124
  HIT blow 1: ["hit"], 1.1 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.004, "noise > world_audio_bridge.gd._on_actor_noise": 0.284, "hit_taken > combat_readiness.gd._on_hit": 0.002, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.686 }, sounds read now []
  HIT LONG frame 31, 209.7 ms: ["living_valley.gd._process 189.0", "valley_grounded_props.gd._process 5.0", "rig_actor.gd._physics 2.3", "region_pager.gd._process 0.7", "player_controller.gd._physics 0.6"]; nodes born 0 []
  HIT frames after ms [4.7, 10.0, 7.3, 3.4, 9.4, 4.4, 10.9, 2.9, 9.1, 12.0, 2.0, 11.2, 2.1, 6.1, 9.0, 5.6, 16.0, 2.0, 1.9, 12.1, 2.4, 12.3, 2.5, 18.9, 2.0, 1.8, 15.4, 2.0, 10.8, 2.0, 10.0, 209.7, 15.2, 7.5, 7.4, 2.4, 11.1, 2.2, 6.1, 4.7]
  HIT blow 2: ["hit"], 1.4 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.005, "noise > world_audio_bridge.gd._on_actor_noise": 0.331, "hit_taken > combat_readiness.gd._on_hit": 0.002, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.867 }, sounds read now []
  HIT frames after ms [6.4, 5.6, 6.1, 6.9, 7.4, 9.5, 4.5, 6.2, 6.9, 10.5, 3.3, 12.7, 2.2, 5.8, 7.6, 6.2, 7.8, 6.0, 6.9, 7.7, 9.7, 4.0, 6.1, 9.8, 4.8, 6.1, 9.9, 3.9, 6.9, 7.6, 8.8, 5.1, 6.1, 6.9, 10.0, 8.0, 3.5, 6.2, 6.9, 11.5]
  HIT blow 3: ["hit"], 1.2 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.004, "noise > world_audio_bridge.gd._on_actor_noise": 0.261, "hit_taken > combat_readiness.gd._on_hit": 0.002, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.728 }, sounds read now []
  HIT frames after ms [5.5, 7.6, 6.2, 7.6, 6.2, 6.9, 7.4, 6.4, 7.4, 8.9, 5.1, 6.1, 6.9, 9.8, 4.0, 12.1, 3.7, 5.0, 11.4, 2.4, 9.0, 4.8, 7.7, 6.1, 6.9, 7.6, 6.1, 7.7, 6.1, 6.9, 9.3, 4.5, 11.5, 2.2, 7.8, 7.2, 6.1, 8.2, 5.3, 8.4]
  [FAIL] [FC4] planted, without the paths 0 of 0 stood behind their wall
SUMMARY: 0/1 PASS, 1 FAIL
```

### PROBE 2 args='slots=1 name still' rc=1 57s hits=9 script_errors=0 load=6.99
```
  HIT resting frames ms [14.4, 1.9, 2.8, 15.3, 1.8, 6.2, 4.3, 6.9, 12.7, 1.7, 7.0, 6.1, 9.1, 12.0, 1.7, 11.8, 1.7, 9.5, 19.2, 2.4] sounds ready 124
  HIT LONG frame 30, 155.5 ms: ["living_valley.gd._process 135.0", "region_pager.gd._process 10.8", "rig_actor.gd._physics 1.1", "valley_grounded_props.gd._process 0.5", "player_controller.gd._physics 0.4"]; nodes born 0 []
  HIT frames without a blow ms [1.8, 11.7, 1.7, 5.7, 8.5, 5.0, 6.3, 16.8, 1.7, 2.3, 12.0, 1.7, 7.5, 6.3, 6.9, 10.1, 3.7, 11.8, 2.0, 6.9, 11.1, 2.7, 9.7, 4.1, 6.9, 7.5, 9.0, 4.7, 6.4, 6.9, 155.5, 7.5, 7.0, 1.9, 4.4, 10.2, 3.6, 6.9, 7.5, 6.3, 7.5, 8.2, 5.0, 11.1, 2.7, 6.9, 10.5, 3.3, 11.2, 2.6, 10.1, 4.4, 6.1, 10.2, 3.6, 6.9, 12.8, 1.7, 6.9, 6.2, 6.9, 7.6, 6.2, 12.5, 1.8, 6.4, 7.5, 6.3, 7.6, 6.3, 6.9, 9.9, 3.9, 7.6, 6.1, 6.9, 7.5, 6.2, 7.5, 6.3, 6.9, 16.3, 1.8, 3.2, 6.2, 6.9, 7.5, 6.2, 12.1, 1.8, 6.9, 7.6, 6.2, 10.0, 3.8, 6.9, 12.8, 3.2, 5.4, 6.3, 7.5, 6.2, 6.9, 12.5, 1.6, 7.2, 6.2, 6.9, 7.6, 6.2, 7.6, 6.2, 7.8, 6.0, 6.9, 10.4, 3.3, 11.9, 2.2, 6.6, 7.8, 6.0, 7.7, 6.1, 7.8, 6.0, 6.9, 10.9, 2.9, 9.1]
  HIT blow 1: ["hit"], 1.2 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.004, "noise > world_audio_bridge.gd._on_actor_noise": 0.252, "hit_taken > combat_readiness.gd._on_hit": 0.002, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.737 }, sounds read now []
  HIT frames after ms [6.5, 3.7, 8.4, 5.4, 7.4, 6.4, 7.4, 6.4, 6.9, 7.4, 6.4, 7.9, 5.9, 6.9, 8.0, 5.8, 8.0, 5.8, 7.9, 5.9, 6.9, 8.0, 5.8, 8.0, 5.8, 6.9, 7.9, 5.9, 7.9, 5.9, 11.2, 2.6, 6.9, 7.8, 6.0, 7.8, 6.0, 6.8, 12.0, 3.0]
  HIT blow 2: ["hit"], 1.0 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.003, "noise > world_audio_bridge.gd._on_actor_noise": 0.223, "hit_taken > combat_readiness.gd._on_hit": 0.001, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.636 }, sounds read now []
  HIT frames after ms [1.8, 6.3, 6.2, 6.9, 10.0, 3.8, 7.5, 6.3, 10.0, 3.8, 6.9, 7.7, 6.1, 7.6, 6.2, 9.6, 4.9, 6.2, 7.7, 6.1, 11.2, 2.6, 6.9, 7.6, 6.2, 12.7, 1.8, 6.2, 7.6, 6.3, 7.6, 6.2, 7.6, 6.2, 6.9, 7.7, 6.1, 9.9, 3.9, 6.9]
  HIT blow 3: ["hit"], 1.0 ms, by listener { "noise > living_valley.gd._on_player_actor_noise": 0.003, "noise > world_audio_bridge.gd._on_actor_noise": 0.226, "hit_taken > combat_readiness.gd._on_hit": 0.002, "enemy_attack_resolved > living_valley.gd._on_enemy_attack_resolved": 0.65 }, sounds read now []
  HIT frames after ms [1.8, 6.6, 7.5, 6.3, 12.6, 1.8, 6.7, 6.5, 6.9, 10.1, 3.7, 12.3, 1.8, 6.6, 7.7, 6.1, 10.5, 3.3, 7.7, 8.3, 4.7, 7.7, 6.1, 7.7, 6.1, 6.9, 12.8, 1.8, 6.8, 6.2, 7.7, 6.1, 6.9, 12.5, 1.7, 7.2, 6.2, 6.9, 10.0, 3.8]
  [FAIL] [FC4] planted, without the paths 0 of 0 stood behind their wall
SUMMARY: 0/1 PASS, 1 FAIL
```

The suites are queued near the front.

## Note (19:20 UTC)
The suites part was replaced by REQ_1222_190846_dungeons (05b0c3b5) before it started; answered there.
