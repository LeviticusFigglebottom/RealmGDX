extends SceneTree
## G-36 Save-at-Scale Budget, Bit-Flip Corruption Recovery, Ironman Lock & Legacy Format-2 Migration Stress Suite.
##
## Tests all four production persistence guarantees on live Chronicle + GameSession + SaveGame + AutosaveManager:
##   1. 100-Year Multi-Slot Scale & Latency Budget (2 active slots, Format-3 RLMSAVE, size/speed/CRC/reload hash match).
##   2. Bit-Flip Corruption Detection & Keep-Last-Good Recovery (chunk CRC flip, header TLV CRC flip, mid-file
##      truncation, automatic .bak recovery, and rotating autosave ring pick_last_good fallback).
##   3. Ironman Single-Slot Lock Enforcement (rejects quicksave/manual slots, writes ironman_<world_id>.rlmsav
##      with ironman=1 TLV, round-trips cleanly).
##   4. Legacy Format-2 Save Migration (decompresses real archived pre_m3_dark_age_y10.sav.gz &
##      pre_m4_old_empire_y10.sav.gz fixtures, validates Format-2 envelope + format_v2_to_v3 migration,
##      loads into live Chronicle, upgrades cleanly to Format-3 RLMSAVE, reloads byte-identically).
##
## Optional CLI arg: `-- --export-y100=<path>` keeps the 100-year Format-3 .rlmsav at <path> for Python
## `tools/save_audit/envelope.py validate` parity checks.
##
##   godot --headless --path game --script res://tests/saves/test_save_scale_recovery_and_migration.gd

const MAX_SAVE_MS := 10000
const MAX_LOAD_MS := 10000
const MAX_Y100_BYTES := 50 * 1024 * 1024

var fails := 0
var checks := 0


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _parse_export_arg() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--export-y100="):
			return a.substr("--export-y100=".length())
	return ""


func _clean_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for sub: String in DirAccess.get_directories_at(dir_path):
		_clean_dir(dir_path.path_join(sub))
	for fn: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(fn))
	DirAccess.remove_absolute(dir_path)


