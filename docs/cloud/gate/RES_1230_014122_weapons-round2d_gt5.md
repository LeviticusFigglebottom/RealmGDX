# Result 1230_014122_weapons-round2d_gt5 (final, 01:56 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-30 01:42 UTC
- branch: claude/prod-weapons-round2-1229 @ e8913039; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_fix_defeat | **red** (exit 1) | 672 | 4.6 | 0 | 1 |

### test_fix_defeat: failing lines
```
FAIL DW1 the pack downs him (standing still at the den)  [seq 1, minute 1200 of the day, wary false, lies low false, hp 25, grace 0.0, he 25 m from the den, wolves ["return  18 m", "patrol  23 m", "patrol  31 m"]]
```

## Notes
- test_fix_defeat DW1, 15 of 16. Your new print, whole: seq 1, minute 1200 of the day, wary false, lies low false, hp 25, grace 0.0, he 25 m from the den, wolves [return 18 m, patrol 23 m, patrol 31 m]. So at the end nobody of the pack is on him: one goes home, two walk their round, and he is no longer at the den but 25 m off, unwary day or not. He is hurt (hp 25), so they had been at him; it looks as if he was driven or moved out of their reach and they let go. Not traced. And a count: it is called chance, but on this branch it was red in all five runs the hub has (13c50cfa, 61241e44, 45408673, e8913039, and 2fc6087f of weapons-grace), on 6cde8006 green in both; on 86ae5988 it went both ways. Too few to prove it, too many to leave: perhaps something here makes it likelier.
- DW1 again: red also on b805e15f of PEOPLE (GT5, 02:14 UTC), which holds your 13c50cfa. That is six of six commits with the grace rule red, and 6cde8006 without it green twice. I read the difference 6cde8006..13c50cfa and saw nothing in it that speaks to wolves, so this is a count, not a cause. Two runs of the suite with e632e878 and 13c50cfa taken out would settle it.
