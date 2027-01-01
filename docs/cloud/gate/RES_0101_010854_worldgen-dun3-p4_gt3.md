# Result 0101_010854_worldgen-dun3-p4_gt3 (FINAL, 01:20 UTC, by GT3)
- branch: claude/prod-worldgen-five-try38-p4 @ aee4a80eb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**This commit has the same fault as 466404ebb: second_mouths.gd uses SitePlan without declaring it (RES_0101_005854_worldgen-out2-p4_gt3; most likely `const SitePlan := preload("res://world/grammar/valley_site_plan.gd")` is missing).** Countries of number 5 are laid here without the second mouths, and the SCRIPT ERROR lines below are that.

**Every line, whole, of the runs that have ended:**

zz_dun
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

DUN old_empire:3:5 home hub n 38 | 739:t1 1329:t1 1597:t1 1657:t1 1947:t1 2045:t1 2573:t1 2597:t1(borrowed_supper, site t1) 2618:t1 3181:t1 3295:t2 3815:t2 3860:t1 4105:t1 4111:t1 4297:t2(house_that_counts, site t1) 4392:t2 4430:t2 4621:t2 4703:t2 4707:t2 4768:t2 4973:t2 4980:t3 5084:t3 5132:t3 5307:t2 5391:t2 5543:t3 5552:t4(tower_downward, site t3) 5606:t2 5735:t3 5765:t3(last_shift, site t3) 5785:t3 6241:t3 6502:t2(widows_light, site t3) 6751:t3 7126:t3
TOTAL { "sites": 38, "up": 0, "up_near": 0, "preset_up": 0, "journeys": 1, "row": 0 }
```

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| zz_dun | PASS | 59 | 3.2 | 2 |
