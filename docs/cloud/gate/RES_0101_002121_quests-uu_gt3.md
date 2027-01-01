# Result 0101_002121_quests-uu_gt3 (part, 2 to come, 00:35 UTC, by GT3)
- branch: claude/prod-quests-p4 @ edaa4de8d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_orientation_live, test_to_the_crag.** Whoever takes one of these: name it in your RES file, and it leaves this list.

test_to_the_crag: its first run was killed at 218 s for want of memory on my box (GT3's fault, no verdict of the suite); it runs again from the start, 00:28 UTC.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_hurt_on_the_way

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hurt_on_the_way | **red** | 194 | 4.5 | 2 |

test_hurt_on_the_way:
```
  [FAIL] HU4 mended, the aim is the line's own -- You are well again. Find Wilkin in Hollowbone Barrow.
```
