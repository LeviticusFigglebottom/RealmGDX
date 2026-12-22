# Request 1222_190846_dungeons
- lane: dungeons
- branch: claude/prod-first-blow
- commit: 05b0c3b53c5a82ec129a169cefd90041b9bfc9b3
- suites: FIRST (seconds): 'godot --headless --path game --script res://tools/perf/freed_lambda_hammer.gd -- form=lambda' three times and with 'form=named' three times, fresh process each: I need the HAMMER line or the crash (exit code, last 15 lines) of every run. THEN test_vault_fight on this commit, and once more with game/scenes/dungeon/vault_fight.gd restored from 12539b2e (the check 'a second fight that leaves' must then be RED; say what it printed). THEN test_combat_feedback_vfx test_lock_on test_ws8c_lurk_lock test_combat_blow_order test_audio_bank test_ai_director data_tools (skip names that do not exist)
