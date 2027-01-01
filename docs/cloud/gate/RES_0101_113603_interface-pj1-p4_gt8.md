# Result 0101_113603_interface-pj1-p4_gt8 (part, 2 to come, 11:47 UTC, by GT8)
- branch: claude/prod-interface-p4@5bcb882d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_msaa_told | **FAIL** | 1 | 49 | 0 | 0 |

**test_msaa_told** (rc=1, 49 s)
```
FAIL MS2 of 1692 scripts these set a view's samples, and no other: ["res://polish/graphics_quality.gd", "res://scenes/menu/creator/hero_preview.gd", "res://ui/items/thing_stage.gd"]
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

PASS MS1 every preset tells the renderer the view's samples; apart at []
PASS MS1p PLANTED FAULT: set in the view alone they part, at [0, 1, 2]
FAIL MS2 of 1692 scripts these set a view's samples, and no other: ["res://polish/graphics_quality.gd", "res://scenes/menu/creator/hero_preview.gd", "res://ui/items/thing_stage.gd"]
MSAA TOLD: 1 failed
```

**Taken by GT8, 11:37 UTC: test_every_script_loads, test_one_mark, test_msaa_told.** What is not named here is free.

