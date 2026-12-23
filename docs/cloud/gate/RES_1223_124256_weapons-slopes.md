# RES 1223_124256_weapons-slopes
- **FINAL**, GT7, 2026-12-23 13:41 UTC. claude/prod-slopes-keep 348afa4fe, the named suites.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 7 suites.

- **`test_kept_ground`: one thing of 70 is off, and only by the second way in.** The published save opened from the menu is right in everything. The same journey opened by a quick load inside a running new one has its ground, hero, horse and things right, but the **stable** stands at (17.95, 42.95) and was at (17.01, 43.12), 0.95 m off. A lead, not proved: `ValleyMounts._place_stable` asks `ValleyGroundedProps._place`, which searches a clear place among what is set down already (`_keep`), so its answer may hang on the order in which things are built, and a rebuild by quick load may have another order (or something left of the new journey) than an opening from the menu. To see it: print `_keep` at `_place_stable` in both ways.
- **`test_every_place_stands`: one real miss.** Home land 1075298205 on today's ground: `waystone_cathedral` finds no clear ground near (-92, 18) and is not there. Lands 7 and 42 miss nothing (no finder gives up, no missing id, none floats): their lists hold 17 things and the check asks for 20 or more, which only land 1 has (21). That is the check's number; the 4 plots and the stable stand in all.
- **`test_z_belorgard_fit` FIT7** is its planted fault that is not caught (nothing found to pick wrongly); the game's own rows are green. The base, pc-one-batch2 9f1d60db6, which this branch holds, runs the same test now to say whether it is new here.

## Red
- `test_kept_ground` rc 1, 264 s, 0 SCRIPT ERROR, peak 3495 MB, 2 beside at start
    - FAIL saved by the build of today, opened inside a new journey: 70 houses, landmarks and things of the valley where they were ["stable [17.95, 2.25, 42.95], was [17.009, 2.25, 43.117]"]
    - SUMMARY 1 FAILED
    - the base pc-one-batch2 9f1d60db6: still to run
- `test_every_place_stands` rc 1, 853 s, 0 SCRIPT ERROR, peak 3567 MB, 2 beside at start
    - FAIL home land 7 of ground 2: 17 things of the lists stand, 4 plots and the stable []
    - FAIL home land 42 of ground 2: 17 things of the lists stand, 4 plots and the stable []
    - FAIL home land 1075298205 of ground 2: no finder gives up ["ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)"]
    - FAIL home land 1075298205 of ground 2: 16 things of the lists stand, 4 plots and the stable ["waystone_cathedral"]
    - SUMMARY 4 FAILED
    - the base pc-one-batch2 9f1d60db6: still to run
- `test_z_belorgard_fit` rc 1, 799 s, 0 SCRIPT ERROR, peak 2923 MB, 2 beside at start
    - FAIL FIT7 planted fault: the gate off, a key reader takes the key from the nearer pick  [{  }]
    - the base pc-one-batch2 9f1d60db6: RED too (rc 1): FAIL FIT7 planted fault: the gate off, a key reader takes the key from the nearer pick  [{  }] 874 s

## Green (seconds)
test_home_land 1095 (orphans/leak lines), test_shipped_cache 40, test_grounded_props 70 (orphans/leak lines), test_waystone_stones 111 (orphans/leak lines), test_review_props_travel 197 (orphans/leak lines)
