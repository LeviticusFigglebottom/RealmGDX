extends SceneTree
## Comprehensive headless Step 0 shared-core verification suite.
## Covers:
##   1. Native GDExtension registration (Chronicle, ChronicleView, VoxelWorld, MatterSim, TerrainStreamer, VoxelNav, VoxelVolume, VoxelLiquid)
##   2. Unified DataRoot priority, missing_error(extra_required), preload compatibility
##   3. Unified RealmRng SplitMix64, stream constants, overflow-safe draw_int_range, finite-safe draw_bell, pick_weighted, $i64 JSON codec, hash_variant
##   4. Unified RLMSAVE SaveGame (Format-3 TLV, Format-2 Chronicle bridge, cross-language envelope.py round-trip, skip-optional vs refuse-required, trailing/CRC/header/version errors, keep-last-good .bak recovery, 3 rotating autosaves, quicksave/manual/ironman)
##   5. Unified NoticeFeed over all 209 real data/surfacing/channels.json entries, toast_when, rate-limit & merge, arrival digest ranking, 2-player isolation, PLYR persistence
##   6. GameSession live Chronicle + 2-player isolation + runtime schema.json config override validation + subsystem fan-out + save/load
##   7. Consolidated VoxelPalette (M2 index preservation + cottage kit + register_group + clone + apply_biome_tint) and Masonry.rubble
##   8. Static zero-singleton, zero-raw-RNG, and zero-var_to_bytes scan over game/core/**

var _passed := 0
var _failed := 0
var _digest_lines: PackedStringArray = PackedStringArray()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _record(key: String, val: String) -> void:
	_digest_lines.append("%s=%s" % [key, val])


class _MockMixedSubsystem extends RefCounted:
	var joined: Array[int] = []
	var left: Array[int] = []
	var shared_counter: int = 0
	var per_slot: Dictionary = {}

	func save_chunk_tag() -> String:
		return "QDIR"

	func on_join_slot(slot: int, person_id: int, tick: int) -> void:
		joined.append(slot)
		per_slot[slot] = {"person": person_id, "joined_tick": tick, "score": (1 << 56) | (slot + 7)}

	func on_leave_slot(slot: int) -> void:
		left.append(slot)

	func save_shared_dict() -> Dictionary:
		return {"counter": shared_counter, "big_id": RealmRng.INT64_MAX - 11}

	func load_shared_dict(d: Dictionary) -> void:
		shared_counter = int(d.get("counter", 0))

	func to_dict(slot: int) -> Dictionary:
		return (per_slot.get(slot, {}) as Dictionary).duplicate(true)

	func from_dict(slot: int, d: Dictionary) -> void:
		per_slot[slot] = d.duplicate(true)


func _initialize() -> void:
	var scratch_dir := ProjectSettings.globalize_path("user://step0_test_tmp")
	_clear_dir(scratch_dir)
	DirAccess.make_dir_recursive_absolute(scratch_dir)

	_test_native_gdextension()
	_test_data_root()
	_test_realm_rng_and_i64()
	_test_save_game_and_cross_oracle(scratch_dir)
	_test_notice_feed()
	_test_game_session(scratch_dir)
	_test_voxel_palette_and_masonry()
	_test_static_core_hygiene()

	_clear_dir(scratch_dir)

	var digest_text := "\n".join(_digest_lines)
	var digest_sha := RealmRng.hash_variant({"digest": digest_text})
	print("STEP0_CORE_TESTS: passed=%d failed=%d digest=%s" % [_passed, _failed, digest_sha])
	quit(0 if _failed == 0 else 1)


func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))


# ---- 1. Native GDExtension ----
func _test_native_gdextension() -> void:
	var classes := [
		&"Chronicle", &"ChronicleView", &"VoxelWorld", &"MatterSim",
		&"TerrainStreamer", &"VoxelNav", &"VoxelVolume", &"VoxelLiquid",
	]
	for cname: StringName in classes:
		var exists := ClassDB.class_exists(cname)
		_check(exists, "native.exists.%s" % cname)
		if exists:
			var inst: Variant = ClassDB.instantiate(cname)
			_check(inst != null, "native.inst.%s" % cname)
			if inst is Node:
				(inst as Node).free()

	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok_c := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 7, DataRoot.schema_path(), {"world.size": "small"}))
	_check(ok_c, "native.chronicle.create_with", String(ch.call(&"get_error")))
	ch.call(&"advance_days", 10)
	var sh := String(ch.call(&"state_hash"))
	_check(sh.begins_with("0x") and sh.length() == 18, "native.chronicle.state_hash", sh)
	var vw: Object = ch.call(&"view")
	_check(vw != null and vw.get_class() == "ChronicleView", "native.chronicle.view")
	var setls: Array = ch.call(&"get_settlements")
	_check(setls.size() > 0, "native.chronicle.settlements_nonempty")
	if setls.size() > 0:
		var first_sid := int((setls[0] as Dictionary)["id"])
		var prices: Dictionary = vw.call(&"prices", first_sid)
		_check(prices.has("goods") and (prices["goods"] as Array).size() == 8, "native.chronicle_view.prices")
	_record("native_chronicle_hash", sh)


# ---- 2. Unified DataRoot ----
func _test_data_root() -> void:
	DataRoot.reset("")
	var d := DataRoot.dir()
	_check(DirAccess.dir_exists_absolute(d), "dataroot.dir_exists", d)
	_check(DataRoot.missing_error() == "", "dataroot.missing_error_empty", DataRoot.missing_error())
	_check(DataRoot.missing_error(["config/presets/old_empire.json", "biomes/"]) == "", "dataroot.extra_ok")

	var extra_err := DataRoot.missing_error(["nonexistent/nope_12345.json"])
	_check(extra_err != "" and extra_err.find("\n") == -1, "dataroot.extra_missing_1line", extra_err)

	# Preload backwards compatibility
	var preloaded := preload("res://core/data_root.gd")
	_check(preloaded.dir() == d, "dataroot.preload_compat")
	_check(CombatData.data_dir() == d, "dataroot.combat_data_compat")
	_check(MatterRegistry.data_root() == d, "dataroot.matter_registry_compat")
	var pdata := load("res://people/people_data.gd")
	var inn := load("res://scenes/inn/inn_evening.gd")
	_check(pdata != null and inn != null, "dataroot.people_and_inn_load")

	# Helpers
	_check(FileAccess.file_exists(DataRoot.schema_path()), "dataroot.schema_path")
	_check(FileAccess.file_exists(DataRoot.preset_path("old_empire")), "dataroot.preset_path")
	_check(FileAccess.file_exists(DataRoot.preset_path("old_empire.json")), "dataroot.preset_path_suffix")
	var ch_json: Variant = DataRoot.load_json("surfacing/channels.json")
	_check(ch_json is Dictionary and (ch_json as Dictionary).has("deeds"), "dataroot.load_json")
	_check(DataRoot.load_json("does/not/exist.json") == null, "dataroot.load_json_missing")

	# Override reset priority
	var fake := d.path_join("__nonexistent_step0_dir__")
	DataRoot.reset(fake)
	_check(DataRoot.dir() == fake.simplify_path(), "dataroot.override_dir")
	var merr := DataRoot.missing_error()
	_check(merr != "" and merr.find("\n") == -1 and merr.find(fake.simplify_path()) >= 0, "dataroot.override_missing_error", merr)
	DataRoot.reset("")
	_check(DataRoot.dir() == d, "dataroot.reset_restores")


