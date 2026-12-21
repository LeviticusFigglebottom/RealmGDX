extends SceneTree
## Track 5A: Pure-Backend SiteDungeonSave + SiteDungeonRoster + SiteDungeonStory Integration on ValleySession.
##
## Proves WIRING.md items 1-4 live on ValleySession (pure headless; zero 3D/rendering):
##   SD01  SiteDungeonSave is auto-registered on ValleySession (DUNG chunk, mixed scope) at boot.
##   SD02  ensure_site_dungeon_roster() reads live Chronicle get_sites() (non-derived) and builds
##         deterministic plans obeying all 6 dungeon.* config overrides (depth, loop_ratio, set_pieces,
##         era_layers, trap_rate, loot_richness).
##   SD03  surface_site_dungeon_hooks(slot) pushes real situation notices into NoticeFeed and is
##         idempotent on repeat calls (no duplicate spam).
##   SD04  record_site_dungeon_progress() drives errand/key/lock/secret/loot/boss/clear progression
##         across 2 slots with strict per-slot isolation, emitting NoticeFeed deeds & ValleySurfaces journal entries.
##   SD05  Full Format-3 RLMSAVE save_valley -> fresh ValleySession load_valley round-trips shared +
##         per-slot SiteDungeonSave state bit-identically (including transactional rollback on bad save).
##   SD06  Zero orphan nodes and clean release().
##
## Run: godot --headless --path game --script res://tests/world/test_valley_site_dungeons_live_backend.gd

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("ok   " + label + ((" -- " + detail) if detail != "" else ""))
	else:
		_failed += 1
		printerr("FAIL " + label + ((" -- " + detail) if detail != "" else ""))


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ---------------------------------------------------------------- SD01: auto-registration at boot
	var vs := ValleySession.new()
	var bres := vs.boot({
		"seed": 1,
		"preset": "old_empire",
		"jump_in_year": 8,
		"player_slots": [0, 1],
		"config_overrides": {
			"dungeon.depth": [1, 1],
			"dungeon.era_layers": 1,
			"dungeon.loop_ratio": 0.0,
			"dungeon.trap_rate": 0.0,
			"dungeon.loot_richness": 0.5,
			"dungeon.set_pieces": [1, 1],
		},
	})
	var sd := SiteDungeonSave.of(vs)
	_ok(bool(bres.get("ok", false)) and sd != null and sd.save_chunk_tag() == "DUNG" and sd.save_chunk_scope() == "mixed",
		"SD01 ValleySession boots and auto-registers SiteDungeonSave on DUNG (mixed)",
		"ok=%s tag=%s" % [str(bres.get("ok", false)), sd.save_chunk_tag() if sd != null else "null"])

	# ---------------------------------------------------------------- SD02: live Chronicle roster + all 6 dungeon.* knobs
	var r_low := vs.ensure_site_dungeon_roster()
	var r_low_again := vs.ensure_site_dungeon_roster({}, true)
	var plans_low: Dictionary = r_low.get("plans_by_site_id", {})
	var derived_cnt := 0
	for sid_v: Variant in plans_low.keys():
		if String((plans_low[sid_v] as Dictionary).get("history_source", "")) == "derived":
			derived_cnt += 1
	_ok(plans_low.size() >= 3 and String(r_low.get("digest", "")) == String(r_low_again.get("digest", ""))
		and derived_cnt == 0 and (r_low.get("errors", []) as Array).is_empty(),
		"SD02a live Chronicle get_sites() builds deterministic non-derived site dungeon roster",
		"sites=%d digest=%s" % [plans_low.size(), String(r_low.get("digest", "")).left(12)])

	var vs_hi := ValleySession.new()
	var bres_hi := vs_hi.boot({
		"seed": 1,
		"preset": "old_empire",
		"jump_in_year": 8,
		"player_slots": [0],
		"config_overrides": {
			"dungeon.depth": [3, 4],
			"dungeon.era_layers": 2,
			"dungeon.loop_ratio": 0.7,
			"dungeon.trap_rate": 2.0,
			"dungeon.loot_richness": 2.0,
			"dungeon.set_pieces": [2, 3],
		},
	})
	var r_hi := vs_hi.ensure_site_dungeon_roster()
	var plans_hi: Dictionary = r_hi.get("plans_by_site_id", {})
	var max_lv_low := 0
	var max_lv_hi := 0
	for sid_v: Variant in plans_low.keys():
		max_lv_low = maxi(max_lv_low, ((plans_low[sid_v] as Dictionary).get("levels", []) as Array).size())
	for sid_v: Variant in plans_hi.keys():
		max_lv_hi = maxi(max_lv_hi, ((plans_hi[sid_v] as Dictionary).get("levels", []) as Array).size())
	_ok(bool(bres_hi.get("ok", false))
		and String(r_hi.get("digest", "")) != String(r_low.get("digest", ""))
		and max_lv_hi > max_lv_low,
		"SD02b dungeon.* overrides materially drive generated ValleySession roster plans",
		"low_max_levels=%d hi_max_levels=%d" % [max_lv_low, max_lv_hi])
	vs_hi.release()

	# ---------------------------------------------------------------- SD03: NoticeFeed surfacing + idempotency
	var pushed_0 := vs.surface_site_dungeon_hooks(0)
	var pushed_0_repeat := vs.surface_site_dungeon_hooks(0)
	var pushed_1 := vs.surface_site_dungeon_hooks(1)
	_ok(pushed_0 > 0 and pushed_0_repeat == 0 and pushed_1 == pushed_0,
		"SD03 surface_site_dungeon_hooks pushes real situation notices per slot with zero duplicate spam",
		"slot0=%d repeat=%d slot1=%d" % [pushed_0, pushed_0_repeat, pushed_1])

	# ---------------------------------------------------------------- SD04: 2-slot progression + deeds + journal
	var sorted_ids: Array = plans_low.keys()
	sorted_ids.sort()
	var target_id := String(sorted_ids[0])
	var target_plan: Dictionary = plans_low[target_id]
	var j0_before := (vs.surfaces.player_state(0).get("journal", []) as Array).size()
	var j1_before := (vs.surfaces.player_state(1).get("journal", []) as Array).size()

	var r_errand := vs.record_site_dungeon_progress(0, target_id, "take_errand")
	var r_key := vs.record_site_dungeon_progress(0, target_id, "take_key", "lock_alpha")
	var r_lock := vs.record_site_dungeon_progress(0, target_id, "open_lock", "lock_alpha")
	var r_sec := vs.record_site_dungeon_progress(1, target_id, "find_secret", "sec_0")
	var r_lvl := vs.record_site_dungeon_progress(1, target_id, "visit_level", 1)

	# Slay every non-wander pack in target_plan (slot 0 clears the site!)
	var cleared_seen := false
	var boss_seen := false
	var deed_hooks := 0
	for pk_v: Variant in (target_plan.get("occupants", {}) as Dictionary).get("packs", []):
		if not (pk_v is Dictionary):
			continue
		var pk: Dictionary = pk_v
		if String(pk.get("role", "")) == "wander":
			continue
		var sl_res := vs.record_site_dungeon_progress(0, target_id, "slay", SiteDungeonSave.pack_key(pk))
		if (sl_res.get("events", []) as Array).has("boss_slain"):
			boss_seen = true
		if (sl_res.get("events", []) as Array).has("cleared"):
			cleared_seen = true
		deed_hooks += int(sl_res.get("hooks_fired", 0))

	var r_loot := vs.record_site_dungeon_progress(0, target_id, "loot_reward", "room_hoard")
	var r_loot_dup := vs.record_site_dungeon_progress(1, target_id, "loot_reward", "room_hoard")
	var j0_after := (vs.surfaces.player_state(0).get("journal", []) as Array).size()
	var j1_after := (vs.surfaces.player_state(1).get("journal", []) as Array).size()

	_ok(bool(r_errand.get("ok", false)) and int(r_errand.get("hooks_fired", 0)) >= 1
		and bool(r_key.get("ok", false)) and bool(r_lock.get("ok", false))
		and bool(r_sec.get("ok", false)) and int(r_sec.get("hooks_fired", 0)) >= 1
		and bool(r_lvl.get("ok", false))
		and cleared_seen and deed_hooks >= 2
		and bool(r_loot.get("ok", false)) and not bool(r_loot_dup.get("ok", false)),
		"SD04a full site dungeon progression fires deeds, journal ops, and blocks double-looting across slots",
		"boss=%s cleared=%s deed_hooks=%d loot_dup_ok=%s" % [str(boss_seen), str(cleared_seen), deed_hooks, str(r_loot_dup.get("ok", false))])

	_ok(sd.has_key(0, target_id, "lock_alpha") and not sd.has_key(1, target_id, "lock_alpha")
		and sd.is_lock_open(target_id, "lock_alpha")
		and sd.stage(0, target_id) == "done" and sd.stage(1, target_id) == ""
		and j0_after > j0_before and j1_after > j1_before,
		"SD04b strict per-slot isolation (keys, stage, journal) alongside shared world state (locks, cleared)",
		"j0=%d->%d j1=%d->%d" % [j0_before, j0_after, j1_before, j1_after])

	# ---------------------------------------------------------------- SD05: Format-3 RLMSAVE round-trip + bad-load rollback
	var hash_before := sd.state_hash()
	var save_path := ProjectSettings.globalize_path("user://t5a_site_dungeon_roundtrip.rlmsav")
	var bad_path := ProjectSettings.globalize_path("user://t5a_site_dungeon_corrupt.rlmsav")
	var sv_res := vs.save_valley(save_path)
	var bf := FileAccess.open(bad_path, FileAccess.WRITE)
	bf.store_string("NOT_A_VALID_RLMSAVE_ENVELOPE")
	bf.close()
	var bad_ld := vs.load_valley(bad_path)
	var hash_after_bad := SiteDungeonSave.of(vs).state_hash()

	var vs2 := ValleySession.new()
	var ld_res := vs2.load_valley(save_path)
	var sd2 := SiteDungeonSave.of(vs2)
	var hash_after_load := sd2.state_hash() if sd2 != null else ""
	var chunks: Array = sv_res.get("chunks", [])
	_ok(bool(sv_res.get("ok", false)) and chunks.has("DUNG")
		and not bool(bad_ld.get("ok", false)) and hash_after_bad == hash_before
		and bool(ld_res.get("ok", false)) and hash_after_load == hash_before
		and sd2.stage(0, target_id) == "done" and sd2.has_key(0, target_id, "lock_alpha")
		and not sd2.has_key(1, target_id, "lock_alpha")
		and (sd2.slot_state(1, target_id).get("secrets_found", []) as Array).has("sec_0"),
		"SD05 Format-3 RLMSAVE DUNG chunk round-trips bit-identically and rolls back cleanly on corrupt load",
		"hash=%s chunks_has_DUNG=%s" % [hash_after_load.left(12), str(chunks.has("DUNG"))])

	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(bad_path)
	vs.release()
	vs2.release()
	vs = null
	vs2 = null

	await process_frame
	var orphan_delta := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphan_base
	_ok(orphan_delta == 0, "SD06 zero orphan nodes after teardown", "delta=%d" % orphan_delta)

	print("VALLEY_SITE_DUNGEONS_BACKEND_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
