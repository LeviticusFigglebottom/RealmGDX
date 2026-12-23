# Result 1223_005525_worldgen (final)
- branch: claude/prod-worldgen2 @ 6ea82415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 1 red; SCRIPT ERROR 0; leaks at exit: none

The six measurements, one after the other, one user folder for all (4 cores; the shells may use 13.4 GB of 15; at most two other test jobs beside):
```
user folder files before run 1: 0
               total        used        free      shared  buff/cache   available
Mem:           16087         597       15130          16         631       15489
4
/home/user/gt/logs/memwalk.sh: line 5:  3949 Killed                  REALM_REGION=$reg $G --headless --path $W --script res://world/region/tools/memory_walk.gd -- --saves-root=$T/s$n --prefs-dir=$T/p$n quit_s=1500 wait_s=900 home_s=400 min_free_mb=700 place=$place > $O/run$n.log 2>&1
RUN 1 region=0 place=home exit 137 123 s
RUN 1 region=0 place=home exit 137 123 s
(the tool ends itself by kill when it has said its lines: exit 137 is its good end)
/home/user/gt/logs/memwalk.sh: line 5:  9223 Killed                  REALM_REGION=$reg $G --headless --path $W --script res://world/region/tools/memory_walk.gd -- --saves-root=$T/s$n --prefs-dir=$T/p$n quit_s=1500 wait_s=900 home_s=400 min_free_mb=700 place=$place > $O/run$n.log 2>&1
RUN 2 region=1 place=home exit 137 126 s
/home/user/gt/logs/memwalk.sh: line 5: 10074 Killed                  REALM_REGION=$reg $G --headless --path $W --script res://world/region/tools/memory_walk.gd -- --saves-root=$T/s$n --prefs-dir=$T/p$n quit_s=1500 wait_s=900 home_s=400 min_free_mb=700 place=$place > $O/run$n.log 2>&1
RUN 3 region=1 place=village:hearthfolk exit 137 293 s
/home/user/gt/logs/memwalk.sh: line 5: 13866 Killed                  REALM_REGION=$reg $G --headless --path $W --script res://world/region/tools/memory_walk.gd -- --saves-root=$T/s$n --prefs-dir=$T/p$n quit_s=1500 wait_s=900 home_s=400 min_free_mb=700 place=$place > $O/run$n.log 2>&1
RUN 4 region=1 place=town:fjordfolk exit 137 310 s
/home/user/gt/logs/memwalk.sh: line 5: 15689 Killed                  REALM_REGION=$reg $G --headless --path $W --script res://world/region/tools/memory_walk.gd -- --saves-root=$T/s$n --prefs-dir=$T/p$n quit_s=1500 wait_s=900 home_s=400 min_free_mb=700 place=$place > $O/run$n.log 2>&1
RUN 5 region=1 place=city:imperial exit 137 372 s
RUN 6 pf_read_bench n=20 exit 0 9 s
```

Run 1, every line that begins with M or SCRIPT ERROR:
```
M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
M before (home) |  | static 1171 (peak so far 1172) video 0 (peak 0) buffers 0 textures 0 | nodes 3597 objects 12501
M    card buffers found 5 MB: ["0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]", "0 weapon_l/Weapon_longbow/Mesh  [LivingValley]"]
```

Run 2, every line that begins with M or SCRIPT ERROR:
```
M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
M before (home) |  | static 2161 (peak so far 2196) video 0 (peak 0) buffers 0 textures 0 | nodes 6838 objects 26727
M    card buffers found 12 MB: ["7 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[278, "pages"], [278, "_all_blocks"], [278, "_near_blocks"], [278, "_quads"], [218, "site_runs"], [40, "look"], [38, "places"], [38, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[270, "_surfs"], [112, "_prefabs"], [37, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [38, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 201 in the country's plan, 138 within 600 m of the player, 211 grown; growth or cache read median 109 ms, one in ten over 603, worst 5588; packed away 0 MB
M    prefabs 211, with their own mesh still 10; live blocks 34
```

Run 3, every line that begins with M or SCRIPT ERROR:
```
M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
M before (home) |  | static 2251 (peak so far 2434) video 0 (peak 0) buffers 0 textures 0 | nodes 6838 objects 26775
M    card buffers found 12 MB: ["7 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[278, "pages"], [278, "_all_blocks"], [278, "_near_blocks"], [278, "_quads"], [219, "site_runs"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[331, "_surfs"], [100, "_prefabs"], [37, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 226 in the country's plan, 138 within 600 m of the player, 236 grown; growth or cache read median 83 ms, one in ten over 468, worst 6709; packed away 0 MB
M    prefabs 236, with their own mesh still 10; live blocks 34
M place village:hearthfolk hearthfolk village, 34 buildings, 652 m from home
M whole: true
M in the place |  | static 2370 (peak so far 2487) video 0 (peak 0) buffers 0 textures 0 | nodes 6532 objects 30348
M    card buffers found 13 MB: ["8 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[316, "pages"], [316, "_all_blocks"], [316, "_quads"], [225, "_near_blocks"], [197, "site_runs"], [196, "_commit"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[331, "_surfs"], [100, "_prefabs"], [50, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 226 in the country's plan, 67 within 600 m of the player, 238 grown; growth or cache read median 83 ms, one in ten over 468, worst 6709; packed away 0 MB
M    prefabs 238, with their own mesh still 12; live blocks 26
M after leaving |  | static 2385 (peak so far 2487) video 0 (peak 0) buffers 0 textures 0 | nodes 6978 objects 29836
M    card buffers found 13 MB: ["8 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[344, "pages"], [344, "_all_blocks"], [344, "_near_blocks"], [344, "_quads"], [314, "_commit"], [254, "site_runs"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[331, "_surfs"], [100, "_prefabs"], [50, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 226 in the country's plan, 138 within 600 m of the player, 238 grown; growth or cache read median 83 ms, one in ten over 468, worst 6709; packed away 0 MB
M    prefabs 238, with their own mesh still 12; live blocks 40
```

