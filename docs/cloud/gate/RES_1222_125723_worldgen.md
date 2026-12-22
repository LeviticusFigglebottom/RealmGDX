# Result 1222_125723_worldgen
- branch: claude/prod-worldgen2 @ 97a3168df6f58d9038ca89cf40d1b05888258d1a; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

## Part 1 (13:01 UTC): test_hub_bridge_ridden, first as asked
FAIL (exit 1, 60 s; a row in run_godot_headless_ci.ps1), SCRIPT ERROR 0. Whole output (minus the engine banner line):
```

         ValleyTerrainCollision HeightMapShape3D , 87.7 m off in the way at (-87.2, 8.7)
         ValleyTerrainCollision HeightMapShape3D , 87.2 m off in the way at (-86.8, 8.5)
         ValleyTerrainCollision HeightMapShape3D , 86.7 m off in the way at (-86.3, 8.4)
         ValleyTerrainCollision HeightMapShape3D , 86.2 m off in the way at (-85.8, 8.2)
         ValleyTerrainCollision HeightMapShape3D , 85.7 m off in the way at (-85.3, 8.1)
         a slope of 0.33 in a metre at (-87.6, 8.9), track +0.0: 1.50 to 1.42 m
         a slope of 0.44 in a metre at (-85.7, 8.2), track +0.0: 0.11 to 0.04 m
         a slope of 0.37 in a metre at (-83.8, 7.7), track +0.0: 1.05 to 1.10 m
         a lip of 0.50 m at (-80.5, 7.1), track +0.0: 1.25 to 1.75 m
         a lip of 0.11 m at (-90.4, 10.6), track +0.7: 1.67 to 1.56 m
         a lip of 0.16 m at (-88.8, 9.5), track +0.7: 0.21 to 0.05 m
         a lip of 0.13 m at (-86.7, 8.5), track +0.7: -1.00 to -0.87 m
         a lip of 0.12 m at (-84.8, 7.9), track +0.7: 0.74 to 0.86 m
         a slope of 0.47 in a metre at (-82.8, 7.5), track +0.7: 1.50 to 1.50 m
         a lip of 0.50 m at (-80.6, 7.1), track +0.7: 1.25 to 1.75 m
         a lip of 0.14 m at (-85.7, 8.2), track -0.7: 1.68 to 1.54 m
         a slope of 0.36 in a metre at (-83.1, 7.5), track -0.7: 1.31 to 1.36 m
         a lip of 0.50 m at (-80.4, 7.0), track -0.7: 1.25 to 1.75 m
FAIL the bridge by the mill is ridden over: 18 places a cart would stop at
ok   a sill 0.14 m high across the deck is felt
       40228 ms
SUMMARY 1 FAILED
```

The rest (test_ways_ridden set=0..4 and the 8 suites + data_tools) is queued next; REQ_1222_122721 was already running and is answered separately.
