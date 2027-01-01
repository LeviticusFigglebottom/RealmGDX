# Result 0101_133944_worldgen-k2-p4_gt3 (FINAL, 15:52 UTC, by GT3)
- branch: claude/prod-worldgen-five-try55-p4 @ 86f7e759f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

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

test_look_map and test_every_script_loads GREEN.

**test_town_every_house only=b (Yrestead, a town of the fenfolk), 15:52 UTC: no script error in 32 minutes. RED in EHb1, EHb2 and EHb4; EHb3 green.**
```
FAIL EHb1 Yrestead, a town of the fenfolk: 43 houses of a trade, none dark  [["farmstead"]]
FAIL EHb2 Yrestead: every one of 43 doors has its keeper and its words  [["The Sign of the Peel (bakery): no card: \'[@interact] Trade with Eelrt van Nijwerd\'", "Annea\'s Loupe (goldsmith): no card: \'[@interact] Trade with Annea Sjostra\'", "The Lamp and Pillow (inn): no card: \'[@interact] Trade with Aarke ter Zoutdam\'", "Hilke\'s Livery (stable): no card: \'[@interact] Trade with Hilke van Aalmere\'"]]
FAIL EHb4 Yrestead: what was not used was shut all day by its hours or the rest day  [["tavern 12-01", "goldsmith 09-17", "tavern 12-01", "general_shop 07-18 rest day", "smith 06-18 rest day", "warehouse 06-19 rest day"]; unexplained ["Douwe\'s Alehouse", "Annea\'s Loupe", "The Bent Nail"]]
```
In both places (EHa2 two doors, EHb2 four) it is the same picture: where the card is asked for, the key reads `[@interact] Trade with <the keeper>`, and no card opens. The row's own words, not looked into further. Of EHb4's three, Annea's Loupe is also one of the four without a card.
**FINAL.**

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