# ---- 3. Unified RealmRng + $i64 Codec ----
func _test_realm_rng_and_i64() -> void:
	# Determinism & counter independence
	var a1 := RealmRng.draw_u64(12345, 99, RealmRng.STREAM_QST_BEAT, 7, 0)
	var a2 := RealmRng.draw_u64(12345, 99, RealmRng.STREAM_QST_BEAT, 7, 0)
	var b1 := RealmRng.draw_u64(12345, 99, RealmRng.STREAM_QST_BEAT, 7, 1)
	var c1 := RealmRng.draw_u64(12345, 99, RealmRng.STREAM_QST_TWIST, 7, 0)
	_check(a1 == a2, "rng.deterministic")
	_check(a1 != b1 and a1 != c1 and b1 != c1, "rng.counter_independence")
	_record("rng_u64_sample", RealmRng.to_hex64(a1))

	# draw_f01 bounds
	var f_ok := true
	for i in 500:
		var fv := RealmRng.draw_f01(42, i, RealmRng.STREAM_ECO_TRADE, 3, i)
		if not is_finite(fv) or fv < 0.0 or fv >= 1.0:
			f_ok = false
			break
	_check(f_ok, "rng.draw_f01_bounds")

	# Overflow-safe draw_int_range across full signed int64 extremes
	var ranges := [
		[RealmRng.INT64_MIN, RealmRng.INT64_MAX],
		[RealmRng.INT64_MIN, 0],
		[0, RealmRng.INT64_MAX],
		[RealmRng.INT64_MIN, RealmRng.INT64_MIN + 1],
		[RealmRng.INT64_MAX - 1, RealmRng.INT64_MAX],
		[-10, 10],
		[5, 5],
		[10, 3],
	]
	for pair: Array in ranges:
		var lo := int(pair[0])
		var hi := int(pair[1])
		var want_lo := lo
		var want_hi := lo if hi <= lo else hi
		for i in 32:
			var v := RealmRng.draw_int_range(777, 1, RealmRng.STREAM_TRV_ENCOUNTER, i, i, lo, hi)
			if v < want_lo or v > want_hi:
				_check(false, "rng.int_range", "lo=%d hi=%d got=%d" % [lo, hi, v])
				break
	_check(true, "rng.int_range_extremes")

	# Finite-safe draw_bell
	_check(RealmRng.draw_bell(1, 2, RealmRng.STREAM_CRF_VARIANCE, 3, NAN, 0) == 0.0, "rng.bell_nan")
	_check(RealmRng.draw_bell(1, 2, RealmRng.STREAM_CRF_VARIANCE, 3, INF, 0) == 0.0, "rng.bell_inf")
	_check(RealmRng.draw_bell(1, 2, RealmRng.STREAM_CRF_VARIANCE, 3, -INF, 0) == 0.0, "rng.bell_neginf")
	_check(RealmRng.draw_bell(1, 2, RealmRng.STREAM_CRF_VARIANCE, 3, 0.0, 0) == 0.0, "rng.bell_zero")
	_check(RealmRng.draw_bell(1, 2, RealmRng.STREAM_CRF_VARIANCE, 3, -2.5, 0) == 0.0, "rng.bell_neg")
	var bell_ok := true
	for i in 200:
		var bv := RealmRng.draw_bell(99, i, RealmRng.STREAM_CRF_VARIANCE, 1, 3.0, i)
		if not is_finite(bv) or bv < -6.0 or bv > 6.0:
			bell_ok = false
			break
	_check(bell_ok, "rng.bell_bounds")

	# pick_weighted
	_check(RealmRng.pick_weighted([], 1, 2, RealmRng.STREAM_CNT_LOOT, 0) == -1, "rng.pick_weighted_empty")
	_check(RealmRng.pick_weighted([0.0, -1.0, NAN, INF], 1, 2, RealmRng.STREAM_CNT_LOOT, 0) == 0, "rng.pick_weighted_bad")
	var idx_w := RealmRng.pick_weighted([0.0, 10.0, 0.0], 1, 2, RealmRng.STREAM_CNT_LOOT, 0)
	_check(idx_w == 1, "rng.pick_weighted_exact")

	# Unique SIM_CONTRACT §4.3 stream values
	var seen_stream_vals: Dictionary = {}
	var dup_streams := 0
	for k in RealmRng.CONTRACT_STREAMS.keys():
		var sv := int(RealmRng.CONTRACT_STREAMS[k])
		if sv <= 0 or seen_stream_vals.has(sv):
			dup_streams += 1
		seen_stream_vals[sv] = k
	_check(RealmRng.CONTRACT_STREAMS.size() >= 90 and dup_streams == 0, "rng.contract_streams_unique", "count=%d dups=%d" % [RealmRng.CONTRACT_STREAMS.size(), dup_streams])

	# Lossless $i64 JSON round-trip for int64 extremes & >2^53
	var big_pos := (1 << 53) + 17
	var big_neg := -((1 << 53) + 19)
	var eid := (1 << 56) | 0x12345
	var obj := {
		"z_min": RealmRng.INT64_MIN,
		"a_max": RealmRng.INT64_MAX,
		"big_pos": big_pos,
		"big_neg": big_neg,
		"entity_id": eid,
		"small_ok": 42,
		"zero": 0,
		"neg1": -1,
		"flt": 3.25,
		"flag": true,
		"nil": null,
		"nested": [{"k": RealmRng.INT64_MIN, "s": "hello \"world\"\nline2"}],
	}
	var cj := RealmRng.canonical_json(obj)
	_check(cj.find("\"$i64\":\"8000000000000000\"") >= 0, "rng.i64_encodes_int64_min", cj)
	_check(cj.find("\"$i64\":\"7fffffffffffffff\"") >= 0, "rng.i64_encodes_int64_max", cj)
	_check(cj.find("\"small_ok\":42") >= 0, "rng.i64_small_int_bare", cj)
	var dec := RealmRng.parse_json_safe(cj)
	_check(bool(dec["ok"]), "rng.parse_json_safe_ok", String(dec["error"]))
	if bool(dec["ok"]):
		var dv: Dictionary = dec["value"]
		_check(typeof(dv["z_min"]) == TYPE_INT and dv["z_min"] == RealmRng.INT64_MIN, "rng.rt_int64_min")
		_check(typeof(dv["a_max"]) == TYPE_INT and dv["a_max"] == RealmRng.INT64_MAX, "rng.rt_int64_max")
		_check(typeof(dv["big_pos"]) == TYPE_INT and dv["big_pos"] == big_pos, "rng.rt_big_pos")
		_check(typeof(dv["big_neg"]) == TYPE_INT and dv["big_neg"] == big_neg, "rng.rt_big_neg")
		_check(typeof(dv["entity_id"]) == TYPE_INT and dv["entity_id"] == eid, "rng.rt_entity_id")
		_check(typeof(dv["small_ok"]) == TYPE_INT and dv["small_ok"] == 42, "rng.rt_small_int")
		_check(typeof(dv["flt"]) == TYPE_FLOAT and absf(float(dv["flt"]) - 3.25) < 1e-9, "rng.rt_float")

	# Reject bare JSON int > 2^53-1 and NaN/Inf
	var bad_bare := RealmRng.parse_json_safe("{\"x\":9007199254740992}")
	_check(not bool(bad_bare["ok"]), "rng.reject_bare_int_gt_2p53")
	var bad_nan := RealmRng.canonical_json_checked({"x": NAN})
	_check(not bool(bad_nan["ok"]), "rng.reject_nan")
	var bad_inf := RealmRng.canonical_json_checked({"x": INF})
	_check(not bool(bad_inf["ok"]), "rng.reject_inf")

	# Sorted-key canonical JSON + deterministic SHA-256 hash_variant
	var d1 := {"b": 1, "a": 2, "c": {"y": 9, "x": 8}}
	var d2 := {"c": {"x": 8, "y": 9}, "a": 2, "b": 1}
	_check(RealmRng.canonical_json(d1) == RealmRng.canonical_json(d2), "rng.canonical_json_sorted")
	var h1 := RealmRng.hash_variant(d1)
	var h2 := RealmRng.hash_variant(d2)
	_check(h1.length() == 64 and h1 == h2, "rng.hash_variant_sha256", h1)
	_record("rng_hash_variant", h1)


