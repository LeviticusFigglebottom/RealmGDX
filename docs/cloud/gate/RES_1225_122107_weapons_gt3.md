# Result 1225_122107_weapons_gt3 (final, 12:36 UTC, by GT3)
- branch: claude/prod-weapons-probe @ 39f583727; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_cloak_film_ride filmed nothing that can be read here and says so to nobody:** exit 0, but nine times `SCRIPT ERROR: Nonexistent function 'length' in base 'Callable'` at line 144, once a take (`horse.velocity` is a function of HorseBody, not a value: `horse.velocity().length()`). That line prints the take and comes just before the picture is saved, so no "FILM CLOAK" line of any ride. test_cloak_film_foot has all its lines and no error.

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
