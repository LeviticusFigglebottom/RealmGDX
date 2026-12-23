# Result 1223_012249_dungeons (URGENT, final, by GT3)
- branch: claude/prod-vault-walk @ 9b16c359; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct run, 3 other jobs beside, 148 s; SCRIPT ERROR 0

**test_vault_way_up: 5 passed, 2 failed. He falls now and stands (VW0, VW1 green), but there is no way out from where he stands (VW2, VW3 red).** Whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

=== test_vault_way_up ===
Dungeon: loaded from cache
Dungeon: generated in 505 ms, sky baked in 259 ms, meshed in 9768 ms (col=110 backface=110)
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
     the secret door: cell (216, 125, 661), open false, locked false
     the smugglers door: cell (360, 24, 483), open false, locked false
  [PASS] VW0 off the arch, sword and shield, fp view (in hand: arming_sword): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, sword and shield, tp view (in hand: arming_sword): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, great axe, fp view (in hand: great_dane_axe): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, great axe, tp view (in hand: great_dane_axe): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
     beside the hole at cell (318, 48, 358), on the floor true
     falling: 0 at (318.5, 48.02344, 358.5) floor true
     falling: 60 at (342.8069, 36.77345, 353.1024) floor false
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (342, 8, 353), life 100 of 100 before
     no way: 408 cells reached from (343, 8, 353), between (343, 6, 349) and (363, 13, 370)
  [FAIL] VW2 up the servants' stair and through the secret door: no way in the voxels from cell (342, 8, 353)
     beside the hole at cell (318, 48, 358), on the floor true
     falling: 0 at (318.5, 48.02344, 358.5) floor true
     falling: 60 at (342.8069, 36.77345, 353.1024) floor false
     no way: 408 cells reached from (343, 8, 353), between (343, 6, 349) and (363, 13, 370)
  [FAIL] VW3 through the smugglers' door and the hatch: no way in the voxels from cell (342, 8, 353)
SUMMARY test_vault_way_up: 5 passed, 2 failed
```
- From (343, 8, 353) only 408 cells can be reached, all between (343, 6, 349) and (363, 13, 370): a pocket of 20 by 21 cells under the hole. If the test's rule for a step is the player's, whoever falls there is shut in; if the rule is too strict (a step he can climb or jump), it is the test. The test's own body has not tried it.
- That the hero hops off the arch at 353E goes "down" in all four hands and views, everything else "out", as VW0 wants.
- How strict is the test's rule? `RISE := 8` cells of 1/16 m: half a metre up or down for each step, no jump and no climb. The hero on foot climbs more in the valley (`he climbs 1.5 m at most`, valley_site_plan.gd). So it is open whether a player is shut in or only the test's walker: what stands round the pocket (x 343 to 363, z 349 to 370) and how high decides it. (An earlier line here called the pocket real; that was too much.)

## Part 2: the plants, their own lines

plant=secret:
```
     the secret door: cell (216, 125, 661), open false, locked false
     the smugglers door: cell (360, 24, 483), open false, locked false
  [PASS] VW0 off the arch, sword and shield, fp view (in hand: arming_sword): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, sword and shield, tp view (in hand: arming_sword): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, great axe, fp view (in hand: great_dane_axe): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, great axe, tp view (in hand: great_dane_axe): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
     falling: 0 at (318.5, 48.02344, 358.5) floor true
     falling: 60 at (342.8069, 36.77345, 353.1024) floor false
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (342, 8, 353), life 100 of 100 before
     no way: 408 cells reached from (343, 8, 353), between (343, 6, 349) and (363, 13, 370)
  [FAIL] VW2 up the servants' stair and through the secret door: no way in the voxels from cell (342, 8, 353)
     falling: 0 at (318.5, 48.02344, 358.5) floor true
     falling: 60 at (342.8069, 36.77345, 353.1024) floor false
     no way: 408 cells reached from (343, 8, 353), between (343, 6, 349) and (363, 13, 370)
  [FAIL] VW3 through the smugglers' door and the hatch: no way in the voxels from cell (342, 8, 353)
SUMMARY test_vault_way_up: 5 passed, 2 failed
rc 1
```

plant=smugglers:
```
     the secret door: cell (216, 125, 661), open false, locked false
     the smugglers door: cell (360, 24, 483), open false, locked false
  [PASS] VW0 off the arch, sword and shield, fp view (in hand: arming_sword): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, sword and shield, tp view (in hand: arming_sword): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, great axe, fp view (in hand: great_dane_axe): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
  [PASS] VW0 off the arch, great axe, tp view (in hand: great_dane_axe): 348W:out 348E:out 353W:out 353E:down 358W:out 358E:out 364W:out 364E:out 371W:out 371E:out
     falling: 0 at (318.5, 48.02344, 358.5) floor true
     falling: 60 at (342.8069, 36.77345, 353.1024) floor false
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (342, 8, 353), life 100 of 100 before
     no way: 408 cells reached from (343, 8, 353), between (343, 6, 349) and (363, 13, 370)
  [FAIL] VW2 up the servants' stair and through the secret door: no way in the voxels from cell (342, 8, 353)
     falling: 0 at (318.5, 48.02344, 358.5) floor true
     falling: 60 at (342.8069, 36.77345, 353.1024) floor false
     no way: 408 cells reached from (343, 8, 353), between (343, 6, 349) and (363, 13, 370)
  [FAIL] VW3 through the smugglers' door and the hatch: no way in the voxels from cell (342, 8, 353)
SUMMARY test_vault_way_up: 5 passed, 2 failed
rc 1
```
- Both give exactly the lines of the run without a plant (5 passed, 2 failed): VW2 and VW3 are red before a locked door could matter, so the plants show nothing yet.
