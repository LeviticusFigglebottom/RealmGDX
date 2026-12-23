# RES 1223_124256_weapons-slopes
- **in work, 4 to go**, GT7, 2026-12-23 13:06 UTC. claude/prod-slopes-keep 348afa4fe, the named suites.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

- **`test_kept_ground`: one thing of 70 is off, and only by the second way in.** The published save opened from the menu is right in everything. The same journey opened by a quick load inside a running new one has its ground, hero, horse and things right, but the **stable** stands at (17.95, 42.95) and was at (17.01, 43.12), 0.95 m off. A lead, not proved: `ValleyMounts._place_stable` asks `ValleyGroundedProps._place`, which searches a clear place among what is set down already (`_keep`), so its answer may hang on the order in which things are built, and a rebuild by quick load may have another order (or something left of the new journey) than an opening from the menu. To see it: print `_keep` at `_place_stable` in both ways.

## Red
- `test_kept_ground` rc 1, 264 s, 0 SCRIPT ERROR, peak 3495 MB, 2 beside at start
    - FAIL saved by the build of today, opened inside a new journey: 70 houses, landmarks and things of the valley where they were ["stable [17.95, 2.25, 42.95], was [17.009, 2.25, 43.117]"]
    - SUMMARY 1 FAILED

## Green (seconds)
test_home_land 1095 (orphans/leak lines), test_shipped_cache 40, test_grounded_props 70 (orphans/leak lines)
