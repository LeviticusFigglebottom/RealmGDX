extends SceneTree
const ShippedCache := preload("res://core/shipped_cache.gd")
## Track 5D (M13): Modding SDK Pack Scaffold & Live ValleySession Round-Trip Verification.
##
## Proves a starter pack matching `tools/mod_lint/scaffold_pack.py --kind all`:
##   SDK01  Loads cleanly via DataPacks with 0 errors and non-empty content_key/fingerprint.
##   SDK02  Applies all 4 scaffold registry layers (ai/wildlife override, biomes/temperate_meadow
##          override, themes/fantasy/combat/wounds override, and custom ai/<id>_notes.json file).
##   SDK03  Shifts ShippedCache.data_key() so modded runs never collide with vanilla shipped caches.
##   SDK04  Boots a live ValleySession cleanly with the modded data active (0 errors, valid Chronicle).
##   SDK05  Restores 100% byte-identical core data & vanilla ShippedCache.data_key() when disabled.
##   SDK06  Zero orphan nodes and clean teardown.
##
## Run: godot --headless --path game --script res://core/tests/test_m13_sdk_scaffold_roundtrip.gd

var _passed := 0
var _failed := 0
var _tmp := ""


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("ok   " + label + ((" -- " + detail) if detail != "" else ""))
	else:
		_failed += 1
		printerr("FAIL " + label + ((" -- " + detail) if detail != "" else ""))


func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _write_json(path: String, obj: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(obj, "  ") + "\n")
	f.close()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_tmp = ProjectSettings.globalize_path("user://m13_sdk_scaffold_roundtrip").simplify_path()
	_rm_tree(_tmp)
	DirAccess.make_dir_recursive_absolute(_tmp)

	DataRoot.reset()
	DataPacks.reset()
	ShippedCache.reset_data_key()
	DataPacks.configure({"no_mods": true, "theme": "fantasy"})

	var base_wild_sig := JSON.stringify(DataRoot.load_json("ai/wildlife.json")).sha256_text()
	var base_biome_sig := JSON.stringify(DataRoot.load_json("biomes/temperate_meadow.json")).sha256_text()
	var base_cache_key := ShippedCache.data_key()

	# Build a starter pack matching `tools/mod_lint/scaffold_pack.py --kind all --enable`.
	var pid := "sdk_roundtrip_pack"
	var pdir := _tmp.path_join(pid)
	_write_json(pdir.path_join("pack.json"), {
		"format": "realm-pack/1",
		"id": pid,
		"name": "SDK Roundtrip Pack",
		"version": "1.0.0",
		"priority": 140,
		"description": "Starter pack round-trip test.",
		"authors": ["RealmGDX"],
		"themes": ["fantasy"],
	})
	_write_json(pdir.path_join("data/ai/wildlife.json"), {
		"wary_at_flee_mult": 1.6,
		"animals": [
			{"id": "deer", "spook_dist": 15},
		],
	})
	_write_json(pdir.path_join("data/biomes/temperate_meadow.json"), {
		"id": "temperate_meadow",
		"tagline": "Meadow pastures tuned by sdk_roundtrip_pack.",
		"default_weight": 3.2,
	})
	_write_json(pdir.path_join("data/themes/fantasy/combat/wounds.json"), {
		"wounds": {
			"wound.face_scar": {"name": "weathered cheek scar"},
		},
	})
	_write_json(pdir.path_join("data/ai/%s_notes.json" % pid), {
		"schema": "%s-notes/1" % pid,
		"pack_id": pid,
		"notes": ["Starter custom data file owned by this pack."],
	})
	_write_json(_tmp.path_join("enabled.json"), {
		"format": "realm-pack-enabled/1",
		"enabled": [pid],
	})

	DataPacks.configure({"mods_dir": _tmp, "theme": "fantasy"})
	var rep: Dictionary = DataPacks.report()
	var err_cnt := int(rep.get("errors", 0))
	var loaded_ids: Array = []
	for layer_v: Variant in rep.get("layers", []):
		if layer_v is Dictionary and String((layer_v as Dictionary).get("kind", "")) == "pack":
			loaded_ids.append(String((layer_v as Dictionary).get("id", "")))
	_ok(loaded_ids == ["pack:" + pid] and err_cnt == 0 and DataPacks.content_key() != "" and DataPacks.fingerprint() != "",
		"SDK01 scaffold pack loads cleanly via DataPacks",
		"loaded=%s errs=%d" % [str(loaded_ids), err_cnt])

	var wild: Dictionary = DataRoot.load_json("ai/wildlife.json")
	var deer_spook := -1
	for a_v: Variant in wild.get("animals", []):
		if a_v is Dictionary and String((a_v as Dictionary).get("id", "")) == "deer":
			deer_spook = int((a_v as Dictionary).get("spook_dist", -1))
	var biome: Dictionary = DataRoot.load_json("biomes/temperate_meadow.json")
	var wounds: Dictionary = DataRoot.load_json("themes/fantasy/combat/wounds.json")
	var custom_notes: Dictionary = DataRoot.load_json("ai/%s_notes.json" % pid)
	_ok(deer_spook == 15
		and String(biome.get("tagline", "")).find(pid) >= 0
		and String(((wounds.get("wounds", {}) as Dictionary).get("wound.face_scar", {}) as Dictionary).get("name", "")) == "weathered cheek scar"
		and String(custom_notes.get("pack_id", "")) == pid,
		"SDK02 all 4 scaffold layers resolve cleanly via DataRoot",
		"deer_spook=%d custom=%s" % [deer_spook, String(custom_notes.get("pack_id", ""))])

	var mod_cache_key := ShippedCache.data_key()
	_ok(mod_cache_key != base_cache_key,
		"SDK03 ShippedCache.data_key() shifts when mod pack is active",
		"%s != %s" % [mod_cache_key.left(10), base_cache_key.left(10)])

	var vs := ValleySession.new()
	var bres := vs.boot({
		"seed": 17,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0],
		"advance_join_day": false,
	})
	_ok(bool(bres.get("ok", false)) and vs.chronicle != null,
		"SDK04 live ValleySession boots cleanly with scaffold pack active")
	vs.release()
	vs = null

	# Disable & verify exact byte-identical baseline restoration.
	DataPacks.configure({"no_mods": true, "theme": "fantasy"})
	var after_wild_sig := JSON.stringify(DataRoot.load_json("ai/wildlife.json")).sha256_text()
	var after_biome_sig := JSON.stringify(DataRoot.load_json("biomes/temperate_meadow.json")).sha256_text()
	var after_cache_key := ShippedCache.data_key()
	_ok(after_wild_sig == base_wild_sig and after_biome_sig == base_biome_sig and after_cache_key == base_cache_key,
		"SDK05 disabling pack restores 100% byte-identical core data and cache key")

	DataPacks.reset()
	DataRoot.reset()
	ShippedCache.reset_data_key()
	_rm_tree(_tmp)
	await process_frame
	var orphan_delta := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphan_base
	_ok(orphan_delta == 0, "SDK06 zero orphan nodes", "delta=%d" % orphan_delta)

	print("M13_SDK_SCAFFOLD_ROUNDTRIP_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
