# Result 1231_215741_quests-gg_gt4 (FINAL)
- branch: claude/prod-quests-p4; run on 6d6fbaf1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_talk_scenes on 6d6fbaf1: 29 of 30: with nobody of his own past there, the page is the example's again.** One red, TS6 "Escape leaves at once, and it goes on where it stood": the second half is right ("You came back. Will you look for him?", how_long_sure first), the first is not: three frames after Escape the talk is still open (`shut` false). It was the same on 76dd2bb5 here; on 7c55e52c `shut` was true, here and at GT7. So look between those two. DialoguePanel answers Escape with `_pick("farewell")` while there is a menu, so perhaps a last word now holds the page a moment longer than three frames; read, not tried, and this box is slow.

test_take_over_lord, test_take_over_servant: superseded by 1231_220719_quests-hh, run there on e44b3e04.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_scenes | - | RED (exit 1) | 240 | 6.0 | 0 | - | 6d6fbaf1 |

test_talk_scenes, the failing lines:
```
  [FAIL] TS6 :: Escape leaves at once, and it goes on where it stood -- [false, "You came back. Will you look for him?", ["how_long_sure", "weather", "night", "pay", "yes", "later"]]
```
