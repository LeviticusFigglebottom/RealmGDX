# Result 1224_224149_weapons_gt4 (part, 22:53 UTC, 3 to come)
- branch: claude/prod-weapons-throw; run on ae00c249; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 1

**test_throwing on ae00c249: 26 of 29, and one SCRIPT ERROR. New on this branch (bed54f79):**
1. **`valley_wind_aim.gd` line 84 calls `UiStrings.new().t(...)`; UiStrings has no `t`, its function is `tr_key`.** In play too: the first throw at something too far ends the frame's fight tick with an error, and "notice.throw_too_far" is never shown.
2. **The feather is wrong for a throw that falls short (FAR, both rows):** the knife comes down 7.6 m beyond it (z 47.84, the feather at 40.28), the javelin 20.3 m beyond it (70.57 against 50.30); the row allows 1.2 m. The sideways place fits. The angles of the send-off are right (11 and 28 degrees), so it is the length of the flight in `falls_short`, not the aim; not traced further.

"REST he can take it up" is the known one: GT10 has shown on bff5aa4f that the tied horse wins the key there because the test does not turn him (1224_213831_country-pt3_gt10).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_at_ease | --fixed-fps 60 | PASS | 212 | 2.5 | 0 | - | ae00c249 |
| test_throw_clear | --fixed-fps 60 | PASS | 87 | 2.4 | 0 | - | ae00c249 |
| test_throwing | --fixed-fps 60 | RED (exit 1) | 146 | 3.7 | 1 | 371 | ae00c249 |

test_throwing, the failing lines:
```
CHECK FAIL REST he can take it up life
SCRIPT ERROR: Invalid call. Nonexistent function 't' in base 'RefCounted (UiStrings)'.
CHECK FAIL FAR wpn.thrown.knife: and there it comes down (31.33679, 2.49435, 47.83881), the feather (31.35238, 2.25, 40.27805)
CHECK FAIL FAR wpn.thrown.javelin: and there it comes down (31.36006, 2.204081, 70.56931), the feather (31.40588, 2.5, 50.30219)
```

To come: test_yard_lessons_near, test_overhaul_p6b_live_combat, test_every_script_loads
