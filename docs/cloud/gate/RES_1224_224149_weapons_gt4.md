# Result 1224_224149_weapons_gt4 (final)
- branch: claude/prod-weapons-throw; run on ae00c249, da4f449c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 3 not green; SCRIPT ERROR 1

**test_throwing on ae00c249: 26 of 29, and one SCRIPT ERROR. New on this branch (bed54f79):**
1. **`valley_wind_aim.gd` line 84 calls `UiStrings.new().t(...)`; UiStrings has no `t`, its function is `tr_key`.** In play too: the first throw at something too far ends the frame's fight tick with an error, and "notice.throw_too_far" is never shown.
2. **The feather is wrong for a throw that falls short (FAR, both rows):** the knife comes down 7.6 m beyond it (z 47.84, the feather at 40.28), the javelin 20.3 m beyond it (70.57 against 50.30); the row allows 1.2 m. The sideways place fits. The angles of the send-off are right (11 and 28 degrees), so it is the length of the flight in `falls_short`, not the aim; not traced further.

"REST he can take it up" is the known one: GT10 has shown on bff5aa4f that the tied horse wins the key there because the test does not turn him (1224_213831_country-pt3_gt10).

**test_yard_lessons_near, 28 of 36: not this branch.** The same eight rows are red, with the same numbers, on claude/pc-country-ground da4f449c (next6's first batch joined, without the throw); on the playtest's side (31225bab) all 36 were green. So it is next6's casting meeting this test for the first time, and claude/pc-country-pt3, which is on the same join, was never asked for this suite. All eight are the staff's; every arrow row (YN2) is green.
- **YN5, first person: pressed looking past him and turned onto him, the bolt misses at 1, 2 and 4 m** (in third person it strikes). That one a player feels.
- YN8: two scorches lie on the ground where one should; the cast starts from the shot's own start (0.0 m off) and not from the staff's head.
- YN1 and YN6 planted: the touch now strikes the straw man, and the lens does not slide any more between press and release. If the new casting means that (the bolt leaves at once, the touch is a spell of its own), these two plants want a new form.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_at_ease | --fixed-fps 60 | PASS | 212 | 2.5 | 0 | - | ae00c249 |
| test_throw_clear | --fixed-fps 60 | PASS | 87 | 2.4 | 0 | - | ae00c249 |
| test_throwing | --fixed-fps 60 | RED (exit 1) | 146 | 3.7 | 1 | 371 | ae00c249 |
| test_yard_lessons_near | --fixed-fps 60 | RED (exit 1) | 378 | 3.9 | 0 | 371 | ae00c249 |
| test_every_script_loads | - | PASS | 130 | 2.4 | 0 | - | ae00c249 |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | PASS | 148 | 5.6 | 0 | 371 | ae00c249 |
| yard_lessons_near_on_pc-country-ground | --fixed-fps 60 | RED (exit 1) | 343 | 3.8 | 0 | 371 | da4f449c |

test_throwing, the failing lines:
```
CHECK FAIL REST he can take it up life
SCRIPT ERROR: Invalid call. Nonexistent function 't' in base 'RefCounted (UiStrings)'.
CHECK FAIL FAR wpn.thrown.knife: and there it comes down (31.33679, 2.49435, 47.83881), the feather (31.35238, 2.25, 40.27805)
CHECK FAIL FAR wpn.thrown.javelin: and there it comes down (31.36006, 2.204081, 70.56931), the feather (31.40588, 2.5, 50.30219)
```

test_yard_lessons_near, the failing lines:
```
  [FAIL] YN1 tp planted: the touch, which 4 of them were by reach alone, strikes nobody
  [FAIL] YN6 tp planted: measured to where the lens has slid by the release, the same bolt is 0.00 m off
  [FAIL] YN8 tp: no scorch hangs on the straw man (0), one lies on the ground when that is struck (2)
  [FAIL] YN8 tp: the cast is drawn from the staff's head, (0.0, 0.0, 0.0) m from where the shot starts
  [FAIL] YN1 fp planted: the touch, which 3 of them were by reach alone, strikes nobody
  [FAIL] YN5 fp: pressed looking past him and turned onto him, it strikes at { 1.0: false, 2.0: false, 4.0: false } m
  [FAIL] YN8 fp: no scorch hangs on the straw man (0), one lies on the ground when that is struck (2)
  [FAIL] YN8 fp: the cast is drawn from the staff's head, (0.0, 0.0, 0.0) m from where the shot starts
SUMMARY: 28/36 PASS, 8 FAIL
```

yard_lessons_near_on_pc-country-ground, the failing lines:
```
  [FAIL] YN1 tp planted: the touch, which 4 of them were by reach alone, strikes nobody
  [FAIL] YN6 tp planted: measured to where the lens has slid by the release, the same bolt is 0.00 m off
  [FAIL] YN8 tp: no scorch hangs on the straw man (0), one lies on the ground when that is struck (2)
  [FAIL] YN8 tp: the cast is drawn from the staff's head, (0.0, 0.0, 0.0) m from where the shot starts
  [FAIL] YN1 fp planted: the touch, which 3 of them were by reach alone, strikes nobody
  [FAIL] YN5 fp: pressed looking past him and turned onto him, it strikes at { 1.0: false, 2.0: false, 4.0: false } m
  [FAIL] YN8 fp: no scorch hangs on the straw man (0), one lies on the ground when that is struck (2)
  [FAIL] YN8 fp: the cast is drawn from the staff's head, (0.0, 0.0, 0.0) m from where the shot starts
SUMMARY: 28/36 PASS, 8 FAIL
```
