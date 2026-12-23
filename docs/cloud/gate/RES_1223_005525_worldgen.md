# Result 1223_005525_worldgen (part, 01:14 UTC)
- branch: claude/prod-worldgen2 @ 6ea82415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 2 red; SCRIPT ERROR 0; leaks at exit: none

The six measurements, one after the other, one user folder for all (4 cores; the shells may use 13.4 GB of 15; at most two other test jobs beside):
```
user folder files before run 1: 0
               total        used        free      shared  buff/cache   available
Mem:           16087         597       15130          16         631       15489
4
/home/user/gt/logs/memwalk.sh: line 5:  3949 Killed                  REALM_REGION=$reg $G --headless --path $W --script res://world/region/tools/memory_walk.gd -- --saves-root=$T/s$n --prefs-dir=$T/p$n quit_s=1500 wait_s=900 home_s=400 min_free_mb=700 place=$place > $O/run$n.log 2>&1
RUN 1 region=0 place=home exit 137 123 s
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
M before (home) |  | static 1171 (peak so far 1172) video 0 (peak 0) buffers 0 textures 0 | nodes 3597 objects 12501
M    card buffers found 5 MB: ["0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]", "0 weapon_l/Weapon_longbow/Mesh  [LivingValley]"]
```

Run 1, every line that begins with M or SCRIPT ERROR:
```
M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
M before (home) |  | static 1171 (peak so far 1172) video 0 (peak 0) buffers 0 textures 0 | nodes 3597 objects 12501
M    card buffers found 5 MB: ["0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWaypostD/WaypostVisualRoot/Baked  [LivingValley]", "0 weapon_l/Weapon_longbow/Mesh  [LivingValley]"]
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
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| six_measurements | **FAIL** (exit 1) | 124 | 2.4 |  |
| test_ways_ridden:set=2 | **FAIL** (exit 1) | 308 | 2.9 |  |
| test_ways_ridden:set=4 | PASS | 321 | 2.4 |  |
| test_ways_ridden:set=5 | PASS | 317 | 2.7 |  |

```
six_measurements
  M menu |  | static 695 (peak so far 695) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6486
  M    card buffers found 0 MB: ["0 Stage/Hero/Skin  [MainMenu]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/torso/Mesh  [MainMenu]", "0 torso/head/Mesh  [MainMenu]", "0 Body/hips/Mesh  [MainMenu]", "0 torso/upper_arm_r/Mesh  [MainMenu]", "0 torso/upper_arm_l/Mesh  [MainMenu]", "0 hips/upper_leg_r/Mesh  [MainMenu]", "0 upper_leg_r/lower_leg_r/Mesh  [MainMenu]", "0 hips/upper_leg_l/Mesh  [MainMenu]", "0 upper_leg_l/lower_leg_l/Mesh  [MainMenu]", "0 lower_leg_r/foot_r/Mesh  [MainMenu]", "0 lower_leg_l/foot_l/Mesh  [MainMenu]", "0 lower_arm_r/hand_r/Mesh  [MainMenu]", "0 lower_arm_l/hand_l/Mesh  [MainMenu]", "0 upper_arm_r/lower_arm_r/Mesh  [MainMenu]"]
  M before (home) |  | static 1171 (peak so far 1172) video 0 (peak 0) buffers 0 textures 0 | nodes 3597 objects 12501
  M    card buffers found 5 MB: ["0 Actor/Rig/Skin  [LivingValley]", "0 Fighter_bandit_cleaver/Rig/Skin  [LivingValley]", "0 Fighter_duelist_ser_aldric/Rig/Skin  [LivingValley]", "0 torso/head/Mesh  [LivingValley]", "0 Stage/Hero/Skin  [MainMenu]", "0 Fighter_bandit_skirmisher/Rig/Skin  [LivingValley]", "0 Fighter_bandit_marksman/Rig/Skin  [LivingValley]", "0 hips/torso/Mesh  [LivingValley]", "0 shield_l/Shield_heater_shield/Mesh  [LivingValley]", "0 Body/hips/Mesh  [LivingValley]", "0 HeroPreview/PreviewViewport/Plinth  [MainMenu]", "0 hips/Quiver/Mesh  [LivingValley]", "0 weapon_r/Weapon_great_dane_axe/Mesh  [LivingValley]", "0 weapon_l/Shield_buckler/Mesh  [LivingValley]", "0 RealmTravelWay
test_ways_ridden:set=2
  FAIL gate: 1 places a cart would stop at
```

To come: test_ways_ridden:set=6
