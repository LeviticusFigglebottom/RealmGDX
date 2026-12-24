# Result 1223_194320_key-looks-b (part, 3 to come, by GT6)
- branch: claude/prod-key-looks @ b86fa50b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **18 pass, 4 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 31

1 name(s) not on the branch, not run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_key_by_the_look | b86fa50b | pass | 140 | 3.1 | 0 |
| test_n_needs_e2e | b86fa50b | pass | 163 | 3.4 | 0 |
| test_n_family_e2e | b86fa50b | pass | 315 | 3.7 | 0 |
| test_n_land_e2e | b86fa50b | pass | 145 | 3.5 | 0 |
| test_grounded_props | b86fa50b | pass | 82 | 3.3 | 0 |
| test_prop_collision | b86fa50b | pass | 82 | 3.2 | 0 |
| test_overhaul_p6b_live_combat | b86fa50b | pass | 110 | 5.0 | 0 |
| test_bout_and_guard | b86fa50b | pass | 141 | 3.0 | 0 |
| test_valley_mounts | b86fa50b | **FAIL** rc=1 | 221 | 3.5 | 0 |
| test_w_craft_live | b86fa50b | pass | 137 | 3.3 | 0 |
| test_w_travel_live | b86fa50b | pass | 247 | 3.7 | 0 |
| test_w_lord_live | b86fa50b | pass | 207 | 3.5 | 0 |
| test_w_court_live | b86fa50b | pass | 118 | 3.3 | 0 |
| test_z_audit2 | b86fa50b | **FAIL** rc=1 | 239 | 4.5 | 0 |
| test_z_belorgard_fit | b86fa50b | pass | 887 | 3.3 | 0 |
| test_controls_remap_journey | b86fa50b | pass | 106 | 3.1 | 0 |
| test_input_prompt_words | b86fa50b | pass | 106 | 3.1 | 0 |
| test_z_first_hour | b86fa50b | pass | 193 | 3.2 | 0 |
| test_every_script_loads | b86fa50b | pass | 150 | 2.3 | 0 |
| test_m_deeds_live | b86fa50b | **FAIL** rc=1 | 108 | 3.4 | 0 |
| test_pad_pages | b86fa50b | pass | 106 | 3.3 | 0 |
| test_valley_deeds_live | b86fa50b | **FAIL** rc=1 | 90 | 3.3 | 0 |
| test_first_morning | b86fa50b | **NOT RUN** | 0 |  | 0 |

**test_valley_mounts** @ b86fa50b (rc=1, 221 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 115.4 us, idle 5.9 us, live average 155.7 us
SUMMARY 111/112
```

**test_z_audit2** @ b86fa50b (rc=1, 239 s)
```
FAIL ZA3 on the Flagon's step the words are the door's own  [6 of 45 other: ["0.9/0.5/0.6 \'[@interact] Open your chest\'", "0.9/1.0/0.6 \'[@interact] Open your chest\'", "1.3/0.5/0.6 \'[@interact] Open your chest\'", "1.3/1.0/0.6 \'[@interact] Open your chest\'", "1.7/0.5/0.6 \'[@interact] Open your chest\'", "1.7/1.0/0.6 \'[@interact] Open your chest\'"]]
```

**test_m_deeds_live** @ b86fa50b (rc=1, 108 s)
```
CHECK FAIL WORLDLINE (F8): the arson with the price before, after and today Nothing you have done has reached beyond its moment yet. The valley's story is still its own.
CHECK FAIL WORLDLINE (F8): the arson links to the shortage and the map's badges 
TEST m_deeds_live FAIL (28 checks, 2 failed)
```

**test_valley_deeds_live** @ b86fa50b (rc=1, 90 s)
```
CHECK FAIL the card closes on the deed 
TEST valley_deeds_live FAIL (18 checks, 1 failed)
```

**test_first_morning** @ b86fa50b (rc=-2, 0 s)
```
no such suite on this commit
```

---

## Carried on by the new GT6 session, 2026-12-24 00:54 UTC
- branch: claude/prod-key-looks @ b86fa50b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

test_site_puzzles_by_hand was not begun on b86fa50b; it runs on 565484fc, in 1224_010036_key-looks.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_flagon_night_counts | b86fa50b | pass | 259 | 3.4 | 0 |
| test_onward_villages | 565484fc | pass | 456 | 3.9 | 0 |

