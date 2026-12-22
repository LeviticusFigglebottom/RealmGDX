# Request 1222_190449_dungeons
- lane: dungeons
- branch: claude/prod-first-blow
- commit: 52d47e4348f814198c69dad38bda54b5cadae2c6
- suites: FIRST, before anything else, on an otherwise free box if you can: 'godot --headless --path game --script res://tools/perf/first_blow_perf.gd -- slots=1 name' and the same with 'slots=1 name still' (fresh process each; exit 1 by FC4 is expected; I need every line with HIT). THEN: test_combat_feedback_vfx test_combat_impact_feel test_audio_bank test_audio_buses test_character_creator test_foes_come test_overhaul_p6b_live_combat test_ws8c_lurk_lock data_tools (this replaces 1222_190215_dungeons; suites already green on cdecf02b need no second run except combat_feedback_vfx, audio_bank and character_creator)
