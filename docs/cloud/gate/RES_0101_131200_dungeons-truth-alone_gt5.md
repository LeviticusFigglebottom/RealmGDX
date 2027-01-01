# Result 0101_131200_dungeons-truth-alone_gt5 (partial, 15:36 UTC, by GT5; 2 of 4)
- taken by GT5, 2027-01-01 15:08 UTC
- branch: claude/prod-dungeons-truth @ 282a4b66; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 191 | 3.5 | 0 | 0 |
| test_db_judge | **red** (exit 1) | 222 | 3.5 | 0 | 0 |

Still to come: test_db_judge_live, test_site_presets

### test_db_judge: failing lines
```
  [FAIL] [J5] of 840 plans none tells of what does not stand there; 192 name a piece of their room -- []
```

## Notes
- test_site_made: not run: green on 46bb3ddb1, nothing that reaches it changed. test_site_composer: not run: green on 46bb3ddb1, nothing that reaches it changed. test_site_way_out: not run: green on 46bb3ddb1, nothing that reaches it changed. 
- test_db_judge, 13 of 14: **J5 has found no untrue line** (the list is empty, and its planted fault F6 is caught). It is red on its second half, the count: 192 of 840 plans name a piece of their room, and the row wants more than a third (281). Whether a third is right is DUNGEONS' to say; fewer lines name something since the untrue ones are out. test_every_script_loads is green; test_no_loose_words does not exist on this commit.
