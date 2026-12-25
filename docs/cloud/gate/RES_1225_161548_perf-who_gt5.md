# Result 1225_161548_perf-who_gt5 (partial, 17:01 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-25 16:39 UTC, whole; old then new, nothing beside either
- claude/prod-perf-who-new @ 3c231e9e; claude/prod-perf-who-old @ 00fdeeaf; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| old_ride_7_minutes | exit 0 | 582 | 0.0 | 0 | 0 |

Still to come: new_ride_7_minutes

### old_ride_7_minutes: 97 lines
```
 game/tools/perf/long_ride.gd | 2 +-
 1 file changed, 1 insertion(+), 1 deletion(-)
exit 0; script errors in the log: 0
MINUTE 1 | longest frame 143 ms at (-118.0, 30.0) (not the machine's 143) | 176 over 60 ms | longest wait for ground 0 ms | memory 2663 MB | at (-320.0, 59.0), 331 m
MINUTE 2 | longest frame 250 ms at (-372.0, 60.0) (not the machine's 250) | 54 over 60 ms | longest wait for ground 0 ms | memory 2595 MB | at (-536.0, -11.0), 326 m
LEG to hamlet_3 (13 houses), 168 s, 5174 frames: middle 28.4, 99th 86.7, 99.9th 121.9, longest 361 ms; over 33 / 50 / 100 ms: 1837 / 586 / 26; the card middle 0.0, 99th 0.0 ms; memory 2920 MB, card 0 MB
MINUTE 3 | longest frame 360 ms at (-487.0, -207.0) (not the machine's 360) | 32 over 60 ms | longest wait for ground 0 ms | memory 2972 MB | at (-502.0, -182.0), 263 m
MINUTE 4 | longest frame 102 ms at (-529.0, -31.0) (not the machine's 102) | 70 over 60 ms | longest wait for ground 0 ms | memory 2920 MB | at (-501.0, 60.0), 328 m
MINUTE 5 | longest frame 183 ms at (-384.0, 224.0) (not the machine's 183) | 70 over 60 ms | longest wait for ground 0 ms | memory 3011 MB | at (-380.0, 286.0), 326 m
MINUTE 6 | longest frame 171 ms at (-380.0, 365.0) (not the machine's 171) | 14 over 60 ms | longest wait for ground 0 ms | memory 3059 MB | at (-329.0, 547.0), 276 m
MINUTE 7 | longest frame 309 ms at (-80.0, 665.0) (not the machine's 309) | 20 over 60 ms | longest wait for ground 3185 ms | memory 3136 MB | at (-57.0, 671.0), 308 m
LEG to (the time is out), 252 s, 9103 frames: middle 24.8, 99th 68.4, 99.9th 110.3, longest 309 ms; over 33 / 50 / 100 ms: 2217 / 484 / 12; the card middle 0.0, 99th 0.0 ms; memory 3137 MB, card 0 MB
LEG to ALL, 420 s, 14277 frames: middle 26.0, 99th 76.6, 99.9th 121.9, longest 361 ms; over 33 / 50 / 100 ms: 4054 / 1070 / 38; the card middle 0.0, 99th 0.0 ms; memory 3137 MB, card 0 MB
WHO 14277 frames, 29.00 ms each: 28.99 ms of them told below
WHO  14.446 ms a frame,   1.00 turns a frame  living_valley.gd
WHO   2.440 ms a frame,   1.75 turns a frame  rig_actor.gd (step)
WHO   2.221 ms a frame,   1.00 turns a frame  valley_band_view.gd
WHO   1.473 ms a frame,   6.99 turns a frame  horse_body.gd (step)
WHO   1.064 ms a frame,   1.00 turns a frame  valley_hud.gd
WHO   0.977 ms a frame,   1.00 turns a frame  region_pager.gd
WHO   0.507 ms a frame,   1.75 turns a frame  player_controller.gd (step)
WHO   0.433 ms a frame,   1.75 turns a frame  between the picture and the step (the wait for the screen, input)
WHO   0.426 ms a frame,   1.75 turns a frame  valley_saddle.gd (step)
WHO   0.360 ms a frame,   1.00 turns a frame  player_controller.gd
WHO   0.342 ms a frame,   1.75 turns a frame  valley_family.gd (step)
WHO   0.320 ms a frame,   1.00 turns a frame  the physics' own step, or the wait
WHO   0.320 ms a frame,   1.75 turns a frame  valley_world.gd (step)
WHO   0.277 ms a frame,   1.00 turns a frame  valley_grounded_props.gd
WHO   0.253 ms a frame,   1.75 turns a frame  valley_mounts.gd (step)
WHO   0.215 ms a frame,   1.75 turns a frame  flagon_door.gd (step)
WHO   0.214 ms a frame,   1.75 turns a frame  world_audio_bridge.gd (step)
WHO   0.144 ms a frame,   1.00 turns a frame  perf_telemetry_hud.gd
WHO   0.124 ms a frame,   1.00 turns a frame  realm_arrivals_view.gd
WHO   0.120 ms a frame,   1.00 turns a frame  the engine before the nodes
WHO   0.096 ms a frame,   1.75 turns a frame  valley_we_ice.gd (step)
WHO   0.093 ms a frame,   1.00 turns a frame  valley_we_roads.gd
WHO   0.084 ms a frame,   1.00 turns a frame  valley_world.gd
WHO   0.080 ms a frame,   1.00 turns a frame  valley_spell_hud.gd
WHO   0.075 ms a frame,   1.00 turns a frame  valley_mounts.gd
WHO   0.066 ms a frame,  13.00 turns a frame  voxel_rig.gd
WHO   0.065 ms a frame,   1.00 turns a frame  valley_homestead.gd
WHO   0.065 ms a frame,   1.75 turns a frame  valley_water.gd (step)
WHO   0.060 ms a frame,   1.00 turns a frame  sk_acts.gd
WHO   0.060 ms a frame,  20.98 turns a frame  encounter_actor.gd (step)
WHO   0.058 ms a frame,   1.00 turns a frame  valley_needs.gd
WHO   0.056 ms a frame,   1.00 turns a frame  valley_lord_works.gd
WHO   0.055 ms a frame,   1.75 turns a frame  sk_acts.gd (step)
WHO   0.054 ms a frame,   1.00 turns a frame  valley_economy_binding.gd
WHO   0.051 ms a frame,   1.00 turns a frame  weapon_trail_vfx.gd
WHO   0.051 ms a frame,   1.75 turns a frame  the engine before the nodes (step)
WHO   0.049 ms a frame,   2.00 turns a frame  notice_toast_bar.gd
WHO   0.044 ms a frame,   1.00 turns a frame  spatial_acoustics_director.gd
WHO   0.043 ms a frame,   1.00 turns a frame  valley_water.gd
WHO   0.041 ms a frame,  22.73 turns a frame  voxel_rig.gd (step)
WHO   0.041 ms a frame,   4.00 turns a frame  horse_voice.gd
WHO   0.038 ms a frame,   1.75 turns a frame  valley_house_inside.gd (step)
WHO   0.037 ms a frame,   1.00 turns a frame  hoof_dust.gd
WHO   0.034 ms a frame,   1.00 turns a frame  sound_bank.gd
WHO   0.033 ms a frame,   1.00 turns a frame  db_boss_live.gd
WHO   0.033 ms a frame,   1.00 turns a frame  flagon_door.gd
WHO   0.027 ms a frame,   1.00 turns a frame  living_clock.gd
WHO   0.026 ms a frame,   1.00 turns a frame  valley_play_log.gd
WHO   0.025 ms a frame,   1.00 turns a frame  adaptive_music.gd
WHO   0.024 ms a frame,   1.00 turns a frame  valley_land.gd
WHO   0.023 ms a frame,   1.00 turns a frame  voxel_overworld.gd
WHO   0.023 ms a frame,   1.00 turns a frame  valley_gear.gd
WHO   0.023 ms a frame,   1.75 turns a frame  valley_hunt.gd (step)
WHO   0.023 ms a frame,   1.00 turns a frame  hero_voice.gd
WHO   0.022 ms a frame,   4.72 turns a frame  InputPromptLive
WHO   0.021 ms a frame,   1.00 turns a frame  arrival_card.gd
WHO   0.021 ms a frame,   1.75 turns a frame  valley_weave.gd (step)
WHO   0.021 ms a frame,   4.00 turns a frame  creature_rig.gd
WHO   0.019 ms a frame,  12.00 turns a frame  encounter_actor.gd
WHO   0.019 ms a frame,   1.00 turns a frame  db_barrow_traps.gd
WHO   0.018 ms a frame,   1.75 turns a frame  valley_we_water.gd (step)
WHO   0.018 ms a frame,   1.00 turns a frame  valley_opening.gd
WHO   0.018 ms a frame,   1.00 turns a frame  hung_lantern.gd
WHO   0.018 ms a frame,   8.18 turns a frame  InputPromptLive (step)
WHO   0.016 ms a frame,   1.75 turns a frame  camp_ground.gd (step)
WHO   0.016 ms a frame,   1.00 turns a frame  valley_road_travel.gd
WHO   0.015 ms a frame,   2.77 turns a frame  stand_ins.gd
WHO   0.012 ms a frame,   6.99 turns a frame  creature_rig.gd (step)
WHO   0.012 ms a frame,   1.00 turns a frame  valley_talk.gd
WHO   0.012 ms a frame,   1.00 turns a frame  atmosphere_rig.gd
MON        49.47  the frame's scripts and nodes, ms
MON         6.45  physics, ms a step
MON         0.01  ways, ms
MON     12506.65  nodes
MON     40774.88  objects
MON         1.19  bodies awake
MON         0.00  body pairs
MON         0.00  drawn things
MON         0.00  draw calls
MON         0.00  triangles
MON         0.00  ways' agents
MON         0.00  drawing's own ms on the processor
MON         0.00  drawing's preparation, ms
```

## Notes
- The old ride runs now, alone. The new one follows after three parts of 1225_165552_dungeons (first of all for the owner's version, about 40 minutes), again alone on this same machine; if a delay between the two spoils it for you, say so and I run both again back to back.
