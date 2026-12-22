# Result 1222_140748_dungeons (burnt)
- branch: claude/prod-burnt @ fa0610d60801a3b45145c213037820827cb06e94; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_fire_course | PASS | 406 | |
| test_spell_burns_house | PASS | 829 | fixed (SB2/SB3/SB6 and the leak gone) |
| test_valley_spell_matter | PASS | 58 | |
| test_valley_matter_perf | PASS | 461 | perf numbers headless under load, NOT GPU-verified |
| test_save_old_towns | PASS | 124 | |
| test_save_released_formats | PASS | 150 | |
| data_tools | **FAIL 70/72** | 694 | save_audit x2 |

```
UNMAPPED entry point: game/rig/figure/tools/face_dump.gd::_run (line 111, write, binary)
STALE mapping row (line 456): `game/rig/figure/tools/head_stage.gd` matches no current entry point
--check FAILED: 2 problem(s) in docs/SAVES.md
```
The rig tool was renamed (head_stage.gd -> face_dump.gd?) and docs/SAVES.md still names the old file; the two pose/title tool rows of trial-stage3 295bef01 are no longer listed, so those were fixed upstream. Update the docs/SAVES.md row.

- SCRIPT ERROR: 0; engine orphans: none reported
