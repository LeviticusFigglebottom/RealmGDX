# Result 1223_125757_dungeons (part, 5 to come, 13:22 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@ec78944e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| op_lint | 1 | 105 | 0 | 0 |
| puzzles_by_hand | 1 | 46 | 2 | 0 |
| test_site_dungeon_story | 0 | 55 | 38 | 0 |
| test_valley_site_dungeon_mount | 1 | 167 | 19 | 1 |

**op_lint** (rc=1, 105 s)
```
op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.
(tail)
op_lint: MORE  world/dungeons/puzzles/site_puzzle_pieces.gd::lay: 2, was 0
            world/dungeons/puzzles/site_puzzle_pieces.gd:51  ==
            world/dungeons/puzzles/site_puzzle_pieces.gd:51  ==
op_lint: MORE  world/dungeons/puzzles/site_puzzle_pieces.gd::lay:lambda: 1, was 0
            world/dungeons/puzzles/site_puzzle_pieces.gd:46  ==
op_lint: MORE  world/dungeons/puzzles/site_puzzle_shapes.gd::_cut: 1, was 0
            world/dungeons/puzzles/site_puzzle_shapes.gd:705  != object
op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.
```

**puzzles_by_hand** (rc=1, 46 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Cannot get return value of call to "prepare()" because it returns "void".
          at: GDScript::reload (res://world/dungeons/tests/test_site_puzzles_by_hand.gd:65)
SCRIPT ERROR: Parse Error: Cannot infer the type of "bel" variable because the value is "null".
          at: GDScript::reload (res://world/dungeons/tests/test_site_puzzles_by_hand.gd:65)
ERROR: Failed to load script "res://world/dungeons/tests/test_site_puzzles_by_hand.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_site_dungeon_story** (rc=0, 55 s)
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "lit" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SUMMARY: 112/112 PASS, 0 FAIL
```

**test_valley_site_dungeon_mount** (rc=1, 167 s)
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "lit" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Invalid call. Nonexistent function 'warm' in base 'GDScript'.
SCRIPT ERROR: Invalid access to property or key 'level' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'node' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid call. Nonexistent function 'warm' in base 'GDScript'.
SCRIPT ERROR: Invalid access to property or key 'level' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'node' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid call. Nonexistent function 'warm' in base 'GDScript'.
SCRIPT ERROR: Invalid access to property or key 'level' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'node' on a base object of type 'Dictionary'.
  [FAIL] SM1 every mouth's slot stands as its site's own level (0 of 3)
  FAIL  only 4 of 22 rows ran: a script error stopped it
SUMMARY: 3/5 PASS, 2 FAIL
```

**The branch does not compile as pushed** (ec78944e, after a fresh import). Two places:
1. `game/world/dungeons/puzzles/site_puzzle_shapes.gd:452`: "Cannot infer the type of "lit" variable because the value doesn't have a set type". Whatever leans on it fails with it, hence the many "Failed to compile depended scripts".
2. `game/world/dungeons/tests/test_site_puzzles_by_hand.gd:65`: `ValleyLandscapeBuilder.new().prepare(s)`: prepare() returns nothing, so `bel` has no value.

To have more than that to tell, the MENDED_ rows run a copy with `var lit: bool = ...` in the first place, and `var bel := ValleyLandscapeBuilder.new()` followed by `bel.prepare(s)` in the second. Nothing else is changed, and the branch is untouched. test_site_dungeon_story says 112 of 112 even with the script errors: its green says nothing for the puzzles.

**op_lint: FAIL,** all in the new puzzle code:
```
op_lint: MORE  world/dungeons/blueprint/site_live.gd::points: 1, was 0
            world/dungeons/blueprint/site_live.gd:57  ==
op_lint: MORE  world/dungeons/puzzles/site_puzzle_pieces.gd::lay: 2, was 0
            world/dungeons/puzzles/site_puzzle_pieces.gd:51  ==
            world/dungeons/puzzles/site_puzzle_pieces.gd:51  ==
op_lint: MORE  world/dungeons/puzzles/site_puzzle_pieces.gd::lay:lambda: 1, was 0
            world/dungeons/puzzles/site_puzzle_pieces.gd:46  ==
op_lint: MORE  world/dungeons/puzzles/site_puzzle_shapes.gd::_cut: 1, was 0
            world/dungeons/puzzles/site_puzzle_shapes.gd:705  != object
```