# ---- 4. SaveGame RLMSAVE Envelope & Cross-Language Oracle ----
func _test_save_game_and_cross_oracle(scratch_dir: String) -> void:
	# IEEE CRC-32 standard test vector
	_check(SaveGame.crc32("123456789".to_utf8_buffer()) == 0xCBF43926, "save.crc32_ieee")

	# Build a rich Format-3 envelope touching every payload kind & int64 extremes
	var seed_u64 := (0x40FFEE12 << 32) | 0x34567890
	var tick_big := 9007199254741007
	var big_eid := (1 << 56) | 777
	var hdr := {
		"world_seed": seed_u64,
		"tick": tick_big,
		"theme_id": "fantasy",
		"registry_hash": 0x1234ABCD5678EF00,
		"game_build": "step0-test",
		"schema_version": 2,
		"knob_table": "economy.price_band=0.25\nworld.size=small\n",
		"journal_cursor": 0,
		"player_slot_count": 2,
		"state_hash": 0x23AB2AADA9FA6CD0,
		"save_serial": 1,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"ironman": 0,
		"label": "gd-to-py-oracle",
		"world_id": "step0-oracle",
	}
	var chunks := [
		SaveGame.make_chunk("KNOB", PackedByteArray([2, 0, 0, 0, 107, 110, 111, 98])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0, 1])),
		SaveGame.make_chunk("SCHD", PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])),
		SaveGame.make_chunk("JRNL", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_sectioned_chunk("BUBL", [
			SaveGame.tag_section("ACTR", {"actors": [{"id": big_eid, "hp": 41, "min_i": RealmRng.INT64_MIN}]}),
			SaveGame.tag_section("BLAM", {"gen": 3, "max_i": RealmRng.INT64_MAX}),
		]),
		SaveGame.make_sectioned_chunk("LDGR", [
			SaveGame.slot_section(0, {"next_item_seq": 3, "items": [{"id": big_eid}]}),
			SaveGame.slot_section(1, {"next_item_seq": 9, "items": []}),
		]),
		SaveGame.make_sectioned_chunk("PLYR", [
			SaveGame.slot_section(0, {"pinned": big_eid, "notes": ["slot 0"]}),
			SaveGame.slot_section(1, {"pinned": RealmRng.INT64_MIN, "notes": ["slot 1"]}),
		]),
		SaveGame.make_sectioned_chunk("QDIR", [
			SaveGame.slot_section(SaveGame.SHARED_SECTION, {"bindings": {"0x10": "clear_threat"}}),
			SaveGame.slot_section(0, {"subscribed": [RealmRng.INT64_MAX]}),
			SaveGame.slot_section(1, {"subscribed": [RealmRng.INT64_MIN]}),
		]),
		SaveGame.make_json_chunk("WARB", {"active": false, "seed": big_eid, "min": RealmRng.INT64_MIN, "max": RealmRng.INT64_MAX}),
	]
	var built := SaveGame.build_envelope(hdr, chunks)
	_check(bool(built["ok"]), "save.v3_build_ok", String(built["error"]))
	var gd_v3_path := scratch_dir.path_join("gd_to_py.rlmsav")
	var wr := SaveGame.atomic_write(gd_v3_path, built["bytes"])
	_check(bool(wr["ok"]), "save.v3_atomic_write", String(wr["error"]))

	# Read back in Godot
	var rd := SaveGame.validate_file(gd_v3_path)
	_check(bool(rd["ok"]), "save.v3_gd_read_ok", String(rd["error"]))
	if bool(rd["ok"]):
		var env: Dictionary = rd["envelope"]
		_check(int(env["header"]["world_seed"]) == seed_u64, "save.v3_hdr_seed")
		_check(int(env["header"]["tick"]) == tick_big, "save.v3_hdr_tick")
		var warb: Dictionary = env["chunks_by_tag"]["WARB"]["json"]
		_check(warb["seed"] == big_eid and warb["min"] == RealmRng.INT64_MIN and warb["max"] == RealmRng.INT64_MAX, "save.v3_warb_i64")
		var plyr_s1: Dictionary = env["chunks_by_tag"]["PLYR"]["decoded_sections"]["1"]
		_check(plyr_s1["pinned"] == RealmRng.INT64_MIN, "save.v3_plyr_slot1_i64")

	# Cross-oracle Direction A: Godot -> Python envelope.py validate!
	var repo_root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var env_py := repo_root.path_join("tools/save_audit/envelope.py")
	var py_out: Array = []
	var py_rc := OS.execute("python", [env_py, "validate", gd_v3_path], py_out, true)
	_check(py_rc == 0, "save.oracle_gd_to_py_validate", "\n".join(py_out))

	# Cross-oracle Direction B: Python envelope.py sample -> Godot SaveGame!
	var py_sample_path := scratch_dir.path_join("py_to_gd.rlmsav")
	var py_out2: Array = []
	var py_rc2 := OS.execute("python", [env_py, "sample", py_sample_path, "--slots", "2"], py_out2, true)
	_check(py_rc2 == 0, "save.oracle_py_sample_write", "\n".join(py_out2))
	var gd_load_py := SaveGame.validate_file(py_sample_path)
	_check(bool(gd_load_py["ok"]), "save.oracle_py_to_gd_validate", String(gd_load_py["error"]))
	if bool(gd_load_py["ok"]):
		var env2: Dictionary = gd_load_py["envelope"]
		var want_big := (1 << 63) - 25
		_check(int(env2["header"]["tick"]) == 9007199254741007, "save.oracle_py_tick")
		_check(int(env2["header"]["player_slot_count"]) == 2, "save.oracle_py_slots")
		var py_warb: Dictionary = env2["chunks_by_tag"]["WARB"]["json"]
		_check(int(py_warb["seed"]) == want_big, "save.oracle_py_warb_i64")
		var py_actr: Dictionary = env2["chunks_by_tag"]["BUBL"]["decoded_sections"]["ACTR"]
		_check(int((py_actr["actors"] as Array)[0]["id"]) == want_big, "save.oracle_py_bubl_actr_i64")
		var py_qdir_s0: Dictionary = env2["chunks_by_tag"]["QDIR"]["decoded_sections"]["0"]
		_check(int((py_qdir_s0["subscribed"] as Array)[0]) == want_big, "save.oracle_py_qdir_i64")

	# Unknown OPTIONAL skipped vs unknown CONTRACT/REQUIRED refused
	var chunks_with_opt := chunks.duplicate()
	chunks_with_opt.append(SaveGame.make_chunk("FUTR", PackedByteArray([1, 2, 3, 4]), 1, SaveGame.F_OPTIONAL))
	var built_opt := SaveGame.build_envelope(hdr, chunks_with_opt)
	var rd_opt := SaveGame.read_envelope(built_opt["bytes"])
	_check(bool(rd_opt["ok"]) and ("FUTR" in (rd_opt["envelope"]["skipped"] as Array)), "save.skip_unknown_optional")

	var chunks_with_req := chunks.duplicate()
	chunks_with_req.append(SaveGame.make_chunk("BAD!", PackedByteArray([9, 8, 7]), 1, SaveGame.F_CONTRACT))
	var built_req := SaveGame.build_envelope(hdr, chunks_with_req)
	var rd_req := SaveGame.read_envelope(built_req["bytes"])
	_check(not bool(rd_req["ok"]) and String(rd_req["code"]) == "chunk_unknown_contract", "save.refuse_unknown_contract", String(rd_req["code"]))

	# Negative controls: trailing bytes, header CRC corruption, chunk CRC corruption, missing END_, major mismatch
	var with_trailing: PackedByteArray = (built["bytes"] as PackedByteArray).duplicate()
	with_trailing.append(0xAA)
	var rd_tr := SaveGame.read_envelope(with_trailing)
	_check(not bool(rd_tr["ok"]) and String(rd_tr["code"]) == "trailing", "save.reject_trailing", String(rd_tr["code"]))

	var bad_hcrc: PackedByteArray = (built["bytes"] as PackedByteArray).duplicate()
	bad_hcrc[25] = bad_hcrc[25] ^ 0xFF
	var rd_hc := SaveGame.read_envelope(bad_hcrc)
	_check(not bool(rd_hc["ok"]) and String(rd_hc["code"]) == "header_crc", "save.reject_header_crc", String(rd_hc["code"]))

	var bad_ccrc: PackedByteArray = (built["bytes"] as PackedByteArray).duplicate()
	bad_ccrc[bad_ccrc.size() - 40] = bad_ccrc[bad_ccrc.size() - 40] ^ 0xFF
	var rd_cc := SaveGame.read_envelope(bad_ccrc)
	_check(not bool(rd_cc["ok"]) and (String(rd_cc["code"]) == "chunk_crc" or String(rd_cc["code"]) == "end_mismatch"), "save.reject_chunk_crc", String(rd_cc["code"]))

	var no_end := SaveGame.build_envelope(hdr, chunks, 3, 0, 4, false)
	var rd_ne := SaveGame.read_envelope(no_end["bytes"])
	_check(not bool(rd_ne["ok"]) and String(rd_ne["code"]) == "missing_end", "save.reject_missing_end", String(rd_ne["code"]))

	var bad_maj := SaveGame.build_envelope(hdr, chunks, 3, 9, 4, true)
	var rd_maj := SaveGame.read_envelope(bad_maj["bytes"])
	_check(not bool(rd_maj["ok"]) and String(rd_maj["code"]) == "contract_major", "save.reject_contract_major")

	# Keep-last-good .bak recovery
	var rec_path := scratch_dir.path_join("recovery_test.rlmsav")
	var hdr_s1 := hdr.duplicate()
	hdr_s1["save_serial"] = 10
	hdr_s1["label"] = "good-v1"
	var b1 := SaveGame.build_envelope(hdr_s1, chunks)
	_check(bool(SaveGame.atomic_write(rec_path, b1["bytes"])["ok"]), "save.bak_write_v1")
	var hdr_s2 := hdr.duplicate()
	hdr_s2["save_serial"] = 11
	hdr_s2["label"] = "good-v2"
	var b2 := SaveGame.build_envelope(hdr_s2, chunks)
	_check(bool(SaveGame.atomic_write(rec_path, b2["bytes"])["ok"]), "save.bak_write_v2")
	# Corrupt primary file
	var cf := FileAccess.open(rec_path, FileAccess.WRITE)
	cf.store_buffer(PackedByteArray([0x52, 0x4C, 0x4D, 0x53, 0x00, 0x00]))
	cf.close()
	var rec := SaveGame.load_file_with_recovery(rec_path)
	_check(bool(rec["ok"]) and bool(rec["recovered_from_backup"]), "save.bak_recovery_ok", String(rec["error"]))
	if bool(rec["ok"]):
		_check(String(rec["envelope"]["header"]["label"]) == "good-v1", "save.bak_recovery_label")

	# 3 rotating autosaves + quicksave + manual + ironman mode
	var slot_dir := scratch_dir.path_join("world_slots")
	var auto_paths: Array[String] = []
	for i in 5:
		var ah := hdr.duplicate()
		ah.erase("save_serial")
		ah["label"] = "auto-%d" % i
		var aw := SaveGame.write_autosave(slot_dir, ah, chunks, 3, false)
		_check(bool(aw["ok"]), "save.autosave_%d" % i, String(aw["error"]))
		auto_paths.append(String(aw["path"]).get_file())
	_check(auto_paths == ["auto.0.rlmsav", "auto.1.rlmsav", "auto.2.rlmsav", "auto.0.rlmsav", "auto.1.rlmsav"], "save.autosave_rotation_3", str(auto_paths))

	var hdr_no_serial := hdr.duplicate()
	hdr_no_serial.erase("save_serial")
	var qs := SaveGame.write_quicksave(slot_dir, hdr_no_serial, chunks, false)
	_check(bool(qs["ok"]) and String(qs["path"]).ends_with("quick.rlmsav"), "save.quicksave")
	var ms := SaveGame.write_manual(slot_dir, 1, hdr_no_serial, chunks, false)
	_check(bool(ms["ok"]) and String(ms["path"]).ends_with("manual.1.rlmsav"), "save.manual")
	var pick := SaveGame.pick_last_good(slot_dir)
	_check(bool(pick["ok"]) and String(pick["path"]).ends_with("manual.1.rlmsav"), "save.pick_last_good", String(pick.get("path", "")))
	# Corrupt newest save (manual.1.rlmsav) -> pick_last_good falls back to quick.rlmsav and flags newer_rejected
	var mcf := FileAccess.open(slot_dir.path_join("manual.1.rlmsav"), FileAccess.WRITE)
	mcf.store_buffer(PackedByteArray([0x52, 0x4C, 0x4D]))
	mcf.close()
	var pick2 := SaveGame.pick_last_good(slot_dir)
	_check(bool(pick2["ok"]) and String(pick2["path"]).ends_with("quick.rlmsav") and (pick2["rejected"] as Array).size() == 1, "save.pick_last_good_fallback", String(pick2.get("path", "")))

	# Ironman mode
	var iron_dir := scratch_dir.path_join("ironman_world")
	_check(not bool(SaveGame.write_quicksave(iron_dir, hdr, chunks, true)["ok"]), "save.ironman_refuses_quick")
	_check(not bool(SaveGame.write_manual(iron_dir, 1, hdr, chunks, true)["ok"]), "save.ironman_refuses_manual")
	var ih1 := hdr.duplicate()
	ih1.erase("save_serial")
	ih1["label"] = "iron-1"
	var iw1 := SaveGame.write_autosave(iron_dir, ih1, chunks, 3, true)
	var ih2 := hdr.duplicate()
	ih2.erase("save_serial")
	ih2["label"] = "iron-2"
	var iw2 := SaveGame.write_autosave(iron_dir, ih2, chunks, 3, true)
	_check(bool(iw1["ok"]) and bool(iw2["ok"]) and String(iw2["path"]).ends_with("ironman.rlmsav"), "save.ironman_writes")
	# Corrupt ironman.rlmsav -> recover from ironman.prev.rlmsav
	var icf := FileAccess.open(iron_dir.path_join("ironman.rlmsav"), FileAccess.WRITE)
	icf.store_buffer(PackedByteArray([1, 2, 3]))
	icf.close()
	var irec := SaveGame.load_file_with_recovery(iron_dir.path_join("ironman.rlmsav"), iron_dir.path_join("ironman.prev.rlmsav"))
	_check(bool(irec["ok"]) and bool(irec["recovered_from_backup"]) and String(irec["envelope"]["header"]["label"]) == "iron-1", "save.ironman_prev_recovery")

	# Format-2 Chronicle bridge + envelope.py validation
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	_check(bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 11, DataRoot.schema_path(), {"world.size": "small"})), "save.bridge_chron_create")
	var setls: Array = ch.call(&"get_settlements")
	var sid0 := int((setls[0] as Dictionary)["id"])
	ch.call(&"player_join", 0, sid0, 0)
	ch.call(&"player_join", 1, sid0, 0)
	ch.call(&"advance_days", 2)
	var hash_before := String(ch.call(&"state_hash"))
	var bridge_path := scratch_dir.path_join("chron_bridge_v2.rlmsav")
	var bridge_game_chunks := [
		SaveGame.make_sectioned_chunk("PLYR", [
			SaveGame.slot_section(0, {"marker": big_eid}),
			SaveGame.slot_section(1, {"marker": RealmRng.INT64_MIN}),
		]),
		SaveGame.make_json_chunk("WARB", {"bridge": true, "big": RealmRng.INT64_MAX}),
	]
	var bw := SaveGame.save_chronicle_bridge(bridge_path, ch, bridge_game_chunks)
	_check(bool(bw["ok"]), "save.bridge_v2_write", String(bw["error"]))
	var py_br_out: Array = []
	var py_br_rc := OS.execute("python", [env_py, "validate", bridge_path], py_br_out, true)
	_check(py_br_rc == 0, "save.bridge_v2_envelope_py_validate", "\n".join(py_br_out))

	var ch_reload: Object = ClassDB.instantiate(&"Chronicle")
	ch_reload.call(&"set_threads", 2)
	var br_load := SaveGame.load_chronicle_envelope(bridge_path, ch_reload, DataRoot.schema_path())
	_check(bool(br_load["ok"]), "save.bridge_v2_load", String(br_load["error"]))
	_check(String(ch_reload.call(&"state_hash")) == hash_before, "save.bridge_v2_hash_match")
	if bool(br_load["ok"]):
		_check(int(br_load["envelope"]["chunks_by_tag"]["WARB"]["json"]["big"]) == RealmRng.INT64_MAX, "save.bridge_v2_game_chunk_preserved")


