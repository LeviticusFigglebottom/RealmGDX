# Result 1223_005525_dungeons (part 1, by GT3; the two plants follow)
- branch: claude/prod-vault-walk @ f8bf9518; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct run, 2 other jobs beside, 62 s, 3.9 GB; SCRIPT ERROR 0

**test_vault_way_up: 0 passed, 3 failed. He does not fall.** Whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

=== test_vault_way_up ===
Dungeon: loaded from cache
Dungeon: generated in 504 ms, sky baked in 268 ms, meshed in 10305 ms (col=110 backface=110)
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
     the secret door: cell (216, 125, 661), open false, locked false
     the smugglers door: cell (360, 24, 483), open false, locked false
     beside the hole at cell (352, 48, 358), on the floor true
  [FAIL] VW1 through B2's floor he comes to stand in the drains, cell (309, 48, 358), life 100 of 100 before
  [FAIL] VW2 up the servants' stair and through the secret door: no way in the voxels from cell (309, 48, 358)
     beside the hole at cell (352, 48, 358), on the floor true
  [FAIL] VW3 through the smugglers' door and the hatch: no way in the voxels from cell (309, 48, 358)
SUMMARY test_vault_way_up: 0 passed, 3 failed
```
- Both times he starts beside the hole at cell (352, 48, 358) and ends at (309, 48, 358): 43 cells further on in x at the SAME height, 48. VW1 wants a height of 4 to 12. So he passed the hole, or it is closed for a body, and VW2 and VW3 only say that there is no way from where he stands.
- Both doors are found, shut and not locked.
- Read beside it: `DungeonBuilder.FLOOR_HOLE` is x 324 to 348, z 340 to 376. He goes in at x 352, z 358 and comes to rest at x 309, so he walked straight ACROSS the whole opening on the level of B2's floor and 15 cells beyond it. Something bears him there: the opening is closed for a body, or its collision is not the drawn floor's (the dungeon was `loaded from cache` in this run). Not traced further.

## Part 2: the plants (each once): both red, with exactly the same three lines as without a plant
`plant=secret` and `plant=smugglers`: 0 passed, 3 failed, he ends at (309, 48, 358) each time. They prove nothing until VW1 is green; three runs of three show the same, so it is neither chance nor load.
