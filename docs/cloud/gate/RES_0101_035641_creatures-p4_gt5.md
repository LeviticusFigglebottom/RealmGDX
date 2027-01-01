# Result 0101_035641_creatures-p4_gt5 (FINAL, 05:59 UTC, by GT5; 1 of 1)
- taken by GT5, 2027-01-01 04:40 UTC
- branch: claude/prod-creatures-crag2-p4 @ ceff3ae1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hall_steps | **red** (exit 1) | 474 | 3.9 | 0 | 0 |

### test_hall_steps: failing lines
```
  [FAIL] HS1 cult_shrine: 2.85 m from the ground and 0.75 m up, a ghoul: 0 blows begun, 0 landed, 3.1 m off at the end
  [FAIL] HS1 dragon_roost: 2.75 m from the ground and 1.12 m up, a serpent_cult: 0 blows begun, 0 landed, 3.1 m off at the end
  [FAIL] HS1 ice_cavern: 17.64 m from the ground and 0.94 m up, a ice_wight: 0 blows begun, 0 landed, 9.7 m off at the end
  [FAIL] HS1 smugglers_cove: 11.30 m from the ground and 0.50 m up, a giant_rat: 0 blows begun, 0 landed, 3.1 m off at the end
SUMMARY: 54/58 PASS, 4 FAIL
```