# ---- 5. NoticeFeed over all 209 real channels.json entries ----
func _test_notice_feed() -> void:
	var feed := NoticeFeed.new(true)
	_check(feed.entry_count() == 209, "notice.total_209", "got=%d" % feed.entry_count())
	_check(feed.deed_entry_count() == 40, "notice.deeds_40", "got=%d" % feed.deed_entry_count())
	_check(feed.situation_entry_count() == 70, "notice.situations_70", "got=%d" % feed.situation_entry_count())
	_check(feed.event_entry_count() == 99, "notice.events_99", "got=%d" % feed.event_entry_count())

	# Sweep all 209 real entries cleanly (verifying every urgency class routes without error)
	var sweep_feed := NoticeFeed.new(true)
	sweep_feed.register_slot(0)
	var counts := {"now": 0, "next_visit": 0, "background": 0}
	var sweep_idx := 0
	for e: Dictionary in sweep_feed.all_entries():
		var urg := String(e["urgency"])
		counts[urg] = int(counts.get(urg, 0)) + 1
		var block := String(e["block"])
		var ctx := {
			"event_id": (1 << 56) | (sweep_idx + 1),
			"settlement_id": (1 << 56) | 10,
			"tick": 100 + sweep_idx,
			"now_ms": sweep_idx * 5000,
			"toast_when_override": true,
			"importance": 0.6,
		}
		var res: Dictionary
		if block == "deeds":
			res = sweep_feed.push_deed(0, String(e["key"]), ctx)
		elif block == "world_events":
			res = sweep_feed.push_event(0, String(e["key"]), ctx)
		else:
			res = sweep_feed.push_situation(0, String(e["situation_kind"]), String(e["stage"]), ctx)
		_check(bool(res["ok"]), "notice.sweep.%s" % String(e["key"]), String(res.get("error", "")))
		sweep_idx += 1
	_check(counts["now"] == 58 and counts["next_visit"] == 67 and counts["background"] == 84, "notice.urgency_counts", str(counts))

	# Detailed behavioural tests on a clean 2-player feed
	feed.register_slot(0)
	feed.register_slot(1)
	var setl_a := (1 << 56) | 101
	var setl_b := (1 << 56) | 202

	# 1. `now` with toast_when true -> fires toast, merges 3 repeats into 1 toast with count == 3
	var r1 := feed.push_deed(0, "Arson", {"event_id": (1 << 56) | 1, "settlement_id": setl_a, "tick": 10, "now_ms": 1000, "witnessed": true, "text": "Fire in Ashford"})
	var r2 := feed.push_deed(0, "Arson", {"event_id": (1 << 56) | 2, "settlement_id": setl_a, "tick": 11, "now_ms": 2000, "witnessed": true, "text": "Fire in Ashford"})
	var r3 := feed.push_deed(0, "Arson", {"event_id": (1 << 56) | 3, "settlement_id": setl_a, "tick": 12, "now_ms": 3000, "witnessed": true, "text": "Fire in Ashford"})
	_check(String(r1["routed"]) == "now" and String(r2["routed"]) == "now_merged" and String(r3["routed"]) == "now_merged", "notice.toast_merge")
	var t0 := feed.get_toasts(0)
	_check(t0.size() == 1 and int(t0[0]["count"]) == 3 and (t0[0]["event_ids"] as Array).size() == 3, "notice.toast_merged_count")
	_check(feed.get_toasts(1).is_empty(), "notice.slot1_isolated_toasts")

	# 2. Rate limiting: distinct toast within toast_min_interval_ms is deferred, then flushed later
	var rl := feed.push_deed(0, "Kill", {"event_id": (1 << 56) | 4, "settlement_id": setl_a, "tick": 13, "now_ms": 2500, "witnessed": true})
	_check(String(rl["routed"]) == "now_rate_limited" and feed.get_pending_toasts(0).size() == 1, "notice.toast_rate_limited")
	var flushed := feed.flush_pending_toasts(0, 6000)
	_check(flushed.size() == 1 and feed.get_toasts(0).size() == 2, "notice.toast_flushed")

	# 3. `now` with toast_when false -> falls through to next_visit
	var ft := feed.push_deed(0, "Theft", {"event_id": (1 << 56) | 5, "settlement_id": setl_b, "tick": 14, "witnessed": false, "traced_to_player": false, "importance": 0.85, "player_caused": true})
	_check(String(ft["routed"]) == "next_visit", "notice.now_fallthrough_next_visit")

	# 4. `background` -> adds nothing
	var j_before := feed.get_journal(0).size()
	var bg := feed.push_deed(0, "Trade", {"event_id": (1 << 56) | 6, "settlement_id": setl_b, "tick": 15})
	_check(String(bg["routed"]) == "background" and feed.get_journal(0).size() == j_before, "notice.background_silent")

	# 5. `next_visit` ranking: max 5 items, importance descending, player-caused LAST
	feed.push_event(0, "Famine", {"event_id": (1 << 56) | 10, "settlement_id": setl_b, "tick": 20, "importance": 0.90, "player_caused": false})
	feed.push_event(0, "CaravanLost", {"event_id": (1 << 56) | 11, "settlement_id": setl_b, "tick": 21, "importance": 0.40, "player_caused": false})
	feed.push_event(0, "Succession", {"event_id": (1 << 56) | 12, "settlement_id": setl_b, "tick": 22, "importance": 0.70, "player_caused": false})
	feed.push_event(0, "Peace", {"event_id": (1 << 56) | 13, "settlement_id": setl_b, "tick": 23, "importance": 0.60, "player_caused": false})
	feed.push_event(0, "Rebuilt", {"event_id": (1 << 56) | 14, "settlement_id": setl_b, "tick": 24, "importance": 0.50, "player_caused": false})
	feed.push_deed(0, "Arson", {"event_id": (1 << 56) | 15, "settlement_id": setl_b, "tick": 25, "importance": 0.95, "player_caused": true, "witnessed": false, "traced_to_player": false})
	# Queue has 7 items total (top 5 by importance: 0.95p, 0.90w, 0.85p, 0.70w, 0.60w -> sorted non-player first, player LAST!)
	var digest := feed.pop_arrival_digest(0, setl_b, 5)
	_check(digest.size() == 5, "notice.digest_cap_5", "got=%d" % digest.size())
	if digest.size() == 5:
		_check(not bool(digest[0]["player_caused"]) and absf(float(digest[0]["importance"]) - 0.90) < 1e-6, "notice.digest_rank_0")
		_check(not bool(digest[1]["player_caused"]) and absf(float(digest[1]["importance"]) - 0.70) < 1e-6, "notice.digest_rank_1")
		_check(not bool(digest[2]["player_caused"]) and absf(float(digest[2]["importance"]) - 0.60) < 1e-6, "notice.digest_rank_2")
		_check(bool(digest[3]["player_caused"]) and absf(float(digest[3]["importance"]) - 0.95) < 1e-6, "notice.digest_player_last_1")
		_check(bool(digest[4]["player_caused"]) and absf(float(digest[4]["importance"]) - 0.85) < 1e-6, "notice.digest_player_last_2")
	_check(feed.pending_arrival_count(0, setl_b) == 0, "notice.digest_cleared")

	# Journal captured both toasts (2) + arrival digest (5) = 7 items, each linked to an event_id
	var j0 := feed.get_journal(0)
	_check(j0.size() == 7, "notice.journal_count_7", "got=%d" % j0.size())
	var all_linked := true
	for rec: Dictionary in j0:
		if int(rec.get("event_id", 0)) == 0:
			all_linked = false
	_check(all_linked, "notice.journal_linked_event_id")

	# Round-trip to_dict / from_dict through RealmRng $i64 JSON
	var saved_s0 := feed.to_dict(0)
	var rt_json := RealmRng.canonical_json(saved_s0)
	var rt_dec := RealmRng.parse_json_safe(rt_json)
	_check(bool(rt_dec["ok"]), "notice.json_roundtrip")
	var feed2 := NoticeFeed.new(true)
	var fres := feed2.from_dict(0, rt_dec["value"])
	_check(bool(fres["ok"]), "notice.from_dict_ok")
	_check(RealmRng.hash_variant(feed.to_dict(0)) == RealmRng.hash_variant(feed2.to_dict(0)), "notice.persist_hash_identical")
	_record("notice_feed_hash", RealmRng.hash_variant(feed2.to_dict(0)))


