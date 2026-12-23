# Result 1223_005525_worldgen (part, 01:17 UTC)
- branch: claude/prod-worldgen2 @ 6ea82415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 3 pass, 1 red; SCRIPT ERROR 0; leaks at exit: none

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
| test_ways_ridden:set=2 | **FAIL** (exit 1) | 308 | 2.9 |  |
| test_ways_ridden:set=4 | PASS | 321 | 2.4 |  |
| test_ways_ridden:set=5 | PASS | 317 | 2.7 |  |
| test_ways_ridden:set=6 | PASS | 250 | 2.3 |  |

```
test_ways_ridden:set=2
  FAIL gate: 1 places a cart would stop at
```

To come: six_measurements
