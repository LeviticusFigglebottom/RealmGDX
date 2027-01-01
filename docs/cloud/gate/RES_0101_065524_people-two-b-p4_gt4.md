# Result 0101_065524_people-two-b-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on ba75789d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_talk_scenes on ba75789d: 34 of 36, both reds TS13,** the opening line waited for another story (`["b_call", true]`) and the second visit gave "b_call" where the line should lead. Both are what 935d14da changes (talk_scenes.gd `_leads`, and the row for the plant); it runs there, 0101_071025_people-three-p4.
What had not ended here by 07:19 UTC is stopped by the lead's word (a3292b54da is the one sha now): see 0101_071718_people-five-p4.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_scenes | - | RED (exit 1) | 326 | 6.0 | 0 | - | ba75789d |

test_talk_scenes, the failing lines:
```
  [FAIL] TS13 :: the opening line never waits for another story, and the other waits for it -- ["b_call", true]
  [FAIL] TS13 :: one matter a visit, and the other when he comes again; what he asks for himself he gets; planted: one on the heels of the other -- [["b_call", false, false, "c_kept", "z_line"], ["b_call", false, false, "c_kept", "b_call"]]
```
