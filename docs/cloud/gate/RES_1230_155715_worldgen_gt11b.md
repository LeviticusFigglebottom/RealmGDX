# Result 1230_155715_worldgen_gt11b (part, 4 to come, 16:14 UTC, by GT11's second session)
- branch: claude/prod-worldgen-four-try3 @ be583258bb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 2 not**; SCRIPT ERROR lines, all runs: 2

Taken by GT11b, 16:00 UTC: test_every_script_loads, the tool zz_10, test_wall_grain, test_settlement_placement, test_settlement_planner, test_settlement_services and test_settlement_dress. **Free:** test_quarter_edge, test_quarter_edge_places, test_settlement_animals, test_settlement_looks, test_settlement_voice, test_biome_looks, test_hamlets_whole, test_quarters.

Still to come: test_settlement_dress, test_settlement_placement, test_settlement_planner, test_settlement_services

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| zz_10 | be583258bb | RED | 1 | 0 | 1 | 0 | 2 |
| test_wall_grain | be583258bb | pass | 92 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | be583258bb | RED | 143 | 3.0 | 1 | 0 | 2 |
| zz_10_REPAIRED_COPY | be583258bb | pass | 146 | 3.2 | 0 | 0 | 2 |

### zz_10, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: The member "Sky" shadows a native class.
at: GDScript::reload (res://world/settlement/tools/zz_10.gd:3)
--- last lines
SCRIPT ERROR: Parse Error: The member "Sky" shadows a native class.
          at: GDScript::reload (res://world/settlement/tools/zz_10.gd:3)
ERROR: Failed to load script "res://world/settlement/tools/zz_10.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

### test_every_script_loads, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: The member "Sky" shadows a native class.
at: GDScript::reload (res://world/settlement/tools/zz_10.gd:3)
FAIL ES0 3740 scripts load  [res://world/settlement/tools/zz_10.gd]
--- last lines
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 3740 scripts load  [res://world/settlement/tools/zz_10.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

### test_wall_grain, run 1: the lines asked for (14)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     townhouse of the hearthfolk        specks: 3.2 % before, 0.1 % now
     cottage of the imperial            specks: 0.1 % before, 0.4 % now
     tavern of the hearthfolk           specks: 2.1 % before, 0.3 % now
     boat_longhouse of the fjordfolk    specks: 6.9 % before, 0.3 % now
     smithy of the hearthfolk           specks: 2.1 % before, 0.3 % now
     market_hall of the imperial        specks: 7.4 % before, 0.1 % now
     barn of the clanfolk               specks: 3.1 % before, 0.1 % now
ok   WG1 the same buildings but for shades []
ok   WG2 no speckle up a wall []
ok   WG3 without the pass 6 of 7 kinds are speckled
ok   WG4 asked for by the style alone
     it costs at most 677 ms a building
WALL GRAIN: PASS
```

### zz_10_REPAIRED_COPY, run 1: the lines asked for (97)
```
ZZ moved door settlement_hamlet_1_b0 at (168.9, -728.0): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b0 at (168.6, -728.9): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b1 at (177.5, -734.2): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b1 at (176.5, -734.3): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b1 at (172.6, -735.0): 26.25 -> 26.25, ground 4 -> 9, new pads near []
ZZ moved door settlement_hamlet_1_b2 at (177.3, -749.8): 26.25 -> 26.25, ground 4 -> -1, new pads near ["[181.75, -753.5, 1.66253569854027, 26.25, 17.0, 0.0, 0.0, 1.0]"]
ZZ moved door settlement_hamlet_1_b2 at (176.3, -749.6): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b2 at (175.3, -749.5): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b3 at (173.5, -761.3): 26.25 -> 26.25, ground 4 -> -1, new pads near ["[178.75, -759.25, 1.69351156379622, 26.25, 4.0, 0.0, 0.0, 1.0]"]
ZZ moved door settlement_hamlet_1_b4 at (148.5, -727.9): 26.50 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b4 at (148.1, -727.0): 26.50 -> 26.26, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b4 at (147.7, -726.1): 26.50 -> 26.27, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b4 at (147.3, -725.2): 26.50 -> 26.29, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b4 at (146.9, -724.3): 26.50 -> 26.32, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b5 at (163.4, -763.5): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b5 at (163.4, -762.5): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved door settlement_hamlet_1_b5 at (163.5, -761.5): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved settlement_hamlet_1 street 1 real false at (170.3, -728.1): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved settlement_hamlet_1 street 1 real false at (169.3, -728.0): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved settlement_hamlet_1 street 1 real false at (168.3, -728.0): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved settlement_hamlet_1 street 1 real false at (167.3, -727.9): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ moved settlement_hamlet_1 street 1 real false at (166.3, -727.9): 26.25 -> 26.25, ground 4 -> -1, new pads near []
ZZ milestone missing on road_80 (hamlet_5 to junction_35, 523 m) at 3800 m from the hub, (-563.9179, 3123.601): ["hamlet"]
ZZ sky seed 1: settlement_hamlet_1 of 6 houses
ZZ   9.5 Mairag Balross: at work
ZZ   9.5 Tormodach Balross: at work
ZZ   9.5 Dearina Balross: at work
ZZ   9.5 Ceita Achdhu: indoors home
ZZ   9.5 Dughal Achdhu: indoors home
ZZ   9.5 Tormodach Achdhu: indoors home
ZZ   9.5 Fingal Achdhu: indoors home
ZZ   9.5 Briag Kindhu: indoors home
ZZ   9.5 Calum Kindhu: indoors home
ZZ   9.5 Brannie Kindhu: indoors home
ZZ   9.5 Alastan Kinmore: indoors inn
ZZ   9.5 Maira Kinmore: indoors home
ZZ   11.0 Mairag Balross: at work
ZZ   11.0 Tormodach Balross: at work
ZZ   11.0 Dearina Balross: at work
ZZ   11.0 Ceita Achdhu: indoors home
ZZ   11.0 Dughal Achdhu: at centre
ZZ   11.0 Tormodach Achdhu: indoors home
ZZ   11.0 Fingal Achdhu: at centre
ZZ   11.0 Briag Kindhu: indoors home
ZZ   11.0 Calum Kindhu: indoors home
ZZ   11.0 Brannie Kindhu: indoors home
ZZ   11.0 Alastan Kinmore: indoors inn
ZZ   11.0 Maira Kinmore: indoors home
ZZ   14.0 Mairag Balross: at work
ZZ   14.0 Tormodach Balross: at work
ZZ   14.0 Dearina Balross: at work
ZZ   14.0 Ceita Achdhu: indoors home
ZZ   14.0 Dughal Achdhu: indoors home
ZZ   14.0 Tormodach Achdhu: indoors home
ZZ   14.0 Fingal Achdhu: indoors home
ZZ   14.0 Briag Kindhu: indoors home
ZZ   14.0 Calum Kindhu: indoors home
ZZ   14.0 Brannie Kindhu: indoors home
ZZ   14.0 Alastan Kinmore: indoors inn
ZZ   14.0 Maira Kinmore: indoors home
ZZ sky seed 4: settlement_hamlet_1 of 7 houses
ZZ   9.5 Tuyene Nine Cranes: at work
ZZ   9.5 Boran Nine Cranes: indoors home
ZZ   9.5 Sesira Nine Cranes: indoors home
ZZ   9.5 Nartai Nine Arrows: indoors home
ZZ   9.5 Dordai Nine Arrows: indoors home
ZZ   9.5 Ochiran Nine Arrows: indoors home
ZZ   9.5 Keddai Nine Arrows: indoors home
ZZ   9.5 Chagtur Nine Foxes: indoors home
ZZ   9.5 Odoira Nine Foxes: indoors home
ZZ   9.5 Chagai Nine Foxes: indoors home
ZZ   9.5 Oyubek Three Rams: indoors inn
ZZ   9.5 Sarlun Three Rams: indoors home
ZZ   11.0 Tuyene Nine Cranes: at work
ZZ   11.0 Boran Nine Cranes: indoors home
ZZ   11.0 Sesira Nine Cranes: indoors home
ZZ   11.0 Nartai Nine Arrows: indoors home
ZZ   11.0 Dordai Nine Arrows: at centre
ZZ   11.0 Ochiran Nine Arrows: at centre
ZZ   11.0 Keddai Nine Arrows: indoors home
ZZ   11.0 Chagtur Nine Foxes: indoors home
ZZ   11.0 Odoira Nine Foxes: indoors home
ZZ   11.0 Chagai Nine Foxes: indoors home
ZZ   11.0 Oyubek Three Rams: indoors inn
ZZ   11.0 Sarlun Three Rams: indoors home
ZZ   14.0 Tuyene Nine Cranes: at work
ZZ   14.0 Boran Nine Cranes: indoors home
ZZ   14.0 Sesira Nine Cranes: indoors home
ZZ   14.0 Nartai Nine Arrows: indoors home
ZZ   14.0 Dordai Nine Arrows: indoors home
ZZ   14.0 Ochiran Nine Arrows: indoors home
ZZ   14.0 Keddai Nine Arrows: indoors home
ZZ   14.0 Chagtur Nine Foxes: indoors home
ZZ   14.0 Odoira Nine Foxes: indoors home
ZZ   14.0 Chagai Nine Foxes: indoors home
ZZ   14.0 Oyubek Three Rams: indoors inn
ZZ   14.0 Sarlun Three Rams: indoors home
```

**world/settlement/tools/zz_10.gd does not parse on be583258: the member "Sky" shadows a native class (Godot 4.8-beta5).** Give the constant another name. The row zz_10_REPAIRED_COPY is a scratch copy here with only that word changed (Sky to SkyC); its ZZ lines are below.
