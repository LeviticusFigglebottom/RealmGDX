# Result 1222_101018_motionlids
- branch: claude/fix-pack-lids @ b9025fb8d029076faf16e3a9cbf249dc63a5d535 (parent: claude/trial-stage3 295bef01); Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_creatures | **FAIL 894/895** | 63 | direct; BAKED only, see below |
| test_road_life_model | NOT FOUND | - | not at this commit: no row in the .ps1 and no test_road_life_model.gd (it lives on claude/prod-motion-roads, where it passes 37 checks) |

```
[FAIL] BAKED :: every creature is baked from its present data - 127 baked, stale ["shard_wraith"] (run tools/creatures/bake_creatures.gd)
```
Same line as claude/overhaul-integration ae62fb98 (RES_1222_075331_creatures): inherited, not from the lids change. It passes on claude/prod-creatures-2 dff2920b (894/894), so merging that line clears it. Every other creature check passes, the pack mule included.

- SCRIPT ERROR: 0; engine orphans: none reported
