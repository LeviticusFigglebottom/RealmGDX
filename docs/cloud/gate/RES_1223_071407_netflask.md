# Result 1223_071407_netflask (final)
- branch: claude/prod-weapons-netflask @ 69aff63f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**test_net_flask green, every NF10 row:** burning on open ground 6.03 s in the clear, 2.32 s in rain, 6.02 s in rain under a roof.

test_net_flask, NF10:
```
NF10 the spot of before: (35.375, 2.483696, 31.3125), ground 2.25, over it CraftCollision_64_83 at (35.375, 2.6875, 31.3125)
CHECK ok   NF10 a place under the open sky ["CraftCollision_64_83", "-"]
CHECK ok   NF10 rain has it out sooner { "clear": { "s": 6.03333333333333, "at_1s": { "open": true, "rain": 0.0, "tall": 1.0, "light": 2.14820671081543, "steam": false }, "state": "clear", "bps": 0 }, "rain": { "s": 2.31666666666667, "at_1s": { "open": true, "rain": 0.6003, "tall": 0.62000000476837, "light": 1.00373542308807, "steam": true }, "state": "rain", "bps": 6003 }, "roof": { "s": 6.01666666666667, "at_1s": { "open": false, "rain": 0.0, "tall": 1.0, "light": 2.20108318328857, "steam": false }, "state": "rain", "bps": 6003 } }
CHECK ok   NF10 and it is seen: low flames and steam { "clear": { "s": 6.03333333333333, "at_1s": { "open": true, "rain": 0.0, "tall": 1.0, "light": 2.14820671081543, "steam": false }, "state": "clear", "bps": 0 }, "rain": { "s": 2.31666666666667, "at_1s": { "open": true, "rain": 0.6003, "tall": 0.62000000476837, "light": 1.00373542308807, "steam": true }, "state": "rain", "bps": 6003 }, "roof": { "s": 6.01666666666667, "at_1s": { "open": false, "rain": 0.0, "tall": 1.0, "light": 2.20108318328857, "steam": false }, "state": "rain", "bps": 6003 } }
CHECK ok   NF10 planted, a roof over it: the rain does nothing { "s": 6.01666666666667, "at_1s": { "open": false, "rain": 0.0, "tall": 1.0, "light": 2.20108318328857, "steam": false }, "state": "rain", "bps": 6003 }
CHECK ok   NF10 there is a water's edge (-120.0, -2.5, 90.5)
CHECK ok   NF10 what lies over the water does not burn, and it is over sooner [9, 4.90909090909091]
CHECK ok   NF10 there is water in the valley (-120.0, -2.5, 92.0)
CHECK ok   NF10 on water it does not burn 
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_net_flask | PASS | 223 | 3.3 |  |
