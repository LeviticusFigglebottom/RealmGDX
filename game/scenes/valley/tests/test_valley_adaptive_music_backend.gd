extends SceneTree
## Step 7 Headless Backend Proof: M14 AdaptiveMusicDirector wired onto ValleySession (ZERO UI/visuals).
## Proves:
##   1. ValleySession.ensure_music_director / sync_music_context drives all 7 canonical moods
##      (peaceful_settlement, tavern_hearth, wilderness_travel, dungeon_tension, combat_skirmish,
##      dark_place_dread, victory_flourish) deterministically via live session world state.
##   2. Live M8 siege at player's current settlement automatically raises session music threat into
##      combat_skirmish without any HUD/UI involvement.
##   3. Schmitt-trigger threat hysteresis & minimum dwell timer suppress rapid combat/ambient flapping.
##   4. Per-slot ClientPrefsStore volume isolation (slot 0 vs slot 1 audio.music_volume / master_volume).
##   5. Clean zero-leak teardown on ValleySession.release() (0 orphan Nodes / AudioStreamPlayers).
##
## Run:
##   godot --headless --path game -s res://scenes/valley/tests/test_valley_adaptive_music_backend.gd

const _ValleySession := preload("res://scenes/valley/valley_session.gd")

var _checks := 0
var _fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("ok   %s" % msg)
	else:
		_fails += 1
		print("FAIL %s" % msg)