test_town_every_house_only_b
```
ERROR: VoxelCraft.build_prop: nobody makes a 'charcoal_clearing', a camp fire stands in its place
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:1026)
       [1] _grow (res://world/grammar/voxel_craft_job.gd:130)
ERROR: VoxelCraft.build_prop: nobody makes a 'orchard_plot', a camp fire stands in its place
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:1026)
       [1] _grow (res://world/grammar/voxel_craft_job.gd:130)
ERROR: VoxelCraft.build_prop: nobody makes a 'hunters_leanto', a camp fire stands in its place
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:1026)
       [1] _grow (res://world/grammar/voxel_craft_job.gd:130)
PASS EH0 New Journey (seed 3) boots, with 2 places of peoples not met yet  [["Draamere, a city of the canopy_kin", "Yrestead, a town of the fenfolk"]]
FAIL EHb1 Yrestead, a town of the fenfolk: 43 houses of a trade, none dark  [["farmstead"]]
ValleyWorld arrival: a plant stands at (-38.33, 25.21, -259.06); set down beside it at (-37.58, 25.09, -259.06)
ValleyWorld arrival: a plant stands at (-38.35, 25.21, -259.17); set down beside it at (-37.60, 25.09, -259.17)
ValleyWorld arrival: a plant stands at (-38.36, 25.21, -259.29); set down beside it at (-37.61, 25.09, -259.29)
ValleyWorld arrival: a plant stands at (-38.38, 25.21, -259.40); set down beside it at (-37.63, 25.09, -259.40)
ValleyWorld arrival: a plant stands at (-38.40, 25.21, -259.52); set down beside it at (-37.65, 25.09, -259.52)
ValleyWorld arrival: a plant stands at (-38.42, 25.21, -259.63); set down beside it at (-37.67, 25.09, -259.63)
ValleyWorld arrival: a plant stands at (-38.44, 25.21, -259.75); set down beside it at (-37.69, 25.09, -259.75)
ValleyWorld arrival: a plant stands at (-38.45, 25.21, -259.86); set down beside it at (-37.70, 25.09, -259.86)
ValleyWorld arrival: a plant stands at (-38.47, 25.21, -259.98); set down beside it at (-37.72, 25.09, -259.98)
ValleyWorld arrival: a plant stands at (-40.46, 24.60, -272.66); set down beside it at (-39.71, 24.49, -272.66)
ValleyWorld arrival: a plant stands at (-40.48, 24.59, -272.77); set down beside it at (-39.73, 24.49, -272.77)
ValleyWorld arrival: a plant stands at (-40.50, 24.59, -272.89); set down beside it at (-39.75, 24.49, -272.89)
ValleyWorld arrival: a plant stands at (-40.51, 24.58, -273.00); set down beside it at (-39.76, 24.48, -273.00)
ValleyWorld arrival: a plant stands at (-40.53, 24.58, -273.12); set down beside it at (-39.78, 24.48, -273.12)
ValleyWorld arrival: a plant stands at (-40.55, 24.57, -273.23); set down beside it at (-39.80, 24.47, -273.23)
ValleyWorld arrival: a plant stands at (-40.57, 24.57, -273.35); set down beside it at (-39.82, 24.47, -273.35)
ValleyWorld arrival: a plant stands at (-40.59, 24.56, -273.46); set down beside it at (-39.84, 24.46, -273.46)
ValleyWorld arrival: a plant stands at (-40.61, 24.56, -273.58); set down beside it at (-39.86, 24.46, -273.58)
ValleyWorld arrival: a plant stands at (-41.69, 24.13, -280.49); set down beside it at (-41.04, 24.07, -280.12)
ValleyWorld arrival: a plant stands at (-41.71, 24.12, -280.61); set down beside it at (-41.06, 24.06, -280.23)
ValleyWorld arrival: a plant stands at (-41.73, 24.11, -280.72); set down beside it at (-41.35, 24.09, -280.07)
ValleyWorld arrival: a plant stands at (-41.74, 24.11, -280.84); set down beside it at (-41.37, 24.08, -280.19)
ValleyWorld arrival: a plant stands at (-41.76, 24.10, -280.95); set down beside it at (-41.76, 24.10, -280.20)
ValleyWorld arrival: a plant stands at (-46.99, 20.88, -314.26); set down beside it at (-46.24, 20.82, -314.26)
ValleyWorld arrival: a plant stands at (-47.01, 20.88, -314.38); set down beside it at (-46.26, 20.82, -314.38)
ValleyWorld arrival: a plant stands at (-47.02, 20.87, -314.49); set down beside it at (-46.27, 20.82, -314.49)
ValleyWorld arrival: a plant stands at (-47.04, 20.87, -314.61); set down beside it at (-46.29, 20.82, -314.61)
ValleyWorld arrival: a plant stands at (-47.06, 20.87, -314.72); set down beside it at (-46.31, 20.82, -314.72)
ValleyWorld arrival: a plant stands at (-47.08, 20.87, -314.84); set down beside it at (-46.33, 20.81, -314.84)
ValleyWorld arrival: a plant stands at (-47.10, 20.87, -314.95); set down beside it at (-46.35, 20.81, -314.95)
ValleyWorld arrival: a plant stands at (-65.52, 22.35, -432.40); set down beside it at (-64.77, 22.30, -432.40)
ValleyWorld arrival: a plant stands at (-65.54, 22.35, -432.51); set down beside it at (-64.79, 22.30, -432.51)
ValleyWorld arrival: a plant stands at (-65.56, 22.35, -432.63); set down beside it at (-64.81, 22.30, -432.63)
ValleyWorld arrival: a plant stands at (-65.58, 22.35, -432.74); set down beside it at (-64.83, 22.30, -432.74)
ValleyWorld arrival: a plant stands at (-65.59, 22.35, -432.86); set down beside it at (-64.84, 22.30, -432.86)
ValleyWorld arrival: a plant stands at (-65.61, 22.35, -432.97); set down beside it at (-64.86, 22.30, -432.97)
ValleyWorld arrival: a plant stands at (-65.63, 22.35, -433.09); set down beside it at (-64.88, 22.30, -433.09)
ValleyWorld arrival: a plant stands at (-65.65, 22.35, -433.20); set down beside it at (-64.90, 22.30, -433.20)
ValleyWorld arrival: a plant stands at (-65.67, 22.35, -433.32); set down beside it at (-66.32, 22.30, -432.94)
ValleyWorld arrival: a plant stands at (-65.68, 22.35, -433.44); set down beside it at (-66.33, 22.30, -433.06)
ValleyWorld arrival: a plant stands at (-65.70, 22.35, -433.55); set down beside it at (-66.08, 22.30, -432.90)
ValleyWorld arrival: a plant stands at (-65.72, 22.35, -433.67); set down beside it at (-66.10, 22.30, -433.02)
ValleyWorld arrival: a plant stands at (-65.74, 22.35, -433.78); set down beside it at (-66.11, 22.30, -433.13)
ValleyWorld arrival: a plant stands at (-65.76, 22.35, -433.90); set down beside it at (-66.41, 22.30, -433.52)
ValleyWorld arrival: a plant stands at (-65.78, 22.35, -434.01); set down beside it at (-66.42, 22.30, -433.64)
ValleyWorld arrival: a plant stands at (-65.79, 22.35, -434.13); set down beside it at (-66.44, 22.30, -433.75)
ValleyWorld arrival: a plant stands at (-65.81, 22.35, -434.24); set down beside it at (-66.46, 22.30, -433.87)
ValleyWorld arrival: a plant stands at (-65.83, 22.35, -434.36); set down beside it at (-66.48, 22.30, -433.98)
ValleyWorld arrival: a plant stands at (-65.85, 22.35, -434.47); set down beside it at (-66.50, 22.30, -434.10)
ValleyWorld arrival: a plant stands at (-65.87, 22.35, -434.59); set down beside it at (-66.51, 22.30, -434.21)
ValleyWorld arrival: a plant stands at (-65.88, 22.35, -434.70); set down beside it at (-66.53, 22.30, -434.33)
ValleyWorld arrival: a plant stands at (-65.90, 22.35, -434.82); set down beside it at (-66.55, 22.30, -434.44)
ValleyWorld arrival: a plant stands at (-68.36, 22.60, -450.49); set down beside it at (-67.61, 22.55, -450.49)
ValleyWorld arrival: a plant stands at (-68.38, 22.60, -450.61); set down beside it at (-67.63, 22.55, -450.61)
ValleyWorld arrival: a plant stands at (-68.40, 22.60, -450.72); set down beside it at (-67.65, 22.55, -450.72)
ValleyWorld arrival: a plant stands at (-68.41, 22.60, -450.84); set down beside it at (-67.66, 22.55, -450.84)
ValleyWorld arrival: a plant stands at (-68.43, 22.60, -450.95); set down beside it at (-67.68, 22.55, -450.95)
ValleyWorld arrival: a plant stands at (-68.45, 22.60, -451.07); set down beside it at (-67.70, 22.55, -451.07)
ValleyWorld arrival: a plant stands at (-68.47, 22.60, -451.18); set down beside it at (-67.72, 22.55, -451.18)
ValleyWorld arrival: a plant stands at (-68.49, 22.60, -451.30); set down beside it at (-67.74, 22.55, -451.30)
ValleyWorld arrival: a plant stands at (-68.51, 22.60, -451.41); set down beside it at (-67.76, 22.55, -451.41)
ValleyWorld arrival: a plant stands at (-80.55, 23.60, -528.17); set down beside it at (-79.90, 23.55, -527.80)
ValleyWorld arrival: a plant stands at (-80.57, 23.60, -528.29); set down beside it at (-79.92, 23.55, -527.91)
ValleyWorld arrival: a plant stands at (-80.58, 23.60, -528.40); set down beside it at (-80.21, 23.55, -527.75)
ValleyWorld arrival: a plant stands at (-80.60, 23.60, -528.52); set down beside it at (-80.23, 23.55, -527.87)
ValleyWorld arrival: a plant stands at (-80.62, 23.60, -528.63); set down beside it at (-80.62, 23.55, -527.88)
ValleyWorld arrival: a plant stands at (-80.64, 23.60, -528.75); set down beside it at (-80.64, 23.55, -528.00)
ValleyWorld arrival: a plant stands at (-108.01, 26.19, -703.24); set down beside it at (-107.26, 26.17, -703.24)
ValleyWorld arrival: a plant stands at (-108.03, 26.18, -703.36); set down beside it at (-107.28, 26.16, -703.36)
ValleyWorld arrival: a plant stands at (-108.05, 26.17, -703.47); set down beside it at (-107.40, 26.17, -703.10)
ValleyWorld arrival: a plant stands at (-108.07, 26.16, -703.59); set down beside it at (-107.42, 26.16, -703.21)
ValleyWorld arrival: a plant stands at (-108.09, 26.15, -703.70); set down beside it at (-107.71, 26.16, -703.05)
ValleyWorld arrival: a plant stands at (-108.10, 26.14, -703.82); set down beside it at (-107.73, 26.15, -703.17)
ValleyWorld arrival: a plant stands at (-108.12, 26.13, -703.93); set down beside it at (-108.12, 26.14, -703.18)
ValleyWorld arrival: a plant stands at (-108.14, 26.13, -704.05); set down beside it at (-108.14, 26.13, -703.30)
ValleyWorld arrival: a plant stands at (-121.68, 26.85, -790.37); set down beside it at (-120.93, 26.80, -790.37)
ValleyWorld arrival: a plant stands at (-121.70, 26.85, -790.49); set down beside it at (-120.95, 26.80, -790.49)
ValleyWorld arrival: a plant stands at (-121.72, 26.85, -790.61); set down beside it at (-120.97, 26.80, -790.61)
ValleyWorld arrival: a plant stands at (-121.74, 26.85, -790.72); set down beside it at (-120.99, 26.80, -790.72)
ValleyWorld arrival: a plant stands at (-121.76, 26.85, -790.84); set down beside it at (-121.01, 26.80, -790.84)
ValleyWorld arrival: a plant stands at (-121.77, 26.85, -790.95); set down beside it at (-121.02, 26.80, -790.95)
ValleyWorld arrival: a plant stands at (-121.79, 26.85, -791.07); set down beside it at (-121.04, 26.80, -791.07)
ValleyWorld arrival: a plant stands at (-121.81, 26.85, -791.18); set down beside it at (-121.06, 26.80, -791.18)
ValleyWorld arrival: a plant stands at (-121.83, 26.85, -791.30); set down beside it at (-121.08, 26.80, -791.30)
ValleyWorld arrival: a plant stands at (-121.85, 26.85, -791.41); set down beside it at (-121.10, 26.80, -791.41)
ValleyWorld arrival: a plant stands at (-121.86, 26.85, -791.53); set down beside it at (-121.11, 26.80, -791.53)
ValleyWorld arrival: a plant stands at (-121.88, 26.85, -791.64); set down beside it at (-121.13, 26.80, -791.64)
ValleyWorld arrival: a plant stands at (-121.90, 26.85, -791.76); set down beside it at (-121.15, 26.80, -791.76)
ValleyWorld arrival: a plant stands at (-121.92, 26.85, -791.87); set down beside it at (-121.17, 26.80, -791.87)
ValleyWorld arrival: a plant stands at (-137.70, 28.30, -892.49); set down beside it at (-136.95, 28.24, -892.49)
ValleyWorld arrival: a plant stands at (-137.72, 28.31, -892.60); set down beside it at (-136.97, 28.26, -892.60)
ValleyWorld arrival: a plant stands at (-137.74, 28.33, -892.72); set down beside it at (-136.99, 28.27, -892.72)
ValleyWorld arrival: a plant stands at (-137.76, 28.34, -892.83); set down beside it at (-137.01, 28.28, -892.83)
ValleyWorld arrival: a plant stands at (-137.78, 28.35, -892.95); set down beside it at (-137.03, 28.29, -892.95)
ValleyWorld arrival: a plant stands at (-137.79, 28.36, -893.07); set down beside it at (-137.04, 28.31, -893.07)
ValleyWorld arrival: a plant stands at (-140.67, 30.55, -911.39); set down beside it at (-139.92, 30.49, -911.39)
ValleyWorld arrival: a plant stands at (-140.69, 30.55, -911.51); set down beside it at (-139.94, 30.50, -911.51)
ValleyWorld arrival: a plant stands at (-140.71, 30.56, -911.62); set down beside it at (-139.96, 30.51, -911.62)
ValleyWorld arrival: a plant stands at (-140.72, 30.57, -911.74); set down beside it at (-139.97, 30.52, -911.74)
ValleyWorld arrival: a plant stands at (-140.74, 30.58, -911.85); set down beside it at (-139.99, 30.53, -911.85)
ValleyWorld arrival: a plant stands at (-140.76, 30.59, -911.97); set down beside it at (-140.01, 30.54, -911.97)
ValleyWorld arrival: a plant stands at (-140.78, 30.60, -912.08); set down beside it at (-140.03, 30.55, -912.08)
ValleyWorld arrival: a plant stands at (-140.80, 30.61, -912.20); set down beside it at (-140.05, 30.56, -912.20)
ValleyWorld arrival: a plant stands at (-140.81, 30.62, -912.31); set down beside it at (-140.06, 30.56, -912.31)
ValleyWorld arrival: a plant stands at (-140.83, 30.63, -912.43); set down beside it at (-140.08, 30.57, -912.43)
ValleyWorld arrival: a plant stands at (-152.40, 36.10, -986.19); set down beside it at (-151.75, 36.05, -985.82)
ValleyWorld arrival: a plant stands at (-152.42, 36.10, -986.31); set down beside it at (-151.77, 36.05, -985.93)
ValleyWorld arrival: a plant stands at (-152.44, 36.10, -986.42); set down beside it at (-152.07, 36.05, -985.77)
ValleyWorld arrival: a plant stands at (-152.46, 36.10, -986.54); set down beside it at (-152.08, 36.05, -985.89)
ValleyWorld arrival: a plant stands at (-152.48, 36.10, -986.65); set down beside it at (-152.10, 36.05, -986.00)
ValleyWorld arrival: a plant stands at (-152.49, 36.10, -986.77); set down beside it at (-152.49, 36.05, -986.02)
ValleyWorld arrival: a plant stands at (-152.51, 36.10, -986.88); set down beside it at (-152.51, 36.05, -986.13)
ValleyWorld arrival: a plant stands at (-152.53, 36.10, -987.00); set down beside it at (-151.78, 36.05, -985.70)
ValleyWorld arrival: a plant stands at (-152.55, 36.10, -987.11); set down beside it at (-151.80, 36.05, -985.81)
ValleyWorld arrival: a plant stands at (-152.57, 36.10, -987.23); set down beside it at (-151.82, 36.05, -985.93)
ValleyWorld arrival: a plant stands at (-152.59, 36.10, -987.34); set down beside it at (-152.59, 36.05, -985.84)
ValleyWorld arrival: a plant stands at (-152.60, 36.10, -987.46); set down beside it at (-152.60, 36.05, -985.96)
ValleyWorld arrival: a plant stands at (-152.62, 36.10, -987.57); set down beside it at (-152.62, 36.05, -986.07)
ValleyWorld arrival: a plant stands at (-152.64, 36.10, -987.69); set down beside it at (-152.64, 36.05, -986.19)
ValleyWorld arrival: a plant stands at (-152.66, 36.10, -987.80); set down beside it at (-154.16, 36.05, -987.80)
ValleyWorld arrival: a plant stands at (-152.68, 36.10, -987.92); set down beside it at (-154.18, 36.05, -987.92)
ValleyWorld arrival: a plant stands at (-152.69, 36.10, -988.03); set down beside it at (-154.19, 36.05, -988.03)
ValleyWorld arrival: a plant stands at (-152.71, 36.10, -988.15); set down beside it at (-154.21, 36.05, -988.15)
ValleyWorld arrival: a plant stands at (-152.73, 36.10, -988.26); set down beside it at (-154.23, 36.05, -988.26)
ValleyWorld arrival: a plant stands at (-152.75, 36.10, -988.38); set down beside it at (-154.05, 36.05, -987.63)
ValleyWorld arrival: a plant stands at (-152.77, 36.10, -988.50); set down beside it at (-154.06, 36.05, -987.75)
ValleyWorld arrival: a plant stands at (-152.78, 36.10, -988.61); set down beside it at (-151.28, 36.05, -988.61)
ValleyWorld arrival: a plant stands at (-152.80, 36.10, -988.73); set down beside it at (-151.30, 36.05, -988.73)
ValleyWorld arrival: a plant stands at (-152.82, 36.10, -988.84); set down beside it at (-151.32, 36.05, -988.84)
ValleyWorld arrival: a plant stands at (-152.84, 36.10, -988.96); set down beside it at (-151.34, 36.05, -988.96)
ValleyWorld arrival: a plant stands at (-152.86, 36.10, -989.07); set down beside it at (-151.36, 36.05, -989.07)
ValleyWorld arrival: a plant stands at (-152.87, 36.10, -989.19); set down beside it at (-151.37, 36.05, -989.19)
ValleyWorld arrival: a plant stands at (-152.89, 36.10, -989.30); set down beside it at (-151.39, 36.05, -989.30)
ValleyWorld arrival: a plant stands at (-152.91, 36.10, -989.42); set down beside it at (-151.41, 36.05, -989.42)
ValleyWorld arrival: a plant stands at (-152.93, 36.10, -989.53); set down beside it at (-153.68, 36.05, -989.53)
ValleyWorld arrival: a plant stands at (-152.95, 36.10, -989.65); set down beside it at (-153.70, 36.05, -989.65)
ValleyWorld arrival: a plant stands at (-152.96, 36.10, -989.76); set down beside it at (-153.71, 36.05, -989.76)
ValleyWorld arrival: a plant stands at (-152.98, 36.10, -989.88); set down beside it at (-153.73, 36.05, -989.88)
ValleyWorld arrival: a plant stands at (-153.00, 36.10, -989.99); set down beside it at (-153.65, 36.05, -989.62)
ValleyWorld arrival: a plant stands at (-153.02, 36.10, -990.11); set down beside it at (-153.67, 36.05, -989.73)
ValleyWorld arrival: a plant stands at (-153.04, 36.10, -990.22); set down beside it at (-153.69, 36.05, -989.85)
ValleyWorld arrival: a plant stands at (-153.06, 36.10, -990.34); set down beside it at (-153.70, 36.05, -989.96)
ValleyWorld arrival: a plant stands at (-153.07, 36.10, -990.45); set down beside it at (-153.72, 36.05, -990.08)
ValleyWorld arrival: a plant stands at (-154.86, 36.36, -1001.86); set down beside it at (-154.11, 36.30, -1001.86)
ValleyWorld arrival: a plant stands at (-154.88, 36.37, -1001.98); set down beside it at (-154.13, 36.30, -1001.98)
ValleyWorld arrival: a plant stands at (-154.90, 36.38, -1002.10); set down beside it at (-154.15, 36.31, -1002.10)
ValleyWorld arrival: a plant stands at (-154.92, 36.39, -1002.21); set down beside it at (-154.17, 36.32, -1002.21)
ValleyWorld arrival: a plant stands at (-154.94, 36.40, -1002.33); set down beside it at (-154.19, 36.33, -1002.33)
ValleyWorld arrival: a plant stands at (-154.95, 36.41, -1002.44); set down beside it at (-154.20, 36.34, -1002.44)
ValleyWorld arrival: a plant stands at (-154.97, 36.42, -1002.56); set down beside it at (-154.22, 36.35, -1002.56)
ValleyWorld arrival: a plant stands at (-154.99, 36.43, -1002.67); set down beside it at (-154.24, 36.36, -1002.67)
ValleyWorld arrival: a plant stands at (-155.01, 36.44, -1002.79); set down beside it at (-154.26, 36.37, -1002.79)
ValleyWorld arrival: a plant stands at (-155.03, 36.44, -1002.90); set down beside it at (-154.28, 36.38, -1002.90)
ValleyWorld arrival: a plant stands at (-156.73, 37.31, -1013.74); set down beside it at (-156.35, 37.17, -1013.09)
ValleyWorld arrival: a plant stands at (-156.74, 37.32, -1013.85); set down beside it at (-156.37, 37.19, -1013.20)
ValleyWorld arrival: a plant stands at (-163.38, 43.23, -1056.15); set down beside it at (-162.63, 43.13, -1056.15)
ValleyWorld arrival: a plant stands at (-163.40, 43.25, -1056.26); set down beside it at (-162.65, 43.15, -1056.26)
ValleyWorld arrival: a plant stands at (-163.42, 43.27, -1056.38); set down beside it at (-162.67, 43.16, -1056.38)
ValleyWorld arrival: a plant stands at (-163.43, 43.28, -1056.49); set down beside it at (-162.68, 43.18, -1056.49)
ValleyWorld arrival: a plant stands at (-163.45, 43.30, -1056.61); set down beside it at (-162.70, 43.20, -1056.61)
ValleyWorld arrival: a plant stands at (-163.47, 43.32, -1056.73); set down beside it at (-162.72, 43.21, -1056.73)
ValleyWorld arrival: a plant stands at (-172.66, 55.20, -1115.27); set down beside it at (-171.91, 55.21, -1115.27)
ValleyWorld arrival: a plant stands at (-172.67, 55.21, -1115.39); set down beside it at (-171.92, 55.21, -1115.39)
ValleyWorld arrival: a plant stands at (-172.69, 55.21, -1115.50); set down beside it at (-171.94, 55.22, -1115.50)
ValleyWorld arrival: a plant stands at (-172.71, 55.21, -1115.62); set down beside it at (-171.96, 55.22, -1115.62)
ValleyWorld arrival: a plant stands at (-172.73, 55.22, -1115.73); set down beside it at (-171.98, 55.23, -1115.73)
ValleyWorld arrival: a plant stands at (-172.75, 55.22, -1115.85); set down beside it at (-172.00, 55.23, -1115.85)
ValleyWorld arrival: a plant stands at (-172.76, 55.23, -1115.97); set down beside it at (-172.01, 55.24, -1115.97)
ValleyWorld arrival: a plant stands at (-172.78, 55.23, -1116.08); set down beside it at (-172.03, 55.24, -1116.08)
ValleyWorld arrival: a plant stands at (-172.80, 55.23, -1116.20); set down beside it at (-172.05, 55.24, -1116.20)
ValleyWorld arrival: a plant stands at (-172.82, 55.23, -1116.31); set down beside it at (-172.07, 55.24, -1116.31)
ValleyWorld arrival: a plant stands at (-173.87, 55.35, -1123.00); set down beside it at (-173.12, 55.36, -1123.00)
ValleyWorld arrival: a plant stands at (-173.89, 55.35, -1123.11); set down beside it at (-173.14, 55.36, -1123.11)
ValleyWorld arrival: a plant stands at (-173.90, 55.36, -1123.23); set down beside it at (-173.15, 55.37, -1123.23)
ValleyWorld arrival: a plant stands at (-173.92, 55.36, -1123.34); set down beside it at (-173.17, 55.38, -1123.34)
ValleyWorld arrival: a plant stands at (-173.94, 55.37, -1123.46); set down beside it at (-173.19, 55.38, -1123.46)
ValleyWorld arrival: a plant stands at (-173.96, 55.37, -1123.57); set down beside it at (-173.21, 55.39, -1123.57)
ValleyWorld arrival: a plant stands at (-173.98, 55.37, -1123.69); set down beside it at (-173.23, 55.40, -1123.69)
ValleyWorld arrival: a plant stands at (-173.99, 55.38, -1123.80); set down beside it at (-173.24, 55.40, -1123.80)
ValleyWorld arrival: a plant stands at (-174.01, 55.38, -1123.92); set down beside it at (-173.26, 55.41, -1123.92)
ValleyWorld arrival: a plant stands at (-174.03, 55.39, -1124.03); set down beside it at (-173.28, 55.42, -1124.03)
ValleyWorld arrival: a plant stands at (-184.81, 58.06, -1192.72); set down beside it at (-184.06, 58.35, -1192.72)
ValleyWorld arrival: a plant stands at (-184.82, 58.06, -1192.84); set down beside it at (-184.07, 58.35, -1192.84)
ValleyWorld arrival: a plant stands at (-184.84, 58.05, -1192.95); set down beside it at (-184.09, 58.34, -1192.95)
ValleyWorld arrival: a plant stands at (-184.86, 58.05, -1193.07); set down beside it at (-184.11, 58.34, -1193.07)
ValleyWorld arrival: a plant stands at (-184.88, 58.04, -1193.19); set down beside it at (-184.13, 58.33, -1193.19)
ValleyWorld arrival: a plant stands at (-184.90, 58.03, -1193.30); set down beside it at (-184.15, 58.33, -1193.30)
ValleyWorld arrival: a plant stands at (-184.92, 58.03, -1193.42); set down beside it at (-184.17, 58.32, -1193.42)
ValleyWorld arrival: a plant stands at (-184.93, 58.02, -1193.53); set down beside it at (-184.18, 58.32, -1193.53)
ValleyWorld arrival: a plant stands at (-184.95, 58.01, -1193.65); set down beside it at (-184.20, 58.31, -1193.65)
ValleyWorld arrival: a plant stands at (-184.97, 58.01, -1193.76); set down beside it at (-184.22, 58.31, -1193.76)
ValleyWorld arrival: a plant stands at (-192.00, 61.14, -1238.60); set down beside it at (-191.25, 60.97, -1238.60)
ValleyWorld arrival: a plant stands at (-192.02, 61.15, -1238.71); set down beside it at (-191.27, 60.98, -1238.71)
ValleyWorld arrival: a plant stands at (-192.04, 61.16, -1238.83); set down beside it at (-191.29, 60.99, -1238.83)
ValleyWorld arrival: a plant stands at (-192.06, 61.17, -1238.94); set down beside it at (-191.31, 61.00, -1238.94)
ValleyWorld arrival: a plant stands at (-192.08, 61.17, -1239.06); set down beside it at (-191.33, 61.01, -1239.06)
ValleyWorld arrival: a plant stands at (-192.09, 61.18, -1239.17); set down beside it at (-191.34, 61.02, -1239.17)
ValleyWorld arrival: a plant stands at (-192.11, 61.19, -1239.29); set down beside it at (-191.36, 61.03, -1239.29)
ValleyWorld arrival: a plant stands at (-192.13, 61.20, -1239.40); set down beside it at (-191.38, 61.04, -1239.40)
ValleyWorld arrival: a plant stands at (-192.15, 61.21, -1239.52); set down beside it at (-191.40, 61.05, -1239.52)
ValleyWorld arrival: a plant stands at (-192.17, 61.22, -1239.63); set down beside it at (-191.42, 61.06, -1239.63)
ValleyWorld arrival: a plant stands at (-198.01, 59.08, -1276.86); set down beside it at (-197.36, 59.01, -1276.48)
ValleyWorld arrival: a plant stands at (-198.02, 59.07, -1276.97); set down beside it at (-197.37, 59.00, -1276.60)
ValleyWorld arrival: a plant stands at (-198.04, 59.06, -1277.09); set down beside it at (-197.39, 59.00, -1276.71)
ValleyWorld arrival: a plant stands at (-198.06, 59.05, -1277.20); set down beside it at (-197.69, 59.03, -1276.56)
ValleyWorld arrival: a plant stands at (-198.08, 59.04, -1277.32); set down beside it at (-197.70, 59.02, -1276.67)
ValleyWorld arrival: a plant stands at (-198.10, 59.04, -1277.44); set down beside it at (-198.10, 59.05, -1276.69)
ValleyWorld arrival: a plant stands at (-198.11, 59.03, -1277.55); set down beside it at (-198.11, 59.04, -1276.80)
ValleyWorld arrival: a plant stands at (-204.08, 64.84, -1315.58); set down beside it at (-203.43, 64.72, -1315.21)
ValleyWorld arrival: a plant stands at (-204.10, 64.83, -1315.70); set down beside it at (-203.45, 64.71, -1315.32)
ValleyWorld arrival: a plant stands at (-204.12, 64.82, -1315.81); set down beside it at (-203.74, 64.78, -1315.17)
ValleyWorld arrival: a plant stands at (-204.14, 64.81, -1315.93); set down beside it at (-203.76, 64.77, -1315.28)
ValleyWorld arrival: a plant stands at (-204.15, 64.80, -1316.05); set down beside it at (-204.15, 64.83, -1315.30)
ValleyWorld arrival: a plant stands at (-204.17, 64.80, -1316.16); set down beside it at (-204.17, 64.82, -1315.41)
ValleyWorld arrival: a plant stands at (-204.19, 64.79, -1316.28); set down beside it at (-204.19, 64.81, -1315.53)
ValleyWorld arrival: a plant stands at (-205.84, 65.15, -1326.76); set down beside it at (-205.09, 65.08, -1326.76)
ValleyWorld arrival: a plant stands at (-205.85, 65.14, -1326.88); set down beside it at (-205.10, 65.08, -1326.88)
ValleyWorld arrival: a plant stands at (-205.87, 65.14, -1326.99); set down beside it at (-205.12, 65.08, -1326.99)
ValleyWorld arrival: a plant stands at (-205.89, 65.14, -1327.11); set down beside it at (-205.14, 65.07, -1327.11)
ValleyWorld arrival: a plant stands at (-205.91, 65.13, -1327.22); set down beside it at (-205.16, 65.07, -1327.22)
ValleyWorld arrival: a plant stands at (-206.00, 65.11, -1327.80); set down beside it at (-205.25, 65.05, -1327.80)
ValleyWorld arrival: a plant stands at (-206.02, 65.10, -1327.92); set down beside it at (-205.27, 65.04, -1327.92)
ValleyWorld arrival: a plant stands at (-206.03, 65.10, -1328.03); set down beside it at (-205.28, 65.04, -1328.03)
ValleyWorld arrival: a plant stands at (-206.05, 65.09, -1328.15); set down beside it at (-205.30, 65.03, -1328.15)
ValleyWorld arrival: a plant stands at (-206.07, 65.08, -1328.26); set down beside it at (-205.32, 65.02, -1328.26)
ValleyWorld arrival: a plant stands at (-206.09, 65.07, -1328.38); set down beside it at (-205.34, 65.01, -1328.38)
ValleyWorld arrival: a plant stands at (-206.61, 64.83, -1331.72); set down beside it at (-205.86, 64.76, -1331.72)
ValleyWorld arrival: a plant stands at (-206.63, 64.82, -1331.84); set down beside it at (-205.88, 64.75, -1331.84)
ValleyWorld arrival: a plant stands at (-206.65, 64.81, -1331.95); set down beside it at (-205.90, 64.74, -1331.95)
ValleyWorld arrival: a plant stands at (-206.67, 64.80, -1332.07); set down beside it at (-205.92, 64.73, -1332.07)
ValleyWorld arrival: a plant stands at (-206.69, 64.79, -1332.18); set down beside it at (-205.94, 64.73, -1332.18)
ValleyWorld arrival: a plant stands at (-206.70, 64.79, -1332.30); set down beside it at (-205.95, 64.72, -1332.30)
ValleyWorld arrival: a plant stands at (-206.72, 64.78, -1332.41); set down beside it at (-205.97, 64.71, -1332.41)
ValleyWorld arrival: a plant stands at (-206.74, 64.77, -1332.53); set down beside it at (-205.99, 64.70, -1332.53)
ValleyWorld arrival: a plant stands at (-206.76, 64.76, -1332.64); set down beside it at (-206.01, 64.69, -1332.64)
ValleyWorld arrival: a plant stands at (-206.78, 64.75, -1332.76); set down beside it at (-206.03, 64.68, -1332.76)
ValleyWorld arrival: a plant stands at (-209.74, 64.67, -1351.66); set down beside it at (-209.09, 64.49, -1351.28)
ValleyWorld arrival: a plant stands at (-209.76, 64.69, -1351.77); set down beside it at (-209.11, 64.51, -1351.40)
ValleyWorld arrival: a plant stands at (-209.78, 64.71, -1351.89); set down beside it at (-209.40, 64.52, -1351.24)
ValleyWorld arrival: a plant stands at (-209.80, 64.73, -1352.00); set down beside it at (-209.42, 64.53, -1351.35)
ValleyWorld arrival: a plant stands at (-209.81, 64.75, -1352.12); set down beside it at (-209.81, 64.58, -1351.37)
ValleyWorld arrival: a plant stands at (-209.83, 64.76, -1352.23); set down beside it at (-209.83, 64.60, -1351.48)
ValleyWorld arrival: a plant stands at (-209.85, 64.78, -1352.35); set down beside it at (-209.85, 64.62, -1351.60)
ValleyWorld arrival: a plant stands at (-215.51, 66.62, -1388.42); set down beside it at (-214.76, 66.47, -1388.42)
ValleyWorld arrival: a plant stands at (-215.53, 66.62, -1388.54); set down beside it at (-214.78, 66.47, -1388.54)
ValleyWorld arrival: a plant stands at (-215.55, 66.62, -1388.65); set down beside it at (-214.80, 66.48, -1388.65)
ValleyWorld arrival: a plant stands at (-215.56, 66.62, -1388.77); set down beside it at (-214.81, 66.48, -1388.77)
ValleyWorld arrival: a plant stands at (-215.58, 66.63, -1388.89); set down beside it at (-214.83, 66.48, -1388.89)
ValleyWorld arrival: a plant stands at (-215.60, 66.63, -1389.00); set down beside it at (-214.85, 66.48, -1389.00)
ValleyWorld arrival: a plant stands at (-215.62, 66.63, -1389.12); set down beside it at (-214.87, 66.49, -1389.12)
ValleyWorld arrival: a plant stands at (-215.64, 66.63, -1389.23); set down beside it at (-214.89, 66.49, -1389.23)
ValleyWorld arrival: a plant stands at (-215.65, 66.63, -1389.35); set down beside it at (-214.90, 66.49, -1389.35)
ValleyWorld arrival: a plant stands at (-215.67, 66.63, -1389.46); set down beside it at (-214.92, 66.49, -1389.46)
ValleyWorld arrival: a plant stands at (-215.69, 66.64, -1389.58); set down beside it at (-214.94, 66.50, -1389.58)
ValleyWorld arrival: a plant stands at (-218.67, 68.04, -1408.59); set down beside it at (-217.92, 67.94, -1408.59)
ValleyWorld arrival: a plant stands at (-218.69, 68.05, -1408.71); set down beside it at (-217.94, 67.94, -1408.71)
ValleyWorld arrival: a plant stands at (-218.71, 68.06, -1408.82); set down beside it at (-217.96, 67.95, -1408.82)
ValleyWorld arrival: a plant stands at (-218.73, 68.07, -1408.94); set down beside it at (-217.98, 67.96, -1408.94)
ValleyWorld arrival: a plant stands at (-218.75, 68.08, -1409.05); set down beside it at (-218.00, 67.97, -1409.05)
ValleyWorld arrival: a plant stands at (-218.76, 68.09, -1409.17); set down beside it at (-218.01, 67.98, -1409.17)
ValleyWorld arrival: a plant stands at (-218.78, 68.10, -1409.29); set down beside it at (-218.03, 67.99, -1409.29)
ValleyWorld arrival: a plant stands at (-218.80, 68.11, -1409.40); set down beside it at (-218.05, 68.00, -1409.40)
ValleyWorld arrival: a plant stands at (-218.82, 68.12, -1409.52); set down beside it at (-218.07, 68.01, -1409.52)
ValleyWorld arrival: a plant stands at (-218.84, 68.13, -1409.63); set down beside it at (-218.09, 68.02, -1409.63)
ValleyWorld arrival: a plant stands at (-218.85, 68.14, -1409.75); set down beside it at (-218.10, 68.03, -1409.75)
ValleyWorld arrival: a plant stands at (-221.58, 69.34, -1427.15); set down beside it at (-220.83, 69.27, -1427.15)
ValleyWorld arrival: a plant stands at (-221.60, 69.34, -1427.26); set down beside it at (-220.85, 69.27, -1427.26)
ValleyWorld arrival: a plant stands at (-221.62, 69.34, -1427.38); set down beside it at (-220.87, 69.27, -1427.38)
ValleyWorld arrival: a plant stands at (-221.64, 69.34, -1427.50); set down beside it at (-220.89, 69.28, -1427.50)
ValleyWorld arrival: a plant stands at (-221.66, 69.34, -1427.61); set down beside it at (-220.91, 69.28, -1427.61)
ValleyWorld arrival: a plant stands at (-221.68, 69.34, -1427.73); set down beside it at (-220.93, 69.28, -1427.73)
ValleyWorld arrival: a plant stands at (-221.69, 69.35, -1427.84); set down beside it at (-220.94, 69.28, -1427.84)
ValleyWorld arrival: a plant stands at (-221.71, 69.35, -1427.96); set down beside it at (-220.96, 69.29, -1427.96)
ValleyWorld arrival: a plant stands at (-221.73, 69.35, -1428.07); set down beside it at (-220.98, 69.29, -1428.07)
ValleyWorld arrival: a plant stands at (-232.56, 67.85, -1497.11); set down beside it at (-231.81, 67.87, -1497.11)
ValleyWorld arrival: a plant stands at (-232.58, 67.84, -1497.22); set down beside it at (-231.83, 67.86, -1497.22)
ValleyWorld arrival: a plant stands at (-232.60, 67.83, -1497.34); set down beside it at (-231.85, 67.85, -1497.34)
ValleyWorld arrival: a plant stands at (-232.61, 67.82, -1497.45); set down beside it at (-231.86, 67.84, -1497.45)
ValleyWorld arrival: a plant stands at (-232.63, 67.81, -1497.57); set down beside it at (-231.88, 67.83, -1497.57)
ValleyWorld arrival: a plant stands at (-232.65, 67.80, -1497.68); set down beside it at (-231.90, 67.82, -1497.68)
ValleyWorld arrival: a plant stands at (-232.67, 67.79, -1497.80); set down beside it at (-231.92, 67.81, -1497.80)
ValleyWorld arrival: a plant stands at (-232.69, 67.78, -1497.92); set down beside it at (-231.94, 67.80, -1497.92)
ValleyWorld arrival: a plant stands at (-232.70, 67.77, -1498.03); set down beside it at (-231.95, 67.79, -1498.03)
ValleyWorld arrival: a plant stands at (-242.16, 62.10, -1558.31); set down beside it at (-241.41, 62.05, -1558.31)
ValleyWorld arrival: a plant stands at (-242.18, 62.10, -1558.42); set down beside it at (-241.43, 62.05, -1558.42)
ValleyWorld arrival: a plant stands at (-242.20, 62.10, -1558.54); set down beside it at (-241.45, 62.05, -1558.54)
ValleyWorld arrival: a plant stands at (-242.22, 62.10, -1558.65); set down beside it at (-241.47, 62.05, -1558.65)
ValleyWorld arrival: a plant stands at (-242.23, 62.10, -1558.77); set down beside it at (-241.48, 62.05, -1558.77)
ValleyWorld arrival: a plant stands at (-242.25, 62.10, -1558.88); set down beside it at (-241.50, 62.05, -1558.88)
ValleyWorld arrival: a plant stands at (-242.27, 62.10, -1559.00); set down beside it at (-241.52, 62.05, -1559.00)
ValleyWorld arrival: a plant stands at (-242.29, 62.10, -1559.11); set down beside it at (-241.54, 62.05, -1559.11)
ValleyWorld arrival: a plant stands at (-242.31, 62.10, -1559.23); set down beside it at (-241.56, 62.05, -1559.23)
ValleyWorld arrival: a plant stands at (-242.32, 62.10, -1559.35); set down beside it at (-241.57, 62.05, -1559.35)
ValleyWorld arrival: a plant stands at (-259.83, 59.15, -1670.91); set down beside it at (-259.08, 59.11, -1670.91)
ValleyWorld arrival: a plant stands at (-259.85, 59.14, -1671.03); set down beside it at (-259.20, 59.12, -1670.65)
ValleyWorld arrival: a plant stands at (-259.86, 59.14, -1671.14); set down beside it at (-259.21, 59.12, -1670.77)
ValleyWorld arrival: a plant stands at (-259.88, 59.13, -1671.26); set down beside it at (-259.51, 59.12, -1670.61)
ValleyWorld arrival: a plant stands at (-259.90, 59.13, -1671.37); set down beside it at (-259.52, 59.11, -1670.72)
ValleyWorld arrival: a plant stands at (-259.92, 59.12, -1671.49); set down beside it at (-259.92, 59.10, -1670.74)
ValleyWorld arrival: a plant stands at (-262.20, 59.10, -1686.01); set down beside it at (-261.45, 59.05, -1686.01)
ValleyWorld arrival: a plant stands at (-262.21, 59.10, -1686.12); set down beside it at (-261.46, 59.05, -1686.12)
ValleyWorld arrival: a plant stands at (-262.23, 59.10, -1686.24); set down beside it at (-261.58, 59.05, -1685.86)
ValleyWorld arrival: a plant stands at (-262.25, 59.10, -1686.35); set down beside it at (-261.60, 59.05, -1685.98)
ValleyWorld arrival: a plant stands at (-262.27, 59.10, -1686.47); set down beside it at (-261.89, 59.05, -1685.82)
ValleyWorld arrival: a plant stands at (-262.29, 59.10, -1686.58); set down beside it at (-261.91, 59.05, -1685.94)
ValleyWorld arrival: a plant stands at (-262.30, 59.10, -1686.70); set down beside it at (-262.68, 59.05, -1686.05)
ValleyWorld arrival: a plant stands at (-262.32, 59.10, -1686.82); set down beside it at (-262.70, 59.05, -1686.17)
ValleyWorld arrival: a plant stands at (-262.34, 59.10, -1686.93); set down beside it at (-260.84, 59.05, -1686.93)
ValleyWorld arrival: a plant stands at (-262.36, 59.10, -1687.05); set down beside it at (-260.86, 59.05, -1687.05)
ValleyWorld arrival: a plant stands at (-262.38, 59.10, -1687.16); set down beside it at (-260.88, 59.05, -1687.16)
ValleyWorld arrival: a plant stands at (-262.40, 59.10, -1687.28); set down beside it at (-260.90, 59.05, -1687.28)
ValleyWorld arrival: a plant stands at (-262.41, 59.10, -1687.39); set down beside it at (-260.91, 59.05, -1687.39)
ValleyWorld arrival: a plant stands at (-262.43, 59.10, -1687.51); set down beside it at (-260.93, 59.05, -1687.51)
ValleyWorld arrival: a plant stands at (-262.45, 59.10, -1687.62); set down beside it at (-260.95, 59.05, -1687.62)
ValleyWorld arrival: a plant stands at (-262.47, 59.10, -1687.74); set down beside it at (-260.97, 59.05, -1687.74)
ValleyWorld arrival: a plant stands at (-262.49, 59.10, -1687.85); set down beside it at (-261.74, 59.05, -1687.85)
ValleyWorld arrival: a plant stands at (-262.50, 59.10, -1687.97); set down beside it at (-261.75, 59.05, -1687.97)
ValleyWorld arrival: a plant stands at (-262.52, 59.10, -1688.08); set down beside it at (-261.02, 59.05, -1688.08)
ValleyWorld arrival: a plant stands at (-262.54, 59.10, -1688.20); set down beside it at (-261.04, 59.05, -1688.20)
ValleyWorld arrival: a plant stands at (-262.56, 59.10, -1688.31); set down beside it at (-261.06, 59.05, -1688.31)
ValleyWorld arrival: a plant stands at (-262.58, 59.10, -1688.43); set down beside it at (-262.20, 59.05, -1689.08)
ValleyWorld arrival: a plant stands at (-262.59, 59.10, -1688.54); set down beside it at (-262.22, 59.05, -1689.19)
ValleyWorld arrival: a plant stands at (-262.61, 59.10, -1688.66); set down beside it at (-262.24, 59.05, -1689.31)
ValleyWorld arrival: a plant stands at (-262.63, 59.10, -1688.77); set down beside it at (-261.88, 59.05, -1688.77)
ValleyWorld arrival: a plant stands at (-262.65, 59.10, -1688.89); set down beside it at (-261.90, 59.05, -1688.89)
ValleyWorld arrival: a plant stands at (-262.67, 59.10, -1689.01); set down beside it at (-261.92, 59.05, -1689.01)
ValleyWorld arrival: a plant stands at (-262.68, 59.10, -1689.12); set down beside it at (-261.93, 59.05, -1689.12)
ValleyWorld arrival: a plant stands at (-262.70, 59.10, -1689.24); set down beside it at (-261.95, 59.05, -1689.24)
ValleyWorld arrival: a plant stands at (-262.72, 59.10, -1689.35); set down beside it at (-261.97, 59.05, -1689.35)
ValleyWorld arrival: a plant stands at (-272.86, 60.59, -1754.01); set down beside it at (-272.21, 60.52, -1753.63)
ValleyWorld arrival: a plant stands at (-272.88, 60.59, -1754.12); set down beside it at (-272.51, 60.50, -1753.47)
ValleyWorld arrival: a plant stands at (-272.90, 60.59, -1754.24); set down beside it at (-272.53, 60.51, -1753.59)
ValleyWorld arrival: a plant stands at (-285.09, 60.32, -1831.92); set down beside it at (-284.34, 60.24, -1831.92)
ValleyWorld arrival: a plant stands at (-285.11, 60.32, -1832.03); set down beside it at (-284.36, 60.24, -1832.03)
ValleyWorld arrival: a plant stands at (-285.12, 60.32, -1832.15); set down beside it at (-284.37, 60.24, -1832.15)
ValleyWorld arrival: a plant stands at (-285.14, 60.31, -1832.27); set down beside it at (-284.49, 60.25, -1831.89)
ValleyWorld arrival: a plant stands at (-285.16, 60.31, -1832.38); set down beside it at (-284.78, 60.26, -1831.73)
ValleyWorld arrival: a plant stands at (-285.18, 60.31, -1832.50); set down beside it at (-285.18, 60.27, -1831.75)
ValleyWorld arrival: a plant stands at (-285.20, 60.31, -1832.61); set down beside it at (-285.20, 60.27, -1831.86)
ValleyWorld arrival: a plant stands at (-285.21, 60.31, -1832.73); set down beside it at (-284.46, 60.22, -1832.73)
ValleyWorld arrival: a plant stands at (-287.44, 60.32, -1846.90); set down beside it at (-286.69, 60.23, -1846.90)
ValleyWorld arrival: a plant stands at (-287.46, 60.32, -1847.02); set down beside it at (-286.71, 60.24, -1847.02)
ValleyWorld arrival: a plant stands at (-287.47, 60.32, -1847.13); set down beside it at (-286.72, 60.24, -1847.13)
ValleyWorld arrival: a plant stands at (-287.49, 60.33, -1847.25); set down beside it at (-286.74, 60.24, -1847.25)
ValleyWorld arrival: a plant stands at (-287.51, 60.33, -1847.36); set down beside it at (-286.86, 60.24, -1846.99)
ValleyWorld arrival: a plant stands at (-287.53, 60.33, -1847.48); set down beside it at (-286.88, 60.24, -1847.10)
ValleyWorld arrival: a plant stands at (-287.55, 60.33, -1847.59); set down beside it at (-287.92, 60.30, -1848.24)
ValleyWorld arrival: a plant stands at (-287.56, 60.33, -1847.71); set down beside it at (-288.31, 60.30, -1847.71)
ValleyWorld arrival: a plant stands at (-287.58, 60.33, -1847.82); set down beside it at (-288.33, 60.30, -1847.82)
ValleyWorld arrival: a plant stands at (-287.60, 60.33, -1847.94); set down beside it at (-288.25, 60.30, -1848.31)
ValleyWorld arrival: a plant stands at (-287.62, 60.33, -1848.05); set down beside it at (-288.27, 60.30, -1848.43)
ValleyWorld arrival: a plant stands at (-287.64, 60.33, -1848.17); set down beside it at (-286.89, 60.25, -1848.17)
ValleyWorld arrival: a plant stands at (-289.34, 60.21, -1859.00); set down beside it at (-288.59, 60.11, -1859.00)
ValleyWorld arrival: a plant stands at (-289.35, 60.21, -1859.12); set down beside it at (-288.60, 60.11, -1859.12)
ValleyWorld arrival: a plant stands at (-289.37, 60.21, -1859.23); set down beside it at (-288.62, 60.11, -1859.23)
ValleyWorld arrival: a plant stands at (-289.39, 60.20, -1859.35); set down beside it at (-288.64, 60.10, -1859.35)
ValleyWorld arrival: a plant stands at (-289.41, 60.20, -1859.46); set down beside it at (-288.66, 60.10, -1859.46)
ValleyWorld arrival: a plant stands at (-289.43, 60.20, -1859.58); set down beside it at (-288.68, 60.10, -1859.58)
ValleyWorld arrival: a plant stands at (-289.45, 60.20, -1859.70); set down beside it at (-288.70, 60.10, -1859.70)
ValleyWorld arrival: a plant stands at (-289.46, 60.19, -1859.81); set down beside it at (-288.71, 60.10, -1859.81)
ValleyWorld arrival: a plant stands at (-289.48, 60.19, -1859.93); set down beside it at (-288.73, 60.10, -1859.93)
ValleyWorld arrival: a plant stands at (-289.50, 60.19, -1860.04); set down beside it at (-288.75, 60.09, -1860.04)
ValleyWorld arrival: a plant stands at (-296.30, 59.91, -1903.38); set down beside it at (-295.55, 59.81, -1903.38)
ValleyWorld arrival: a plant stands at (-296.32, 59.91, -1903.49); set down beside it at (-295.57, 59.81, -1903.49)
ValleyWorld arrival: a plant stands at (-296.33, 59.90, -1903.61); set down beside it at (-295.58, 59.80, -1903.61)
ValleyWorld arrival: a plant stands at (-296.35, 59.90, -1903.72); set down beside it at (-295.60, 59.80, -1903.72)
ValleyWorld arrival: a plant stands at (-296.37, 59.90, -1903.84); set down beside it at (-295.62, 59.80, -1903.84)
ValleyWorld arrival: a plant stands at (-296.39, 59.90, -1903.95); set down beside it at (-295.64, 59.80, -1903.95)
ValleyWorld arrival: a plant stands at (-296.41, 59.90, -1904.07); set down beside it at (-295.66, 59.80, -1904.07)
ValleyWorld arrival: a plant stands at (-296.42, 59.90, -1904.18); set down beside it at (-295.67, 59.79, -1904.18)
ValleyWorld arrival: a plant stands at (-296.44, 59.90, -1904.30); set down beside it at (-295.69, 59.79, -1904.30)
ValleyWorld arrival: a plant stands at (-298.76, 59.33, -1919.05); set down beside it at (-298.01, 59.22, -1919.05)
ValleyWorld arrival: a plant stands at (-298.78, 59.32, -1919.17); set down beside it at (-298.03, 59.21, -1919.17)
ValleyWorld arrival: a plant stands at (-298.79, 59.32, -1919.28); set down beside it at (-298.04, 59.20, -1919.28)
ValleyWorld arrival: a plant stands at (-361.75, 50.85, -2320.59); set down beside it at (-361.00, 50.80, -2320.59)
ValleyWorld arrival: a plant stands at (-361.77, 50.85, -2320.71); set down beside it at (-361.02, 50.80, -2320.71)
ValleyWorld arrival: a plant stands at (-361.79, 50.85, -2320.82); set down beside it at (-361.04, 50.80, -2320.82)
ValleyWorld arrival: a plant stands at (-361.81, 50.85, -2320.94); set down beside it at (-361.06, 50.80, -2320.94)
ValleyWorld arrival: a plant stands at (-361.83, 50.85, -2321.05); set down beside it at (-361.08, 50.80, -2321.05)
ValleyWorld arrival: a plant stands at (-361.84, 50.85, -2321.17); set down beside it at (-361.09, 50.80, -2321.17)
ValleyWorld arrival: a plant stands at (-361.86, 50.86, -2321.29); set down beside it at (-361.11, 50.80, -2321.29)
ValleyWorld arrival: a plant stands at (-361.88, 50.86, -2321.40); set down beside it at (-361.13, 50.80, -2321.40)
ValleyWorld arrival: a plant stands at (-361.90, 50.86, -2321.52); set down beside it at (-361.15, 50.80, -2321.52)
ValleyWorld arrival: a plant stands at (-361.92, 50.86, -2321.63); set down beside it at (-361.17, 50.80, -2321.63)
ValleyWorld arrival: a plant stands at (-387.59, 62.22, -2485.29); set down beside it at (-386.84, 62.13, -2485.29)
ValleyWorld arrival: a plant stands at (-387.61, 62.23, -2485.41); set down beside it at (-386.86, 62.15, -2485.41)
ValleyWorld arrival: a plant stands at (-387.63, 62.25, -2485.52); set down beside it at (-386.98, 62.12, -2485.15)
ValleyWorld arrival: a plant stands at (-387.65, 62.27, -2485.64); set down beside it at (-387.00, 62.13, -2485.26)
ValleyWorld arrival: a plant stands at (-387.66, 62.28, -2485.75); set down beside it at (-387.29, 62.13, -2485.10)
ValleyWorld arrival: a plant stands at (-387.68, 62.30, -2485.87); set down beside it at (-387.68, 62.15, -2485.12)
ValleyWorld arrival: a plant stands at (-387.70, 62.31, -2485.98); set down beside it at (-387.70, 62.16, -2485.23)
ValleyWorld arrival: a plant stands at (-387.72, 62.33, -2486.10); set down beside it at (-388.09, 62.21, -2485.45)
ValleyWorld arrival: a plant stands at (-387.74, 62.34, -2486.21); set down beside it at (-386.99, 62.26, -2486.21)
ValleyWorld arrival: a plant stands at (-388.77, 63.29, -2492.78); set down beside it at (-388.02, 63.20, -2492.78)
ValleyWorld arrival: a plant stands at (-388.79, 63.31, -2492.90); set down beside it at (-388.04, 63.21, -2492.90)
ValleyWorld arrival: a plant stands at (-388.80, 63.33, -2493.01); set down beside it at (-388.05, 63.23, -2493.01)
ValleyWorld arrival: a plant stands at (-388.82, 63.34, -2493.13); set down beside it at (-388.07, 63.24, -2493.13)
ValleyWorld arrival: a plant stands at (-388.84, 63.36, -2493.24); set down beside it at (-388.09, 63.26, -2493.24)
ValleyWorld arrival: a plant stands at (-388.86, 63.37, -2493.36); set down beside it at (-388.11, 63.27, -2493.36)
ValleyWorld arrival: a plant stands at (-388.88, 63.39, -2493.47); set down beside it at (-388.13, 63.29, -2493.47)
ValleyWorld arrival: a plant stands at (-388.89, 63.40, -2493.59); set down beside it at (-388.14, 63.30, -2493.59)
ValleyWorld arrival: a plant stands at (-388.91, 63.42, -2493.70); set down beside it at (-388.16, 63.32, -2493.70)
ValleyWorld arrival: a plant stands at (-388.93, 63.44, -2493.82); set down beside it at (-388.18, 63.33, -2493.82)
ValleyWorld arrival: a plant stands at (-395.80, 70.42, -2537.62); set down beside it at (-395.05, 70.28, -2537.62)
ValleyWorld arrival: a plant stands at (-395.82, 70.41, -2537.73); set down beside it at (-395.07, 70.28, -2537.73)
ValleyWorld arrival: a plant stands at (-395.84, 70.41, -2537.85); set down beside it at (-395.09, 70.27, -2537.85)
ValleyWorld arrival: a plant stands at (-395.86, 70.40, -2537.96); set down beside it at (-395.11, 70.27, -2537.96)
ValleyWorld arrival: a plant stands at (-395.87, 70.40, -2538.08); set down beside it at (-395.12, 70.26, -2538.08)
ValleyWorld arrival: a plant stands at (-395.89, 70.39, -2538.19); set down beside it at (-395.14, 70.26, -2538.19)
ValleyWorld arrival: a plant stands at (-395.91, 70.38, -2538.31); set down beside it at (-395.16, 70.25, -2538.31)
ValleyWorld arrival: a plant stands at (-395.93, 70.38, -2538.42); set down beside it at (-395.18, 70.25, -2538.42)
ValleyWorld arrival: a plant stands at (-395.95, 70.37, -2538.54); set down beside it at (-395.20, 70.25, -2538.54)
ValleyWorld arrival: a plant stands at (-395.96, 70.36, -2538.65); set down beside it at (-395.21, 70.24, -2538.65)
ValleyWorld arrival: a plant stands at (-395.98, 70.36, -2538.77); set down beside it at (-395.23, 70.24, -2538.77)
ValleyWorld arrival: a plant stands at (-396.65, 70.06, -2543.03); set down beside it at (-395.90, 69.98, -2543.03)
ValleyWorld arrival: a plant stands at (-396.67, 70.05, -2543.15); set down beside it at (-395.92, 69.98, -2543.15)
ValleyWorld arrival: a plant stands at (-396.69, 70.05, -2543.26); set down beside it at (-395.94, 69.97, -2543.26)
ValleyWorld arrival: a plant stands at (-396.71, 70.04, -2543.38); set down beside it at (-395.96, 69.96, -2543.38)
ValleyWorld arrival: a plant stands at (-396.72, 70.03, -2543.49); set down beside it at (-396.07, 69.98, -2543.12)
ValleyWorld arrival: a plant stands at (-396.74, 70.03, -2543.61); set down beside it at (-396.37, 70.01, -2542.96)
ValleyWorld arrival: a plant stands at (-396.76, 70.02, -2543.72); set down beside it at (-396.01, 69.94, -2543.72)
ValleyWorld arrival: a plant stands at (-396.78, 70.01, -2543.84); set down beside it at (-396.03, 69.93, -2543.84)
ValleyWorld arrival: a plant stands at (-396.80, 70.00, -2543.95); set down beside it at (-396.05, 69.92, -2543.95)
ValleyWorld arrival: a plant stands at (-401.24, 65.91, -2572.31); set down beside it at (-400.49, 65.78, -2572.31)
ValleyWorld arrival: a plant stands at (-401.26, 65.89, -2572.42); set down beside it at (-400.51, 65.76, -2572.42)
ValleyWorld arrival: a plant stands at (-401.28, 65.87, -2572.54); set down beside it at (-400.53, 65.74, -2572.54)
ValleyWorld arrival: a plant stands at (-401.30, 65.86, -2572.65); set down beside it at (-400.55, 65.72, -2572.65)
ValleyWorld arrival: a plant stands at (-401.32, 65.84, -2572.77); set down beside it at (-400.57, 65.71, -2572.77)
ValleyWorld arrival: a plant stands at (-401.33, 65.82, -2572.88); set down beside it at (-400.58, 65.69, -2572.88)
ValleyWorld arrival: a plant stands at (-401.35, 65.81, -2573.00); set down beside it at (-400.60, 65.67, -2573.00)
ValleyWorld arrival: a plant stands at (-401.37, 65.79, -2573.11); set down beside it at (-400.62, 65.65, -2573.11)
ValleyWorld arrival: a plant stands at (-401.39, 65.77, -2573.23); set down beside it at (-400.64, 65.64, -2573.23)
ValleyWorld arrival: a plant stands at (-422.20, 55.14, -2705.89); set down beside it at (-421.45, 55.11, -2705.89)
ValleyWorld arrival: a plant stands at (-422.22, 55.13, -2706.00); set down beside it at (-421.47, 55.10, -2706.00)
ValleyWorld arrival: a plant stands at (-422.24, 55.13, -2706.12); set down beside it at (-421.49, 55.09, -2706.12)
ValleyWorld arrival: a plant stands at (-422.25, 55.13, -2706.23); set down beside it at (-421.50, 55.09, -2706.23)
ValleyWorld arrival: a plant stands at (-422.27, 55.13, -2706.35); set down beside it at (-421.52, 55.09, -2706.35)
ValleyWorld arrival: a plant stands at (-422.29, 55.13, -2706.46); set down beside it at (-421.54, 55.08, -2706.46)
ValleyWorld arrival: a plant stands at (-422.31, 55.13, -2706.58); set down beside it at (-421.56, 55.08, -2706.58)
ValleyWorld arrival: a plant stands at (-422.33, 55.12, -2706.69); set down beside it at (-421.58, 55.08, -2706.69)
ValleyWorld arrival: a plant stands at (-422.35, 55.12, -2706.81); set down beside it at (-421.60, 55.08, -2706.81)
ValleyWorld arrival: a plant stands at (-422.69, 55.10, -2709.00); set down beside it at (-421.94, 55.05, -2709.00)
ValleyWorld arrival: a plant stands at (-422.71, 55.10, -2709.11); set down beside it at (-421.96, 55.05, -2709.11)
ValleyWorld arrival: a plant stands at (-422.73, 55.10, -2709.23); set down beside it at (-421.98, 55.05, -2709.23)
ValleyWorld arrival: a plant stands at (-422.74, 55.10, -2709.34); set down beside it at (-421.99, 55.05, -2709.34)
ValleyWorld arrival: a plant stands at (-422.76, 55.10, -2709.46); set down beside it at (-422.01, 55.05, -2709.46)
ValleyWorld arrival: a plant stands at (-422.78, 55.10, -2709.57); set down beside it at (-422.13, 55.05, -2709.20)
ValleyWorld arrival: a plant stands at (-422.80, 55.10, -2709.69); set down beside it at (-422.15, 55.05, -2709.31)
ValleyWorld arrival: a plant stands at (-422.82, 55.10, -2709.80); set down beside it at (-422.17, 55.05, -2709.43)
ValleyWorld arrival: a plant stands at (-422.83, 55.10, -2709.92); set down beside it at (-421.53, 55.05, -2709.17)
ValleyWorld arrival: a plant stands at (-422.85, 55.10, -2710.03); set down beside it at (-421.55, 55.05, -2709.28)
ValleyWorld arrival: a plant stands at (-422.87, 55.10, -2710.15); set down beside it at (-421.57, 55.05, -2709.40)
ValleyWorld arrival: a plant stands at (-422.89, 55.09, -2710.27); set down beside it at (-421.59, 55.05, -2709.52)
ValleyWorld arrival: a plant stands at (-422.91, 55.09, -2710.38); set down beside it at (-423.66, 55.04, -2710.38)
ValleyWorld arrival: a plant stands at (-422.92, 55.09, -2710.50); set down beside it at (-423.67, 55.04, -2710.50)
ValleyWorld arrival: a plant stands at (-422.94, 55.09, -2710.61); set down beside it at (-423.69, 55.04, -2710.61)
ValleyWorld arrival: a plant stands at (-422.96, 55.08, -2710.73); set down beside it at (-423.61, 55.04, -2710.35)
ValleyWorld arrival: a plant stands at (-422.98, 55.08, -2710.84); set down beside it at (-423.63, 55.04, -2710.47)
ValleyWorld arrival: a plant stands at (-423.00, 55.08, -2710.96); set down beside it at (-423.65, 55.04, -2710.58)
ValleyWorld arrival: a plant stands at (-423.01, 55.08, -2711.07); set down beside it at (-423.66, 55.03, -2710.70)
ValleyWorld arrival: a plant stands at (-423.03, 55.07, -2711.19); set down beside it at (-423.68, 55.03, -2710.81)
ValleyWorld arrival: a plant stands at (-423.05, 55.07, -2711.30); set down beside it at (-423.70, 55.03, -2710.93)
ValleyWorld arrival: a plant stands at (-423.07, 55.07, -2711.42); set down beside it at (-423.72, 55.02, -2711.04)
ValleyWorld arrival: a plant stands at (-423.09, 55.07, -2711.53); set down beside it at (-423.74, 55.02, -2711.16)
ValleyWorld arrival: a plant stands at (-423.10, 55.06, -2711.65); set down beside it at (-423.75, 55.02, -2711.27)
ValleyWorld arrival: a plant stands at (-423.12, 55.06, -2711.76); set down beside it at (-423.77, 55.02, -2711.39)
ValleyWorld arrival: a plant stands at (-423.34, 55.04, -2713.15); set down beside it at (-422.59, 54.99, -2713.15)
ValleyWorld arrival: a plant stands at (-423.36, 55.03, -2713.26); set down beside it at (-422.61, 54.99, -2713.26)
ValleyWorld arrival: a plant stands at (-423.38, 55.03, -2713.38); set down beside it at (-422.63, 54.99, -2713.38)
ValleyWorld arrival: a plant stands at (-423.39, 55.03, -2713.49); set down beside it at (-422.64, 54.99, -2713.49)
ValleyWorld arrival: a plant stands at (-423.41, 55.03, -2713.61); set down beside it at (-422.66, 54.99, -2713.61)
ValleyWorld arrival: a plant stands at (-423.43, 55.02, -2713.72); set down beside it at (-422.68, 54.98, -2713.72)
ValleyWorld arrival: a plant stands at (-423.45, 55.02, -2713.84); set down beside it at (-422.70, 54.98, -2713.84)
ValleyWorld arrival: a plant stands at (-423.47, 55.02, -2713.95); set down beside it at (-422.72, 54.98, -2713.95)
ValleyWorld arrival: a plant stands at (-423.48, 55.02, -2714.07); set down beside it at (-422.73, 54.98, -2714.07)
ValleyWorld arrival: a plant stands at (-423.50, 55.03, -2714.18); set down beside it at (-422.75, 54.98, -2714.18)
ValleyWorld arrival: a plant stands at (-423.52, 55.03, -2714.30); set down beside it at (-422.77, 54.99, -2714.30)
ValleyWorld arrival: a plant stands at (-424.75, 55.26, -2722.14); set down beside it at (-424.00, 55.18, -2722.14)
ValleyWorld arrival: a plant stands at (-424.77, 55.27, -2722.25); set down beside it at (-424.02, 55.19, -2722.25)
ValleyWorld arrival: a plant stands at (-424.79, 55.28, -2722.37); set down beside it at (-424.04, 55.19, -2722.37)
ValleyWorld arrival: a plant stands at (-424.80, 55.28, -2722.48); set down beside it at (-424.05, 55.20, -2722.48)
ValleyWorld arrival: a plant stands at (-424.82, 55.29, -2722.60); set down beside it at (-424.07, 55.21, -2722.60)
ValleyWorld arrival: a plant stands at (-424.84, 55.29, -2722.71); set down beside it at (-424.09, 55.22, -2722.71)
ValleyWorld arrival: a plant stands at (-424.86, 55.30, -2722.83); set down beside it at (-424.11, 55.22, -2722.83)
ValleyWorld arrival: a plant stands at (-424.88, 55.30, -2722.94); set down beside it at (-424.13, 55.23, -2722.94)
ValleyWorld arrival: a plant stands at (-424.89, 55.31, -2723.06); set down beside it at (-424.14, 55.24, -2723.06)
ValleyWorld arrival: a plant stands at (-424.91, 55.31, -2723.17); set down beside it at (-424.16, 55.24, -2723.17)
ValleyWorld arrival: a plant stands at (-450.35, 54.60, -2885.33); set down beside it at (-449.98, 54.55, -2884.69)
ValleyWorld arrival: a plant stands at (-450.37, 54.60, -2885.45); set down beside it at (-450.00, 54.55, -2884.80)
ValleyWorld arrival: a plant stands at (-451.71, 54.60, -2893.98); set down beside it at (-450.96, 54.55, -2893.98)
ValleyWorld arrival: a plant stands at (-451.73, 54.60, -2894.09); set down beside it at (-450.98, 54.55, -2894.09)
ValleyWorld arrival: a plant stands at (-451.75, 54.60, -2894.21); set down beside it at (-451.00, 54.55, -2894.21)
ValleyWorld arrival: a plant stands at (-451.76, 54.60, -2894.32); set down beside it at (-451.01, 54.55, -2894.32)
ValleyWorld arrival: a plant stands at (-451.78, 54.60, -2894.44); set down beside it at (-451.03, 54.55, -2894.44)
ValleyWorld arrival: a plant stands at (-451.80, 54.60, -2894.56); set down beside it at (-451.05, 54.55, -2894.56)
ValleyWorld arrival: a plant stands at (-451.82, 54.60, -2894.67); set down beside it at (-451.07, 54.55, -2894.67)
ValleyWorld arrival: a plant stands at (-451.84, 54.60, -2894.79); set down beside it at (-451.09, 54.55, -2894.79)
ValleyWorld arrival: a plant stands at (-451.85, 54.60, -2894.90); set down beside it at (-451.10, 54.55, -2894.90)
ValleyWorld arrival: a plant stands at (-451.87, 54.60, -2895.02); set down beside it at (-451.12, 54.55, -2895.02)
ValleyWorld arrival: a plant stands at (-451.89, 54.61, -2895.13); set down beside it at (-451.14, 54.55, -2895.13)
ValleyWorld arrival: a plant stands at (-451.91, 54.61, -2895.25); set down beside it at (-451.16, 54.55, -2895.25)
ValleyWorld arrival: a plant stands at (-451.93, 54.61, -2895.36); set down beside it at (-451.18, 54.55, -2895.36)
ValleyWorld arrival: a plant stands at (-451.95, 54.61, -2895.48); set down beside it at (-451.20, 54.55, -2895.48)
ValleyWorld arrival: a plant stands at (-451.96, 54.61, -2895.59); set down beside it at (-451.21, 54.56, -2895.59)
ValleyWorld arrival: a plant stands at (-452.05, 54.62, -2896.17); set down beside it at (-451.30, 54.57, -2896.17)
ValleyWorld arrival: a plant stands at (-452.07, 54.63, -2896.28); set down beside it at (-451.32, 54.57, -2896.28)
ValleyWorld arrival: a plant stands at (-452.09, 54.64, -2896.40); set down beside it at (-451.34, 54.58, -2896.40)
ValleyWorld arrival: a plant stands at (-430.91, 56.86, -3091.12); set down beside it at (-430.16, 56.80, -3091.12)
ValleyWorld arrival: a plant stands at (-430.84, 56.86, -3091.22); set down beside it at (-430.09, 56.80, -3091.22)
ValleyWorld arrival: a plant stands at (-430.77, 56.86, -3091.31); set down beside it at (-430.02, 56.80, -3091.31)
ValleyWorld arrival: a plant stands at (-430.70, 56.86, -3091.40); set down beside it at (-429.95, 56.80, -3091.40)
ValleyWorld arrival: a plant stands at (-430.63, 56.86, -3091.49); set down beside it at (-429.88, 56.80, -3091.49)
ValleyWorld arrival: a plant stands at (-430.56, 56.86, -3091.59); set down beside it at (-429.81, 56.80, -3091.59)
ValleyWorld arrival: a plant stands at (-430.49, 56.86, -3091.68); set down beside it at (-429.74, 56.80, -3091.68)
ValleyWorld arrival: a plant stands at (-430.42, 56.86, -3091.77); set down beside it at (-429.67, 56.80, -3091.77)
ValleyWorld arrival: a plant stands at (-430.35, 56.85, -3091.86); set down beside it at (-429.60, 56.80, -3091.86)
ValleyWorld arrival: a plant stands at (-167.14, 61.03, -3305.71); set down beside it at (-166.39, 61.05, -3305.71)
ValleyWorld arrival: a plant stands at (-167.04, 61.05, -3305.76); set down beside it at (-166.29, 61.06, -3305.76)
ValleyWorld arrival: a plant stands at (-166.94, 61.06, -3305.82); set down beside it at (-166.19, 61.07, -3305.82)
ValleyWorld arrival: a plant stands at (-166.84, 61.07, -3305.88); set down beside it at (-166.09, 61.08, -3305.88)
ValleyWorld arrival: a plant stands at (-166.74, 61.09, -3305.93); set down beside it at (-165.99, 61.09, -3305.93)
ValleyWorld arrival: a plant stands at (-166.64, 61.10, -3305.99); set down beside it at (-165.89, 61.11, -3305.99)
ValleyWorld arrival: a plant stands at (-166.54, 61.11, -3306.05); set down beside it at (-165.79, 61.13, -3306.05)
   8.48 h The Riveted Ring, Douwke van Mosdijk (armourer): act:proof_test
ValleyWorld arrival: a plant stands at (-216.49, 58.10, -3269.19); set down beside it at (-215.74, 58.05, -3269.19)
ValleyWorld arrival: a plant stands at (-216.58, 58.10, -3269.13); set down beside it at (-217.23, 58.05, -3269.50)
ValleyWorld arrival: a plant stands at (-216.68, 58.10, -3269.06); set down beside it at (-217.33, 58.05, -3269.44)
ValleyWorld arrival: a plant stands at (-216.78, 58.10, -3269.00); set down beside it at (-217.15, 58.05, -3269.65)
ValleyWorld arrival: a plant stands at (-216.87, 58.10, -3268.93); set down beside it at (-217.25, 58.05, -3269.58)
ValleyWorld arrival: a plant stands at (-216.97, 58.10, -3268.87); set down beside it at (-217.35, 58.05, -3269.52)
ValleyWorld arrival: a plant stands at (-217.07, 58.10, -3268.81); set down beside it at (-217.44, 58.05, -3269.45)
ValleyWorld arrival: a plant stands at (-217.17, 58.10, -3268.74); set down beside it at (-217.17, 58.05, -3269.49)
ValleyWorld arrival: a plant stands at (-217.26, 58.10, -3268.68); set down beside it at (-217.26, 58.05, -3269.43)
ValleyWorld arrival: a plant stands at (-217.36, 58.10, -3268.61); set down beside it at (-217.36, 58.05, -3269.36)
ValleyWorld arrival: a plant stands at (-217.46, 58.10, -3268.55); set down beside it at (-216.71, 58.05, -3267.25)
ValleyWorld arrival: a plant stands at (-217.56, 58.10, -3268.48); set down beside it at (-216.81, 58.05, -3267.18)
ValleyWorld arrival: a plant stands at (-217.65, 58.10, -3268.42); set down beside it at (-218.40, 58.05, -3269.72)
ValleyWorld arrival: a plant stands at (-217.75, 58.10, -3268.36); set down beside it at (-218.50, 58.04, -3269.65)
ValleyWorld arrival: a plant stands at (-217.85, 58.10, -3268.29); set down beside it at (-218.60, 58.04, -3269.59)
ValleyWorld arrival: a plant stands at (-217.94, 58.10, -3268.23); set down beside it at (-218.69, 58.04, -3269.53)
ValleyWorld arrival: a plant stands at (-218.04, 58.10, -3268.16); set down beside it at (-218.79, 58.04, -3269.46)
ValleyWorld arrival: a plant stands at (-218.14, 58.10, -3268.10); set down beside it at (-219.44, 58.03, -3267.35)
ValleyWorld arrival: a plant stands at (-218.24, 58.10, -3268.03); set down beside it at (-219.54, 58.03, -3267.28)
ValleyWorld arrival: a plant stands at (-218.33, 58.10, -3267.97); set down beside it at (-219.63, 58.02, -3267.22)
ValleyWorld arrival: a plant stands at (-218.43, 58.10, -3267.91); set down beside it at (-219.73, 58.02, -3267.16)
ValleyWorld arrival: a plant stands at (-218.53, 58.09, -3267.84); set down beside it at (-219.28, 58.02, -3266.54)
ValleyWorld arrival: a plant stands at (-218.63, 58.09, -3267.78); set down beside it at (-219.38, 58.02, -3266.48)
ValleyWorld arrival: a plant stands at (-218.72, 58.09, -3267.71); set down beside it at (-219.47, 58.02, -3266.41)
ValleyWorld arrival: a plant stands at (-218.82, 58.09, -3267.65); set down beside it at (-219.47, 58.03, -3267.27)
ValleyWorld arrival: a plant stands at (-218.92, 58.09, -3267.58); set down beside it at (-219.57, 58.02, -3267.21)
ValleyWorld arrival: a plant stands at (-219.02, 58.09, -3267.52); set down beside it at (-219.39, 58.02, -3266.87)
ValleyWorld arrival: a plant stands at (-219.11, 58.08, -3267.46); set down beside it at (-219.49, 58.02, -3266.81)
ValleyWorld arrival: a plant stands at (-219.21, 58.08, -3267.39); set down beside it at (-219.58, 58.02, -3266.74)
ValleyWorld arrival: a plant stands at (-219.31, 58.08, -3267.33); set down beside it at (-219.31, 58.02, -3266.58)
   9.07 h The Sign of the Broad Arrow, Marke Gerstra (bowyer): act:popinjay
  10.18 h The Yrestead Assize, Tiema van Kaarmere (courthouse): act:bet_verdict
  10.50 h The Sealed Ledger, Geeke Geringa (bank): act:debtors_board
  10.78 h The Dyke Hall of Yrestead, Hide Fokinga (town_hall): act:pay_taxes
  12.17 h The Hall of the Worshipful Company, Dirt ter Zoutdam (guildhall): act:masterpiece
  12.42 h The Keel and Adze, Martje Wobma (shipyard): act:commission_model
  13.57 h Betske Hall, Betske Pieinga (guildhall): act:masterpiece
  13.87 h The Bung and Stave, Beta van Ouddam (cooper): act:barrel_ride
  14.08 h The Patient Wheel, Douwke Gerstra (mill): act:weigh_miller
  14.32 h Rina's Pans, Rina van Grauwdijk (saltworks): act:taste_brine
  14.57 h The Turning House, Geetje van Nijwerd (mill): act:weigh_miller
  15.82 h Douwe Court, Douwe Ruustra (noble_house): act:petition
  16.07 h The Bellows and Tongs, Dirrt van Moerdijk (smith): act:horseshoe_toss
  16.38 h Hiltje's Physic, Hiltje Sjostra (apothecary): act:guess_the_jar
  16.55 h The Dyke Chapel, Femline ter Wilgdam (temple): act:alms
  16.87 h The Wide Shelf, Hilde of Fenaewick (general_shop): act:haggle
  17.20 h The Spear and Shield, Pier van Ouddam (barracks): act:arm_wrestle
  18.00 h The Fish Steps, Aaltje Lubma (wharf): act:boat_race
  18.57 h The Long Pier, Rintje Aarstra (wharf): act:boat_race
  19.10 h The Salt Landing, Baude Wobsma (wharf): act:boat_race
  19.27 h Wobe's Needle, Wobe Harma (tailor): act:dress_for_the_hall
  19.52 h Aala and Daughters, Aala van Eendveen (general_shop): act:haggle
  19.95 h Wobven and Sons, Ironworkers, Wobven Douwinga (smith): act:horseshoe_toss
ValleyWorld arrival: a plant stands at (-426.20, 56.60, -3071.83); set down beside it at (-425.45, 56.54, -3071.83)
ValleyWorld arrival: a plant stands at (-426.11, 56.60, -3071.91); set down beside it at (-425.36, 56.54, -3071.91)
ValleyWorld arrival: a plant stands at (-426.02, 56.60, -3071.99); set down beside it at (-425.27, 56.54, -3071.99)
ValleyWorld arrival: a plant stands at (-425.94, 56.60, -3072.07); set down beside it at (-425.19, 56.54, -3072.07)
ValleyWorld arrival: a plant stands at (-425.85, 56.60, -3072.15); set down beside it at (-425.10, 56.54, -3072.15)
  20.95 h The Yrestead Staple, Hidde ter Kaardam (warehouse): act:rent_corner
  21.47 h The Steaming Hatch, Pier Douwsma (cookshop): act:mystery_stew
  22.08 h The Brazier Tower, Dirma van Moerdijk (guard_tower): act:climb_view
  22.33 h The Posting Yard, Geeske van Wilgdijk (stable): act:race_bet
  22.60 h The Stone Jug, Annea Sjostra (gaol): act:prisoner_secret
  22.97 h Femline's Livery, Femline van Moerdijk (stable): act:race_bet
  23.52 h The Debtors' Hole, Tjalven Douwsma (gaol): act:prisoner_secret
ValleyWorld arrival: a plant stands at (-410.69, 56.89, -3104.27); set down beside it at (-409.94, 56.87, -3104.27)
ValleyWorld arrival: a plant stands at (-410.77, 56.89, -3104.18); set down beside it at (-410.02, 56.86, -3104.18)
ValleyWorld arrival: a plant stands at (-410.85, 56.88, -3104.10); set down beside it at (-410.10, 56.86, -3104.10)
ValleyWorld arrival: a plant stands at (-410.93, 56.88, -3104.01); set down beside it at (-410.18, 56.85, -3104.01)
ValleyWorld arrival: a plant stands at (-411.01, 56.88, -3103.93); set down beside it at (-410.26, 56.85, -3103.93)
ValleyWorld arrival: a plant stands at (-411.09, 56.87, -3103.84); set down beside it at (-410.34, 56.85, -3103.84)
   0.50 h The Janje Arms, Janje ter Zwanveen (inn): act:hearth_tales
ValleyWorld arrival: a plant stands at (-167.49, 61.04, -3306.16); set down beside it at (-167.12, 60.97, -3305.51)
ValleyWorld arrival: a plant stands at (-167.39, 61.06, -3306.21); set down beside it at (-167.01, 60.98, -3305.56)
ValleyWorld arrival: a plant stands at (-167.28, 61.07, -3306.26); set down beside it at (-167.28, 60.95, -3305.51)
ValleyWorld arrival: a plant stands at (-167.18, 61.08, -3306.31); set down beside it at (-166.43, 61.09, -3306.31)
ValleyWorld arrival: a plant stands at (-167.07, 61.09, -3306.36); set down beside it at (-166.32, 61.10, -3306.36)
ValleyWorld arrival: a plant stands at (-166.97, 61.10, -3306.41); set down beside it at (-166.22, 61.11, -3306.41)
ValleyWorld arrival: a plant stands at (-166.86, 61.11, -3306.46); set down beside it at (-166.11, 61.12, -3306.46)
ValleyWorld arrival: a plant stands at (-166.76, 61.12, -3306.51); set down beside it at (-166.01, 61.13, -3306.51)
   1.55 h The Black Clearing, Lysbet van Brakdam (charcoal_burner): act:ember_walk
ValleyWorld arrival: a plant stands at (-179.72, 59.02, -3281.46); set down beside it at (-178.97, 59.00, -3281.46)
ValleyWorld arrival: a plant stands at (-179.81, 59.02, -3281.39); set down beside it at (-179.06, 59.00, -3281.39)
ValleyWorld arrival: a plant stands at (-179.90, 59.01, -3281.31); set down beside it at (-179.15, 58.99, -3281.31)
ValleyWorld arrival: a plant stands at (-179.99, 59.00, -3281.24); set down beside it at (-179.24, 58.98, -3281.24)
ValleyWorld arrival: a plant stands at (-180.08, 58.99, -3281.16); set down beside it at (-179.33, 58.98, -3281.16)
ValleyWorld arrival: a plant stands at (-180.17, 58.98, -3281.09); set down beside it at (-179.42, 58.97, -3281.09)
ValleyWorld arrival: a plant stands at (-180.26, 58.97, -3281.02); set down beside it at (-179.51, 58.96, -3281.02)
ValleyWorld arrival: a plant stands at (-180.35, 58.96, -3280.94); set down beside it at (-179.60, 58.95, -3280.94)
ValleyWorld arrival: a plant stands at (-430.81, 56.79, -3077.18); set down beside it at (-430.06, 56.75, -3077.18)
ValleyWorld arrival: a plant stands at (-430.90, 56.78, -3077.11); set down beside it at (-430.15, 56.74, -3077.11)
ValleyWorld arrival: a plant stands at (-430.99, 56.77, -3077.03); set down beside it at (-430.24, 56.73, -3077.03)
ValleyWorld arrival: a plant stands at (-431.08, 56.77, -3076.96); set down beside it at (-430.33, 56.73, -3076.96)
ValleyWorld arrival: a plant stands at (-431.17, 56.76, -3076.89); set down beside it at (-430.42, 56.72, -3076.89)
ValleyWorld arrival: a plant stands at (-431.26, 56.75, -3076.81); set down beside it at (-430.51, 56.72, -3076.81)
ValleyWorld arrival: a plant stands at (-431.35, 56.75, -3076.74); set down beside it at (-430.60, 56.71, -3076.74)
ValleyWorld arrival: a plant stands at (-431.44, 56.74, -3076.66); set down beside it at (-430.69, 56.70, -3076.66)
ValleyWorld arrival: a plant stands at (-431.53, 56.73, -3076.59); set down beside it at (-430.78, 56.70, -3076.59)
ValleyWorld arrival: a plant stands at (-446.10, 55.85, -3064.74); set down beside it at (-445.35, 55.81, -3064.74)
ValleyWorld arrival: a plant stands at (-446.19, 55.85, -3064.67); set down beside it at (-445.44, 55.81, -3064.67)
ValleyWorld arrival: a plant stands at (-446.28, 55.85, -3064.59); set down beside it at (-445.53, 55.81, -3064.59)
ValleyWorld arrival: a plant stands at (-446.37, 55.85, -3064.52); set down beside it at (-445.62, 55.81, -3064.52)
ValleyWorld arrival: a plant stands at (-446.46, 55.85, -3064.44); set down beside it at (-445.71, 55.80, -3064.44)
ValleyWorld arrival: a plant stands at (-446.55, 55.85, -3064.37); set down beside it at (-446.55, 55.80, -3063.62)
ValleyWorld arrival: a plant stands at (-446.64, 55.85, -3064.30); set down beside it at (-446.27, 55.80, -3063.65)
ValleyWorld arrival: a plant stands at (-446.73, 55.85, -3064.22); set down beside it at (-446.36, 55.80, -3063.57)
ValleyWorld arrival: a plant stands at (-446.21, 55.85, -3063.74); set down beside it at (-445.46, 55.80, -3063.74)
ValleyWorld arrival: a plant stands at (-446.11, 55.85, -3063.81); set down beside it at (-445.36, 55.80, -3063.81)
ValleyWorld arrival: a plant stands at (-446.02, 55.85, -3063.89); set down beside it at (-445.27, 55.80, -3063.89)
ValleyWorld arrival: a plant stands at (-445.93, 55.85, -3063.96); set down beside it at (-445.18, 55.80, -3063.96)
ValleyWorld arrival: a plant stands at (-445.84, 55.85, -3064.03); set down beside it at (-445.09, 55.80, -3064.03)
ValleyWorld arrival: a plant stands at (-445.74, 55.85, -3064.10); set down beside it at (-444.99, 55.80, -3064.10)
ValleyWorld arrival: a plant stands at (-177.25, 58.83, -3271.55); set down beside it at (-176.61, 58.79, -3271.18)
ValleyWorld arrival: a plant stands at (-177.16, 58.83, -3271.63); set down beside it at (-176.51, 58.79, -3271.25)
ValleyWorld arrival: a plant stands at (-177.07, 58.84, -3271.70); set down beside it at (-176.42, 58.79, -3271.32)
ValleyWorld arrival: a plant stands at (-176.89, 58.84, -3271.84); set down beside it at (-176.51, 58.79, -3271.19)
ValleyWorld arrival: a plant stands at (-176.79, 58.84, -3271.91); set down beside it at (-176.42, 58.79, -3271.26)
ValleyWorld arrival: a plant stands at (-176.70, 58.85, -3271.98); set down beside it at (-176.33, 58.79, -3271.33)
ValleyWorld arrival: a plant stands at (-176.61, 58.85, -3272.05); set down beside it at (-177.36, 58.79, -3272.05)
ValleyWorld arrival: a plant stands at (-176.52, 58.85, -3272.12); set down beside it at (-176.52, 58.79, -3271.37)
ValleyWorld arrival: a plant stands at (-176.42, 58.85, -3272.20); set down beside it at (-175.67, 58.82, -3272.20)
ValleyWorld arrival: a plant stands at (-176.33, 58.85, -3272.27); set down beside it at (-175.58, 58.82, -3272.27)
ValleyWorld arrival: a plant stands at (-176.24, 58.85, -3272.34); set down beside it at (-175.49, 58.83, -3272.34)
ValleyWorld arrival: a plant stands at (-176.15, 58.85, -3272.41); set down beside it at (-175.40, 58.83, -3272.41)
ValleyWorld arrival: a plant stands at (-176.06, 58.85, -3272.48); set down beside it at (-175.31, 58.84, -3272.48)
ValleyWorld arrival: a plant stands at (-175.96, 58.85, -3272.55); set down beside it at (-175.21, 58.84, -3272.55)
ValleyWorld arrival: a plant stands at (-175.87, 58.86, -3272.62); set down beside it at (-175.12, 58.85, -3272.62)
   4.37 h The Sign of the Peel, Eelrt van Nijwerd (bakery): act:coin_in_cake
   4.95 h The Lamp and Pillow, Aarke ter Zoutdam (inn): act:hearth_tales
   5.45 h Hilke's Livery, Hilke van Aalmere (stable): act:race_bet
   6.53 h The Yrestead Gate, Wieke Aarstra (gatehouse): act:pay_toll
FAIL EHb2 Yrestead: every one of 43 doors has its keeper and its words  [["The Sign of the Peel (bakery): no card: \'[@interact] Trade with Eelrt van Nijwerd\'", "Annea\'s Loupe (goldsmith): no card: \'[@interact] Trade with Annea Sjostra\'", "The Lamp and Pillow (inn): no card: \'[@interact] Trade with Aarke ter Zoutdam\'", "Hilke\'s Livery (stable): no card: \'[@interact] Trade with Hilke van Aalmere\'"]]
PASS EHb3 Yrestead: one thing done at each of 37 doors open that day  [of 43]
FAIL EHb4 Yrestead: what was not used was shut all day by its hours or the rest day  [["tavern 12-01", "goldsmith 09-17", "tavern 12-01", "general_shop 07-18 rest day", "smith 06-18 rest day", "warehouse 06-19 rest day"]; unexplained ["Douwe\'s Alehouse", "Annea\'s Loupe", "The Bent Nail"]]
TOWN EVERY HOUSE: 2/5 passed
```