### test_hall_steps: the whole log, as asked
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  barrow: 1425 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 0.75 m
  [PASS] HS1 barrow: 0.75 m from the ground and 0.38 m up, a ghoul: 15 blows begun, 15 landed, 1.6 m off at the end
  [PASS] HS2 barrow: its feet stay on the ground (0 steps off it)
  [PASS] HS3 planted: three metres over everybody no blow lands: 0
  beast_nest: 3318 places to jump up to, 8 of them more than 1.3 m from the ground, the worst 1.38 m
  [PASS] HS1 beast_nest: 1.38 m from the ground and 0.50 m up, a wolf: 18 blows begun, 17 landed, 1.7 m off at the end
  [PASS] HS2 beast_nest: its feet stay on the ground (0 steps off it)
  blight: 3836 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.25 m
  [PASS] HS1 blight: 1.25 m from the ground and 0.75 m up, a blight_hound: 19 blows begun, 18 landed, 1.8 m off at the end
  [PASS] HS2 blight: its feet stay on the ground (0 steps off it)
  catacomb: 1152 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 0.75 m
  [PASS] HS1 catacomb: 0.75 m from the ground and 0.56 m up, a mummy: 15 blows begun, 15 landed, 1.7 m off at the end
  [PASS] HS2 catacomb: its feet stay on the ground (0 steps off it)
  cave: 1716 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.12 m
  [PASS] HS1 cave: 1.12 m from the ground and 0.69 m up, a cave_bear: 13 blows begun, 13 landed, 1.8 m off at the end
  [PASS] HS2 cave: its feet stay on the ground (0 steps off it)
  crypt: 2649 places to jump up to, 13 of them more than 1.3 m from the ground, the worst 1.50 m
  [PASS] HS1 crypt: 1.50 m from the ground and 0.44 m up, a revenant_soldier: 14 blows begun, 14 landed, 1.9 m off at the end
  [PASS] HS2 crypt: its feet stay on the ground (0 steps off it)
  cult_shrine: 1544 places to jump up to, 128 of them more than 1.3 m from the ground, the worst 2.85 m
  [FAIL] HS1 cult_shrine: 2.85 m from the ground and 0.75 m up, a ghoul: 0 blows begun, 0 landed, 3.1 m off at the end
  [PASS] HS2 cult_shrine: its feet stay on the ground (0 steps off it)
  delve_hold: 1375 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.01 m
  [PASS] HS1 delve_hold: 1.01 m from the ground and 0.81 m up, a cave_bear: 13 blows begun, 13 landed, 1.9 m off at the end
  [PASS] HS2 delve_hold: its feet stay on the ground (0 steps off it)
  dragon_roost: 13157 places to jump up to, 2235 of them more than 1.3 m from the ground, the worst 2.75 m
  [FAIL] HS1 dragon_roost: 2.75 m from the ground and 1.12 m up, a serpent_cult: 0 blows begun, 0 landed, 3.1 m off at the end
  [PASS] HS2 dragon_roost: its feet stay on the ground (0 steps off it)
  fey_hollow: 2387 places to jump up to, 12 of them more than 1.3 m from the ground, the worst 1.44 m
  [PASS] HS1 fey_hollow: 1.44 m from the ground and 0.69 m up, a wolf: 18 blows begun, 18 landed, 1.9 m off at the end
  [PASS] HS2 fey_hollow: its feet stay on the ground (0 steps off it)
  flooded_depth: 13653 places to jump up to, 7085 of them more than 1.3 m from the ground, the worst 18.01 m
  [PASS] HS1 flooded_depth: 18.01 m from the ground and 0.44 m up, a drowned_dead: 0 blows begun, 0 landed, 5.0 m off at the end, out of sight
  [PASS] HS2 flooded_depth: its feet stay on the ground (0 steps off it)
  geode: 4472 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.13 m
  [PASS] HS1 geode: 1.13 m from the ground and 1.12 m up, a shard_wraith: 13 blows begun, 13 landed, 2.0 m off at the end
  [PASS] HS2 geode: its feet stay on the ground (0 steps off it)
  haunted_manor: 1631 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.03 m
  [PASS] HS1 haunted_manor: 1.03 m from the ground and 0.81 m up, a gloom_moth: 17 blows begun, 16 landed, 1.6 m off at the end
  [PASS] HS2 haunted_manor: its feet stay on the ground (0 steps off it)
  ice_cavern: 10955 places to jump up to, 5132 of them more than 1.3 m from the ground, the worst 17.64 m
  [FAIL] HS1 ice_cavern: 17.64 m from the ground and 0.94 m up, a ice_wight: 0 blows begun, 0 landed, 9.7 m off at the end
  [PASS] HS2 ice_cavern: its feet stay on the ground (0 steps off it)
  insect_hive: 1600 places to jump up to, 5 of them more than 1.3 m from the ground, the worst 1.44 m
  [PASS] HS1 insect_hive: 1.44 m from the ground and 0.38 m up, a wolf: 18 blows begun, 18 landed, 1.8 m off at the end
  [PASS] HS2 insect_hive: its feet stay on the ground (0 steps off it)
  lair: 11357 places to jump up to, 804 of them more than 1.3 m from the ground, the worst 2.44 m
  [PASS] HS1 lair: 2.44 m from the ground and 1.12 m up, a wolf: 17 blows begun, 17 landed, 2.3 m off at the end
  [PASS] HS2 lair: its feet stay on the ground (0 steps off it)
  lava_depth: 9546 places to jump up to, 6616 of them more than 1.3 m from the ground, the worst 10.63 m
  [PASS] HS1 lava_depth: 10.63 m from the ground and 0.31 m up, a cave_bear: 12 blows begun, 12 landed, 1.7 m off at the end
  [PASS] HS2 lava_depth: its feet stay on the ground (0 steps off it)
  mine: 1412 places to jump up to, 1 of them more than 1.3 m from the ground, the worst 1.44 m
  [PASS] HS1 mine: 1.44 m from the ground and 0.50 m up, a deserters: 17 blows begun, 17 landed, 1.7 m off at the end
  [PASS] HS2 mine: its feet stay on the ground (0 steps off it)
  oubliette: 492 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 0.69 m
  [PASS] HS1 oubliette: 0.69 m from the ground and 0.44 m up, a bandit: 18 blows begun, 18 landed, 1.8 m off at the end
  [PASS] HS2 oubliette: its feet stay on the ground (0 steps off it)
  ruin_hideout: 2056 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.11 m
  [PASS] HS1 ruin_hideout: 1.11 m from the ground and 1.12 m up, a giant_rat: 19 blows begun, 18 landed, 1.7 m off at the end
  [PASS] HS2 ruin_hideout: its feet stay on the ground (0 steps off it)
  sewer: 782 places to jump up to, 18 of them more than 1.3 m from the ground, the worst 2.05 m
  [PASS] HS1 sewer: 2.05 m from the ground and 0.31 m up, a wreckers: 17 blows begun, 17 landed, 1.9 m off at the end
  [PASS] HS2 sewer: its feet stay on the ground (0 steps off it)
  siege_tunnel: 1146 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.06 m
  [PASS] HS1 siege_tunnel: 1.06 m from the ground and 0.81 m up, a hedge_goblin: 17 blows begun, 17 landed, 1.6 m off at the end
  [PASS] HS2 siege_tunnel: its feet stay on the ground (0 steps off it)
  smugglers_cove: 7492 places to jump up to, 3970 of them more than 1.3 m from the ground, the worst 11.30 m
  [FAIL] HS1 smugglers_cove: 11.30 m from the ground and 0.50 m up, a giant_rat: 0 blows begun, 0 landed, 3.1 m off at the end
  [PASS] HS2 smugglers_cove: its feet stay on the ground (0 steps off it)
  spire: 420 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 0.94 m
  [PASS] HS1 spire: 0.94 m from the ground and 0.56 m up, a bone_cult: 17 blows begun, 16 landed, 1.5 m off at the end
  [PASS] HS2 spire: its feet stay on the ground (0 steps off it)
  sunken_temple: 1649 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 0.75 m
  [PASS] HS1 sunken_temple: 0.75 m from the ground and 0.38 m up, a serpent_cult: 16 blows begun, 16 landed, 1.5 m off at the end
  [PASS] HS2 sunken_temple: its feet stay on the ground (0 steps off it)
  vault_library: 1020 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 0.69 m
  [PASS] HS1 vault_library: 0.69 m from the ground and 0.44 m up, a grave_robbers: 18 blows begun, 17 landed, 1.8 m off at the end
  [PASS] HS2 vault_library: its feet stay on the ground (0 steps off it)
  warren: 3191 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 1.27 m
  [PASS] HS1 warren: 1.27 m from the ground and 0.38 m up, a giant_rat: 19 blows begun, 19 landed, 1.3 m off at the end
  [PASS] HS2 warren: its feet stay on the ground (0 steps off it)
  ziggurat: 1705 places to jump up to, 0 of them more than 1.3 m from the ground, the worst 0.69 m
  [PASS] HS1 ziggurat: 0.69 m from the ground and 0.69 m up, a were_jaguar: 18 blows begun, 18 landed, 1.7 m off at the end
  [PASS] HS2 ziggurat: its feet stay on the ground (0 steps off it)
  [PASS] HS3 was played
SUMMARY: 54/58 PASS, 4 FAIL

```