func _run() -> void:
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var vs: Variant = _ValleySession.new()
	var bres: Dictionary = vs.boot({
		"preset": "old_empire",
		"seed": 19,
		"jump_in_year": 1,
		"player_slots": [0, 1],
		"starting_coin": 1500,
		"advance_join_day": false,
		"threads": 2,
	})
	_ok(bool(bres.get("ok", false)), "ValleySession booted 2-slot session for AdaptiveMusicDirector backend test")

	# 1. Bind per-slot ClientPrefsStore (slot 0 music=0.80, slot 1 music=0.25)
	var prefs := ClientPrefsStore.new()
	prefs.load_schema()
	prefs.set_pref(0, "audio.master_volume", 1.0)
	prefs.set_pref(0, "audio.music_volume", 0.80)
	prefs.set_pref(1, "audio.master_volume", 0.50)
	prefs.set_pref(1, "audio.music_volume", 0.25)
	var md: AdaptiveMusicDirector = vs.ensure_music_director(0, prefs, null)
	md.prefer_procedural = true
	_ok(md != null and vs.music_director == md, "ensure_music_director lazily mounted headless AdaptiveMusicDirector on ValleySession")

	var g0: Dictionary = md.music_gain_for_slot(0)
	var g1: Dictionary = md.music_gain_for_slot(1)
	_ok(is_equal_approx(float(g0.get("effective", -1.0)), 0.80) and is_equal_approx(float(g1.get("effective", -1.0)), 0.125),
		"per-slot ClientPrefsStore volume isolation (slot0=%.3f, slot1=%.3f)" % [float(g0.get("effective", 0.0)), float(g1.get("effective", 0.0))])

	# 2. Cold start in settlement defaults automatically to peaceful_settlement via slot_locations
	var r_setl: Dictionary = vs.sync_music_context(0, {}, 0.0)
	_ok(bool(r_setl.get("ok", false)) and r_setl.get("state") == AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT
		and String(vs.m9_m11_m13_status(0).get("music_state", "")) == "peaceful_settlement",
		"sync_music_context defaults to peaceful_settlement when slot is inside active settlement")

	# 3. Minimum dwell guard suppresses immediate ambient flapping (< min_state_dwell_s)
	var r_flap: Dictionary = vs.sync_music_context(0, {"in_settlement": false}, 0.25)
	_ok(bool(r_flap.get("suppressed", false)) and md.current_state() == AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT
		and md.suppressed_flap_count() >= 1,
		"min_dwell_guard suppressed premature settlement->wilderness flap (suppressed=%d)" % md.suppressed_flap_count())

	# 4. Walk cleanly through all remaining 6 moods via sync_music_context (respecting dwell time)
	var r_wild: Dictionary = vs.sync_music_context(0, {"in_settlement": false}, 3.0)
	_ok(md.current_state() == AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL,
		"transitioned to wilderness_travel after dwell (state=%s)" % String(r_wild.get("state", &"")))

	var r_tav: Dictionary = vs.sync_music_context(0, {"in_tavern": true}, 3.0)
	_ok(md.current_state() == AdaptiveMusicDirector.STATE_TAVERN_HEARTH,
		"transitioned to tavern_hearth cleanly (state=%s)" % String(r_tav.get("state", &"")))

	var r_dung: Dictionary = vs.sync_music_context(0, {"in_dungeon": true}, 3.0)
	_ok(md.current_state() == AdaptiveMusicDirector.STATE_DUNGEON_TENSION,
		"transitioned to dungeon_tension cleanly (state=%s)" % String(r_dung.get("state", &"")))

	var r_dark: Dictionary = vs.sync_music_context(0, {"in_dark_place": true}, 3.0)
	_ok(md.current_state() == AdaptiveMusicDirector.STATE_DARK_PLACE_DREAD,
		"transitioned to dark_place_dread cleanly (state=%s)" % String(r_dark.get("state", &"")))

	# 5. Live M8 siege at the player's current settlement auto-escalates threat into combat_skirmish
	vs.ensure_hub_models(0)
	var sid: int = vs.active_settlement_id
	if not vs.hub_m8.civic.fortifications.has(sid):
		vs.hub_m8.civic.fortifications[sid] = {"settlement_id": sid, "has_walls": true, "sections": {}, "under_siege": false}
	var fort_row: Dictionary = vs.hub_m8.civic.fortifications[sid]
	fort_row["has_walls"] = true
	var r_sg: Dictionary = vs.submit_sim_command(0, &"siege_start", {"settlement_id": sid, "engine": "trebuchet"})
	var r_combat: Dictionary = vs.sync_music_context(0, {"in_settlement": true}, 0.1)
	_ok(bool(r_sg.get("ok", false)) and md.current_state() == AdaptiveMusicDirector.STATE_COMBAT_SKIRMISH
		and float(r_combat.get("threat", 0.0)) >= 0.70,
		"live M8 siege on active settlement escalated music directly to combat_skirmish (threat=%.2f)" % float(r_combat.get("threat", 0.0)))

	# Clear siege & verify Schmitt-trigger combat hysteresis holds combat_skirmish at mid-band threat (0.50)
	fort_row["under_siege"] = false
	var pre_sup := md.suppressed_flap_count()
	var r_hyst: Dictionary = vs.sync_music_context(0, {"in_settlement": true, "threat": 0.50}, 0.5)
	_ok(md.current_state() == AdaptiveMusicDirector.STATE_COMBAT_SKIRMISH and md.suppressed_flap_count() > pre_sup,
		"Schmitt-trigger combat hysteresis held combat_skirmish at threat=0.50 (suppressed=%d)" % md.suppressed_flap_count())

	# 6. Victory flourish triggers immediately and auto-returns to ambient fallback after hold timer
	var r_vic: Dictionary = vs.sync_music_context(0, {"in_settlement": true, "victory_triggered": true}, 0.1)
	var vic_now := md.current_state() == AdaptiveMusicDirector.STATE_VICTORY_FLOURISH
	md.tick_music(6.0)
	var vic_returned := md.current_state() == AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT
	_ok(bool(r_vic.get("ok", false)) and vic_now and vic_returned,
		"victory_flourish triggered and auto-returned to peaceful_settlement after hold timer")

	# 7. Clean zero-leak release frees session-owned AdaptiveMusicDirector + both AudioStreamPlayer children
	md = null
	vs.release()
	vs = null
	prefs = null
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(orphans_after == orphans_before,
		"ValleySession.release() cleanly freed AdaptiveMusicDirector with 0 leaked orphans (delta=%d)" % (orphans_after - orphans_before))

	print("VALLEY ADAPTIVE MUSIC BACKEND: %d checks, %d failed" % [_checks, _fails])
	quit(0 if _fails == 0 else 1)
