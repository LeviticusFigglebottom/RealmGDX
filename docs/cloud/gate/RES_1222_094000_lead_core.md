# Result 1222_094000_lead, core part (GT2) — IN PROGRESS
- branch: claude/trial-stage3, commit 295bef01bac40cf4689e02be4ed249cc29dba3e7
- runner: core profile (193 rows), 3 parallel jobs, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified
- started 10:25 UTC; this file is updated as failures are known, the full table follows at the end

## Failures known so far (10:40 UTC, 58/193 done)
- **test_config_validator_and_calendar_hud: FAIL, new since b033b701** (passed there in RES_1222_075632_lead_core). Deterministic count pin:
  `[FAIL] G01: Live schema.json & client_prefs.json loaded cleanly via DataRoot (world_knobs=324 client_prefs=44 (per_player=38 host=6) biomes=37)`.
  The test pins `cp_cnt == 43 and pp_cnt == 37` (game/.../test_config_validator_and_calendar_hud.gd line 85). The 44th pref is `gameplay.directional_assist`, added to data/config/client_prefs.json by de7d7fc4 ("WIP weapons round five ... guard assist in the settings"), merged in 699c757c Merge claude/prod-weapons (117bc2427). Fix: weapons lane bumps the pins to 44/38 (and any other client_prefs count pins).
