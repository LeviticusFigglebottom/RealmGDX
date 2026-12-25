# Result 1225_102502_unlisted-old3_gt9 (complete, by GT9)
- branch: claude/cloud-t-country2 @ c52442a5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 22

**Taken by GT9, 10:32 UTC: test_m_warband_live, test_stop_and_ask, test_dry_after_water, test_launcher, test_playable_wave3_wiring, test_playable_wave4_wiring.** What is not named here is free.

test_m_warband_live: TWENTY (11.32 ms against 8) is a clock with other games beside it, no verdict; INPUT is a real row.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_m_warband_live | c52442a5 | **FAIL** rc=2 | 169 | 4.6 | 0 |
| test_stop_and_ask | c52442a5 | pass | 819 | 4.8 | 0 |
| test_dry_after_water | c52442a5 | pass | 207 | 4.3 | 0 |
| test_launcher | c52442a5 | **FAIL** rc=1 | 292 | 6.4 | 0 |
| test_playable_wave3_wiring | c52442a5 | **FAIL** rc=1 | 205 | 5.3 | 0 |
| test_playable_wave4_wiring | c52442a5 | **FAIL** rc=1 | 191 | 4.6 | 0 |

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

**test_playable_wave3_wiring** @ c52442a5 (rc=1, 205 s)
```
  [FAIL] 1F. MainMenu World Codex indexes exact 507 live entries across all 6 chapters (total=512 counts={ "architecture": 132, "biomes": 40, "wildlife": 205, "heraldry": 9, "arcana": 38, "landmarks": 88 })
  [FAIL] 2G. DevConsole `soundscape [status|biome|preset|auto]` spans all 37 canonical biomes
  [FAIL] 3A. DevConsole `codex [status|search|chapter|skin]` works live inside LivingValley (total=921 matches=7)
  [FAIL] 5C. DevConsole `fauna`, `fauna biome alpine` & `fauna herds` inspect 37-biome ecology
=== PLAYABLE WAVE 3 WIRING: 33 PASS, 4 FAIL ===
  FAILURE: 1F. MainMenu World Codex indexes exact 507 live entries across all 6 chapters (total=512 counts={ "architecture": 132, "biomes": 40, "wildlife": 205, "heraldry": 9, "arcana": 38, "landmarks": 88 })
  FAILURE: 2G. DevConsole `soundscape [status|biome|preset|auto]` spans all 37 canonical biomes
  FAILURE: 3A. DevConsole `codex [status|search|chapter|skin]` works live inside LivingValley (total=921 matches=7)
  FAILURE: 5C. DevConsole `fauna`, `fauna biome alpine` & `fauna herds` inspect 37-biome ecology
```

**test_playable_wave4_wiring** @ c52442a5 (rc=1, 191 s)
```
  [FAIL] G08 Live WorldCodexModel indexes >= 540 entries across >= 7 chapters with 0 duplicate IDs — total=921 chapters=10 dupes=0
  [FAIL] G25 DevConsole `roads` reports live RoadEncounterDirector 8 archetypes across 37 biomes — archetypes=8 biomes=40 corridors=74
  FAILURE: G08 Live WorldCodexModel indexes >= 540 entries across >= 7 chapters with 0 duplicate IDs — total=921 chapters=10 dupes=0
  FAILURE: G25 DevConsole `roads` reports live RoadEncounterDirector 8 archetypes across 37 biomes — archetypes=8 biomes=40 corridors=74
```
