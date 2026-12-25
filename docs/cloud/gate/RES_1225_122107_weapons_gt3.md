# Result 1225_122107_weapons_gt3 (final, 12:35 UTC, by GT3)
- branch: claude/prod-weapons-probe @ 39f583727; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

2 pass, 0 not; SCRIPT ERROR lines 9; leaks at exit: test_cloak_film_foot, test_cloak_film_ride

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_cloak_film_foot | PASS | 168 | 3.7 | 2 |
| test_cloak_film_ride | PASS | 142 | 3.8 | 2 |

test_cloak_film_ride:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
SCRIPT ERROR: Invalid call. Nonexistent function 'length' in base 'Callable'.
```