# ---- 6. GameSession + Config Override Validation + 2-Player Save/Load ----
func _test_game_session(scratch_dir: String) -> void:
	var sess := GameSession.new(2026, "step0-world")

	# Config override validation: positive controls
	var ok_cfg := sess.validate_config_overrides({
		"world.size": "small",
		"time.days_per_season": 90,
		"history.snapshot_interval_years": 20,
		"economy.price_band": 4.0,
		"combat.permadeath": true,
	})
	_check(bool(ok_cfg["ok"]), "session.cfg_valid", str(ok_cfg["errors"]))

	# Config override validation: negative controls
	_check(not bool(sess.validate_config_overrides({"time.days_per_season": 47})["ok"]), "session.cfg_reject_days_not_divisor_360")
	_check(not bool(sess.validate_config_overrides({"time.days_per_season": 20})["ok"]), "session.cfg_reject_days_below_range")
	_check(not bool(sess.validate_config_overrides({"history.snapshot_interval_years": 15})["ok"]), "session.cfg_reject_not_multiple_10")
	_check(not bool(sess.validate_config_overrides({"economy.price_band": 99.0})["ok"]), "session.cfg_reject_float_range")
	_check(not bool(sess.validate_config_overrides({"economy.price_band": NAN})["ok"]), "session.cfg_reject_nan")
	_check(not bool(sess.validate_config_overrides({"world.size": "huge_bogus"})["ok"]), "session.cfg_reject_bad_enum")
	_check(not bool(sess.validate_config_overrides({"combat.permadeath": "yes"})["ok"]), "session.cfg_reject_bad_bool_type")
	_check(not bool(sess.validate_config_overrides({"does.not.exist": 1})["ok"]), "session.cfg_reject_unknown_knob")

	# Create live Chronicle world
	sess.chronicle.call(&"set_threads", 2)
	var cw := sess.create_world(1337, "old_empire", {"world.size": "small", "time.days_per_season": 90})
	_check(bool(cw["ok"]), "session.create_world", String(cw["error"]))

	# Register subsystem + join 2 players
	var mock_sub := _MockMixedSubsystem.new()
	sess.register_subsystem("qdir_mock", mock_sub)
	var setls: Array = sess.chronicle.call(&"get_settlements")
	var sid := int((setls[0] as Dictionary)["id"])
	var s0 := sess.join_slot((1 << 56) | 1, sid, 0)
	var s1 := sess.join_slot((1 << 56) | 2, sid, 1)
	_check(s0 == 0 and s1 == 1, "session.join_two_slots")
	_check(mock_sub.joined == [0, 1], "session.subsystem_join_fanout")
	mock_sub.shared_counter = 42

	# Advance Chronicle so journaled player_join applies to PSLT
	sess.chronicle.call(&"advance_days", 2)
	var cplayers: Array = sess.chronicle.call(&"players")
	_check(cplayers.size() == 2, "session.chronicle_pslt_two_players")

	# Two-player CommandBus isolation
	var cmd_counts := {"p0": 0, "p1": 0}
	sess.bus.register_actor(sess.slots.person_of(0), func(_cmd: GameCommand) -> void: cmd_counts["p0"] = int(cmd_counts["p0"]) + 1)
	sess.bus.register_actor(sess.slots.person_of(1), func(_cmd: GameCommand) -> void: cmd_counts["p1"] = int(cmd_counts["p1"]) + 1)
	_check(sess.bus.submit(GameCommand.make(sess.slots.person_of(0), &"jump", {}, 0, 1)) == "", "session.bus_p0_cmd")
	_check(sess.bus.submit(GameCommand.make(sess.slots.person_of(1), &"jump", {}, 1, 1)) == "", "session.bus_p1_cmd")
	_check(sess.bus.submit(GameCommand.make(sess.slots.person_of(1), &"jump", {}, 0, 2)) != "", "session.bus_reject_cross_slot")
	sess.bus.flush()
	_check(int(cmd_counts["p0"]) == 1 and int(cmd_counts["p1"]) == 1, "session.bus_2p_isolated")

	# Per-slot NoticeFeed events
	sess.notice_feed.push_deed(0, "Arson", {"event_id": (1 << 56) | 501, "settlement_id": sid, "tick": 50, "now_ms": 1000, "witnessed": true})
	sess.notice_feed.push_event(1, "Famine", {"event_id": (1 << 56) | 502, "settlement_id": sid, "tick": 51, "importance": 0.9})

	# Save Format-3 TLV via GameSession -> validate with envelope.py -> reload into fresh GameSession
	var sess_path := scratch_dir.path_join("session_v3.rlmsav")
	var hash_before := String(sess.chronicle.call(&"state_hash"))
	var sv := sess.save_to_file(sess_path, {"format": 3, "label": "session-2p", "save_serial": 1})
	_check(bool(sv["ok"]), "session.save_v3_ok", String(sv["error"]))

	var repo_root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var env_py := repo_root.path_join("tools/save_audit/envelope.py")
	var py_out: Array = []
	var py_rc := OS.execute("python", [env_py, "validate", sess_path], py_out, true)
	_check(py_rc == 0, "session.save_v3_envelope_py_ok", "\n".join(py_out))

	var sess2 := GameSession.new(0, "")
	sess2.chronicle.call(&"set_threads", 2)
	var mock_sub2 := _MockMixedSubsystem.new()
	sess2.register_subsystem("qdir_mock", mock_sub2)
	var ld := sess2.load_from_file(sess_path)
	_check(bool(ld["ok"]), "session.load_v3_ok", String(ld["error"]))
	_check(String(sess2.chronicle.call(&"state_hash")) == hash_before, "session.reload_chronicle_hash_match")
	_check(sess2.world_seed == sess.world_seed, "session.reload_seed_match")
	_check(sess2.notice_feed.get_journal(0).size() == 1 and sess2.notice_feed.pending_arrival_count(1, sid) == 1, "session.reload_notice_feed_2p")
	_check(mock_sub2.shared_counter == 42 and int(mock_sub2.per_slot[1]["score"]) == ((1 << 56) | 8), "session.reload_subsystem_2p")

	# Leave slot fan-out
	sess2.leave_slot(1, 2)
	_check(not sess2.slots.is_active(1) and mock_sub2.left == [1], "session.leave_slot_fanout")
	_record("session_chronicle_hash", hash_before)


