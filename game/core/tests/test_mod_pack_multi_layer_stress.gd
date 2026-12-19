extends SceneTree
## M13 Modding SDK Multi-Pack Layering, Hostile-Input Resilience & Live Reload Parity Stress Suite.
##
## Tests live Godot DataPacks against multi-pack stacks beyond single-pack tests:
##   MP01  3-pack priority chain (alpha 100 < beta 200 < gamma 300) passed in scrambled order:
##         highest priority wins on overrides, additive rows from all 3 survive, removals apply,
##         conflicts reported via DataPacks.conflicts(), and order-invariant fingerprint matches.
##   MP02  Mixed valid + hostile packs (malformed JSON, forbidden .gd/.tscn executable payloads,
##         bad manifest): valid packs still load cleanly, forbidden packs excluded from layers and
##         fingerprint matches clean-only load, all hostile packs produce explicit reject diagnostics.
##   MP03  Repeated hot-reload / stack-switching cycle ([] -> [alpha] -> [alpha,beta,gamma] ->
##         [gamma,alpha] -> []) verifies exact core byte-identity restoration and distinct fingerprints.
##   MP04  Theme-scoped pack override (themes/fantasy/combat/wounds.json) + zero orphan leaks.
##
##   godot --headless --path game --script res://core/tests/test_mod_pack_multi_layer_stress.gd

var _passed := 0
var _failed := 0
var _tmp := ""


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("ok   " + label + ((" — " + detail) if detail != "" else ""))
	else:
		_failed += 1
		printerr("FAIL " + label + ((" — " + detail) if detail != "" else ""))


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


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _make_pack(pid: String, priority: int, files: Dictionary, manifest_override: Dictionary = {}) -> String:
	var pdir := _tmp.path_join(pid)
	DirAccess.make_dir_recursive_absolute(pdir.path_join("data"))
	var m := {
		"format": "realm-pack/1",
		"id": pid,
		"name": pid,
		"version": "1.0.0",
		"priority": priority,
	}
	for k: String in manifest_override.keys():
		m[k] = manifest_override[k]
	_write_text(pdir.path_join("pack.json"), JSON.stringify(m, "  "))
	for rel: String in files.keys():
		var val: Variant = files[rel]
		var content: String = String(val) if val is String else JSON.stringify(val, "  ")
		_write_text(pdir.path_join("data").path_join(rel), content)
	return pdir


