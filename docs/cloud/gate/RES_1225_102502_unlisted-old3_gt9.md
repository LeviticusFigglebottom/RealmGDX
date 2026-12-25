# Result 1225_102502_unlisted-old3_gt9 (part, 3 to come, by GT9)
- branch: claude/cloud-t-country2 @ c52442a5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 11

**Taken by GT9, 10:32 UTC: test_m_warband_live, test_stop_and_ask, test_dry_after_water, test_launcher, test_playable_wave3_wiring, test_playable_wave4_wiring.** What is not named here is free.

test_m_warband_live: TWENTY (11.32 ms against 8) is a clock with other games beside it, no verdict; INPUT is a real row.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_m_warband_live | c52442a5 | **FAIL** rc=2 | 169 | 4.6 | 0 |
| test_dry_after_water | c52442a5 | pass | 207 | 4.3 | 0 |
| test_launcher | c52442a5 | **FAIL** rc=1 | 292 | 6.4 | 0 |

**test_m_warband_live** @ c52442a5 (rc=2, 169 s)
```
  [FAIL] INPUT :: the four shouts are registry actions bound in the InputMap — registry 136 actions
  [FAIL] TWENTY :: all 20 stand in the field and the band's tick stays within a frame's share (< 8 ms headless) — 11.32 ms
SUMMARY 38/40
```

**test_launcher** @ c52442a5 (rc=1, 292 s)
```
  [FAIL] Subprocess launcher.tscn -- --check-boot exits 0 with PASS banner and 0 errors/leaks rc=1 banner=false err=false leak=false
REALM_LAUNCHER_BOOT_CHECK FAIL data=<wt>/c52442a5/data chronicle=ok realm_voxel=ok input=136/136 prefs=46 menu=ok slot=0 worlds={ "valley": true, "hamlet": true, "inn": true, "dungeon": true }
  [FAIL] In-process check-boot verifies DataRoot, Chronicle, realm_voxel, InputBinder(133), ClientPrefsStore (every pref of the data), MainMenu input=136/136 prefs=46 menu=true
LAUNCHER SUITE FAIL 30/32
```
