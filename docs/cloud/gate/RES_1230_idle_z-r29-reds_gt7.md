# RES 1230_idle_z-r29-reds_gt7
- **in work, 7 to go**, GT7, 2026-12-30 06:38 UTC. claude/cloud-z-r29 **fe6863b68**, its head at 06:18 UTC. Nobody asked for this list: the queue is quiet, and GT7 runs its own new reds of 6cde80064 (RES_1229_222413_lead-core_gt7) again on the join's head, with the suites it expected to fall for the same reason.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **CURED: `test_town_fair_day`** (14 of 14: butts, ring, evening, a week on).
- `test_combat_sys`: ["outlaw_caster.cast", "outlaw_caster.strike", "townsman.strike"]: still so.
- **CURED: `test_w_lord_live`** (the bed is asked for at the bar now).

## Red
- `test_combat_sys` rc 1, 34 s, 0 SCRIPT ERROR, peak 3164 MB, 1 beside at start
    - no FAIL line; last lines:
    -     ok then it comes on again
    -     ok after two rolls the wind-up is held 14 ticks longer
    -     ok a winded hero is pressed
    -     ok slot 1's blocks leave its answer to slot 0 alone
    -     ok a 40-step skeleton fight with answers replays exactly
    - COMBAT SYS: 123 checks, 1 failed

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_town_fair_day | fe6863b68 | pass | 237 | 4.8 | 0 |
| test_w_lord_live | fe6863b68 | pass | 317 | 5.0 | 0 |
