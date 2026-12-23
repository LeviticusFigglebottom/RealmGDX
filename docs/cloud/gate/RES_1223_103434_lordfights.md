# Result 1223_103434_lordfights (part, 2 to come, 10:48 UTC, by GT3)
- branch: claude/prod-lord-probe @ 5e4a8599b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_lord_bodies | **red** | 8 | 0.5 | 3 |

test_lord_bodies:
```
  [FAIL] END :: boss_house_founder: what one takes is within a man's reach where it lies - (-0.893, -0.052, 0.631), alone at -0.05 m
  [FAIL] READ :: boss_rat_king: it breaks its habit once
  [FAIL] SHOW :: boss_rat_king: every clip of a lord - ["feint"]
SCRIPT ERROR: Invalid access to property or key 'feint' on a base object of type 'Dictionary'.
```
