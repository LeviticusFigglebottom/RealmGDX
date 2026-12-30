# Result 1230_135512_perf-sleepdiag_gt5 (final, 14:16 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-30 14:01 UTC
- branch: claude/prod-perf-wakediag-8 @ 1049a830; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sleep_diag_1_ba_0_0 | PASS | 210 | 4.4 | 0 | 0 |
| test_sleep_diag_2_bb_0_0 | PASS | 216 | 4.3 | 0 | 0 |
| test_sleep_diag_3_ba_0_120 | PASS | 306 | 4.5 | 0 | 0 |



Nothing to come here.

## Notes
- The plain run is not wanted; the three with their settings are below.

## The answer (GT5, 14:35 UTC): three runs, each alone on the machine
- **PAIR=ba SLOW=0,0:** state 2 OTHER: in the people's text only `spare` differs, ["marta_quillfeather","edyth_barrow"] against ["marta_quillfeather"]; state 3 is the SAME again. road_life parts by one minute of the clock.
- **PAIR=bb SLOW=0,0:** all four states the SAME, no section parts.
- **PAIR=ba SLOW=0,120:** all four states the SAME; spell_craft parts from state 1 on: {} against the empty record with its defaults (casts 0, forms [], ...). So that one is whether the record had been made yet, and nothing learnt or lost.
- NOT seen in these three: the Chronicle's own hash differing in state 3 (0xa4780baddcf317ef against 0x467ae27a7a4bd623, twice in test_sleep_frame here today). It was 0x467ae27a7a4bd623 in all six lives.

### PAIR=ba SLOW=0,0: 10 lines
```
SLEEPDIAG state 0: { "hash": "0xc09b555d6a06b525", "tick": 2876100, "purse": 623, "people": 1321130862, "rests": 1, "hp": 100.0 } / { "hash": "0xc09b555d6a06b525", "tick": 2876100, "purse": 623, "people": 1321130862, "rests": 1, "hp": 100.0 }  SAME
SLEEPDIAG state 1: { "hash": "0x524f5876e12ffca7", "tick": 2877540, "purse": 616, "people": 2913535042, "rests": 2, "hp": 100.0 } / { "hash": "0x524f5876e12ffca7", "tick": 2877540, "purse": 616, "people": 2913535042, "rests": 2, "hp": 100.0 }  SAME
SLEEPDIAG state 2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 } / { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 3382736733, "rests": 3, "hp": 100.0 }  OTHER
SLEEPDIAG   people parts at 6593:
SLEEPDIAG     nerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather","edyth_barrow"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76,"government":"monarchy","key":"belorgard","name":"Belorgard","policies":[],"prosperity":0.99934387207031
SLEEPDIAG     nerals":[],"graves":[],"grown":[],"heads":[1997,1277,0],"kids":[],"last_cast":-9999,"last_key":"","last_town":-9999,"n":0,"news":[],"posts":{},"rev":0,"said":{},"seen":{},"spare":["marta_quillfeather"],"used":{},"v":1,"year":[]},"settlement_id":216172782113783809,"settlement_info":{"ambience":["cheerful"],"biome":"temperate_meadow","faction":"the Empire of Osuric","food_security":1.0,"garrison":76,"government":"monarchy","key":"belorgard","name":"Belorgard","policies":[],"prosperity":0.999343872070312,"region":"the
SLEEPDIAG state 3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } / { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }  SAME
SLEEPDIAG   PLYR/0/road_life parts at 84:
SLEEPDIAG     {"dangers":[],"fled":{},"met":{"c7001998:heard":{"bought":{},"did":[],"first":2879641,"from":"Evunwyn","harmed":false,"helped":false,"kind":"errand","last":2879641,"name":"Ysolde Garth","road":"road_23","times":1,"to":"Beliawyn"},"c7001999:heard":{"bought":{},"did":[],"first":2879641,"from":"Gwynilmar","harmed":false,"helped":false,"kind":"errand","last":2879641,"name":"Mabel Barley","road":"road_23","times":1,"to":"Belorgard"}},"schema_version":1}
SLEEPDIAG     {"dangers":[],"fled":{},"met":{"c7001998:heard":{"bought":{},"did":[],"first":2879640,"from":"Evunwyn","harmed":false,"helped":false,"kind":"errand","last":2879640,"name":"Ysolde Garth","road":"road_23","times":1,"to":"Beliawyn"},"c7001999:heard":{"bought":{},"did":[],"first":2879641,"from":"Gwynilmar","harmed":false,"helped":false,"kind":"errand","last":2879641,"name":"Mabel Barley","road":"road_23","times":1,"to":"Belorgard"}},"schema_version":1}
```
### PAIR=bb SLOW=0,0: 4 lines
```
SLEEPDIAG state 0: { "hash": "0xc09b555d6a06b525", "tick": 2876100, "purse": 623, "people": 1321130862, "rests": 1, "hp": 100.0 } / { "hash": "0xc09b555d6a06b525", "tick": 2876100, "purse": 623, "people": 1321130862, "rests": 1, "hp": 100.0 }  SAME
SLEEPDIAG state 1: { "hash": "0x524f5876e12ffca7", "tick": 2877540, "purse": 616, "people": 2913535042, "rests": 2, "hp": 100.0 } / { "hash": "0x524f5876e12ffca7", "tick": 2877540, "purse": 616, "people": 2913535042, "rests": 2, "hp": 100.0 }  SAME
SLEEPDIAG state 2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 } / { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 }  SAME
SLEEPDIAG state 3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } / { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }  SAME
```
### PAIR=ba SLOW=0,120: 13 lines
```
SLEEPDIAG state 0: { "hash": "0xc09b555d6a06b525", "tick": 2876100, "purse": 623, "people": 1321130862, "rests": 1, "hp": 100.0 } / { "hash": "0xc09b555d6a06b525", "tick": 2876100, "purse": 623, "people": 1321130862, "rests": 1, "hp": 100.0 }  SAME
SLEEPDIAG state 1: { "hash": "0x524f5876e12ffca7", "tick": 2877540, "purse": 616, "people": 2913535042, "rests": 2, "hp": 100.0 } / { "hash": "0x524f5876e12ffca7", "tick": 2877540, "purse": 616, "people": 2913535042, "rests": 2, "hp": 100.0 }  SAME
SLEEPDIAG   PLYR/0/spell_craft parts at 1:
SLEEPDIAG     {}
SLEEPDIAG     {"casts":0,"forms":[],"licence_until":-1,"rot_day":-1,"schema_version":1,"schools":[],"warned":false}
SLEEPDIAG state 2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 } / { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 }  SAME
SLEEPDIAG   PLYR/0/spell_craft parts at 1:
SLEEPDIAG     {}
SLEEPDIAG     {"casts":0,"forms":[],"licence_until":-1,"rot_day":-1,"schema_version":1,"schools":[],"warned":false}
SLEEPDIAG state 3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } / { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }  SAME
SLEEPDIAG   PLYR/0/spell_craft parts at 1:
SLEEPDIAG     {}
SLEEPDIAG     {"casts":0,"forms":[],"licence_until":-1,"rot_day":-1,"schema_version":1,"schools":[],"warned":false}
```
