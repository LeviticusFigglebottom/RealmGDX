# Result 1223_103330_creatures (final, 16:09 UTC, by GT3)
- branch: claude/prod-roost-beast @ 1911b53f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_dungeon_roost is green on 1911b53f: the fight room has its floor again** (it was red on 9066083b and on the probe 09573912).
**test_fauna_life 1945 of 1946: the antelope has no body `wild_antelope`.**
Its file is there (`data/themes/fantasy/lands/fauna_creatures/wild_antelope.json`); of the eight kinds in that folder it is the only one that extends `deer`, the other seven are found. `data/creatures/deer.json` differs between the two sides of the merge 575fb6ac. That is where I would look; the cause is not proven here. A second run gives the same row.
**test_biome_fauna: one row, "none of 2642 ground animals in water", finds otters and swans in water at (-79, -271) to (-83, -277).** Both are kinds that live by the water; whether the row should leave out kinds whose `home` is water, or they are placed where they should not be, is for the lane to say. 13 objects leak at exit.
A second run of test_biome_fauna gives the same row.
test_dungeon_space is green, the siege tunnel included.

6 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: test_biome_fauna, test_biome_fauna.run2

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_hunt | PASS | 145 | 2.2 | 3 |
| test_beast_warns | PASS | 35 | 1.3 | 3 |
| test_biome_fauna | **red** | 148 | 2.4 | 3 |
| test_biome_fauna.run2 | **red** | 207 | 2.4 | 3 |
| test_dungeon_roost | PASS | 64 | 2.0 | 3 |
| test_dungeon_space | PASS | 797 | 1.8 | 3 |
| test_fauna_life | **red** | 144 | 2.2 | 3 |
| test_fauna_life.run2 | **red** | 143 | 2.2 | 3 |
| test_herds_unseen | PASS | 43 | 1.5 | 3 |
| test_wild_monsters | PASS | 89 | 1.5 | 3 |

test_biome_fauna:
```
FAIL none of 2642 ground animals in water, on a road or pad, in a site, hamlet or Belorgard: otter at (-78.86804, -270.1043): in water; otter at (-80.32504, -270.7514): in water; otter at (-79.75816, -271.377): in water; swan at (-82.72105, -277.2856): in water; swan at (-82.18823, -275.8689): in water
BIOME FAUNA: 1 FAILED
```

test_biome_fauna.run2:
```
FAIL none of 2642 ground animals in water, on a road or pad, in a site, hamlet or Belorgard: otter at (-78.86804, -270.1043): in water; otter at (-80.32504, -270.7514): in water; otter at (-79.75816, -271.377): in water; swan at (-82.72105, -277.2856): in water; swan at (-82.18823, -275.8689): in water
BIOME FAUNA: 1 FAILED
```

test_fauna_life:
```
FAIL antelope: no body `wild_antelope`
FAUNA LIFE: FAILED (1945 passed, 1 failed)
```

test_fauna_life.run2:
```
FAIL antelope: no body `wild_antelope`
FAUNA LIFE: FAILED (1945 passed, 1 failed)
```
