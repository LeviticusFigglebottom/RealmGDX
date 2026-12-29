# RES 1229_215250_perf-places_gt7
- **FINAL**, GT7, 2026-12-29 22:07 UTC. claude/prod-perf-r29 464a31de6. **Taken by GT7, 21:55 UTC: test_place_shortcuts.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

- **`test_place_shortcuts` does not compile: line 152, `var same := ...` on values without a type.** `var same: bool = ...` mends it.
- **With that one word (`zz_fix_place_shortcuts`, REPAIRED_COPY) it runs and finds a real difference, PS3: at 16 of 6192 places the short way names another town than the long way.** In the first one it says town 0 at 1273.09 m, the long way town 2 at 1272.25 m: two towns nearly as far as each other, and the short way takes the farther. "0 offers" of 6192 were made, so the row on offers has seen none.
- PSp is red: of the four planted faults, three are found (tables 1, doors 19, earth 30), the one on offers is not (0), for the same reason: no offer came up. The test needs places where there are some.
- All rows, as printed (cut at 1500 signs):
    - [PASS] [PS1] how far a place is heard and seen, the short way and the long, over 4 days  [204 asked, 0 offers, 0 differ: []]
    - [PASS] [PS2] what the places offer, the short way and the long, over 4 days  [3020 asked, 448 offers, 0 differ: []]
    - [FAIL] [PS3] how far off the towns and places are, the short way and the long, over 4 days  [6192 asked, 0 offers, 16 differ: [["day 0", (-716.1829, 0.0, 1117.251), { "in_town": false, "town_idx": 0, "town_sid": 216172782113783809, "town_m": 1273.08970682368 }, { "in_town": false, "town_idx": 2, "town_sid": 216172782113783841, "town_m": 1272.24645996094 }, 4, 4, 4, 4], ["day 0", (-349.5487, 0.0, 782.1968), { "in_town": false, "town_idx": 0, "town_sid": 216172782113783809, "town_m": 802.747393571439 }, { "in_town": false, "town_idx": 2, "town_sid": 216172782113783841, "town_m": 801.261291503906 }, 4, 4, 4, 4], ["day 1", (559.1824, 0.0, -168.8291), { "in_town": false, "town_idx": 3, "town_sid": 216172782113783818, "town_m": 534.057230357275 }, { "in_town": false, "town_idx": 0, "town_sid": 216172782113783809, "town_m]
    - [PASS] [PS4] what the towns' doors offer, the short way and the long, over 4 days  [2540 asked, 330 offers, 0 differ: []]
    - [PASS] [PS5] dug ground is never called clear  [2400 asked, 28 holes, 0 wrong: []]
    - [FAIL] [PSp] PLANTED: each shortcut gone wrong is found  [tables 1, offers 0, doors 19, earth 30]

## Red
- `test_place_shortcuts` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 0 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "same" variable because the value doesn't have a set type.
- `zz_fix_place_shortcuts` rc 2, 102 s, 0 SCRIPT ERROR, peak 4386 MB, 1 beside at start
    - [FAIL] [PS3] how far off the towns and places are, the short way and the long, over 4 days  [6192 asked, 0 offers, 16 differ: [["day 0", (-716.1829, 0.0, 1117.251), { "in_town": false, "town_idx": 0, "town_sid": 216172782113783809, "town_m": 1273.08970682368 }, { "in_town": false, "town_idx": 2, "town_sid": 216172782113783841, "town_m": 1272.24645996094 }, 4, 4, 4, 4], ["day 0", (-349.5487, 0.0, 782.1968), { "in_town
    - [FAIL] [PSp] PLANTED: each shortcut gone wrong is found  [tables 1, offers 0, doors 19, earth 30]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
