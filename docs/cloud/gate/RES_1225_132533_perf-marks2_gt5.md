# Result 1225_132533_perf-marks2_gt5 (final, 16:35 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 14:58 UTC, whole; it runs with nothing beside it
- branch: claude/prod-perf-marks @ 2170aed5; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| long_ride_12_minutes | exit 0 | 1013 | 0.0 | 1 | 0 |

### long_ride_12_minutes: 201 lines
```
 game/tools/perf/long_ride.gd | 2 +-
 1 file changed, 1 insertion(+), 1 deletion(-)
exit 0
SCRIPT ERROR lines: 0
ZZ 2476 ms ends before living_valley.gd apply_live_weather_to_scene:1060 frame 579
ZZ 942 ms ends before living_valley.gd _process:2249 frame 579
ZZ 38 ms ends before living_valley.gd _process:2251 frame 579
ZZ 344 ms ends before living_valley.gd interact_target:3627 frame 579
ZZ 345 ms ends before living_valley.gd key_use:3655 frame 579
ZZ 181 ms ends before valley_war_band.gd frame:404 frame 582
ZZ 232 ms ends before living_valley.gd _process:2242 frame 582
ZZ 34 ms ends before valley_war_band.gd frame:404 frame 583
ZZ 49 ms ends before living_valley.gd _process:2242 frame 583
ZZ 447 ms ends before living_valley.gd _process:2249 frame 583
ZZ 157 ms ends before living_valley.gd _process:2249 frame 587
ZZ 40 ms ends before living_valley.gd _process:2249 frame 596
ZZ 34 ms ends before living_valley.gd _process:2251 frame 602
ZZ 63 ms ends before living_valley.gd _process:2251 frame 640
ZZ 37 ms ends before living_valley.gd interact_target:3627 frame 710
ZZ 38 ms ends before living_valley.gd key_use:3655 frame 710
ZZ 38 ms ends before valley_band_view.gd tick_focus:138 frame 710
ZZ 39 ms ends before valley_band_view.gd _process:113 frame 710
ZZ 29 ms ends before living_valley.gd interact_target:3627 frame 795
ZZ 30 ms ends before living_valley.gd key_use:3655 frame 795
ZZ 30 ms ends before valley_band_view.gd tick_focus:138 frame 795
ZZ 30 ms ends before valley_band_view.gd _process:113 frame 795
ZZ 27 ms ends before living_valley.gd _process:2249 frame 796
ZZ 38 ms ends before living_valley.gd _process:2249 frame 805
ZZ 35 ms ends before living_valley.gd _process:2249 frame 810
ZZ 41 ms ends before living_valley.gd _process:2249 frame 813
ZZ 26 ms ends before living_valley.gd _process:2249 frame 821
ZZ 28 ms ends before living_valley.gd interact_target:3627 frame 832
ZZ 29 ms ends before living_valley.gd key_use:3655 frame 832
ZZ 29 ms ends before valley_band_view.gd tick_focus:138 frame 832
ZZ 29 ms ends before valley_band_view.gd _process:113 frame 832
ZZ 36 ms ends before living_valley.gd _process:2249 frame 838
ZZ 26 ms ends before living_valley.gd _process:2249 frame 868
ZZ 31 ms ends before living_valley.gd _process:2249 frame 884
ZZ 25 ms ends before living_valley.gd _process:2249 frame 900
ZZ 30 ms ends before living_valley.gd _process:2249 frame 931
ZZ 38 ms ends before living_valley.gd _process:2249 frame 965
ZZ 27 ms ends before living_valley.gd _process:2249 frame 971
ZZ 27 ms ends before living_valley.gd _process:2249 frame 976
ZZ 32 ms ends before living_valley.gd interact_target:3627 frame 1109
ZZ 33 ms ends before living_valley.gd key_use:3655 frame 1109
ZZ 33 ms ends before valley_band_view.gd tick_focus:138 frame 1109
ZZ 33 ms ends before valley_band_view.gd _process:113 frame 1109
ZZ 25 ms ends before living_valley.gd _process:2249 frame 1110
ZZ 42 ms ends before living_valley.gd _process:2249 frame 1121
ZZ 37 ms ends before living_valley.gd _process:2249 frame 1202
ZZ 32 ms ends before living_valley.gd _process:2249 frame 1217
ZZ 29 ms ends before living_valley.gd _process:2249 frame 1232
ZZ 36 ms ends before living_valley.gd _process:2249 frame 1282
ZZ 29 ms ends before living_valley.gd _process:2249 frame 1358
LONG at 30.3 s 328 ms, the other clock stood 0 ms; pager 2459 us, ["_want_sites", 1768]; at (207.0, -16.0); unix 1798215841.943; player_screens_host.gd 269; living_valley.gd 17; rig_actor.gd (step) 10; between the picture and the step (the wait for the screen, input) 7; horse_body.gd (step) 4; world_audio_bridge.gd (step) 3; region_pager.gd 2; valley_hud.gd 2; valley_mounts.gd 1
ZZ 26 ms ends before living_valley.gd _process:2251 frame 1374
ZZ 38 ms ends before living_valley.gd _process:2249 frame 1379
ZZ 25 ms ends before living_valley.gd _process:2249 frame 1419
LONG at 34.5 s 145 ms, the other clock stood 0 ms; pager 2497 us, ["_want_sites", 1417]; at (225.0, -17.0); unix 1798215846.401; player_screens_host.gd 100; living_valley.gd 14; valley_band_view.gd 10; between the picture and the step (the wait for the screen, input) 3; region_pager.gd 3; valley_hud.gd 1
LONG at 39.3 s 852 ms, the other clock stood 19 ms; pager 1310 us, ["_want_blocks", 259]; at (243.0, -18.0); unix 1798215850.485; player_screens_host.gd 793; living_valley.gd 23; valley_band_view.gd 10; rig_actor.gd (step) 7; between the picture and the step (the wait for the screen, input) 3; region_pager.gd 1
ZZ 27 ms ends before living_valley.gd _process:2249 frame 1694
ZZ 29 ms ends before living_valley.gd _process:2249 frame 1708
ZZ 80 ms ends before living_valley.gd _process:2249 frame 1714
LONG at 44.7 s 197 ms, the other clock stood 19 ms; pager 6693 us, ["_step_add_body", 4188]; at (265.0, -18.0); unix 1798215856.486; living_valley.gd 123; rig_actor.gd (step) 14; horse_body.gd (step) 9; region_pager.gd 7; between the picture and the step (the wait for the screen, input) 6; valley_we_roads.gd 5; player_controller.gd (step) 4; valley_mounts.gd (step) 4; world_audio_bridge.gd (step) 
ZZ 25 ms ends before valley_band_view.gd tick_focus:138 frame 1715
ZZ 25 ms ends before valley_band_view.gd _process:113 frame 1715
LONG at 44.8 s 123 ms, the other clock stood 17 ms; pager 6595 us, ["_want_sites", 5874]; at (266.0, -18.0); unix 1798215856.694; living_valley.gd 33; valley_band_view.gd 26; player_controller.gd (step) 12; rig_actor.gd (step) 9; horse_body.gd (step) 9; region_pager.gd 7; valley_water.gd (step) 6; perf_telemetry_hud.gd 4; encounter_actor.gd (step) 4
ZZ 32 ms ends before living_valley.gd _process:2249 frame 1716
LONG at 44.9 s 120 ms, the other clock stood 0 ms; pager 6537 us, ["_want_sites", 5719]; at (266.0, -18.0); unix 1798215856.826; living_valley.gd 58; rig_actor.gd (step) 9; horse_body.gd (step) 9; region_pager.gd 7; valley_lord_works.gd 5; player_controller.gd 4; player_controller.gd (step) 4; flagon_door.gd (step) 4; sk_acts.gd (step) 3
ZZ 25 ms ends before living_valley.gd key_use:3655 frame 1717
ZZ 25 ms ends before valley_band_view.gd tick_focus:138 frame 1717
ZZ 29 ms ends before valley_band_view.gd _process:113 frame 1717
ZZ 26 ms ends before living_valley.gd _process:2249 frame 1718
LONG at 45.2 s 149 ms, the other clock stood 0 ms; pager 6022 us, ["_want_sites", 5125]; at (267.0, -18.0); unix 1798215857.081; living_valley.gd 55; rig_actor.gd (step) 30; horse_body.gd (step) 18; valley_spell_hud.gd 8; region_pager.gd 6; valley_we_roads.gd 5; valley_family.gd (step) 4; flagon_door.gd (step) 4; valley_grounded_props.gd 2
ZZ 171 ms ends before living_valley.gd interact_target:3627 frame 1721
ZZ 172 ms ends before living_valley.gd key_use:3655 frame 1721
ZZ 172 ms ends before valley_band_view.gd tick_focus:138 frame 1721
ZZ 172 ms ends before valley_band_view.gd _process:113 frame 1721
LONG at 45.7 s 309 ms, the other clock stood 43 ms; pager 3064 us, ["_want_sites", 1870]; at (267.0, -18.0); unix 1798215857.374; valley_band_view.gd 177; player_controller.gd (step) 41; rig_actor.gd (step) 30; living_valley.gd 24; horse_body.gd (step) 14; valley_we_ice.gd (step) 4; region_pager.gd 3; valley_hud.gd 2; valley_saddle.gd (step) 1
ZZ 31 ms ends before living_valley.gd _process:2249 frame 1722
LONG at 45.8 s 152 ms, the other clock stood 0 ms; pager 2418 us, ["_want_sites", 1780]; at (268.0, -18.0); unix 1798215857.692; living_valley.gd 70; rig_actor.gd (step) 13; horse_body.gd (step) 6; valley_we_roads.gd 6; valley_family.gd (step) 4; world_audio_bridge.gd (step) 4; between the picture and the step (the wait for the screen, input) 4; flagon_door.gd (step) 4; valley_we_ice.gd (step) 4
ZZ 25 ms ends before living_valley.gd key_use:3655 frame 1725
ZZ 25 ms ends before valley_band_view.gd tick_focus:138 frame 1725
ZZ 26 ms ends before valley_band_view.gd _process:113 frame 1725
ZZ 30 ms ends before living_valley.gd _process:2249 frame 1726
ZZ 31 ms ends before living_valley.gd interact_target:3627 frame 1727
ZZ 32 ms ends before living_valley.gd key_use:3655 frame 1727
ZZ 37 ms ends before valley_band_view.gd tick_focus:138 frame 1727
ZZ 37 ms ends before valley_band_view.gd _process:113 frame 1727
LONG at 46.3 s 159 ms, the other clock stood 0 ms; pager 1163 us, ["_step_flora_shapes", 266]; at (269.0, -19.0); unix 1798215858.182; living_valley.gd 44; valley_band_view.gd 38; rig_actor.gd (step) 29; horse_body.gd (step) 22; valley_hud.gd 10; region_pager.gd 1
LONG at 48.7 s 167 ms, the other clock stood 0 ms; pager 1157 us, ["_step_ground_quarter", 266]; at (279.0, -19.0); unix 1798215860.587; player_screens_host.gd 119; living_valley.gd 12; rig_actor.gd (step) 10; horse_body.gd (step) 4; between the picture and the step (the wait for the screen, input) 3; valley_hud.gd 2; world_audio_bridge.gd (step) 1; region_pager.gd 1; valley_mounts.gd 1
ZZ 26 ms ends before living_valley.gd _process:2249 frame 1800
LONG at 49.5 s 121 ms, the other clock stood 0 ms; pager 6623 us, ["_want_sites", 1590]; at (282.0, -19.0); unix 1798215861.340; living_valley.gd 70; rig_actor.gd (step) 10; region_pager.gd 7; valley_grounded_props.gd 7; valley_hud.gd 6; horse_body.gd (step) 2; launcher.gd (step) 2; valley_we_roads.gd 1
ZZ 38 ms ends before living_valley.gd _process:2249 frame 1803
ZZ 29 ms ends before living_valley.gd key_use:3655 frame 1803
ZZ 29 ms ends before valley_band_view.gd tick_focus:138 frame 1803
ZZ 30 ms ends before valley_band_view.gd _process:113 frame 1803
LONG at 49.7 s 139 ms, the other clock stood 29 ms; pager 4892 us, ["_step_add_body", 4174]; at (283.0, -19.0); unix 1798215861.583; living_valley.gd 61; valley_band_view.gd 30; rig_actor.gd (step) 13; horse_body.gd (step) 8; region_pager.gd 5; valley_world.gd (step) 4; valley_we_ice.gd (step) 4; valley_hud.gd 1
ZZ 25 ms ends before living_valley.gd _process:2249 frame 1804
ZZ 38 ms ends before living_valley.gd _process:2249 frame 1809
ZZ 28 ms ends before living_valley.gd _process:2249 frame 1855
LONG at 53.1 s 150 ms, the other clock stood 0 ms; pager 1033 us, ["_step_site_shape", 204]; at (297.0, -19.0); unix 1798215864.948; player_screens_host.gd 105; living_valley.gd 14; valley_band_view.gd 9; between the picture and the step (the wait for the screen, input) 2; valley_hud.gd 1; world_audio_bridge.gd (step) 1; region_pager.gd 1
LONG at 57.2 s 183 ms, the other clock stood 0 ms; pager 2691 us, ["_want_sites", 1151]; at (315.0, -19.0); unix 1798215869.052; player_screens_host.gd 136; living_valley.gd 12; rig_actor.gd (step) 7; between the picture and the step (the wait for the screen, input) 6; region_pager.gd 3; world_audio_bridge.gd (step) 2; valley_hud.gd 1
ZZ 30 ms ends before living_valley.gd _process:2249 frame 1995
LONG at 60.1 s 933 ms, the other clock stood 0 ms; pager 1007 us, ["_step_flora_shapes", 178]; at (324.0, -19.0); unix 1798215871.208; player_screens_host.gd 886; living_valley.gd 13; valley_band_view.gd 10; valley_spell_hud.gd 6; valley_hud.gd 1; region_pager.gd 1
ZZ 28 ms ends before living_valley.gd _process:2249 frame 2062
ZZ 25 ms ends before living_valley.gd _process:2249 frame 2168
ZZ 26 ms ends before living_valley.gd _process:2249 frame 2230
ZZ 50 ms ends before living_valley.gd _process:2249 frame 2309
ZZ 26 ms ends before living_valley.gd _process:2249 frame 2436
ZZ 32 ms ends before living_valley.gd _process:2249 frame 2441
ZZ 25 ms ends before living_clock.gd pump:270 frame 2452
ZZ 32 ms ends before living_valley.gd interact_target:3627 frame 2452
ZZ 34 ms ends before living_valley.gd key_use:3655 frame 2452
ZZ 34 ms ends before valley_band_view.gd tick_focus:138 frame 2452
ZZ 34 ms ends before valley_band_view.gd _process:113 frame 2452
ZZ 26 ms ends before living_valley.gd _process:2249 frame 2458
ZZ 29 ms ends before living_valley.gd _process:2249 frame 2593
ZZ 27 ms ends before living_valley.gd _process:2249 frame 2617
ZZ 44 ms ends before living_valley.gd _process:2249 frame 2688
ZZ 46 ms ends before living_valley.gd _process:2249 frame 2798
ZZ 30 ms ends before living_valley.gd _process:2249 frame 2889
ZZ 33 ms ends before living_valley.gd _process:2249 frame 2991
ZZ 75 ms ends before living_valley.gd interact_target:3627 frame 3012
ZZ 75 ms ends before living_valley.gd key_use:3655 frame 3012
ZZ 76 ms ends before valley_band_view.gd tick_focus:138 frame 3012
ZZ 76 ms ends before valley_band_view.gd _process:113 frame 3012
ZZ 27 ms ends before living_valley.gd _process:2249 frame 3019
ZZ 27 ms ends before living_valley.gd _process:2249 frame 3199
ZZ 26 ms ends before living_valley.gd _process:2249 frame 3202
ZZ 1008 ms ends before living_valley.gd _process:2251 frame 3202
LONG at 109.7 s 1085 ms, the other clock stood 0 ms; pager 3639 us, ["_want_sites", 2357]; at (372.0, -235.0); unix 1798215920.571; living_valley.gd 1042; rig_actor.gd (step) 11; horse_body.gd (step) 4; region_pager.gd 4; valley_hud.gd 3; realm_arrivals_view.gd 2; between the picture and the step (the wait for the screen, input) 1; valley_lord_works.gd 1; valley_mounts.gd 1
ZZ 35 ms ends before living_valley.gd _process:2198 frame 3593
ZZ 26 ms ends before living_valley.gd _process:2249 frame 3734
ZZ 28 ms ends before living_valley.gd _process:2249 frame 4023
ZZ 26 ms ends before living_valley.gd _process:2249 frame 4245
ZZ 30 ms ends before living_valley.gd interact_target:3627 frame 4547
ZZ 31 ms ends before living_valley.gd key_use:3655 frame 4547
ZZ 31 ms ends before valley_band_view.gd tick_focus:138 frame 4547
ZZ 31 ms ends before valley_band_view.gd _process:113 frame 4547
ZZ 32 ms ends before living_clock.gd _advance:405 frame 4652
ZZ 33 ms ends before living_clock.gd pump:270 frame 4652
ZZ 35 ms ends before valley_session.gd sync_place:2610 frame 5030
ZZ 39 ms ends before living_valley.gd _process:2242 frame 5033
ZZ 38 ms ends before living_valley.gd _process:2249 frame 5034
ZZ 30 ms ends before living_valley.gd _process:2249 frame 5240
ZZ 28 ms ends before living_valley.gd _process:2249 frame 5254
ZZ 33 ms ends before living_valley.gd _process:2249 frame 5279
LONG at 176.2 s 125 ms, the other clock stood 0 ms; pager 4300 us, ["_want_sites", 3579]; at (280.0, -503.0); unix 1798215988.048; living_valley.gd 53; valley_band_view.gd 19; between the picture and the step (the wait for the screen, input) 17; rig_actor.gd (step) 12; horse_body.gd (step) 5; region_pager.gd 4; valley_hud.gd 2; player_controller.gd (step) 1
ZZ 748 ms ends before living_valley.gd _process:2251 frame 5284
LONG at 177.2 s 789 ms, the other clock stood 0 ms; pager 5125 us, ["_want_sites", 3339]; at (280.0, -504.0); unix 1798215988.400; living_valley.gd 760; region_pager.gd 5; rig_actor.gd (step) 4; horse_body.gd (step) 4; valley_hud.gd 3; valley_mounts.gd 1
ZZ 30 ms ends before living_valley.gd _process:2249 frame 5285
LEG to hamlet_1 (25 houses), 178 s, 4675 frames: middle 33.0, 99th 91.0, 99.9th 328.1, longest 1085 ms; over 33 / 50 / 100 ms: 2282 / 777 / 31; the card middle 0.0, 99th 0.0 ms; memory 3380 MB, card 0 MB
ZZ 28 ms ends before living_valley.gd _process:2249 frame 5302
ZZ 25 ms ends before living_valley.gd _process:2249 frame 5326
ZZ 26 ms ends before living_valley.gd _process:2249 frame 5350
ZZ 28 ms ends before living_valley.gd _process:2249 frame 5379
ZZ 27 ms ends before living_valley.gd _process:2249 frame 5405
ZZ 25 ms ends before living_valley.gd _process:2249 frame 5429
ZZ 32 ms ends before living_valley.gd _process:2249 frame 5442
ZZ 29 ms ends before living_valley.gd _process:2249 frame 5452
ZZ 25 ms ends before living_valley.gd _process:2249 frame 5481
ZZ 37 ms ends before living_valley.gd _process:2249 frame 5504
ZZ 48 ms ends before living_valley.gd _process:2249 frame 5527
ZZ 35 ms ends before living_valley.gd _process:2249 frame 5531
ZZ 27 ms ends before living_valley.gd _process:2249 frame 5545
ZZ 29 ms ends before living_valley.gd _process:2249 frame 5546
LONG at 188.5 s 142 ms, the other clock stood 0 ms; pager 170 us, ["_want_sites", 14]; at (280.0, -476.0); unix 1798216000.395; living_valley.gd 57; valley_band_view.gd 25; rig_actor.gd (step) 15; horse_body.gd (step) 6; valley_grounded_props.gd 6; valley_hud.gd 5; realm_arrivals_view.gd 3; valley_lord_works.gd 2; valley_we_roads.gd 2
ZZ 29 ms ends before living_valley.gd _process:2249 frame 5561
ZZ 25 ms ends before living_valley.gd _process:2249 frame 5571
ZZ 33 ms ends before living_valley.gd _process:2249 frame 5578
ZZ 25 ms ends before living_valley.gd _process:2249 frame 5599
ZZ 30 ms ends before living_valley.gd _process:2249 frame 5607
ZZ 29 ms ends before living_valley.gd _process:2249 frame 5623
ZZ 40 ms ends before living_valley.gd _process:2249 frame 5645
LONG at 233.1 s 126 ms, the other clock stood 0 ms; pager 2790 us, ["_want_sites", 2471]; at (370.0, -244.0); unix 1798216044.969; living_valley.gd 74; valley_band_view.gd 14; rig_actor.gd (step) 10; horse_body.gd (step) 4; valley_grounded_props.gd 3; region_pager.gd 3; valley_hud.gd 2; valley_we_roads.gd 1
LONG at 279.6 s 124 ms, the other clock stood 0 ms; pager 135 us, ["_want_sites", 13]; at (379.0, -18.0); unix 1798216091.499; valley_band_view.gd 77; living_valley.gd 20; rig_actor.gd (step) 6; valley_grounded_props.gd 4; valley_hud.gd 1; horse_body.gd (step) 1; hoof_dust.gd 1
LONG at 282.1 s 145 ms, the other clock stood 0 ms; pager 3063 us, ["_want_sites", 2460]; at (359.0, -11.0); unix 1798216093.978; living_valley.gd 95; valley_band_view.gd 16; rig_actor.gd (step) 10; horse_body.gd (step) 4; region_pager.gd 3; valley_hud.gd 3
LONG at 301.0 s 151 ms, the other clock stood 0 ms; pager 2449 us, ["_want_sites", 2225]; at (254.0, -18.0); unix 1798216112.887; valley_economy_binding.gd 98; living_valley.gd 24; horse_body.gd (step) 4; valley_grounded_props.gd 3; region_pager.gd 2; valley_hud.gd 1; world_audio_bridge.gd (step) 1
LONG at 306.6 s 142 ms, the other clock stood 0 ms; pager 3067 us, ["_want_sites", 2450]; at (231.0, -17.0); unix 1798216118.468; living_valley.gd 106; valley_band_view.gd 11; region_pager.gd 3; valley_grounded_props.gd 3; valley_hud.gd 2; rig_actor.gd (step) 2
LONG at 344.1 s 206 ms, the other clock stood 0 ms; pager 1206 us, ["_want_sites", 1129]; at (65.0, -6.0); unix 1798216155.903; living_valley.gd 169; valley_band_view.gd 12; rig_actor.gd (step) 6; valley_hud.gd 2; horse_body.gd (step) 1; region_pager.gd 1
LONG at 382.7 s 137 ms, the other clock stood 0 ms; pager 1725 us, ["_want_sites", 1044]; at (-154.0, 39.0); unix 1798216194.546; valley_band_view.gd 52; living_valley.gd 49; rig_actor.gd (step) 10; horse_body.gd (step) 4; valley_grounded_props.gd 4; region_pager.gd 2; valley_hud.gd 1; valley_we_roads.gd 1
LONG at 389.2 s 145 ms, the other clock stood 0 ms; pager 3578 us, ["_want_sites", 2138]; at (-182.0, 44.0); unix 1798216201.025; living_valley.gd 114; rig_actor.gd (step) 6; region_pager.gd 4; valley_grounded_props.gd 2; valley_hud.gd 2; horse_body.gd (step) 1
LONG at 409.4 s 182 ms, the other clock stood 0 ms; pager 2742 us, ["_want_sites", 2017]; at (-263.0, 58.0); unix 1798216221.176; living_valley.gd 145; rig_actor.gd (step) 10; horse_body.gd (step) 3; region_pager.gd 3; valley_hud.gd 2; realm_arrivals_view.gd 2; between the picture and the step (the wait for the screen, input) 1; valley_lord_works.gd 1; valley_mounts.gd 1
LONG at 419.7 s 1932 ms, the other clock stood 0 ms; pager 4836 us, ["_want_sites", 2848]; at (-300.0, 60.0); unix 1798216229.727; living_valley.gd 1906; region_pager.gd 5; rig_actor.gd (step) 3; valley_hud.gd 2; horse_body.gd (step) 1
LONG at 460.4 s 136 ms, the other clock stood 0 ms; pager 3358 us, ["_want_sites", 2702]; at (-393.0, 173.0); unix 1798216272.312; valley_band_view.gd 51; living_valley.gd 47; rig_actor.gd (step) 10; horse_body.gd (step) 5; region_pager.gd 3; valley_hud.gd 3; the engine before the nodes 2; between the picture and the step (the wait for the screen, input) 1
LONG at 464.1 s 186 ms, the other clock stood 0 ms; pager 1046 us, ["_step_site_set_down", 337]; at (-387.0, 210.0); unix 1798216275.924; valley_band_view.gd 151; living_valley.gd 10; rig_actor.gd (step) 7; valley_hud.gd 1; horse_body.gd (step) 1; region_pager.gd 1
LONG at 465.4 s 187 ms, the other clock stood 0 ms; pager 5152 us, ["_want_sites", 3649]; at (-385.0, 220.0); unix 1798216277.228; living_valley.gd 124; valley_band_view.gd 17; rig_actor.gd (step) 11; horse_body.gd (step) 6; region_pager.gd 5; valley_grounded_props.gd 4; valley_hud.gd 2; valley_we_roads.gd 1; valley_mounts.gd 1
LONG at 503.0 s 972 ms, the other clock stood 0 ms; pager 2397 us, ["_want_sites", 1817]; at (-380.0, 387.0); unix 1798216313.997; living_valley.gd 949; rig_actor.gd (step) 6; region_pager.gd 2; valley_hud.gd 2
LONG at 552.4 s 123 ms, the other clock stood 0 ms; pager 2851 us, ["_want_sites", 2187]; at (-261.0, 608.0); unix 1798216364.235; living_valley.gd 85; rig_actor.gd (step) 11; horse_body.gd (step) 5; region_pager.gd 3; valley_hud.gd 2; between the picture and the step (the wait for the screen, input) 2; valley_mounts.gd 1
LEG to hamlet_2 (26 houses), 384 s, 11783 frames: middle 28.1, 99th 82.2, 99.9th 137.4, longest 1932 ms; over 33 / 50 / 100 ms: 4314 / 1168 / 40; the card middle 0.0, 99th 0.0 ms; memory 4017 MB, card 0 MB
LONG at 601.1 s 138 ms, the other clock stood 0 ms; pager 925 us, ["_want_sites", 853]; at (-340.0, 536.0); unix 1798216412.977; between the picture and the step (the wait for the screen, input) 70; living_valley.gd 33; valley_band_view.gd 13; the engine before the nodes (step) 2; player_controller.gd (step) 1; horse_body.gd (step) 1; rig_actor.gd (step) 1
LONG at 601.6 s 127 ms, the other clock stood 0 ms; pager 1579 us, ["_want_sites", 1505]; at (-341.0, 535.0); unix 1798216413.442; living_valley.gd 93; rig_actor.gd (step) 7; valley_grounded_props.gd 3; horse_body.gd (step) 2; realm_arrivals_view.gd 2; valley_hud.gd 2; region_pager.gd 2; valley_lord_works.gd 2; valley_we_roads.gd 1
LONG at 614.9 s 350 ms, the other clock stood 0 ms; pager 3280 us, ["_want_sites", 2059]; at (-370.0, 487.0); unix 1798216426.529; living_valley.gd 317; valley_mounts.gd 6; region_pager.gd 3; valley_hud.gd 3; realm_arrivals_view.gd 1; valley_lord_works.gd 1; rig_actor.gd (step) 1
LONG at 688.2 s 757 ms, the other clock stood 0 ms; pager 1526 us, ["_want_sites", 1458]; at (-400.0, 104.0); unix 1798216499.450; valley_mounts.gd 532; living_clock.gd 187; living_valley.gd 13; rig_actor.gd (step) 6; region_pager.gd 2; horse_body.gd (step) 1; valley_hud.gd 1
LONG at 688.4 s 161 ms, the other clock stood 0 ms; pager 2997 us, ["_want_sites", 2903]; at (-400.0, 104.0); unix 1798216500.215; valley_band_view.gd 99; living_valley.gd 24; rig_actor.gd (step) 6; the engine before the nodes 5; valley_hud.gd 4; region_pager.gd 3; living_clock.gd 2; valley_mounts.gd (step) 1; valley_mounts.gd 1
LONG at 688.7 s 146 ms, the other clock stood 0 ms; pager 1599 us, ["_want_sites", 1391]; at (-400.0, 103.0); unix 1798216500.509; living_clock.gd 99; living_valley.gd 12; valley_band_view.gd 10; rig_actor.gd (step) 6; region_pager.gd 2; valley_hud.gd 1; valley_mounts.gd 1
LONG at 689.2 s 161 ms, the other clock stood 0 ms; pager 2591 us, ["_want_sites", 2497]; at (-400.0, 101.0); unix 1798216501.021; living_valley.gd 132; rig_actor.gd (step) 6; living_clock.gd 5; region_pager.gd 3; valley_hud.gd 1
LONG at 690.8 s 1270 ms, the other clock stood 0 ms; pager 2243 us, ["_want_sites", 2152]; at (-400.0, 99.0); unix 1798216501.508; living_valley.gd 1210; between the picture and the step (the wait for the screen, input) 19; world_audio_bridge.gd (step) 9; living_clock.gd 5; region_pager.gd 2; valley_hud.gd 2; rig_actor.gd (step) 2
LEG to (the time is out), 158 s, 5434 frames: middle 23.8, 99th 76.1, 99.9th 146.9, longest 1271 ms; over 33 / 50 / 100 ms: 1562 / 376 / 19; the card middle 0.0, 99th 0.0 ms; memory 3855 MB, card 0 MB
LEG to ALL, 720 s, 21892 frames: middle 28.3, 99th 83.6, 99.9th 152.3, longest 1932 ms; over 33 / 50 / 100 ms: 8158 / 2321 / 90; the card middle 0.0, 99th 0.0 ms; memory 3855 MB, card 0 MB
```
