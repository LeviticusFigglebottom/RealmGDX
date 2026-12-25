# Result 1225_012531_switch-mesh_gt6 (part, 1 to come, by GT6)
- branch: claude/pc-country-on @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 01:27 UTC, at once. Bake A comes from its run for 1225_011609 (same script, own fresh folder), bake B is made for this one.

**Answer: another surface, but only along the rim of the home valley, and two Linux bakes agree to the byte.**
- Row 3, bake A against bake B: 0 of 64 tiles differ (sha256 03ac8a3057a47750 both).
- Row 2, shipped against bake A: 28 of 64 tiles differ. These are exactly the 28 on the rim (x or z tile 0 or 7); not one of the 36 inside differs.
- How much: 21 of the 28 have the same points in the same order; there the largest shift of any number is 0.128 m (tile 40, at (-256, 21.0, 64)), mostly 1 to 6 cm, and it lies on the border itself (x or z = 256). Two (tiles 1 and 3) have their points in another order, so their "63.75" is no shift. Five (2, 31, 32, 56, 57) have a few more points, along the border too.
- Row 4, unasked: a bake with REALM_REGION=0 against the shipped file: the same file, byte for byte (404c2537425268be). So the switch makes the difference: with the country on the home valley's edge is fitted to the ground of its neighbours.

**What a player would see with the switch on and the present file:** the old edge against the new neighbours, so steps or hairline gaps of some centimetres along the border at 256 m, up to 13 cm where it can be compared. The inside of the valley is right. A bake with the switch on cures it. By the numbers, not by a picture; whether his feet use this mesh or the field I have not looked at.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|


