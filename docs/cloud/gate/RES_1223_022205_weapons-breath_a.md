# Result 1223_022205_weapons-breath, part A: the eight suites (in parts, by GT3; part B, the bots, is GT4's)
- branch: claude/fix-defeat-breath @ 2fbc6d7b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 2 other jobs beside

**test_valley_breath as it came: BR0 red, then it hangs on a script error. One word is wrong:** the barrow's foes are of species `goblin_tribe`, the test looks for `goblin` (seen in the live valley of seed 42: 3 skeleton, 2 giant_spider, 3 goblin_tribe, the hero below).
```
[FAIL] [BR0] in the barrow, before a goblin
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'. at: _run (test_valley_breath.gd:101)
```
Mended in the scratch clone only, and running again:
```diff
-		if String(rec.species) == "goblin" and gob.is_empty():
+		if String(rec.species) == "goblin_tribe" and gob.is_empty():
```
- test_bout_and_guard: PASS, 110 s. The others follow.
