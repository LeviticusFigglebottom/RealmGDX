# Result 0101_133944_worldgen-k2-p4_gt3 (part, 1 to come, 15:04 UTC, by GT3)
- branch: claude/prod-worldgen-five-try55-p4 @ 86f7e759f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_town_every_house_only_b.** Whoever takes one of these: name it in your RES file, and it leaves this list.

```

```

**GT3 has the whole of this list, on 86f7e759f4. gdx/ is byte for byte that of 2d7792696c, from which this voxel library was built, so it is the library of this sha.**
test_every_people takes `-- only=...`, not `--only=...`; with two dashes it would have run all ten peoples. GT3 runs it with `only=`.

**test_town_every_house, word at 14:24 UTC: NOT ONE SCRIPT ERROR in 41 minutes, the ice's fault is cured.** GT3's machine then ran out of memory and killed it in the second place (GT3's fault, a data check beside it); that place runs again alone (only=b). What it had said by then, RED in two rows:
- EHa2, Draamere (a city of the canopy_kin): two of 58 doors have no card: `The Sign of the Peel (bakery): no card: '[@interact] Trade with Hola Tilu-piko'` and `Haku's School (academy): no card: '[@interact] Trade with Haku Belo-kemo'`. All else in Draamere green.
- EHb1, Yrestead (a town of the fenfolk): one of 43 houses of a trade is dark, a farmstead.

**test_home_place, still running, word at 14:36 UTC: A FILE IS MISSING ON 86f7e759f4.** HomePlace now reads its roles from the theme, `towns/home_roles.json` (const ROLES), and no file of that name is in the commit. So `ThemeData.table(ROLES)` is empty: SCRIPT ERROR `Invalid access to property or key 'kinds' on a base object of type 'Dictionary'` at home_place.gd:92 (HomePlace.town), then the test's own errors for 'places', and **HP2b RED: the basin answers with no places**. On 2d7792696c the suite was green.

**test_every_people (hearthfolk, fjordfolk, imperial, clanfolk, fenfolk), 14:37 UTC:** no script error, all places laid, everybody housed. RED only in EP4. Rosiador Pit's common ground is there for all ten, as known. **Two faults beside it are new to this list**, each the same in the poor and the rich country:
- fjordfolk: Fenothas, hamlet_4: barrels at (-468.1, 1290.9) name an owner that is not there (settlement_hamlet_4_b197)
- imperial: Fenothas Wood, hamlet_12, quarter q0 saw_yard: 3 houses round it, 4 to 9 is right

test_home_place: its `_run` broke off at the script error in line 38 and the process stood still from then on; GT3 stopped it at 14:52 UTC.

test_look_map and test_every_script_loads GREEN. Still to come: test_town_every_house only=b.

**Every line, whole, of the runs that have ended:**

test_every_people_only_hearthfolk_fjordfolk_imperial_clanfolk_fenfolk
```
PASS EP0 10 peoples: ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "steppe_riders", "wellfolk", "canopy_kin", "hedgefolk", "forgefolk"]
PASS EP1 hearthfolk, poor: no script error
PASS EP2 hearthfolk, poor: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 hearthfolk, poor: 981 people, each in a house that stands
FAIL EP4 hearthfolk, poor: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 hearthfolk, rich: no script error
PASS EP2 hearthfolk, rich: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 hearthfolk, rich: 1083 people, each in a house that stands
FAIL EP4 hearthfolk, rich: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 fjordfolk, poor: no script error
PASS EP2 fjordfolk, poor: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 fjordfolk, poor: 1094 people, each in a house that stands
FAIL EP4 fjordfolk, poor: nothing at fault  [["Fenothas: prop hamlet_4: barrels at (-468.1, 1290.9) names an owner that is not there (settlement_hamlet_4_b197)", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 fjordfolk, rich: no script error
PASS EP2 fjordfolk, rich: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 fjordfolk, rich: 1245 people, each in a house that stands
FAIL EP4 fjordfolk, rich: nothing at fault  [["Fenothas: prop hamlet_4: barrels at (-468.1, 1290.9) names an owner that is not there (settlement_hamlet_4_b197)", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 imperial, poor: no script error
PASS EP2 imperial, poor: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 imperial, poor: 1084 people, each in a house that stands
FAIL EP4 imperial, poor: nothing at fault  [["Fenothas Wood: hamlet_12 quarter q0 saw_yard: 3 houses round it, [4.0, 9.0] is right", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 imperial, rich: no script error
PASS EP2 imperial, rich: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 imperial, rich: 1196 people, each in a house that stands
FAIL EP4 imperial, rich: nothing at fault  [["Fenothas Wood: hamlet_12 quarter q0 saw_yard: 3 houses round it, [4.0, 9.0] is right", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 clanfolk, poor: no script error
PASS EP2 clanfolk, poor: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 clanfolk, poor: 960 people, each in a house that stands
FAIL EP4 clanfolk, poor: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 clanfolk, rich: no script error
PASS EP2 clanfolk, rich: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 clanfolk, rich: 1065 people, each in a house that stands
FAIL EP4 clanfolk, rich: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 fenfolk, poor: no script error
PASS EP2 fenfolk, poor: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 fenfolk, poor: 881 people, each in a house that stands
FAIL EP4 fenfolk, poor: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP1 fenfolk, rich: no script error
PASS EP2 fenfolk, rich: 15 places laid of 15, { "village": 3, "hamlet": 10, "metropolis": 1, "town": 1 }
PASS EP3 fenfolk, rich: 1099 people, each in a house that stands
FAIL EP4 fenfolk, rich: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)"]]
PASS EP5 a seat without a wall has a line round its ground
PASS EP6 and keeps its ground, where one with a wall is drawn in to its houses
test_every_people: FAIL (10)
```

test_every_script_loads
```
PASS ES0 4416 scripts load  []
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

test_home_place
```
PASS HP2 a journey that asks for nothing begins in the basin
     GDScript backtrace (most recent call first):
         [0] cached_json (res://themes/theme_data.gd:165)
         [1] table (res://themes/theme_data.gd:175)
         [2] basin (res://world/settlement/home_place.gd:74)
         [3] of (res://world/settlement/home_place.gd:18)
         [4] _run (res://world/settlement/tests/test_home_place.gd:27)
FAIL HP2b the basin answers with its own places  [[]]
SCRIPT ERROR: Invalid access to property or key 'kinds' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] town (res://world/settlement/home_place.gd:92)
              [1] of (res://world/settlement/home_place.gd:18)
              [2] _run (res://world/settlement/tests/test_home_place.gd:36)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/tests/test_home_place.gd:37)
              [1] _run (res://world/settlement/tests/test_home_place.gd:37)
SCRIPT ERROR: Invalid access to property or key 'kind' on a base object of type 'Dictionary'.
          GDScript backtrace (most recent call first):
              [0] _run (res://world/settlement/tests/test_home_place.gd:38)
```

test_look_map
```
PASS LM0 number 3: the kernel makes the map
PASS LM4 number 3: a texel can be asked for while the map is being made
PASS LM4b and it is the same map afterwards
PASS LM1 number 3: 640 x 640 texels, the kernel's and the script's the same (0 unlike); kernel 168 ms, script 6583 ms; 109eb73dbac8eddf
PASS LM2 number 3: one worker alone makes the same map (165 ms)
PASS LM3 planted: one texel that differs is caught
PASS LM0 number 4: the kernel makes the map
PASS LM4 number 4: a texel can be asked for while the map is being made
PASS LM4b and it is the same map afterwards
PASS LM1 number 4: 2176 x 2176 texels, the kernel's and the script's the same (0 unlike); kernel 1219 ms, script 45768 ms; 88709f24a986ad4a
PASS LM2 number 4: one worker alone makes the same map (1284 ms)
PASS LM3 planted: one texel that differs is caught
PASS LM0 number 5: the kernel makes the map
PASS LM4 number 5: a texel can be asked for while the map is being made
PASS LM4b and it is the same map afterwards
PASS LM1 number 5: 2176 x 2176 texels, the kernel's and the script's the same (0 unlike); kernel 1257 ms, script 39189 ms; e3acf3c5e49c4f73
PASS LM2 number 5: one worker alone makes the same map (1334 ms)
PASS LM3 planted: one texel that differs is caught
test_look_map: PASS
```

2 pass, 2 not; SCRIPT ERROR lines 10; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_people_only_hearthfolk_fjordfolk_imperial_clanfolk_fenfolk | **red** | 550 | 3.7 | 2 |
| test_every_script_loads | PASS | 170 | 3.6 | 2 |
| test_home_place | **red** | 1393 | 3.7 | 2 |
| test_look_map | PASS | 262 | 3.9 | 2 |

test_every_people_only_hearthfolk_fjordfolk_imperial_clanfolk_fenfolk:
```
FAIL EP4 hearthfolk, poor: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 
FAIL EP4 hearthfolk, rich: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 
FAIL EP4 fjordfolk, poor: nothing at fault  [["Fenothas: prop hamlet_4: barrels at (-468.1, 1290.9) names an owner that is not there (settlement_hamlet_4_b197)", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wid
FAIL EP4 fjordfolk, rich: nothing at fault  [["Fenothas: prop hamlet_4: barrels at (-468.1, 1290.9) names an owner that is not there (settlement_hamlet_4_b197)", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wid
FAIL EP4 imperial, poor: nothing at fault  [["Fenothas Wood: hamlet_12 quarter q0 saw_yard: 3 houses round it, [4.0, 9.0] is right", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1
FAIL EP4 imperial, rich: nothing at fault  [["Fenothas Wood: hamlet_12 quarter q0 saw_yard: 3 houses round it, [4.0, 9.0] is right", "Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1
FAIL EP4 clanfolk, poor: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.
FAIL EP4 clanfolk, rich: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.
FAIL EP4 fenfolk, poor: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2
FAIL EP4 fenfolk, rich: nothing at fault  [["Rosiador Pit: hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2
test_every_people: FAIL (10)
```

test_home_place:
```
FAIL HP2b the basin answers with its own places  [[]]
SCRIPT ERROR: Invalid access to property or key 'kinds' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'places' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'kind' on a base object of type 'Dictionary'.
```
