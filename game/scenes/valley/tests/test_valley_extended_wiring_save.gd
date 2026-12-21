extends SceneTree
## Headless verification of Wave 6 WS1: ValleySession extended subsystem wiring,
## day-rollover progression, HardshipImprint, BalanceTelemetryLog opt-in sidecar,
## and Format-3 RLMSAVE canonical chunks (VOXD, RSCH, KEYF, BUBL/STLH, GATH, LAIR, PLYR)
## with corrupt-payload transactional rollback and 2-slot isolation.

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		print("  FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_valley_extended_wiring_save ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var s := ValleySessionT.new()
	var b := s.boot({
		"seed": 16101,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 600,
		"advance_join_day": false,
	})
	_ok(bool(b.get("ok", false)), "WS1-01 Boot 2-slot ValleySession", str(b))
	if not bool(b.get("ok", false)):
		s.release()
		quit(1)
		return

	# WS1-02: Lazy ensure_* getters + M13 cross-bindings + telemetry default OFF
	s.ensure_hub_models(0)
	s.ensure_hub_models(1)
	var hs := s.ensure_heist_sim(0)
	var cx := s.ensure_codex(0)
	var hr := s.ensure_horsemanship(0)
	var rt := s.ensure_retinue(0)
	var ec := s.ensure_ecology(0)
	var pz := s.ensure_puzzle_engine(0)
	var bs := s.ensure_boss_sim(0)
	var ast := s.ensure_astronomy_sim(0)
	var lr := s.ensure_lair_sim(0)
	var ps := s.ensure_prefs_store()
	var ib := s.ensure_input_binder()
	var am := s.ensure_autosave_manager()
	s.ensure_gather_sim(0)
	s.ensure_post_m14_seeded(0, false)

	_ok(hs != null and cx != null and hr != null and rt != null and ec != null and pz != null and bs != null and ast != null and lr != null and ps != null and ib != null and am != null,
		"WS1-02 All 12 extended ensure_* subsystem getters instantiate cleanly")
	_ok(s.m13_session.notables == s.hub_notables and s.m13_session.travel == s.hub_m8.travel,
		"WS1-03 M13Session cross-bound to live hub_notables and hub_m8.travel")
	_ok(s.telemetry != null and not s.telemetry.enabled,
		"WS1-04 BalanceTelemetryLog mounted with default enabled=false (G-40 opt-in)")

	# Mutate slot 0 across extended subsystems (leaving slot 1 isolated)
	var r_eq_pick := hs.equip_pick_tier(0, "spring_steel")
	var first_entries := cx.get_chapter_entry_ids(WorldCodexModel.CHAPTER_BIOMES)
	var disc_id := String(first_entries[0]) if not first_entries.is_empty() else ""
	if disc_id != "":
		cx.discover_entry(0, disc_id, "exploration", 100)
		cx.toggle_bookmark(0, disc_id)
	var r_mnt := hr.acquire_mount(0, "courser_swift", "Windstep")
	rt.set_formation(0, "wedge_charge")
	lr.mark_lair_discovered(0, 101)
	ps.set_pref(0, "gameplay.combat_style", "directional")
	var hrec := s.record_life_hardship(0, "gaol", {"severity": 1.5})
	s.sync_swim_armour_mass(0)
	var m13_hash_before := s.m13_session.state_hash()
	var pm14_hash_before := s.post_m14.state_hash()
	var ast_before := ast.current_tick
	var lr_day_before := lr.day
	var ec_day_before := ec.day
	var tick_before := int(s.chronicle.call(&"get_tick"))
	var m13_before := s.m13_session.current_tick
	var adv := s.advance_world_days(3)
	_ok(int(s.chronicle.call(&"get_tick")) == tick_before and s.m13_session.current_tick >= maxi(m13_before + 3 * 1440, tick_before),
		"WS1-05 advance_world_days follows the Chronicle and never moves it (its callers already have)",
		"chronicle %d->%d m13 %d->%d" % [tick_before, int(s.chronicle.call(&"get_tick")), m13_before, s.m13_session.current_tick])
	var deed := s.perform_deed(0, "none", {"advance_days": 3})
	_ok(bool(deed.get("ok", false)) and absi(int(s.chronicle.call(&"get_tick")) - tick_before - 3 * 1440) < 60,   # it reports the last hour it ran
		"WS1-05 a deed's three days are three days", "%d->%d" % [tick_before, int(s.chronicle.call(&"get_tick"))])
	_ok(int(adv.get("days", 0)) == 3 and ast.current_tick > ast_before and lr.day == lr_day_before + 6 and ec.day == ec_day_before + 6,
		"WS1-05 advance_world_days(3), called and by the deed, ticks M11/M13/Astronomy/Ecology/Lairs/Retinue",
		"ast=%d->%d lr=%d->%d ec=%d->%d" % [ast_before, ast.current_tick, lr_day_before, lr.day, ec_day_before, ec.day])
	_ok(bool(r_eq_pick.get("ok", false)) and bool(r_mnt.get("ok", false)) and (hrec.get("life_events", []) as Array).size() == 1,
		"WS1-06 Extended slot-0 mutations & HardshipImprint evaluation succeed")
	_ok((s.get_hardship_record(1).get("life_events", []) as Array).is_empty(),
		"WS1-07 HardshipImprint strictly isolated to slot 0 (slot 1 empty)")

	# WS1-08: Format-3 RLMSAVE save with canonical extended chunks + zero telemetry sidecar when OFF
	var save_dir := OS.get_temp_dir().path_join("realm_ws1_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(save_dir)
	var save_path := save_dir.path_join("ws1_full.rlmsav")
	var sidecar_path := BalanceTelemetryLog.sidecar_path_for(save_path)
	if FileAccess.file_exists(sidecar_path):
		DirAccess.remove_absolute(sidecar_path)

	var sv := s.save_valley(save_path)
	var chunks: Array = sv.get("chunks", [])
	var has_all_chunks := ("VOXD" in chunks) and ("RSCH" in chunks) and ("BUBL" in chunks) and ("GATH" in chunks) and ("LAIR" in chunks) and ("PLYR" in chunks) and ("TRVL" in chunks)
	_ok(bool(sv.get("ok", false)) and has_all_chunks,
		"WS1-08 Format-3 RLMSAVE writes VOXD, RSCH, BUBL, GATH, LAIR, PLYR, TRVL chunks",
		"ok=%s chunks=%s" % [str(sv.get("ok")), str(chunks)])
	_ok(not FileAccess.file_exists(sidecar_path),
		"WS1-09 Telemetry sidecar NOT written when telemetry.enabled=false")

	# Now enable telemetry and verify sidecar flushes cleanly
	s.telemetry.set_enabled(true)
	s.telemetry.record_combat(0, 600, true, 1800)
	var save_path_t := save_dir.path_join("ws1_telem.rlmsav")
	var sv_t := s.save_valley(save_path_t)
	var sidecar_t := BalanceTelemetryLog.sidecar_path_for(save_path_t)
	_ok(bool(sv_t.get("ok", false)) and FileAccess.file_exists(sidecar_t),
		"WS1-10 Telemetry sidecar written cleanly when telemetry.enabled=true")

	# WS1-11: Reload into a brand-new ValleySession and verify bit-exact restoration + slot-1 isolation
	var s2 := ValleySessionT.new()
	var ld := s2.load_valley(save_path)
	_ok(bool(ld.get("ok", false)), "WS1-11 Fresh ValleySession loads extended Format-3 save", str(ld))
	var hs2 := s2.ensure_heist_sim(0)
	var cx2 := s2.ensure_codex(0)
	var hr2 := s2.ensure_horsemanship(0)
	var lr2 := s2.ensure_lair_sim(0)
	var ps2 := s2.ensure_prefs_store()
	var hard2_0 := s2.get_hardship_record(0)
	var hard2_1 := s2.get_hardship_record(1)
	_ok(s2.m13_session.state_hash() == s.m13_session.state_hash() and s2.post_m14.state_hash() == s.post_m14.state_hash(),
		"WS1-12 M13Session (VOXD) & PostM14Session (RSCH) restore bit-identically",
		"m13=%s/%s pm14=%s/%s" % [s.m13_session.state_hash().substr(0, 8), s2.m13_session.state_hash().substr(0, 8), s.post_m14.state_hash().substr(0, 8), s2.post_m14.state_hash().substr(0, 8)])
	_ok(String(hs2.get_slot_state(0).get("active_pick_tier", "")) == "spring_steel" and (disc_id == "" or cx2.is_bookmarked(0, disc_id)),
		"WS1-13 HeistSim (BUBL/STLH) & WorldCodex (RSCH) restore slot-0 state cleanly")
	_ok((hr2.get_slot_state(0).get("mounts", {}) as Dictionary).size() >= 1 and (101 in lr2.discovered_lairs_by_slot.get(0, [])),
		"WS1-14 Horsemanship (RSCH) & LairSim (LAIR) restore slot-0 state cleanly")
	_ok(String(ps2.get_pref(0, "gameplay.combat_style")) == "directional" and (hard2_0.get("life_events", []) as Array).size() == 1 and (hard2_1.get("life_events", []) as Array).is_empty(),
		"WS1-15 ClientPrefs (PLYR) & HardshipImprint (PLYR) restore with slot-1 isolation")

	# WS1-16: TRVL validation rejects malformed campcraft/election/gather payloads cleanly
	var bad_trvl_base := s._valley_adapter.save_shared_dict()
	var bad_camp := bad_trvl_base.duplicate(true)
	bad_camp["campcraft_state"] = {"schema_format": "bogus", "bad": 1}
	var err_camp := ValleySession._ValleyStateSaveAdapter._validate_shared(bad_camp)
	var bad_elec := bad_trvl_base.duplicate(true)
	bad_elec["election_state"] = {"schema_version": 999}
	var err_elec := ValleySession._ValleyStateSaveAdapter._validate_shared(bad_elec)
	var bad_gath := bad_trvl_base.duplicate(true)
	bad_gath["gather_state"] = {"not_an_int": {}}
	var err_gath := ValleySession._ValleyStateSaveAdapter._validate_shared(bad_gath)
	_ok(err_camp != "" and err_elec != "" and err_gath != "",
		"WS1-16 TRVL validator rejects corrupt campcraft_state, election_state & gather_state",
		"camp=%s | elec=%s | gath=%s" % [err_camp, err_elec, err_gath])

	# WS1-17: Corrupt VOXD chunk triggers transactional rollback with zero mutation of s2
	var pre_m13_h := s2.m13_session.state_hash()
	var pre_hard_n := (s2.get_hardship_record(0).get("life_events", []) as Array).size()
	var raw_bytes := FileAccess.get_file_as_bytes(save_path)
	var rd := SaveGame.read_envelope(raw_bytes)
	var env: Dictionary = rd["envelope"]
	var bad_chunks: Array = []
	for ch_v: Variant in env.get("chunks", []):
		if ch_v is Dictionary and String((ch_v as Dictionary).get("tag", "")) == "VOXD":
			bad_chunks.append(SaveGame.make_json_chunk("VOXD", {"valley_voxd": {"schema_version": 1, "m13_state": {"format": "corrupt", "checksum_sha256": "deadbeef"}}}))
		else:
			bad_chunks.append(ch_v)
	var built := SaveGame.build_envelope(env["header"], bad_chunks, SaveGame.FORMAT_VERSION, SaveGame.CONTRACT_MAJOR, SaveGame.CONTRACT_MINOR, true)
	var corrupt_path := save_dir.path_join("ws1_corrupt_voxd.rlmsav")
	SaveGame.atomic_write(corrupt_path, built["bytes"], false, "")
	var ld_bad := s2.load_valley(corrupt_path, {"backup_path": ""})
	_ok(not bool(ld_bad.get("ok", true)) and s2.m13_session.state_hash() == pre_m13_h and (s2.get_hardship_record(0).get("life_events", []) as Array).size() == pre_hard_n,
		"WS1-17 Corrupt VOXD save rejected atomically with full rollback",
		"err=%s" % String(ld_bad.get("error", "")))

	# Cleanup temp files & verify 0 leaked orphan nodes
	for f: String in [save_path, save_path + ".bak", sidecar_path, save_path_t, save_path_t + ".bak", sidecar_t, corrupt_path]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	DirAccess.remove_absolute(save_dir)
	s.release()
	s2.release()
	s = null
	s2 = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(after_orphans <= baseline_orphans, "WS1-18 Zero leaked orphan nodes", "before=%d after=%d" % [baseline_orphans, after_orphans])

	print("VALLEY_EXTENDED_WIRING_SAVE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
