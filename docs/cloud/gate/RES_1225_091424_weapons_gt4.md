# Result 1225_091424_weapons_gt4 (final)
- branch: claude/prod-weapons-probe; run on e8906a37; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**test_lens_film runs to its end headless; no pictures (they want a window), but its marks can be read.** The view is 2 by 2 here, so (1.0, 1.0) is the middle of the screen. With the new lens nothing of him stands before the deer in any of the six; with the old one, at 24 m once he has settled, it is "what he holds":
```
FILM MARK new_15_drawn deer (1.0, 1.12105) back (1.0, 1.049846) of (2.0, 2.0); before it: nothing of him
FILM MARK new_15_there deer (1.0, 1.12105) back (1.0, 1.049846) of (2.0, 2.0); before it: nothing of him
FILM MARK new_24_drawn deer (1.0, 1.079696) back (1.0, 1.032822) of (2.0, 2.0); before it: nothing of him
FILM MARK new_24_there deer (1.0, 1.079696) back (1.0, 1.032822) of (2.0, 2.0); before it: nothing of him
FILM MARK new_40_drawn deer (1.0, 1.049627) back (1.0, 1.020435) of (2.0, 2.0); before it: nothing of him
FILM MARK new_40_there deer (1.0, 1.049627) back (1.0, 1.020435) of (2.0, 2.0); before it: nothing of him
FILM MARK old_24_drawn deer (1.0, 1.079696) back (1.0, 1.032822) of (2.0, 2.0); before it: nothing of him
FILM MARK old_24_there deer (1.059134, 1.252394) back (1.05904, 1.215237) of (2.0, 2.0); before it: what he holds
FILM LENS DONE
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lens_film | - | PASS | 129 | 3.9 | 0 | 1414 | e8906a37 |
