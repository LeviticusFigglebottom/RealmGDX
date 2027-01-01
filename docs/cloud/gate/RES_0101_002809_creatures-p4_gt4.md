# Result 0101_002809_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-tells-p4; run on 446bd15e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 1881

**test_lord_strokes does not load on 446bd15e:** line 135, `var one := (...)` : the type cannot be inferred ("the value does not have a set type"). `var one: bool = (...)` loads. GT4 runs a copy with that one line changed, for the numbers; the copy is not pushed.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lord_strokes | - | RED (exit 1) | 3 | 0 | 1 | - | 446bd15e |
| test_lord_strokes, a copy with line 135 mended | - | RED (exit 1) | 130 | 3.4 | 1880 | - | 446bd15e |

test_lord_strokes, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "one" variable because the value doesn't have a set type.
```

test_lord_strokes, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Cannot infer the type of "one" variable because the value doesn't have a set type.
          at: GDScript::reload (res://creatures/tests/test_lord_strokes.gd:135)
ERROR: Failed to load script "res://creatures/tests/test_lord_strokes.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

test_lord_strokes, a copy with line 135 mended, the failing lines:
```
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
```

test_lord_strokes, a copy with line 135 mended, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PASS: LS0 the seven are there  (["plague_lord", "were_jaguar", "prism_drake", "smugglers", "wreckers", "pirates", "bandit", "revenant_soldier", "tyrant_guard", "deserters", "rot_hulk", "raiders", "draugr"])
BEFORE plague_lord (blight_source): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns plague_lord's clip says nothing  (0.00)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
              [1] _sync_visuals (res://world/dungeons/dungeon_bestiary.gd:3642)
              [2] _drawn (res://creatures/tests/gt4_lord_strokes.gd:68)
              [3] _creature (res://creatures/tests/gt4_lord_strokes.gd:122)
              [4] _run (res://creatures/tests/gt4_lord_strokes.gd:44)
SCRIPT ERROR: Invalid call. Nonexistent 'float' constructor.
          at: DungeonBestiary._sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
          GDScript backtrace (most recent call first):
              [0] _sync_crowds (res://world/dungeons/dungeon_bestiary.gd:3835)
```
