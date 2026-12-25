# Result 1225_102502_unlisted-old3_gt9 (part, 5 to come, by GT9)
- branch: claude/cloud-t-country2 @ c52442a5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 10:32 UTC: test_m_warband_live, test_stop_and_ask, test_dry_after_water, test_launcher, test_playable_wave3_wiring, test_playable_wave4_wiring.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_m_warband_live | c52442a5 | **FAIL** rc=2 | 169 | 4.6 | 0 |

**test_m_warband_live** @ c52442a5 (rc=2, 169 s)
```
  [FAIL] INPUT :: the four shouts are registry actions bound in the InputMap — registry 136 actions
  [FAIL] TWENTY :: all 20 stand in the field and the band's tick stays within a frame's share (< 8 ms headless) — 11.32 ms
SUMMARY 38/40
```