# ---- 7. VoxelPalette & Masonry Consolidation ----
func _test_voxel_palette_and_masonry() -> void:
	# Exact M2 palette preservation (entry count & group count unchanged!)
	var expected := {
		&"overworld": [196, 62],
		&"town": [255, 81],
		&"dungeon": [244, 78],
		&"matter": [215, 73],
		&"people": [120, 39],
		&"critters": [122, 45],
	}
	for kit: StringName in expected:
		var p := VoxelPalette.new(kit)
		var want: Array = expected[kit]
		_check(p._entries.size() == int(want[0]) and p.groups.size() == int(want[1]), "palette.m2_preserved.%s" % kit,
			"got=(%d,%d) want=(%d,%d)" % [p._entries.size(), p.groups.size(), want[0], want[1]])

	# Cottage kit
	var pc := VoxelPalette.new(&"cottage")
	_check(pc._entries.size() <= 256 and pc.groups.has(&"soot") and pc.groups.has(&"drystone") and pc.groups.has(&"rubble"), "palette.cottage_kit")

	# register_group & clone_with_same_ids
	var pd := VoxelPalette.new(&"dungeon")
	var dcobble_before: Array = (pd.groups[&"dcobble"] as Array).duplicate()
	var col_before := pd.color_of(int(dcobble_before[0]))
	var cloned := pd.clone_with_same_ids()
	cloned.apply_biome_tint(&"lakeland")
	var col_lakeland := cloned.color_of(int(cloned.groups[&"dcobble"][0]))
	_check(cloned.groups[&"dcobble"] == dcobble_before, "palette.tint_preserves_ids")
	_check(col_lakeland != col_before, "palette.tint_lakeland_changes_color")
	_check(pd.color_of(int(dcobble_before[0])) == col_before, "palette.clone_isolated")
	var added := cloned.register_group(&"custom_gore_test", ["#6a1414", "#4a0e0e"], 0.0, false, VoxelPalette.Surface.SEEP)
	_check(added.size() == 2 and cloned.surface_of(added[0]) == VoxelPalette.Surface.SEEP, "palette.register_group")

	# Masonry patterns (existing + new rubble)
	var pt := VoxelPalette.new(&"town")
	_check(Masonry.ashlar(pt, 2, 1, 3) > 0, "masonry.ashlar")
	_check(Masonry.brick(pt, 2, 1, 3) > 0, "masonry.brick")
	_check(Masonry.flint(pt, 2, 1, 3) > 0, "masonry.flint")
	_check(Masonry.voussoir(pt, 0.5, 1.0) > 0, "masonry.voussoir")
	_check(Masonry.rubble(pd, 5, 4, 7) > 0, "masonry.rubble")


