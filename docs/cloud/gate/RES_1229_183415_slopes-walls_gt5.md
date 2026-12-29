# Result 1229_183415_slopes-walls_gt5 (final, 18:42 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-29 18:35 UTC
- branch: claude/prod-slopes-r29 @ 4e03d2bd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_rock_body | PASS | 45 | 2.9 | 0 | 0 |
| test_every_script_loads | PASS | 149 | 2.9 | 0 | 0 |
| test_rock_in_country | **red** (exit 1) | 227 | 4.2 | 40328 | 1 |
| test_nature | PASS | 168 | 5.8 | 0 | 0 |



### test_rock_in_country: failing lines
```
SCRIPT ERROR: Out of bounds get index '256' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '258' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '260' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '262' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '264' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '266' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '268' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '270' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '272' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '274' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '276' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '278' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '280' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '282' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '284' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '286' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '288' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '290' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '292' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '294' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '296' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '298' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '300' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '302' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '304' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '306' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '308' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '310' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '312' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '314' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '316' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '318' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '320' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '322' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '324' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '326' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '328' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '330' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '332' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '334' (on base: 'PackedFloat32Array')
```