2 pass, 3 not; SCRIPT ERROR lines 10; leaks at exit: test_town_every_house_only_b

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_people_only_hearthfolk_fjordfolk_imperial_clanfolk_fenfolk | **red** | 550 | 3.7 | 2 |
| test_every_script_loads | PASS | 170 | 3.6 | 2 |
| test_home_place | **red** | 1393 | 3.7 | 2 |
| test_look_map | PASS | 262 | 3.9 | 2 |
| test_town_every_house_only_b | **red** | 1921 | 6.0 | 1 |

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

test_town_every_house_only_b:
```
FAIL EHb1 Yrestead, a town of the fenfolk: 43 houses of a trade, none dark  [["farmstead"]]
FAIL EHb2 Yrestead: every one of 43 doors has its keeper and its words  [["The Sign of the Peel (bakery): no card: \'[@interact] Trade with Eelrt van Nijwerd\'", "Annea\'s Loupe (goldsmith): no card: \'[@interact] Trade with Annea Sjostra\'", "The Lamp and Pillow (inn): no card: \'[@interact] Trade with Aarke ter Zoutdam\'", "Hilke\'s Livery (stable): no card: \'[@interact] Trade with Hilke van Aa
FAIL EHb4 Yrestead: what was not used was shut all day by its hours or the rest day  [["tavern 12-01", "goldsmith 09-17", "tavern 12-01", "general_shop 07-18 rest day", "smith 06-18 rest day", "warehouse 06-19 rest day"]; unexplained ["Douwe\'s Alehouse", "Annea\'s Loupe", "The Bent Nail"]]
```