# ---- 8. Static Zero-Singleton, Zero-Raw-RNG, Zero-var_to_bytes Scan over game/core/** ----
func _test_static_core_hygiene() -> void:
	var singleton_patterns := [
		r'static var (the_)?player ',
		r'static var (local_)?(player|controller)s?\s*[:=]',
		r'static var player_\w+',
		r'/root/(Player|player)',
		r'get_node(_or_null)?\("(%|\.\./)*Player"\)',
		r'get_first_node_in_group\(&?"player"\)',
		r'add_to_group\(&?"player"\)',
		r'Engine\.(register|get)_singleton\(&?"Player',
		r' (is_local_player|local_player) ',
	]
	var raw_rng_rx := RegEx.new()
	raw_rng_rx.compile(r'\b(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator)\b')
	var vtb_rx := RegEx.new()
	vtb_rx.compile(r'\b(var_to_bytes|store_var)\s*\(')

	var sing_rxs: Array[RegEx] = []
	for p: String in singleton_patterns:
		var r := RegEx.new()
		r.compile(p)
		sing_rxs.append(r)

	var core_files := _list_gd_files("res://core")
	_check(core_files.size() >= 10, "hygiene.core_files_found", "count=%d" % core_files.size())
	var bad_hits := 0
	for f: String in core_files:
		if f.find("/tests/") >= 0:
			continue
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			var line := lines[i]
			if line.strip_edges().begins_with("#"):
				continue
			for r: RegEx in sing_rxs:
				if r.search(line):
					printerr("HYGIENE SINGLETON %s:%d: %s" % [f, i + 1, line.strip_edges()])
					bad_hits += 1
			if raw_rng_rx.search(line):
				printerr("HYGIENE RAW_RNG %s:%d: %s" % [f, i + 1, line.strip_edges()])
				bad_hits += 1
			# Check zero var_to_bytes in all new Step 0 files under res://core/
			if not f.ends_with("/game_command.gd") and vtb_rx.search(line):
				printerr("HYGIENE VAR_TO_BYTES %s:%d: %s" % [f, i + 1, line.strip_edges()])
				bad_hits += 1
	_check(bad_hits == 0, "hygiene.core_zero_violations", "hits=%d" % bad_hits)


func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for fn: String in d.get_files():
		if fn.ends_with(".gd"):
			out.append(dir_path.path_join(fn))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	return out
