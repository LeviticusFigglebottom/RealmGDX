# Result 1231_215741_quests-gg_gt4 (part, 22:05 UTC, 2 to come)
- branch: claude/prod-quests-p4; run on 6d6fbaf1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_scenes | - | RED (exit 1) | 240 | 6.0 | 0 | - | 6d6fbaf1 |

test_talk_scenes, the failing lines:
```
  [FAIL] TS6 :: Escape leaves at once, and it goes on where it stood -- [false, "You came back. Will you look for him?", ["how_long_sure", "weather", "night", "pay", "yes", "later"]]
```

To come: test_take_over_lord, test_take_over_servant