func _write_bytes(path: String, data: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	f.flush()
	f.close()
	return true


func _run() -> void:
	var export_y100 := _parse_export_arg()
	var tmp_root := OS.get_user_data_dir().path_join("g36_save_stress_suite")
	_clean_dir(tmp_root)
	DirAccess.make_dir_recursive_absolute(tmp_root)

	# =========================================================================
	# 1. 100-Year Multi-Slot Scale & Latency Budget
	# =========================================================================
	var gs100 := GameSession.new(2026, "g36_scale_y100", false)
	gs100.set_threads(2)
	var cw := gs100.create_world(2026, "old_empire", {"world.size": "small"})
	_ok(bool(cw.get("ok", false)), "Scale: created small old_empire world (err=%s)" % String(cw.get("error", "")))
	if not bool(cw.get("ok", false)):
		quit(1)
		return

	var ch100: Object = gs100.chronicle
	ch100.call(&"run_years", 100)
	var setts: Array = ch100.call(&"get_settlements")
	var s0 := int((setts[0] as Dictionary)["id"])
	var s1 := int((setts[mini(1, setts.size() - 1)] as Dictionary)["id"])
	gs100.join_slot(1000, s0, 0)
	gs100.join_slot(1001, s1, 1)
	ch100.call(&"advance_days", 3)

	var h100_before := String(ch100.call(&"state_hash"))
	var y100_before := int(ch100.call(&"get_year"))
	var y100_path := export_y100 if export_y100 != "" else tmp_root.path_join("scale_y100.rlmsav")
	var t_sv0 := Time.get_ticks_msec()
	var sv100 := gs100.save_to_file(y100_path, {"label": "y100_2slot_scale", "save_serial": 1})
	var sv100_ms := Time.get_ticks_msec() - t_sv0
	var y100_bytes := FileAccess.get_file_as_bytes(y100_path)
	var val100 := SaveGame.validate_file(y100_path)

	_ok(bool(sv100.get("ok", false)) and bool(val100.get("ok", false)),
		"Scale: 100-year 2-slot Format-3 RLMSAVE saved & validated (%d bytes in %d ms)" % [y100_bytes.size(), sv100_ms])
	_ok(y100_bytes.size() > 50000 and y100_bytes.size() < MAX_Y100_BYTES and sv100_ms < MAX_SAVE_MS,
		"Scale: 100-year save within size & latency budgets (%.2f MB, %d ms)" % [float(y100_bytes.size()) / 1048576.0, sv100_ms])

	var gs100_ld := GameSession.new(0, "g36_scale_reload", false)
	gs100_ld.set_threads(2)
	var t_ld0 := Time.get_ticks_msec()
	var ld100 := gs100_ld.load_from_file(y100_path, {"load_chronicle": true})
	var ld100_ms := Time.get_ticks_msec() - t_ld0
	var h100_after := String(gs100_ld.chronicle.call(&"state_hash")) if gs100_ld.is_chronicle_ready() else ""
	var y100_after := int(gs100_ld.chronicle.call(&"get_year")) if gs100_ld.is_chronicle_ready() else -1
	_ok(bool(ld100.get("ok", false)) and h100_after == h100_before and y100_after == y100_before and ld100_ms < MAX_LOAD_MS,
		"Scale: 100-year reload byte-identical (year=%d, hash=%s, %d ms)" % [y100_after, h100_after, ld100_ms])
	_ok(gs100_ld.slots.is_active(0) and gs100_ld.slots.is_active(1),
		"Scale: both player slots [0, 1] active after 100-year Format-3 reload")

	# =========================================================================
	# 2. Bit-Flip CRC Corruption Detection & Keep-Last-Good Recovery
	# =========================================================================
	var gs_cor := GameSession.new(77, "g36_corrupt_test", false)
	gs_cor.set_threads(2)
	gs_cor.create_world(77, "old_empire", {"world.size": "small"})
	gs_cor.chronicle.call(&"run_years", 2)
	var c_setts: Array = gs_cor.chronicle.call(&"get_settlements")
	gs_cor.join_slot(1000, int((c_setts[0] as Dictionary)["id"]), 0)
	gs_cor.chronicle.call(&"advance_days", 1)
	var h_ser1 := String(gs_cor.chronicle.call(&"state_hash"))

	var cor_path := tmp_root.path_join("recovery_slot.rlmsav")
	var r_s1 := gs_cor.save_to_file(cor_path, {"save_serial": 1, "keep_backup": true})
	gs_cor.chronicle.call(&"advance_days", 4)
	var h_ser2 := String(gs_cor.chronicle.call(&"state_hash"))
	var r_s2 := gs_cor.save_to_file(cor_path, {"save_serial": 2, "keep_backup": true})
	_ok(bool(r_s1.get("ok", false)) and bool(r_s2.get("ok", false)) and h_ser1 != h_ser2 and FileAccess.file_exists(cor_path + ".bak"),
		"Corruption setup: primary (serial 2) + .bak (serial 1) both written cleanly")

	var orig_bytes := FileAccess.get_file_as_bytes(cor_path)
	var orig_env: Dictionary = SaveGame.validate_file(cor_path).get("envelope", {})
	var chunks_arr: Array = orig_env.get("chunks", [])

	# 2a. Flip 1 bit inside first chunk payload -> expect chunk_crc error.
	var chunk_flip := orig_bytes.duplicate()
	var c0_off := int((chunks_arr[0] as Dictionary).get("offset", 0))
	var flip_pos := mini(c0_off + 20, chunk_flip.size() - 1)
	chunk_flip[flip_pos] = chunk_flip[flip_pos] ^ 0x01
	var p_cflip := tmp_root.path_join("flip_chunk.rlmsav")
	_write_bytes(p_cflip, chunk_flip)
	var v_cflip := SaveGame.validate_file(p_cflip)
	_ok(not bool(v_cflip.get("ok", true)) and String(v_cflip.get("code", "")) == "chunk_crc",
		"Corruption 2a: 1-bit chunk payload flip rejected with code='%s'" % String(v_cflip.get("code", "")))

	# 2b. Flip 1 bit inside TLV header (offset 22, inside header TLV bytes) -> expect header_crc error.
	var hdr_flip := orig_bytes.duplicate()
	hdr_flip[22] = hdr_flip[22] ^ 0x01
	var p_hflip := tmp_root.path_join("flip_header.rlmsav")
	_write_bytes(p_hflip, hdr_flip)
	var v_hflip := SaveGame.validate_file(p_hflip)
	_ok(not bool(v_hflip.get("ok", true)) and String(v_hflip.get("code", "")) in ["header_crc", "header_tlv", "header_truncated"],
		"Corruption 2b: 1-bit header TLV flip rejected with code='%s'" % String(v_hflip.get("code", "")))

	# 2c. Mid-file truncation (60% of bytes) -> expect truncated / missing_end.
	var trunc_bytes := orig_bytes.slice(0, int(orig_bytes.size() * 6 / 10))
	var p_trunc := tmp_root.path_join("truncated.rlmsav")
	_write_bytes(p_trunc, trunc_bytes)
	var v_trunc := SaveGame.validate_file(p_trunc)
	_ok(not bool(v_trunc.get("ok", true)) and String(v_trunc.get("code", "")) in ["truncated", "missing_end"],
		"Corruption 2c: mid-file truncation rejected with code='%s'" % String(v_trunc.get("code", "")))

	# 2d. Corrupt primary in place & verify automatic .bak keep-last-good recovery into GameSession.
	_write_bytes(cor_path, chunk_flip)
	var rec := SaveGame.load_file_with_recovery(cor_path)
	_ok(bool(rec.get("ok", false)) and bool(rec.get("recovered_from_backup", false)),
		"Corruption 2d: SaveGame.load_file_with_recovery fell back to intact .bak (primary_code='%s')" % String(rec.get("primary_code", "")))
	var gs_rec := GameSession.new(0, "g36_recovered", false)
	gs_rec.set_threads(2)
	var ld_rec := gs_rec.load_from_file(cor_path, {"load_chronicle": true})
	_ok(bool(ld_rec.get("ok", false)) and String(gs_rec.chronicle.call(&"state_hash")) == h_ser1,
		"Corruption 2d: GameSession recovered intact serial-1 Chronicle state_hash from .bak (%s)" % String(gs_rec.chronicle.call(&"state_hash")))

	# 2e. AutosaveManager rotating ring recovery via SaveGame.pick_last_good().
	var ring_root := tmp_root.path_join("ring_saves")
	var am := AutosaveManager.new(null, ring_root, true)
	am.request_autosave(AutosaveManager.TRIGGER_TRAVEL)
	var a1 := am.flush_pending(gs_cor)
	gs_cor.chronicle.call(&"advance_days", 1)
	am.request_autosave(AutosaveManager.TRIGGER_EXIT)
	var a2 := am.flush_pending(gs_cor)
	var path_a1 := String(a1.get("path", ""))
	var path_a2 := String(a2.get("path", ""))
	_ok(bool(a1.get("ok", false)) and bool(a2.get("ok", false)) and path_a1 != "" and path_a2 != "" and path_a1 != path_a2,
		"Corruption 2e: AutosaveManager wrote 2 distinct rotating ring slots")
	# Corrupt the newer slot (a2) and verify pick_last_good falls back to a1.
	if path_a2 != "" and FileAccess.file_exists(path_a2):
		var b2 := FileAccess.get_file_as_bytes(path_a2)
		b2[b2.size() - 8] = b2[b2.size() - 8] ^ 0xFF
		_write_bytes(path_a2, b2)
	var picked := SaveGame.pick_last_good(path_a1.get_base_dir())
	_ok(bool(picked.get("ok", false)) and String(picked.get("path", "")) == path_a1 and (picked.get("rejected", []) as Array).size() == 1,
		"Corruption 2e: pick_last_good skipped corrupt newest ring slot & selected intact prior autosave")

	# =========================================================================
	# 3. Ironman Single-Slot Lock Enforcement
	# =========================================================================
	var iron_root := tmp_root.path_join("ironman_saves")
	var gs_iron := GameSession.new(88, "g36_iron_world", false)
	gs_iron.ironman = true
	gs_iron.set_threads(2)
	gs_iron.create_world(88, "old_empire", {"world.size": "small", "combat.permadeath": true})
	gs_iron.chronicle.call(&"run_years", 1)
	var i_setts: Array = gs_iron.chronicle.call(&"get_settlements")
	gs_iron.join_slot(1000, int((i_setts[0] as Dictionary)["id"]), 0)
	var am_iron := AutosaveManager.new(null, iron_root, true)
	var q_ref := am_iron.save_quicksave(gs_iron, "blocked_quick")
	var m_ref := am_iron.save_manual(gs_iron, "slot_99", "blocked_manual")
	var e_ok := am_iron.save_on_exit(gs_iron, "ironman_exit")
	var iron_path := String(e_ok.get("path", ""))
	var iron_val := SaveGame.validate_file(iron_path)
	var iron_hdr: Dictionary = (iron_val.get("envelope", {}) as Dictionary).get("header", {})
	_ok(not bool(q_ref.get("ok", true)) and not bool(m_ref.get("ok", true)),
		"Ironman: quicksave & manual multi-slot saves blocked cleanly")
	_ok(bool(e_ok.get("ok", false)) and iron_path.get_file().begins_with("ironman_") and int(iron_hdr.get("ironman", 0)) == 1
		and int(iron_hdr.get("save_kind", -1)) == SaveGame.SAVE_KIND_IRONMAN,
		"Ironman: exit save wrote single ironman_*.rlmsav with ironman=1 & SAVE_KIND_IRONMAN TLV")

	var gs_iron_ld := GameSession.new(0, "g36_iron_reload", false)
	gs_iron_ld.set_threads(2)
	var ld_iron := gs_iron_ld.load_from_file(iron_path, {"load_chronicle": true})
	_ok(bool(ld_iron.get("ok", false)) and gs_iron_ld.ironman == true
		and String(gs_iron_ld.chronicle.call(&"state_hash")) == String(gs_iron.chronicle.call(&"state_hash")),
		"Ironman: reload preserved ironman=true & byte-identical Chronicle state_hash")

	# =========================================================================
	# 4. Legacy Format-2 Save Migration (pre_m3_dark_age_y10 & pre_m4_old_empire_y10)
	# =========================================================================
	var repo_root := ProjectSettings.globalize_path("res://").rstrip("/").get_base_dir()
	var legacy_fixtures := [
		"pre_m3_dark_age_y10.sav.gz",
		"pre_m4_old_empire_y10.sav.gz",
	]
	for fname: String in legacy_fixtures:
		var gz_path := repo_root.path_join("chronicle/tests/saves").path_join(fname)
		_ok(FileAccess.file_exists(gz_path), "Legacy [%s]: archived fixture exists" % fname)
		if not FileAccess.file_exists(gz_path):
			continue
		var gz_bytes := FileAccess.get_file_as_bytes(gz_path)
		var raw_v2 := gz_bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var raw_path := tmp_root.path_join(fname.trim_suffix(".gz"))
		_write_bytes(raw_path, raw_v2)

		var v2_val := SaveGame.validate_file(raw_path)
		var v2_env: Dictionary = v2_val.get("envelope", {})
		var v2_migs: Array = v2_env.get("migrations", [])
		_ok(bool(v2_val.get("ok", false)) and int(v2_env.get("format_version", 0)) == SaveGame.LEGACY_FORMAT_V2
			and ("format_v2_to_v3" in v2_migs),
			"Legacy [%s]: validated Format-2 snapshot (%d bytes, migrations=%s)" % [fname, raw_v2.size(), str(v2_migs)])

		var ch_leg := Chronicle.new()
		ch_leg.set_threads(2)
		var schema_abs := ProjectSettings.globalize_path(DataRoot.schema_path())
		var loaded_leg: bool = ch_leg.load_snapshot(raw_path, schema_abs)
		var leg_err := String(ch_leg.get_error())
		var leg_year := int(ch_leg.get_year()) if loaded_leg else -1
		var leg_setts := (ch_leg.get_settlements() as Array).size() if loaded_leg else 0
		var leg_hash := String(ch_leg.state_hash()) if loaded_leg else ""
		_ok(loaded_leg and leg_year == 10 and leg_setts > 0 and leg_hash != "",
			"Legacy [%s]: loaded live Chronicle (year=%d, settlements=%d, hash=%s, err=%s)" % [fname, leg_year, leg_setts, leg_hash, leg_err])

		# Upgrade cleanly to Format-3 RLMSAVE via SaveGame.save_chronicle_v3 & reload into GameSession!
		var upg_path := tmp_root.path_join(fname.trim_suffix(".sav.gz") + "_upgraded_v3.rlmsav")
		var upg_res := SaveGame.save_chronicle_v3(upg_path, ch_leg, [], {
			"game_build": GameSession.GAME_BUILD,
			"player_slot_count": (ch_leg.players() as Array).size(),
			"save_kind": SaveGame.SAVE_KIND_MANUAL,
			"ironman": 0,
			"label": "migrated_" + fname,
			"world_id": "migrated_" + fname.get_basename(),
		}, false)
		var upg_val := SaveGame.validate_file(upg_path)
		var gs_upg := GameSession.new(0, "g36_upg_reload", false)
		gs_upg.set_threads(2)
		var ld_upg := gs_upg.load_from_file(upg_path, {"load_chronicle": true})
		var upg_hash := String(gs_upg.chronicle.call(&"state_hash")) if gs_upg.is_chronicle_ready() else ""
		_ok(bool(upg_res.get("ok", false)) and bool(upg_val.get("ok", false))
			and int((upg_val.get("envelope", {}) as Dictionary).get("format_version", 0)) == SaveGame.FORMAT_VERSION
			and bool(ld_upg.get("ok", false)) and upg_hash == leg_hash,
			"Legacy [%s]: upgraded to Format-3 RLMSAVE & reloaded byte-identically (%s, upg_err=%s, ld_err=%s)" % [
				fname, upg_hash, String(upg_res.get("error", "")), String(ld_upg.get("error", ""))])

	_clean_dir(tmp_root)
	print("G-36 SAVE SCALE, CORRUPTION-RECOVERY & LEGACY MIGRATION: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
