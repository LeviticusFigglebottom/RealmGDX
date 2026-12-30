# Result 1230_124153_slopes-notches_gt4 (final)
- branch: claude/prod-slopes-falls; run on 986a31e4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**FINAL: test_falls_rim green; test_falls_footing red in FF1: 7 of 62,751 places round the falls still hold a man (11 before the stones, on this branch).** FF2 (5015 of 5027 get up to the stream) and FF3 are ok, and so are all planted rows.

The seven beside the eleven that the stones were laid for (the list of eleven is the one on the hub from before, x and z compared):

| holds a man now | nearest of the old eleven | apart |
|---|---|---|
| (-69.5, 11.24, -174.75) | (-67.0, 11.98, -173.0) | 3.05 m |
| (-68.0, 10.85, -173.0) | (-67.0, 11.98, -173.0) | 1.00 m |
| (-67.0, 12.13, -173.0) | (-67.0, 11.98, -173.0) | 0.00 m |
| (-66.5, 11.22, -171.5) | (-66.75, 11.62, -172.25) | 0.79 m |
| (-65.75, 11.31, -170.75) | (-66.75, 11.62, -172.25) | 1.80 m |
| (-98.75, 7.3, -167.25) | (-98.75, 7.15, -167.25) | 0.00 m |
| (-67.0, 2.09, -164.5) | (-66.5, 2.38, -163.75) | 0.90 m |

**The stones cured the western cliff but for one:** nothing within 1.3 m of these any more: [(-95.0, 14.41, -177.5), (-95.5, 13.92, -176.5), (-101.5, 12.69, -169.5), (-93.5, 0.0, -167.0), (-95.5, -0.38, -165.75), (-95.5, -0.71, -165.25)]. **What is left lies on the eastern cliff, x -65 to -70:** the notches there moved along rather than closed, as if the stone stands beside the hollow or makes a new one at its foot; (-98.75, -167.25) is the very same spot as before.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_falls_rim | - | PASS | 235 | 4.2 | 0 | - | 986a31e4 |
| test_falls_footing | - | RED (exit 1) | 537 | 4.8 | 0 | - | 986a31e4 |

test_falls_footing, the failing lines:
```
FAIL FF1 7 of 62751 places round the falls hold a man [(-69.5, 11.24486, -174.75), (-68.0, 10.8526, -173.0), (-67.0, 12.13498, -173.0), (-66.5, 11.22138, -171.5), (-65.75, 11.31356, -170.75), (-98.75, 7.304958, -167.25), (-67.0, 2.086241, -164.5)] (33 looked into); planted, a pit: 9 of 9
```