func _by_id(arr: Array) -> Dictionary:
	var out := {}
	for row_v: Variant in arr:
		if row_v is Dictionary and (row_v as Dictionary).has("id"):
			out[String((row_v as Dictionary)["id"])] = row_v
	return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_tmp = ProjectSettings.globalize_path("user://mod_pack_multi_layer_stress").simplify_path()
	_rm_tree(_tmp)
	DirAccess.make_dir_recursive_absolute(_tmp)
	DataRoot.reset()
	DataPacks.reset()

	# Capture core baseline digest with zero packs active.
	DataPacks.configure({"no_mods": true, "theme": "fantasy"})
	var core_wild: Dictionary = DataRoot.load_json("ai/wildlife.json")
	var core_wild_sig := JSON.stringify(core_wild).sha256_text()
	_ok(not core_wild.is_empty() and DataPacks.fingerprint() == "",
		"MP00 baseline core ai/wildlife.json loaded with empty fingerprint")

	# ------------------------------------------------------------------ MP01: 3-Pack Stacked Priority Chain
	var p_alpha := _make_pack("pack_alpha", 100, {
		"ai/wildlife.json": {
			"wary_at_flee_mult": 1.15,
			"animals": [
				{"id": "deer", "spook_dist": 15},
				{"id": "hare_alpha", "spook_dist": 9, "flee_m": {"sneak": 3, "walk": 5, "run": 8, "sprint": 12}},
			],
		},
		"ai/road_traffic.json": {
			"group_types": [
				{"id": "traveller", "speed_mps": 2.4},
				{"id": "pilgrim_alpha", "people": [1, 4], "speed_mps": 1.5, "behaviour": "walks quietly", "lane_offset_m": 0.8},
			],
		},
	})
	var p_beta := _make_pack("pack_beta", 200, {
		"ai/wildlife.json": {
			"wary_at_flee_mult": 1.30,
			"animals": [
				{"id": "deer", "spook_dist": 19},
				{"id": "fox_beta", "spook_dist": 11, "flee_m": {"sneak": 4, "walk": 7, "run": 11, "sprint": 16}},
			],
		},
		"ai/road_traffic.json": {
			"group_types": [{"id": "traveller", "speed_mps": 2.8}],
		},
	})
	var p_gamma := _make_pack("pack_gamma", 300, {
		"ai/wildlife.json": {
			"wary_at_flee_mult": 1.45,
			"animals": [
				{"id": "deer", "spook_dist": 22},
				{"id": "crow", "$pack": "remove"},
				{"id": "elk_gamma", "spook_dist": 14, "flee_m": {"sneak": 5, "walk": 9, "run": 13, "sprint": 19}},
			],
		},
	})

	# Load in scrambled order: priority (100 < 200 < 300) MUST govern!
	DataPacks.configure({"pack_dirs": [p_gamma, p_alpha, p_beta], "theme": "fantasy"})
	var fp_scrambled := DataPacks.fingerprint()
	var merged_wild: Dictionary = DataRoot.load_json("ai/wildlife.json")
	var wild_map := _by_id(merged_wild.get("animals", []) as Array)
	_ok(is_equal_approx(float(merged_wild.get("wary_at_flee_mult", 0.0)), 1.45)
		and int((wild_map.get("deer", {}) as Dictionary).get("spook_dist", 0)) == 22
		and not wild_map.has("crow")
		and wild_map.has("hare_alpha") and wild_map.has("fox_beta") and wild_map.has("elk_gamma"),
		"MP01 3-pack priority stack merges overrides, additions & removals cleanly (deer=22, crow removed, 3 added)")

	var merged_tr: Dictionary = DataRoot.load_json("ai/road_traffic.json")
	var tr_map := _by_id(merged_tr.get("group_types", []) as Array)
	_ok(is_equal_approx(float((tr_map.get("traveller", {}) as Dictionary).get("speed_mps", 0.0)), 2.8)
		and tr_map.has("pilgrim_alpha"),
		"MP01 road_traffic merges beta override (2.8) + alpha addition (pilgrim_alpha)")

	var rep_stack: Dictionary = DataPacks.report()
	var confs: Array = DataPacks.conflicts(rep_stack.get("events", []) as Array)
	_ok(confs.size() >= 3, "MP01 overlapping overrides between stacked packs emit explicit conflict events (%d)" % confs.size())

	# Re-configure in sorted order: fingerprint MUST be identical!
	DataPacks.configure({"pack_dirs": [p_alpha, p_beta, p_gamma], "theme": "fantasy"})
	var fp_sorted := DataPacks.fingerprint()
	_ok(fp_sorted != "" and fp_sorted == fp_scrambled,
		"MP01 priority-ordered fingerprint is invariant to input list order (%s)" % fp_sorted.substr(0, 12))

	# ------------------------------------------------------------------ MP02: Mixed Valid + Hostile Packs
	var p_bad_json := _make_pack("bad_json", 150, {"ai/wildlife.json": "{corrupt json!!!"})
	var p_bad_gd := _make_pack("bad_script", 160, {"exploit.gd": "extends Node\nfunc _ready(): pass\n"})
	var p_bad_tscn := _make_pack("bad_scene", 170, {"evil.tscn": "[gd_scene format=3]\n[node name=\"X\" type=\"Node\"]\n"})
	var p_bad_manifest := _make_pack("bad_manifest", 180, {}, {"format": "realm-pack/999"})

	DataPacks.configure({"pack_dirs": [p_alpha, p_beta], "theme": "fantasy"})
	var fp_clean_ab := DataPacks.fingerprint()

	# Reject script/scene/bad-manifest packs at scan time: fingerprint MUST equal clean [alpha, beta]!
	DataPacks.configure({"pack_dirs": [p_alpha, p_bad_gd, p_bad_tscn, p_bad_manifest, p_beta], "theme": "fantasy"})
	var fp_no_bad_json := DataPacks.fingerprint()
	_ok(fp_no_bad_json == fp_clean_ab,
		"MP02 hostile script/scene/manifest packs excluded cleanly with byte-exact clean fingerprint")

	# Include malformed JSON pack too: broken JSON rejected at merge without corrupting beta's override!
	DataPacks.configure({"pack_dirs": [p_alpha, p_bad_json, p_bad_gd, p_bad_tscn, p_bad_manifest, p_beta], "theme": "fantasy"})
	var mix_wild: Dictionary = DataRoot.load_json("ai/wildlife.json")
	var mix_rep: Dictionary = DataPacks.report()
	var rej_n := 0
	for e_v: Variant in (mix_rep.get("events", []) as Array):
		var act := String((e_v as Dictionary).get("action", ""))
		if act == "reject" or act == "reject_pack":
			rej_n += 1
	_ok(is_equal_approx(float(mix_wild.get("wary_at_flee_mult", 0.0)), 1.30) and rej_n >= 4,
		"MP02 all 4 hostile/corrupt packs rejected (%d diagnostics) while valid alpha+beta stack stays intact" % rej_n)

	# ------------------------------------------------------------------ MP03: Hot-Reload Stack Switching & Reset Parity
	var fps: Array[String] = []
	var stacks := [
		{"no_mods": true, "theme": "fantasy"},
		{"pack_dirs": [p_alpha], "theme": "fantasy"},
		{"pack_dirs": [p_alpha, p_beta, p_gamma], "theme": "fantasy"},
		{"pack_dirs": [p_gamma, p_alpha], "theme": "fantasy"},
		{"no_mods": true, "theme": "fantasy"},
	]
	for st: Dictionary in stacks:
		DataPacks.configure(st)
		fps.append(DataPacks.fingerprint())
	var after_reset_sig := JSON.stringify(DataRoot.load_json("ai/wildlife.json")).sha256_text()
	_ok(fps[0] == "" and fps[4] == "" and fps[1] != fps[2] and fps[2] != fps[3] and after_reset_sig == core_wild_sig,
		"MP03 5-step stack switch & reset restores exact byte-identical core data & distinct fingerprints")

	# ------------------------------------------------------------------ MP04: Theme-Scoped Pack Override
	var p_theme := _make_pack("theme_wounds", 100, {
		"themes/fantasy/combat/wounds.json": {
			"wounds": {"wound.face_scar": {"name": "duelling scar"}},
		},
	})
	DataPacks.configure({"pack_dirs": [p_theme], "theme": "fantasy"})
	var wdoc: Dictionary = DataRoot.load_json("themes/fantasy/combat/wounds.json")
	var wounds_dict: Dictionary = wdoc.get("wounds", {}) as Dictionary
	_ok(String((wounds_dict.get("wound.face_scar", {}) as Dictionary).get("name", "")) == "duelling scar",
		"MP04 theme-scoped combat/wounds.json override layers cleanly under active theme 'fantasy'")

	DataPacks.reset()
	DataRoot.reset()
	_rm_tree(_tmp)

	await process_frame
	var orphan_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(orphan_end == orphan_base, "MP04 zero orphan nodes leaked across multi-pack stress suite (delta=%d)" % (orphan_end - orphan_base))
	print("MOD_PACK_MULTI_LAYER_STRESS: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
