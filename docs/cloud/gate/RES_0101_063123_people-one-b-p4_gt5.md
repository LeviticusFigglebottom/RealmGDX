# Result 0101_063123_people-one-b-p4_gt5 (FINAL, 07:21 UTC, by GT5; 1 of 1)
- taken by GT5, 2027-01-01 06:39 UTC
- branch: claude/prod-people-p4-join @ 9c5667d7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_first_half | **red** (exit -15) | 1252 | 5.5 | 0 | 0 |

### test_first_half: failing lines
```
    TOAST [d1 15:01 +1m] Silk is strung across the way ahead. It would hold whoever walks into it, and something would feel it. A blade clears it, or a flame, or a thrown stone.
    GOAL [d1 15:01 +1m] ''
  [d1 15:10 +10m] (8194,13) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | (ten-minute mark) => doing: fight (guard) half | GOAL '' | prompt '' (HUD '[@interact] Talk to Wilkin') | panel '' | purse <null>->150; hp <null>->99; needs <null>->; journal <null>->0; rumours <null>->9; skills{+t:craft=40.0, +t:cooking=40.0, +t:alchemy=35.0, +w:blade=26100, +w:short=0, +w:heavy=0, +w:polearm=0, +w:range
    TOAST [d1 15:11 +11m] The goblin falls. You take: Handful of Bright Trinkets, 2 × Bundle of Village Tools.
  [d1 15:11 +11m] (8195,12) DUNGEON:Hollowbone Barrow Hollowbone Barrow | keys | DUEL guard half => {"at":"(8195,12) DUNGEON:Hollowbone Barrow Hollowbone Barrow","blows_met":{"?":1},"blows_seen":3,"dodges":0,"downed":false,"foe_hits":2,"foe_hp_left":{"barrow_goblin_tribe_5":60.0,"barrow_goblin_tribe_6":11.21,"barrow_skeleton_1":64.0,"barrow_skeleton_2":64.0,"barrow_skeleton_3":64.0,"site_0/hero_ro
TRY {"end":"down there","fights":[[1,100,99,7.8]],"form":"door","hp":99,"hp0":100,"s":12,"seed":9}
region settlement hamlet_1 "Selomar" at (20, 720): trade, green round market, 29 buildings, clanfolk, blossom_vale
region settlement hamlet_2 "Belilric" at (320, -600): timber, street round timber_yard, 30 buildings, imperial, birch_hills
region settlement hamlet_3 "Drailwick" at (620, 0): grain, scatter round green, 31 buildings, imperial, ashlands
    GOAL [d1 15:00 +0m] 'Find a bed for the night at the Sunken Flagon.'
    TOAST [d1 15:00 +0m] You go down into Hollowbone Barrow.
    GOAL [d1 15:01 +1m] ''
  [d1 15:10 +10m] (8194,-16) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | (ten-minute mark) => doing: fight (guard) half | GOAL '' | prompt '' | panel '' | purse <null>->150; hp <null>->99; needs <null>->; journal <null>->0; rumours <null>->3; skills{+t:craft=40.0, +t:cooking=40.0, +t:alchemy=35.0, +w:blade=26100, +w:short=0, +w:heavy=0, +w:polearm=0, +w:ranged=0, +w:unarmed=5120}; items{+stee
    TOAST [d1 15:10 +10m] The goblin falls. You take: 4 × goblin brew.
  [d1 15:10 +10m] (8194,-16) DUNGEON:Hollowbone Barrow Hollowbone Barrow | keys | DUEL guard half => {"at":"(8194,-16) DUNGEON:Hollowbone Barrow Hollowbone Barrow","blows_met":{"?":1},"blows_seen":2,"dodges":0,"downed":false,"foe_hits":2,"foe_hp_left":{"barrow_goblin_tribe_6":60.0,"barrow_goblin_tribe_7":11.21,"barrow_skeleton_1":64.0,"barrow_skeleton_2":64.0,"barrow_skeleton_3":64.0,"site_0/hero_
```

## Notes
- test_first_half ended by hand after 19 minutes (exit -15 or 143 is that hand), **no verdict**: a3292b54 is the one sha now and it runs there (0101_071721_people-five-b-p4).