Run 4, every line that begins with M or SCRIPT ERROR:
```
M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
M before (home) |  | static 2229 (peak so far 2749) video 0 (peak 0) buffers 0 textures 0 | nodes 6838 objects 26888
M    card buffers found 12 MB: ["7 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[280, "pages"], [280, "_all_blocks"], [280, "_near_blocks"], [280, "_quads"], [221, "site_runs"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[322, "_surfs"], [114, "_prefabs"], [37, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 284 in the country's plan, 172 within 600 m of the player, 294 grown; growth or cache read median 73 ms, one in ten over 440, worst 3479; packed away 0 MB
M    prefabs 294, with their own mesh still 10; live blocks 34
M place town:fjordfolk fjordfolk town, 92 buildings, 652 m from home
M whole: true
M in the place |  | static 2440 (peak so far 2749) video 0 (peak 0) buffers 0 textures 0 | nodes 6369 objects 34342
M    card buffers found 17 MB: ["12 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[319, "pages"], [319, "_all_blocks"], [319, "_quads"], [228, "_near_blocks"], [199, "_commit"], [199, "site_runs"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[322, "_surfs"], [115, "_prefabs"], [63, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 284 in the country's plan, 142 within 600 m of the player, 304 grown; growth or cache read median 56 ms, one in ten over 437, worst 3479; packed away 0 MB
M    prefabs 304, with their own mesh still 20; live blocks 23
M after leaving |  | static 2438 (peak so far 2749) video 0 (peak 0) buffers 0 textures 0 | nodes 6896 objects 32854
M    card buffers found 17 MB: ["12 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[347, "pages"], [347, "_all_blocks"], [347, "_near_blocks"], [347, "_commit"], [347, "_quads"], [257, "site_runs"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[322, "_surfs"], [115, "_prefabs"], [63, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 284 in the country's plan, 172 within 600 m of the player, 304 grown; growth or cache read median 56 ms, one in ten over 437, worst 3479; packed away 0 MB
M    prefabs 304, with their own mesh still 20; live blocks 41
```

Run 5, every line that begins with M or SCRIPT ERROR:
```
M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
M before (home) |  | static 2349 (peak so far 3073) video 0 (peak 0) buffers 0 textures 0 | nodes 6834 objects 27151
M    card buffers found 12 MB: ["7 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[281, "pages"], [281, "_all_blocks"], [281, "_near_blocks"], [281, "_quads"], [222, "site_runs"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[462, "_surfs"], [102, "_prefabs"], [37, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 335 in the country's plan, 182 within 600 m of the player, 345 grown; growth or cache read median 54 ms, one in ten over 1142, worst 2856; packed away 0 MB
M    prefabs 345, with their own mesh still 10; live blocks 34
M place city:imperial imperial city, 164 buildings, 652 m from home
M whole: true
M in the place |  | static 2534 (peak so far 3073) video 0 (peak 0) buffers 0 textures 0 | nodes 6380 objects 33951
M    card buffers found 28 MB: ["23 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[319, "pages"], [319, "_all_blocks"], [319, "_quads"], [228, "_near_blocks"], [199, "_commit"], [199, "site_runs"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[462, "_surfs"], [102, "_prefabs"], [48, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 335 in the country's plan, 199 within 600 m of the player, 364 grown; growth or cache read median 40 ms, one in ten over 1043, worst 2856; packed away 0 MB
M    prefabs 364, with their own mesh still 29; live blocks 24
M after leaving |  | static 2502 (peak so far 3073) video 0 (peak 0) buffers 0 textures 0 | nodes 6569 objects 30334
M    card buffers found 28 MB: ["23 site kit: prefab meshes kept", "0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]"]
M    pager keeps (MB): [[351, "pages"], [351, "_all_blocks"], [351, "_near_blocks"], [351, "_commit"], [351, "_quads"], [261, "site_runs"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[462, "_surfs"], [102, "_prefabs"], [48, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 335 in the country's plan, 182 within 600 m of the player, 364 grown; growth or cache read median 40 ms, one in ten over 1043, worst 2856; packed away 0 MB
M    prefabs 364, with their own mesh still 29; live blocks 35
```

Run 6, every line that begins with M or SCRIPT ERROR:
```
M finished houses on disk: 0, 0.0 MB
M nothing to read: start a journey once first
```

test_ways_ridden, the lines asked for (9 leading blanks, the gates line, the sums and any FAIL):
```
set=2: 1 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (11 gates gone through)
         gate: a slope of 0.33 in a metre at (522.0, -197.2), hearthfolk village hamlet_3 [near: ]
FAIL gate: 1 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 1 places in all
SUMMARY 1 FAILED
set=4: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (7 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 4: 0 places in all
SUMMARY PASS
set=5: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (5 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 5: 0 places in all
SUMMARY PASS
set=6: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (0 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 6: 0 places in all
SUMMARY PASS
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| six_measurements | PASS | 1111 | 3.8 |  |
| test_ways_ridden:set=2 | **FAIL** (exit 1) | 308 | 2.9 |  |
| test_ways_ridden:set=4 | PASS | 321 | 2.4 |  |
| test_ways_ridden:set=5 | PASS | 317 | 2.7 |  |
| test_ways_ridden:set=6 | PASS | 250 | 2.3 |  |

```
test_ways_ridden:set=2
  FAIL gate: 1 places a cart would stop at
```
