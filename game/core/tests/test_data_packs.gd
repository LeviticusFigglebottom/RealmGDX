extends SceneTree
## Headless suite for the layered data-pack resolver (docs/prod/packs/DESIGN.md; DataPacks, DataPackSpec,
## DataPackMerge, DataPackScan).
##   1. No pack active: every file under data/ resolves to exactly what DataRoot returns (the byte-identity
##      guarantee behind unchanged goldens), nothing is touched, the fingerprint is empty.
##   2. Parity with the Python twin: every scenario of tools/mod_lint/tests/fixtures/scenarios.json (example
##      pack, two packs in conflict, broken rows, script / traversal / malformed / resource-path attacks) gives
##      the same layers, fingerprint, events, folder lists and merged documents as expected.json.
##   3. Merge semantics spelled out on the example pack: add, override in place, remove, replace, new file.
##   4. Untrusted input made at run time: symbolic links, an oversize file, too many files, a deep bomb,
##      bad UTF-8, a byte-order mark.
##   5. Discovery: packs are opt-in through <mods>/enabled.json; REALM_NO_MODS turns them off.
##   6. The theme layer sits between core and packs.
##   7. The resolver sources never reach for anything that executes or instantiates content.
##   8. Migrated loaders see pack rows, and see core rows again when the pack is gone.
##   9. Second review: the no-pack path never opens the rule file; paths hidden inside strings; one spelling per
##      data path on every OS; entry flood; exact folder names; append-only registries; pack-vs-pack conflicts;
##      what a remove does to references; first use from several threads.
##  10. Loaders moved in the second pass: DataRoot.load_json itself (every direct call site), BiomeLoader,
##      M4BiomeData, CultureDress, UiSkin, StructureRegistry, InteriorKitAssembler, TextGrammar, SimReactor,
##      WorldCodexModel, CottageGrammar; each sees pack rows, and core rows again without the pack.
##  11. Fourth review: the no-pack read against an independent read of the bytes (value, key order and types, as
##      one digest); the merge is the identity on an empty overlay of every file; a pack leaves every file it
##      does not touch alone; rows, files and replaced values are held to their siblings at every depth; theme
##      documents come from disk through every layer with a per-file fallback; the cache key of the craft and
##      terrain-field caches follows the pack set.
##  12. Fifth review: a row or a file put back after another pack removed it (a new row, at the end, reported as a
##      conflict; a part of a row warned about or refused); remove and add of one id inside one pack; an id that
##      differs only by letter case; what a theme layer may and may not replace; broken packs beside a good one
##      (the good one loads, each broken one is named with its reason, the fingerprint ignores them); a pack
##      holding .tres / .tscn / .gd / .res is refused and none of those files is ever loaded; the creature kit
##      (CreatureSpec) reads species through the resolver.
## Run: godot --headless --path game --script res://core/tests/test_data_packs.gd

const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const Shipped := preload("res://core/shipped_cache.gd")
const Dungeon := preload("res://scenes/dungeon/dungeon.gd")

var _passed := 0
var _failed := 0
var _tool_dir := ""
var _tmp := ""


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _initialize() -> void:
	_tool_dir = ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint").simplify_path()
	_tmp = ProjectSettings.globalize_path("user://data_packs_test").simplify_path()
	_rm_tree(_tmp)
	DirAccess.make_dir_recursive_absolute(_tmp)
	DataRoot.reset()
	DataPacks.reset()
	# What the open country puts on top of the folder, first: its own lands and nothing else. Then packs against the folders, as they lie.
	RegionSwitch.play(RegionSwitch.NONE)
	var bare := DataPacks.list_json("biomes")
	RegionSwitch.play(RegionSwitch.NEAR)
	var more := DataPacks.list_json("biomes").filter(func(n: String) -> bool: return not n in bare)
	_check(more.size() == (DataRoot.country_registry().get("add", []) as Array).size() and more.size() > 0, "country.its_lands_on_top", str(more))
	RegionSwitch.play(RegionSwitch.NONE)

	_test_no_pack_identity()
	_test_parity_with_python()
	_test_merge_semantics()
	_test_untrusted_input()
	_test_discovery()
	_test_theme_layer()
	_test_sources_are_inert()
	_test_migrated_loaders()
	_test_hardening()
	_test_more_loaders()
	_test_identity()
	_test_siblings_alike()
	_test_theme_documents()
	_test_cache_keys()
	_test_fifth_review()
	_test_sixth_session()

	DataPacks.reset()
	DataRoot.reset()
	_rm_tree(_tmp)
	print("test_data_packs: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------------------------------------ helpers
func _rm_tree(path: String) -> void:
	var da := DirAccess.open(path)
	if da == null:
		return
	da.include_hidden = true
	for fn: String in da.get_files():
		da.remove(fn)
	for d: String in da.get_directories():
		if da.is_link(path.path_join(d)):
			da.remove(d)
		else:
			_rm_tree(path.path_join(d))
	DirAccess.remove_absolute(path)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


## Makes <_tmp>/<group>/<id>/ with a valid manifest and the given data files ({rel: Variant or String}).
func _make_pack(group: String, id: String, files: Dictionary, manifest_extra: Dictionary = {}) -> String:
	var root := _tmp.path_join(group).path_join(id)
	var manifest := {"format": "realm-pack/1", "id": id, "name": "Temp", "version": "0.1.0"}
	manifest.merge(manifest_extra, true)
	_write(root.path_join("pack.json"), JSON.stringify(manifest))
	DirAccess.make_dir_recursive_absolute(root.path_join("data"))
	for rel: String in files:
		var body: Variant = files[rel]
		_write(root.path_join("data").path_join(rel), body if body is String else JSON.stringify(body))
	return root


func _copy_tree(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	var da := DirAccess.open(from)
	for fn: String in da.get_files():
		da.copy(from.path_join(fn), to.path_join(fn))
	for d: String in da.get_directories():
		_copy_tree(from.path_join(d), to.path_join(d))


func _all_data_files(dir_rel: String = "") -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(DataRoot.path(dir_rel) if dir_rel != "" else DataRoot.dir())
	if da == null:
		return out
	var files := Array(da.get_files())
	files.sort()
	for fn: String in files:
		if fn.ends_with(".json"):
			out.append(fn if dir_rel == "" else dir_rel + "/" + fn)
	var dirs := Array(da.get_directories())
	dirs.sort()
	for d: String in dirs:
		out.append_array(_all_data_files(d if dir_rel == "" else dir_rel + "/" + d))
	return out


func _all_data_dirs(dir_rel: String = "") -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(DataRoot.path(dir_rel) if dir_rel != "" else DataRoot.dir())
	if da == null:
		return out
	for d: String in da.get_directories():
		var sub := d if dir_rel == "" else dir_rel + "/" + d
		out.append(sub)
		out.append_array(_all_data_dirs(sub))
	return out


func _json(v: Variant) -> String:
	return JSON.stringify(v, "", false)


func _events(rep: Dictionary, action: String) -> Array:
	return (rep["events"] as Array).filter(func(e: Dictionary) -> bool: return String(e["action"]) == action)


func _row(rows: Array, id: String, key: String = "id") -> Dictionary:
	for r: Variant in rows:
		if String((r as Dictionary).get(key, "")) == id:
			return r
	return {}


func _ids(rows: Array, key: String = "id") -> Array:
	return rows.map(func(r: Dictionary) -> String: return String(r[key]))


func _normal_reason(reason: String) -> String:
	var head := "is not valid JSON"
	var i := reason.find(head)
	return reason.substr(0, i + head.length()) if i >= 0 else reason


# ------------------------------------------------------------------------------------------------ 1
func _test_no_pack_identity() -> void:
	DataPacks.reset()
	_check(not DataPacks.is_active(), "nopack.inactive")
	_check(DataPacks.fingerprint() == "", "nopack.fingerprint_empty")
	_check(DataPacks.touched().is_empty(), "nopack.nothing_touched")
	_check(DataPacks.layers().size() == 1 and String(DataPacks.layers()[0]["id"]) == "core", "nopack.only_core_layer")
	_check(DataPacks.active_theme() == "fantasy", "nopack.default_theme", DataPacks.active_theme())
	_check(DataPacks.theme_rel("ui/dark.json") == "themes/fantasy/ui/dark.json", "nopack.theme_rel")
	var rep := DataPacks.report()
	_check((rep["events"] as Array).is_empty() and int(rep["errors"]) == 0, "nopack.report_empty")

	var files := _all_data_files()
	_check(files.size() >= 268, "nopack.data_files_found", "count=%d" % files.size())
	var same := 0
	var overlaid := 0
	var h_core := HashingContext.new()
	var h_packs := HashingContext.new()
	h_core.start(HashingContext.HASH_SHA256)
	h_packs.start(HashingContext.HASH_SHA256)
	for rel: String in files:
		if DataPacks.has_overlay(rel):
			overlaid += 1
		var a := _json(DataRoot.load_core_json(rel))
		var b := _json(DataPacks.load_json(rel))
		h_core.update((rel + "\n" + a + "\n").to_utf8_buffer())
		h_packs.update((rel + "\n" + b + "\n").to_utf8_buffer())
		if a == b:
			same += 1
		else:
			printerr("  differs: %s" % rel)
	_check(overlaid == 0, "nopack.no_overlay_on_any_file", "overlaid=%d" % overlaid)
	_check(same == files.size(), "nopack.every_file_identical", "%d of %d" % [same, files.size()])
	var d_core := h_core.finish().hex_encode()
	var d_packs := h_packs.finish().hex_encode()
	_check(d_core == d_packs, "nopack.whole_tree_digest_identical", "%s vs %s" % [d_core, d_packs])
	print("data digest through DataRoot  : %s (%d files)" % [d_core, files.size()])
	print("data digest through DataPacks : %s" % d_packs)
	_check(DataPacks.load_json("ai/no_such_file.json") == null, "nopack.missing_is_null")

	var listing_ok := 0
	var dirs := _all_data_dirs()
	for dir_rel: String in dirs:
		var want: Array[String] = []
		for fn: String in DirAccess.open(DataRoot.path(dir_rel)).get_files():
			if fn.ends_with(".json"):
				want.append(fn)
		want.sort()
		if DataPacks.list_json(dir_rel) == want:
			listing_ok += 1
	_check(listing_ok == dirs.size(), "nopack.list_json_matches_folders", "%d of %d" % [listing_ok, dirs.size()])

	# A pack folder that is present but not enabled changes nothing.
	var mods := _tmp.path_join("mods_idle")
	_copy_tree(_tool_dir.path_join("examples/example_pack"), mods.path_join("example_pack"))
	DataPacks.configure({"mods_dir": mods})
	_check(not DataPacks.is_active() and not DataPacks.has_overlay("ai/wildlife.json"), "nopack.unlisted_pack_is_idle")
	_check(_json(DataPacks.load_json("ai/wildlife.json")) == _json(DataRoot.load_core_json("ai/wildlife.json")),
			"nopack.unlisted_pack_changes_nothing")
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 2
func _test_parity_with_python() -> void:
	var expected: Variant = DataRoot.load_core_json(_tool_dir.path_join("tests/fixtures/expected.json"))
	_check(expected is Dictionary, "parity.expected_json_loads")
	if not (expected is Dictionary):
		return
	var scenarios := (expected as Dictionary)["scenarios"] as Array
	_check(scenarios.size() >= 12, "parity.scenarios", "count=%d" % scenarios.size())
	for sc_v: Variant in scenarios:
		var sc := sc_v as Dictionary
		var name := String(sc["name"])
		var dirs: Array = []
		for p: Variant in (sc["packs"] as Array):
			dirs.append(_tool_dir.path_join(String(p)))
		DataPacks.configure({"pack_dirs": dirs})
		var rep := DataPacks.report()

		var want_layers := sc["layers"] as Array
		var got_layers := rep["layers"] as Array
		var layers_ok := want_layers.size() == got_layers.size()
		if layers_ok:
			for i: int in want_layers.size():
				var w := want_layers[i] as Dictionary
				var g := got_layers[i] as Dictionary
				for key: String in ["kind", "id", "version"]:
					layers_ok = layers_ok and String(w[key]) == String(g[key])
				for key: String in ["order", "priority", "files"]:
					layers_ok = layers_ok and int(w[key]) == int(g[key])
		_check(layers_ok, "parity.%s.layers" % name, _json(got_layers))
		_check(String(rep["fingerprint"]) == String(sc["fingerprint"]), "parity.%s.fingerprint" % name,
				String(rep["fingerprint"]))
		_check(_json(Array(DataPacks.touched())) == _json(sc["touched"]), "parity.%s.touched" % name,
				_json(Array(DataPacks.touched())))

		var got_events: Array = []
		for e_v: Variant in (rep["events"] as Array):
			var e := (e_v as Dictionary).duplicate()
			e["reason"] = _normal_reason(String(e["reason"]))
			got_events.append(e)
		var want_events := sc["events"] as Array
		var events_ok := got_events.size() == want_events.size()
		if events_ok:
			for i: int in want_events.size():
				if _json(got_events[i]) != _json(want_events[i]):
					events_ok = false
					printerr("  %s event %d\n    got  %s\n    want %s" % [name, i, _json(got_events[i]), _json(want_events[i])])
					break
		else:
			printerr("  %s events: got %d, want %d" % [name, got_events.size(), want_events.size()])
			for e: Variant in got_events:
				printerr("    got  " + _json(e))
		_check(events_ok, "parity.%s.events" % name)

		for dir_rel: String in (sc["lists"] as Dictionary):
			_check(_json(Array(DataPacks.list_json(dir_rel))) == _json((sc["lists"] as Dictionary)[dir_rel]),
					"parity.%s.list.%s" % [name, dir_rel])
		for rel: String in (sc["docs"] as Dictionary):
			var want_doc := _json((sc["docs"] as Dictionary)[rel])
			var got_doc := _json(DataPacks.load_json(rel))
			_check(want_doc == got_doc, "parity.%s.doc.%s" % [name, rel],
					"lengths %d vs %d" % [got_doc.length(), want_doc.length()])
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 3
func _test_merge_semantics() -> void:
	var example := _tool_dir.path_join("examples/example_pack")
	var second := _tool_dir.path_join("tests/fixtures/second_pack")
	DataPacks.configure({"pack_dirs": [example]})
	_check(DataPacks.is_active() and DataPacks.has_overlay("ai/wildlife.json"), "merge.example_active")
	_check(not DataPacks.has_overlay("combat/weapons.json"), "merge.untouched_file_has_no_overlay")
	_check(_json(DataPacks.load_json("combat/weapons.json")) == _json(DataRoot.load_core_json("combat/weapons.json")),
			"merge.untouched_file_identical")
	var base := DataRoot.load_core_json("ai/wildlife.json") as Dictionary
	var got := DataPacks.load_json("ai/wildlife.json") as Dictionary
	var want_ids := _ids(base["animals"]).filter(func(id: String) -> bool: return id != "crow")
	want_ids.append("hare")
	_check(_ids(got["animals"]) == want_ids, "merge.order_kept_add_at_end", str(_ids(got["animals"])))
	var deer := _row(got["animals"], "deer")
	_check(float(deer["spook_dist"]) == 16.0, "merge.override_field")
	_check(_json(deer["flee_m"]) == _json(_row(base["animals"], "deer")["flee_m"]), "merge.override_is_deep_merge")
	_check(float(got["wary_at_flee_mult"]) == 1.8, "merge.scalar_set")
	_check(got.keys() == base.keys(), "merge.key_order_kept")
	# DataRoot.shared_json: what load_json says, read once; another set of packs starts it anew.
	var one: Variant = DataRoot.shared_json("ai/wildlife.json")
	var reads := DataRoot.files_read
	_check(_json(one) == _json(got) and is_same(one, DataRoot.shared_json("ai/wildlife.json")) and DataRoot.files_read == reads, "merge.shared_json_layered_and_read_once")
	DataPacks.configure({"no_mods": true})
	_check(_json(DataRoot.shared_json("ai/wildlife.json")) == _json(base) and DataRoot.files_read > reads, "merge.shared_json_anew_without_the_pack")
	DataPacks.configure({"pack_dirs": [example]})
	_check(_json(DataRoot.shared_json("ai/wildlife.json")) == _json(got), "merge.shared_json_anew_with_the_pack")
	var rt := DataPacks.load_json("ai/road_traffic.json") as Dictionary
	var rt0 := DataRoot.load_core_json("ai/road_traffic.json") as Dictionary
	var classes := rt["classes"] as Dictionary
	_check(float(classes["lane"]["spacing_m"]) == 360.0
			and _json(classes["lane"]["groups_per_km_both"]) == _json(rt0["classes"]["lane"]["groups_per_km_both"]),
			"merge.map_row_override")
	_check(classes.keys().back() == "drove" and classes.size() == (rt0["classes"] as Dictionary).size() + 1,
			"merge.map_row_add")
	var trav := _row(rt["group_types"], "traveller")
	_check(_json(trav["people"]) == _json([1.0, 3.0]) and not trav.has("$pack"), "merge.row_replace_strips_directive")
	_check(_ids(rt["group_types"]) == _ids(rt0["group_types"]), "merge.replace_keeps_position")
	_check(String((DataPacks.load_json("ai/example_pack_notes.json") as Dictionary)["schema"]) == "example-pack-notes/1",
			"merge.new_file")
	_check(DataPacks.list_json("ai").has("example_pack_notes.json"), "merge.new_file_listed")
	var wounds := DataPacks.load_json(DataPacks.theme_rel("combat/wounds.json")) as Dictionary
	_check(String(wounds["wounds"]["wound.face_scar"]["name"]) == "duelling scar", "merge.theme_document_patched")
	var rep := DataPacks.report()
	_check(int(rep["errors"]) == 0 and int(rep["warnings"]) == 0, "merge.example_report_clean")
	var text := DataPacks.report_text()
	_check(text.contains("pack:example_pack over core") and text.contains("remove") and text.contains("crow"),
			"merge.report_text_names_winner", text)
	_check((rep["fingerprint"] as String).length() == 64, "merge.fingerprint_is_sha256")

	# Order comes from priority then id, never from the order packs are handed over.
	DataPacks.configure({"pack_dirs": [second, example]})
	var fp_a := DataPacks.fingerprint()
	var doc_a := _json(DataPacks.load_json("ai/wildlife.json"))
	var ids_a := DataPacks.layers().map(func(l: Dictionary) -> String: return String(l["id"]))
	DataPacks.configure({"pack_dirs": [example, second]})
	_check(ids_a == ["core", "pack:example_pack", "pack:second_pack"], "order.priority_then_id", str(ids_a))
	_check(DataPacks.fingerprint() == fp_a and _json(DataPacks.load_json("ai/wildlife.json")) == doc_a,
			"order.independent_of_argument_order")
	var two := DataPacks.load_json("ai/wildlife.json") as Dictionary
	_check(float(_row(two["animals"], "deer")["spook_dist"]) == 20.0 and not _ids(two["animals"]).has("hare"),
			"order.later_pack_wins")
	var conflict := false
	for e: Dictionary in _events(DataPacks.report(), "override"):
		if String(e["layer"]) == "pack:second_pack" and String(e["id"]) == "deer":
			conflict = String(e["previous"]) == "pack:example_pack"
	_check(conflict, "order.report_names_the_pack_that_lost")

	# Same priority: the id decides.
	var zeta := _make_pack("tie", "zeta_pack", {"ai/valley_clock.json": {"time_scale": 1}})
	var alpha := _make_pack("tie", "alpha_pack", {"ai/valley_clock.json": {"time_scale": 2}})
	DataPacks.configure({"pack_dirs": [zeta, alpha]})
	_check(float((DataPacks.load_json("ai/valley_clock.json") as Dictionary)["time_scale"]) == 1.0, "order.tie_breaks_by_id")

	# Whole-file replace, remove and add; lists without ids are replaced whole; '$giver' is not a directive.
	var biome := (DataRoot.load_core_json("biomes/fen.json") as Dictionary).duplicate(true)
	biome["id"] = "pack_bog"
	var core_clock := DataRoot.load_core_json("ai/valley_clock.json") as Dictionary
	var new_clock := core_clock.duplicate(true)
	new_clock.erase("doc")
	new_clock["doc"] = "replaced whole"
	new_clock["time_scale"] = 5
	new_clock["$giver"] = {"role": "x"}
	new_clock["$pack"] = "replace"
	var whole := _make_pack("whole", "whole_pack", {
		"ai/valley_clock.json": new_clock,
		"ai/whole_notes.json": {"notes": ["a file only this pack has"]},
		"biomes/pack_bog.json": biome,
		"monsters/spawn_rows.json": {"rows": [{"only": "row"}]},
	})
	var sweeper := _make_pack("whole", "zzz_sweeper", {}, {"remove_files": ["ai/whole_notes.json", "ai/never_existed.json",
			"ai/mounts.json", "biomes/fen.json"]})
	DataPacks.configure({"pack_dirs": [sweeper, whole]})
	var clock := DataPacks.load_json("ai/valley_clock.json") as Dictionary
	_check(clock.size() == core_clock.size() + 1 and float(clock["time_scale"]) == 5.0 and clock.has("$giver")
			and String(clock["doc"]) == "replaced whole", "whole.replace_file", _json(clock))
	_check(DataPacks.load_json("ai/whole_notes.json") == null and not DataPacks.list_json("ai").has("whole_notes.json"),
			"whole.remove_file_of_an_earlier_pack")
	# A file the game ships is never removed: the loader that expects it still finds it, and the lists agree.
	_check(_json(DataPacks.load_json("ai/mounts.json")) == _json(DataRoot.load_core_json("ai/mounts.json"))
			and DataPacks.list_json("ai").has("mounts.json") and DataPacks.list_json("biomes").has("fen.json")
			and not DataPacks.has_overlay("ai/mounts.json") and not DataPacks.has_overlay("biomes/fen.json"),
			"whole.core_file_cannot_be_removed")
	var core_refusals := _events(DataPacks.report(), "reject").filter(func(e: Dictionary) -> bool:
		return String(e["reason"]) == DataPackMerge.CORE_FILE_REASON and String(e["layer"]) == "pack:zzz_sweeper")
	_check(core_refusals.size() == 2, "whole.core_file_refusal_is_reported", str(core_refusals.size()))
	_check(DataPacks.list_json("biomes").has("pack_bog.json")
			and String((DataPacks.load_json("biomes/pack_bog.json") as Dictionary)["id"]) == "pack_bog", "whole.add_biome_file")
	_check(_json((DataPacks.load_json("monsters/spawn_rows.json") as Dictionary)["rows"]) == _json([{"only": "row"}]),
			"whole.idless_list_replaced")
	var actions: Array = (DataPacks.report()["events"] as Array).map(func(e: Dictionary) -> String: return String(e["action"]))
	actions.sort()
	_check(actions == ["add_file", "add_file", "noop", "reject", "reject", "remove_file", "replace_file", "replace_list"],
			"whole.report_actions", str(actions))

	# Rows that break a registry rule are rejected alone.
	var rules := _make_pack("rules", "rules_pack", {
		"structures/types/rural.json": {"types": [
			{"id": "pack_hut", "group": "rural"},
			{"id": "pack_barn", "group": "rural", "role": "store", "rollout": "M4"}]},
		"monsters/species.json": {"species": {"pack_beast": {"size": 2}}},
	})
	DataPacks.configure({"pack_dirs": [rules]})
	var type_ids := _ids((DataPacks.load_json("structures/types/rural.json") as Dictionary)["types"])
	_check(type_ids.has("pack_barn") and not type_ids.has("pack_hut"), "rules.bad_row_rejected_good_row_kept")
	_check(not ((DataPacks.load_json("monsters/species.json") as Dictionary)["species"] as Dictionary).has("pack_beast"),
			"rules.map_row_missing_required_key")
	var why := {}
	for e: Dictionary in _events(DataPacks.report(), "reject"):
		why[String(e["id"])] = String(e["reason"])
	_check(why.size() == 2 and String(why.get("pack_hut", "")) == "missing required key 'role'"
			and String(why.get("pack_beast", "")) == "missing required key 'archetype'", "rules.reasons", _json(why))
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 4
func _test_untrusted_input() -> void:
	var spec := DataPackSpec.from_doc(DataRoot.load_core_json(DataPackSpec.SPEC_REL))
	_check(spec != null, "hostile.spec_loads")
	if spec == null:
		return
	for bad: Variant in ["../x.json", "/etc/passwd", "a/../b.json", "a\\b.json", "C:/x.json", "a//b.json", "", "a/b.txt",
			"a/.hidden.json", "a/b c.json", 7, null, "a/a/a/a/a/a/a/a/a/x.json", "a/b.json\n"]:
		_check(spec.safe_rel(bad) != "", "hostile.safe_rel_rejects", str(bad))
	_check(spec.safe_rel("biomes/fen.json") == "", "hostile.safe_rel_accepts")
	for closed: String in ["config/schema.json", "input/actions.json", "l10n/ui_en.json", "packs/registries.json",
			"themes/fantasy/overrides/ai/wildlife.json"]:
		_check(spec.is_closed(closed), "hostile.closed", closed)
	_check(not spec.is_pack_id("example_pack\n") and not spec.is_pack_id("../x") and spec.is_pack_id("example_pack"),
			"hostile.pack_id_is_a_full_match")

	# Scripts and resources refuse the whole pack; nothing of it is layered.
	var script_pack := _tool_dir.path_join("tests/fixtures/hostile_script")
	var info := DataPackScan.scan_pack(script_pack, spec)
	_check(not info.ok and info.errors.size() == 2, "hostile.script_pack_refused", str(info.errors))
	DataPacks.configure({"pack_dirs": [script_pack]})
	_check(not DataPacks.is_active(), "hostile.script_pack_adds_no_layer")
	_check(_json(DataPacks.load_json("ai/wildlife.json")) == _json(DataRoot.load_core_json("ai/wildlife.json")),
			"hostile.script_pack_changes_nothing")
	for ext: String in ["gd", "tres", "tscn", "res", "scn", "gdextension", "so", "dll", "pck", "gdshader", "import", "cs", "GD"]:
		var p := _make_pack("ext_" + ext.to_lower() + ("_up" if ext == "GD" else ""), "ext_pack", {"ai/valley_clock.json": {"time_scale": 3}})
		_write(p.path_join("data/ai/thing." + ext), "x")
		_check(not DataPackScan.scan_pack(p, spec).ok, "hostile.forbidden_extension", ext)

	# The whole deny-list of the rule file, as written and in upper case.
	var deny := spec.pack["forbidden_extensions"] as Array
	var let_in: Array = []
	for i: int in deny.size():
		for upper: bool in [false, true]:
			var dp := _make_pack("deny_%d_%s" % [i, "u" if upper else "l"], "deny_pack", {"ai/valley_clock.json": {"time_scale": 3}})
			var dext := String(deny[i]).to_upper() if upper else String(deny[i])
			_write(dp.path_join("data/ai/thing." + dext), "x")
			if DataPackScan.scan_pack(dp, spec).ok:
				let_in.append(dext)
	_check(let_in.is_empty() and deny.size() >= 80 and deny.has("escn") and deny.has("gde") and deny.has("tres")
			and deny.has("tscn") and deny.has("gd") and deny.has("res"), "hostile.whole_deny_list_refuses_the_pack", str(let_in))

	# Traversal in the manifest refuses the pack.
	info = DataPackScan.scan_pack(_tool_dir.path_join("tests/fixtures/hostile_traversal"), spec)
	_check(not info.ok and info.errors.size() == 5 and info.remove_files.is_empty(), "hostile.traversal_refused", str(info.errors))

	# Symbolic links: a file link, a folder link that escapes, and a linked pack folder.
	_write(_tmp.path_join("outside.json"), "{\"time_scale\": 99}")
	var link_pack := _make_pack("links", "link_pack", {"ai/wildlife.json": {"wary_at_flee_mult": 2}})
	var da := DirAccess.open(link_pack)
	var e1 := da.create_link(_tmp.path_join("outside.json"), link_pack.path_join("data/ai/valley_clock.json"))
	var e2 := da.create_link(_tmp, link_pack.path_join("data/escape"))
	if e1 == OK and e2 == OK:
		info = DataPackScan.scan_pack(link_pack, spec)
		var link_errors := info.errors.filter(func(e: String) -> bool: return e.contains("symbolic link"))
		_check(not info.ok and link_errors.size() == 2, "hostile.symlinks_refuse_pack", str(info.errors))
		_check(not info.files.has("ai/valley_clock.json"), "hostile.linked_file_never_accepted")
		DataPacks.configure({"pack_dirs": [link_pack]})
		_check(_json(DataPacks.load_json("ai/valley_clock.json")) == _json(DataRoot.load_core_json("ai/valley_clock.json")),
				"hostile.linked_file_never_read")
		_make_pack("links", "real_pack", {})
		da.create_link(_tmp.path_join("links/real_pack"), _tmp.path_join("links/alias_pack"))
		_check(not DataPackScan.scan_pack(_tmp.path_join("links/alias_pack"), spec).ok, "hostile.linked_pack_folder_refused")
		_check(String(DataPackScan.read_json_file(link_pack.path_join("data/ai/valley_clock.json"), 1 << 21, 16)["reason"])
				== "is a symbolic link", "hostile.read_json_refuses_links")
	else:
		print("note: symbolic links are not available here; link checks skipped")

	# Oversize file: rejected alone, before it is read; the rest of the pack loads.
	var big := PackedByteArray()
	big.resize(spec.limit("max_file_bytes") + 64)
	big.fill(120)
	var big_pack := _make_pack("big", "big_pack", {"ai/valley_clock.json": {"time_scale": 3}})
	var head := "{\"pad\": \"".to_utf8_buffer()
	for i: int in head.size():
		big[i] = head[i]
	big[big.size() - 2] = 34
	big[big.size() - 1] = 125
	_write_bytes(big_pack.path_join("data/ai/wildlife.json"), big)
	info = DataPackScan.scan_pack(big_pack, spec)
	_check(info.ok and info.files.keys() == ["ai/valley_clock.json"] and info.rejected.size() == 1
			and String(info.rejected[0][1]).ends_with("byte limit"), "hostile.oversize_file_rejected", str(info.rejected))
	DataPacks.configure({"pack_dirs": [big_pack]})
	_check(_json(DataPacks.load_json("ai/wildlife.json")) == _json(DataRoot.load_core_json("ai/wildlife.json"))
			and float((DataPacks.load_json("ai/valley_clock.json") as Dictionary)["time_scale"]) == 3.0,
			"hostile.oversize_rest_of_pack_loads")
	_check(String(DataPackScan.read_json_file(big_pack.path_join("data/ai/wildlife.json"), 100, 16)["reason"]).ends_with("byte limit"),
			"hostile.read_json_checks_size_first")

	# Too many files refuses the pack.
	var many := {}
	for i: int in spec.limit("max_files_per_pack") + 1:
		many["ai/f%04d.json" % i] = "{}"
	_check(not DataPackScan.scan_pack(_make_pack("many", "many_pack", many), spec).ok, "hostile.too_many_files")

	# Malformed files: each is rejected with a reason, nothing crashes, the good file still loads.
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("tests/fixtures/hostile_malformed")]})
	var why := {}
	for e: Dictionary in _events(DataPacks.report(), "reject"):
		why[String(e["file"])] = String(e["reason"])
	_check(String(why.get("ai/mounts.json", "")) == "is not valid UTF-8", "hostile.bad_utf8", _json(why))
	_check(String(why.get("ai/wildlife.json", "")).begins_with("is not valid JSON"), "hostile.bad_json", _json(why))
	_check(String(why.get("ai/road_traffic.json", "")) == "nested deeper than 16 levels", "hostile.deep_nesting", _json(why))
	_check(_json(DataPacks.load_json("ai/wildlife.json")) == _json(DataRoot.load_core_json("ai/wildlife.json")),
			"hostile.malformed_file_changes_nothing")
	_check(float((DataPacks.load_json("ai/valley_clock.json") as Dictionary)["time_scale"]) == 30.0, "hostile.good_file_still_loads")

	var cases := {
		"bom": [PackedByteArray([0xEF, 0xBB, 0xBF, 123, 125]), "byte-order mark"],
		"empty": [PackedByteArray(), "not valid JSON"],
		"binary": [PackedByteArray([0, 1, 2]), "not valid JSON"],
		"overlong": [PackedByteArray([123, 34, 0xC0, 0xAF, 34, 58, 49, 125]), "not valid UTF-8"],
		"surrogate": [PackedByteArray([34, 0xED, 0xA0, 0x80, 34]), "not valid UTF-8"],
		"truncated": [PackedByteArray([34, 0xE2, 0x82]), "not valid UTF-8"],
	}
	var bomb := PackedByteArray()
	bomb.resize(100000)
	bomb.fill(91)
	cases["bomb"] = [bomb, "nested deeper"]
	for name: String in cases:
		var path := _tmp.path_join("raw").path_join(name + ".json")
		_write_bytes(path, cases[name][0])
		var got := DataPackScan.read_json_file(path, 1 << 21, 16)
		_check(got["value"] == null and String(got["reason"]).contains(String(cases[name][1])), "hostile.read_json." + name,
				String(got["reason"]))
	_check(String(DataPackScan.read_json_file(_tmp.path_join("raw/none.json"), 100, 16)["reason"]).begins_with("cannot read"),
			"hostile.read_json.missing")

	# Content limits and resource paths.
	var deep: Variant = 1
	for i: int in 17:
		deep = [deep]
	_check(DataPackMerge.check_content({"a": deep}, spec).contains("nested deeper"), "hostile.content_depth")
	_check(DataPackMerge.check_content({"a": "x".repeat(spec.limit("max_string_chars") + 1)}, spec).contains("longer than"),
			"hostile.content_string")
	_check(DataPackMerge.check_content({"k".repeat(spec.limit("max_key_chars") + 1): 1}, spec).contains("key is longer"),
			"hostile.content_key")
	var wide: Array = []
	wide.resize(spec.limit("max_nodes_per_file") + 1)
	wide.fill(0)
	_check(DataPackMerge.check_content({"a": wide}, spec).contains("more than"), "hostile.content_nodes")
	for bad: String in ["res://x.gd", " USER://mods/p/x.tres", "uid://abc", "file:///etc/passwd", "res://fonts/../x.ttf",
			"res://fonts/a.ttf.gd"]:
		_check(DataPackMerge.check_content({"a": [bad]}, spec).contains("not allowed in a pack"), "hostile.resource_value", bad)
		_check(DataPackMerge.check_content({bad: 1}, spec).contains("not allowed in a pack"), "hostile.resource_key", bad)
	_check(DataPackMerge.check_content({"a": "res://fonts/Cinzel-SemiBold.ttf", "b": "see https://example.org"}, spec) == "",
			"hostile.shipped_font_allowed")
	_check(DataPackMerge.check_content({"$pack": "run"}, spec).contains("must be one of"), "hostile.unknown_directive")
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("tests/fixtures/hostile_resource")]})
	_check(_json(DataPacks.load_json("themes/fantasy/ui/neutral.json")) == _json(DataRoot.load_core_json("themes/fantasy/ui/neutral.json")),
			"hostile.resource_path_file_rejected")

	# Closed registries never take overlays, whatever a pack ships.
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("tests/fixtures/broken_rows")]})
	_check(not DataPacks.has_overlay("config/schema.json"), "hostile.config_is_closed")
	_check(_json(DataPacks.load_json("config/schema.json")) == _json(DataRoot.load_core_json("config/schema.json")),
			"hostile.config_unchanged")

	# Bad manifests, duplicate ids, the pack cap.
	_check(DataPackScan.scan_pack(_tool_dir.path_join("tests/fixtures/wrong_manifest"), spec).errors.size() == 6, "hostile.manifest_rules")
	_check(not DataPackScan.scan_pack(_tool_dir.path_join("tests/fixtures/no_such_folder"), spec).ok, "hostile.missing_folder")
	DataPacks.configure({"pack_dirs": [_make_pack("twin_a", "twin_pack", {}), _make_pack("twin_b", "twin_pack", {})]})
	_check(DataPacks.layers().size() == 1 and _events(DataPacks.report(), "reject").size() == 2,
			"hostile.duplicate_pack_id_refuses_both")
	var crowd: Array = []
	for i: int in spec.limit("max_packs") + 2:
		crowd.append(_make_pack("crowd", "pack_%03d" % i, {}))
	DataPacks.configure({"pack_dirs": crowd})
	_check(DataPacks.layers().size() == spec.limit("max_packs") + 1 and _events(DataPacks.report(), "reject").size() == 2,
			"hostile.pack_cap")
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 5
func _test_discovery() -> void:
	var mods := _tmp.path_join("mods")
	_copy_tree(_tool_dir.path_join("examples/example_pack"), mods.path_join("example_pack"))
	_copy_tree(_tool_dir.path_join("tests/fixtures/second_pack"), mods.path_join("second_pack"))
	DataPacks.configure({"mods_dir": mods})
	_check(not DataPacks.is_active(), "discover.no_enabled_json_no_packs")
	_write(mods.path_join("enabled.json"), JSON.stringify({"format": "realm-pack-enabled/1",
			"enabled": ["example_pack", "ghost_pack", "../second_pack", 7, "example_pack"]}))
	DataPacks.configure({"mods_dir": mods})
	var ids := DataPacks.layers().map(func(l: Dictionary) -> String: return String(l["id"]))
	_check(ids == ["core", "pack:example_pack"], "discover.only_listed_packs", str(ids))
	var notes := _events(DataPacks.report(), "reject")
	_check(notes.size() == 1 and String(notes[0]["reason"]) == "enabled pack 'ghost_pack' has no folder", "discover.ghost_pack_reported")
	_check(_ids((DataPacks.load_json("ai/wildlife.json") as Dictionary)["animals"]).has("hare"), "discover.pack_is_live")

	OS.set_environment("REALM_NO_MODS", "1")
	DataPacks.configure({"mods_dir": mods})
	_check(not DataPacks.is_active(), "discover.no_mods_env_turns_packs_off")
	OS.set_environment("REALM_NO_MODS", "")
	DataPacks.configure({"mods_dir": mods, "no_mods": true})
	_check(not DataPacks.is_active(), "discover.no_mods_option")

	OS.set_environment("REALM_MODS_DIR", mods)
	DataPacks.reset()
	_check(DataPacks.mods_dir() == mods and DataPacks.is_active(), "discover.mods_dir_env")
	OS.set_environment("REALM_MODS_DIR", "")
	DataPacks.reset()
	_check(DataPacks.mods_dir() == "user://mods" and not DataPacks.is_active(), "discover.default_is_user_mods_and_empty")

	_write(mods.path_join("enabled.json"), "{broken")
	DataPacks.configure({"mods_dir": mods})
	_check(not DataPacks.is_active() and int(DataPacks.report()["errors"]) == 1, "discover.broken_enabled_json_loads_nothing")
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 6
func _test_theme_layer() -> void:
	var data := _tmp.path_join("data_theme")
	_copy_tree(DataRoot.path("packs"), data.path_join("packs"))
	_copy_tree(DataRoot.path("ai"), data.path_join("ai"))
	_write(data.path_join("themes/stoneage/overrides/ai/valley_clock.json"), "{\"time_scale\": 7, \"theme_only\": true}")
	_write(data.path_join("themes/stoneage/overrides/config/schema.json"), "{}")
	_write(data.path_join("themes/stoneage/ui/dark.json"), "{}")
	var pack := _make_pack("theme", "theme_pack", {"ai/valley_clock.json": {"time_scale": 9}})
	DataRoot.reset(data)
	DataPacks.reset()
	_check(not DataPacks.is_active(), "theme.default_theme_has_no_overrides")
	DataPacks.configure({"theme": "stoneage", "pack_dirs": [pack]})
	var ids := DataPacks.layers().map(func(l: Dictionary) -> String: return String(l["id"]))
	_check(ids == ["core", "theme:stoneage", "pack:theme_pack"], "theme.layer_order", str(ids))
	var clock := DataPacks.load_json("ai/valley_clock.json") as Dictionary
	_check(float(clock["time_scale"]) == 9.0 and bool(clock["theme_only"]), "theme.pack_wins_over_theme_over_core", _json(clock))
	var prev: Array = []
	for e: Dictionary in _events(DataPacks.report(), "set"):
		if String(e["where"]) == "time_scale":
			prev.append(String(e["previous"]))
	_check(prev == ["core", "theme:stoneage"], "theme.report_chain", str(prev))
	_check(_events(DataPacks.report(), "reject").size() == 1, "theme.cannot_override_closed_paths")
	_check(DataPacks.theme_rel("ui/dark.json") == "themes/stoneage/ui/dark.json", "theme.theme_rel")
	DataPacks.configure({"theme": "../evil"})
	_check(DataPacks.active_theme() == "fantasy", "theme.bad_theme_id_falls_back")
	DataPacks.configure({"theme": "stoneage", "no_mods": true})
	_check(float((DataPacks.load_json("ai/valley_clock.json") as Dictionary)["time_scale"]) == 7.0, "theme.overrides_alone")
	DataRoot.reset()
	DataPacks.reset()
	_check(not DataPacks.is_active(), "theme.data_root_change_is_noticed")


# ------------------------------------------------------------------------------------------------ 7
func _test_sources_are_inert() -> void:
	var banned := ["load(", "ResourceLoader", "str_to_var", "bytes_to_var", "var_to" + "_bytes", "Expression", "store_var",
			"get_var(", "GDScript.new", "OS.execute", "OS.create_process", "ClassDB.instantiate", "randi", "randf"]
	var sources := ["res://core/data_packs.gd", "res://core/packs/data_pack_spec.gd", "res://core/packs/data_pack_merge.gd",
			"res://core/packs/data_pack_scan.gd"]
	var hits := 0
	for path: String in sources:
		var text := FileAccess.get_file_as_string(path)
		_check(text.length() > 1000, "inert.source_read", path)
		for line: String in text.split("\n"):
			var code := line.split("#")[0].replace("preload(", "")
			for word: String in banned:
				if code.contains(word):
					hits += 1
					printerr("  %s: %s" % [path, line.strip_edges()])
	_check(hits == 0, "inert.no_execution_or_instantiation_calls", "hits=%d" % hits)


# ------------------------------------------------------------------------------------------------ 8
## Each migrated loader, three ways: core (no pack), with the example pack, and core again after the pack is gone.
func _test_migrated_loaders() -> void:
	var example := _tool_dir.path_join("examples/example_pack")

	# AiData (data/ai/*.json)
	DataPacks.reset()
	AiData.clear_cache()
	var core_wild := _json(AiData.load_doc("wildlife"))
	_check(core_wild == _json(DataRoot.load_core_json("ai/wildlife.json")), "loader.ai.core_identical")
	DataPacks.configure({"pack_dirs": [example]})
	AiData.clear_cache()
	var wild := AiData.load_doc("wildlife")
	_check(_ids(wild["animals"]).has("hare") and not _ids(wild["animals"]).has("crow"), "loader.ai.sees_pack_rows")
	_check(_json(AiData.load_doc("mounts")) == _json(DataRoot.load_core_json("ai/mounts.json")), "loader.ai.untouched_file_identical")
	_check(String(AiData.load_doc("example_pack_notes").get("schema", "")) == "example-pack-notes/1", "loader.ai.sees_pack_file")
	DataPacks.reset()
	AiData.clear_cache()
	_check(_json(AiData.load_doc("wildlife")) == core_wild, "loader.ai.core_again_without_pack")
	AiData.clear_cache()

	# WorldGrammar (data/world/*.json) reads its two documents through DataPacks.
	var vig0 := DataRoot.load_core_json(WorldGrammar.CATALOGUE_REL) as Dictionary
	var first_type := String(vig0["types"][0]["name"])
	var vig_pack := _make_pack("loaders", "vignette_pack", {"world/roadside_vignettes.json": {"types": [
		{"name": first_type, "$pack": "remove"}]}})
	DataPacks.configure({"pack_dirs": [vig_pack]})
	var vig := DataPacks.load_json(WorldGrammar.CATALOGUE_REL) as Dictionary
	_check((vig["types"] as Array).size() == (vig0["types"] as Array).size() - 1
			and String(vig["types"][0]["name"]) != first_type, "loader.world_grammar.keyed_by_name")
	_check(FileAccess.get_file_as_string("res://world/grammar/world_grammar.gd").contains("DataPacks.load_json(CATALOGUE_REL)"),
			"loader.world_grammar.reads_through_resolver")
	DataPacks.reset()

	# NoticeFeed (data/surfacing/channels.json)
	var feed0 := NoticeFeed.new()
	var count0 := int(feed0.load_channels()["count"])
	var chan0 := DataRoot.load_core_json("surfacing/channels.json") as Dictionary
	var deed_key := String((chan0["deeds"] as Dictionary).keys()[0])
	var chan_pack := _make_pack("loaders", "channel_pack", {"surfacing/channels.json": {"deeds": {deed_key: {"$pack": "remove"}}}})
	DataPacks.configure({"pack_dirs": [chan_pack]})
	var feed1 := NoticeFeed.new()
	var res1 := feed1.load_channels()
	_check(bool(res1["ok"]) and int(res1["count"]) == count0 - 1, "loader.notice_feed.sees_pack_removal",
			"%d vs %d" % [int(res1["count"]), count0])
	DataPacks.reset()
	var feed2 := NoticeFeed.new()
	_check(int(feed2.load_channels()["count"]) == count0, "loader.notice_feed.core_again_without_pack")

	# MatterRegistry.read_json (magic, monsters and crafting materials; data/magic/* through MagicData)
	var reg0 := MatterRegistry.new().load_all()
	var count_before := reg0.count()
	var stone := ((DataRoot.load_core_json("magic/materials.json") as Dictionary)["materials"] as Array)[0] as Dictionary
	var glass := stone.duplicate(true)
	glass["name"] = "pack_glass"
	var mat_pack := _make_pack("loaders", "matter_pack", {
		"magic/materials.json": {"materials": [glass]},
		"magic/spells.json": {"spells": [{"id": "kindle", "will_cost": 7}]},
	})
	DataPacks.configure({"pack_dirs": [mat_pack]})
	var reg1 := MatterRegistry.new().load_all()
	_check(reg1.has("pack_glass") and reg1.count() == count_before + 1, "loader.matter.sees_pack_material",
			"%d vs %d" % [reg1.count(), count_before])
	var spells := (MatterRegistry.read_json("magic/spells.json") as Dictionary)["spells"] as Array
	_check(float(_row(spells, "kindle")["will_cost"]) == 7.0, "loader.matter.read_json_layered")
	_check(_json(MatterRegistry.read_json("magic/forms.json")) == _json(DataRoot.load_core_json("magic/forms.json")),
			"loader.matter.untouched_file_identical")
	DataPacks.reset()
	var reg2 := MatterRegistry.new().load_all()
	_check(not reg2.has("pack_glass") and reg2.count() == count_before, "loader.matter.core_again_without_pack")

	# MonsterData (data/monsters/*.json)
	var md0 := MonsterData.new()
	var md0_res := md0.load_all()
	var species0 := md0.species.size()
	var sp_doc := DataRoot.load_core_json("monsters/species.json") as Dictionary
	var first_species := String((sp_doc["species"] as Dictionary).keys()[0])
	var beast := ((sp_doc["species"] as Dictionary)[first_species] as Dictionary).duplicate(true)
	var mon_pack := _make_pack("loaders", "monster_pack", {"monsters/species.json": {"species": {"pack_beast": beast}}})
	DataPacks.configure({"pack_dirs": [mon_pack]})
	var md1 := MonsterData.new()
	var md1_res := md1.load_all()
	_check(bool(md1_res["ok"]) == bool(md0_res["ok"]) and md1.species.has("pack_beast") and md1.species.size() == species0 + 1,
			"loader.monsters.sees_pack_species", "%d vs %d" % [md1.species.size(), species0])
	_check(_json(md1.lairs) == _json(md0.lairs), "loader.monsters.untouched_file_identical")
	DataPacks.reset()
	var md2 := MonsterData.new()
	md2.load_all()
	_check(_json(md2.species) == _json(md0.species), "loader.monsters.core_again_without_pack")

	# PeopleData.data (data/dialogue/*.json and the theme's dialogue and culture files)
	PeopleData._cache.clear()
	var topics0 := _json(PeopleData.data("dialogue/topics.json"))
	_check(topics0 == _json(DataRoot.load_core_json("dialogue/topics.json")), "loader.people.core_identical")
	var first_bark := String(((DataRoot.load_core_json("dialogue/barks.json") as Dictionary)["triggers"] as Array)[0]["id"])
	var first_topic := String(((DataRoot.load_core_json("dialogue/topics.json") as Dictionary)["topics"] as Array)[0]["id"])
	var talk_pack := _make_pack("loaders", "talk_pack", {
		"dialogue/barks.json": {"triggers": [{"id": first_bark, "$pack": "remove"}]},
		"dialogue/topics.json": {"topics": [{"id": first_topic, "$pack": "remove"}]}})
	DataPacks.configure({"pack_dirs": [talk_pack]})
	PeopleData._cache.clear()
	_check(not _ids((PeopleData.data("dialogue/barks.json") as Dictionary)["triggers"]).has(first_bark), "loader.people.sees_pack_removal")
	# Conversation topics are named one by one in the game's code: that list only grows.
	_check(_ids((PeopleData.data("dialogue/topics.json") as Dictionary)["topics"]).has(first_topic), "loader.people.fixed_rows_stay")
	_check(_json(PeopleData.data("dialogue/voice.json")) == _json(DataRoot.load_core_json("dialogue/voice.json")),
			"loader.people.untouched_file_identical")
	DataPacks.reset()
	PeopleData._cache.clear()
	_check(_json(PeopleData.data("dialogue/topics.json")) == topics0, "loader.people.core_again_without_pack")
	PeopleData._cache.clear()

	# CombatData.file (data/combat/*.json)
	CombatData._cache.clear()
	var perks0 := _json(CombatData.combat("perks"))
	_check(perks0 == _json(DataRoot.load_core_json("combat/perks.json")), "loader.combat.core_identical")
	var first_perk := String(((DataRoot.load_core_json("combat/perks.json") as Dictionary)["perks"] as Array)[0]["id"])
	var perk_pack := _make_pack("loaders", "perk_pack", {
		"combat/perks.json": {"perks": [{"id": first_perk, "pack_note": "tuned"}, {"id": "perk.pack.extra", "family": "blade"}]},
		"config/schema.json": {"knobs": []},
	})
	DataPacks.configure({"pack_dirs": [perk_pack]})
	CombatData._cache.clear()
	var perks := CombatData.combat("perks")["perks"] as Array
	_check(String(_row(perks, first_perk).get("pack_note", "")) == "tuned" and _ids(perks).back() == "perk.pack.extra",
			"loader.combat.sees_pack_rows")
	_check(_json(CombatData.file("config/schema.json")) == _json(DataRoot.load_core_json("config/schema.json")),
			"loader.combat.config_stays_closed")
	DataPacks.reset()
	CombatData._cache.clear()
	_check(_json(CombatData.combat("perks")) == perks0, "loader.combat.core_again_without_pack")
	CombatData._cache.clear()

	# The crafting / quests family: CraftingData, CcData, SgData, QuestData, M5QuestCatalog.
	_check(DataPacks.rel_of(DataRoot.path("crafting/materials.json")) == "crafting/materials.json"
			and DataPacks.rel_of("/etc/passwd") == "" and DataPacks.rel_of(DataRoot.dir() + "/../x.json") == "",
			"loader.rel_of")
	var mats := (DataRoot.load_core_json("crafting/materials.json") as Dictionary)["materials"] as Array
	var first_mat := String(mats[0]["id"])
	var new_mat := (mats[0] as Dictionary).duplicate(true)
	new_mat["id"] = "pack_alloy"
	new_mat.erase("matter")
	var templates := (DataRoot.load_core_json("quests/story_templates.json") as Dictionary)["templates"] as Array
	var last_template := String(templates.back()["id"])
	var craft_pack := _make_pack("loaders", "craft_pack", {
		"crafting/materials.json": {"materials": [new_mat, {"id": first_mat, "pack_note": "tuned"}]},
		"quests/story_templates.json": {"templates": [{"id": last_template, "$pack": "remove"}]},
	})
	var cd0 := CraftingData.new()
	var cc0 := CcData.new()
	var sg0 := SgData.new()
	sg0.load_all()
	var qd0 := QuestData.new()
	qd0.load_all()
	var qc0 := M5QuestCatalog.new()
	qc0.load_all()
	DataPacks.configure({"pack_dirs": [craft_pack]})
	var cd1 := CraftingData.new()
	_check(cd1.materials.has("pack_alloy") and cd1.materials.size() == cd0.materials.size() + 1
			and String((cd1.materials[first_mat] as Dictionary).get("pack_note", "")) == "tuned", "loader.crafting.sees_pack_rows")
	_check(_json(cd1.ingredients) == _json(cd0.ingredients), "loader.crafting.untouched_file_identical")
	var cc1 := CcData.new()
	_check(cc1.materials.has("pack_alloy") and cc1.materials.size() == cc0.materials.size() + 1, "loader.crime.sees_pack_rows")
	var sg1 := SgData.new()
	sg1.load_all()
	_check(sg1.materials_by_id.has("pack_alloy") and sg1.materials_by_id.size() == sg0.materials_by_id.size() + 1,
			"loader.gather.sees_pack_rows")
	var qd1 := QuestData.new()
	qd1.load_all()
	_check(qd0.story_templates.has(last_template) and not qd1.story_templates.has(last_template)
			and qd1.story_templates.size() == qd0.story_templates.size() - 1, "loader.quests.sees_pack_removal")
	_check(_json(qd1.dark_templates) == _json(qd0.dark_templates), "loader.quests.untouched_file_identical")
	var qc1 := M5QuestCatalog.new()
	qc1.load_all()
	_check(qc0.story_templates.has(last_template) and not qc1.story_templates.has(last_template)
			and qc1.story_templates.size() == qc0.story_templates.size() - 1, "loader.quest_catalog.sees_pack_removal")
	DataPacks.reset()
	_check(_json(CraftingData.new().materials) == _json(cd0.materials), "loader.crafting.core_again_without_pack")
	_check(_json(CcData.new().materials) == _json(cc0.materials), "loader.crime.core_again_without_pack")
	var qd2 := QuestData.new()
	qd2.load_all()
	_check(_json(qd2.story_templates) == _json(qd0.story_templates), "loader.quests.core_again_without_pack")


# ------------------------------------------------------------------------------------------------ 9
func _reason_of(doc: Variant, spec: DataPackSpec) -> String:
	return DataPackMerge.check_content(doc, spec)


func _test_hardening() -> void:
	var spec := DataPackSpec.from_doc(DataRoot.load_core_json(DataPackSpec.SPEC_REL))

	# The no-pack path is the plain core read: a data folder with NO rule file still serves every document, and
	# the resolver's built-in theme constants equal the rule file's (they exist so that file is not needed).
	var bare := _tmp.path_join("data_bare")
	_copy_tree(DataRoot.path("ai"), bare.path_join("ai"))
	DataRoot.reset(bare)
	DataPacks.reset()
	_check(not DataPacks.is_active() and DataPacks.load_json("packs/registries.json") == null, "fast.no_rule_file_needed")
	_check(_json(DataPacks.load_json("ai/wildlife.json")) == _json(DataRoot.load_core_json("ai/wildlife.json")), "fast.core_read_without_rules")
	_check(DataPacks.list_json("ai").has("wildlife.json") and DataPacks.fingerprint() == "", "fast.listing_without_rules")
	var lost_rules := _make_pack("fast", "any_pack", {"ai/wildlife.json": {"animals": []}})
	DataPacks.configure({"pack_dirs": [lost_rules]})
	_check(not DataPacks.is_active() and int(DataPacks.report()["errors"]) == 1, "fast.pack_without_rules_loads_nothing")
	DataRoot.reset()
	DataPacks.reset()
	_check(DataPacks.DEFAULT_THEME == String(spec.theme["default"]) and DataPacks.THEME_DIR == String(spec.theme["dir"])
			and DataPacks.OVERRIDES_DIR == String(spec.theme["overrides_dir"])
			and DataPacks.ENABLED_FILE == String(spec.pack["enabled_file"]), "fast.constants_match_rule_file")
	var ids_ok := true
	for id: String in ["fantasy", "ab", "a_1", "1ab", "Abc", "a-b", "abc", "a" .repeat(32), "a".repeat(33), "../x", "_ab", "ab_"]:
		ids_ok = ids_ok and DataPacks._plain_id(id) == spec.is_theme_id(id) and spec.is_theme_id(id) == spec.is_pack_id(id)
	_check(ids_ok, "fast.plain_id_equals_rule_patterns")
	var src := FileAccess.get_file_as_string("res://core/data_packs.gd")
	var fast := src.substr(src.find("static func load_json"), 400)
	_check(fast.contains("if _layers.is_empty() or not has_overlay(rel):\n\t\treturn DataRoot.load_core_json(rel)"), "fast.load_json_is_core_read")

	# Paths hidden inside strings (twin of test_string_rule in tools/mod_lint/tests).
	var bad := ["RES://x.gd", " res://x", "a uid://b", "x [img=32]a.png[/img]", "[Font name=a]", "..", "a/../b",
			"a\\..\\b", "/usr/bin", "\\\\server\\share", "d:/x", "user://mods/p/x.json", "file:///etc/passwd",
			"fonts/evil.tres", "evil.ttf", "mods/x/Evil.TTF", "payload.gd", "a.GDExtension", "[dropcap font=a]", "[URL=https://x]"]
	var good := ["res://fonts/Cinzel-Regular.ttf", "wait...", "either.. or", "a/b", "/", "/ per day", "d: x", "3:1", "see valley_world.gd", "gear.fiber",
			"wpn.blade.arming", "combat/group_fights.json", "[b]bold[/b]"]
	var str_ok := true
	for t: String in bad:
		if _reason_of({"k": t}, spec) == "" or _reason_of({t: 1}, spec) == "":
			str_ok = false
			printerr("  accepted: " + t)
	for t: String in good:
		if _reason_of({"k": t}, spec) != "" or _reason_of({"k": [t]}, spec) != "":
			str_ok = false
			printerr("  refused: " + t)
	_check(str_ok, "strings.paths_refused_anywhere_in_text")
	_check(_reason_of({"a": INF}, spec).contains("not finite") and _reason_of({"a": [NAN]}, spec).contains("not finite"),
			"strings.numbers_must_be_finite")
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("tests/fixtures/hostile_strings")]})
	_check(_events(DataPacks.report(), "reject").size() == 7 and _events(DataPacks.report(), "add_file").size() == 1,
			"strings.fixture_pack_rejected_file_by_file")
	_check(_json(DataPacks.load_json("ai/mounts.json")) == _json(DataRoot.load_core_json("ai/mounts.json")), "strings.core_untouched")

	# One spelling per data path on every OS.
	var rel_ok := true
	for rel: String in ["ai/Wildlife.json", "AI/wildlife.json", "ai/con.json", "ai/nul.extra.json", "lpt1/x.json",
			"ai/x.json.", "ai/../ai/wildlife.json", "/ai/x.json", "ai\\x.json", "c:/ai/x.json", "res://ai/x.json",
			"user://mods/x.json", "ai//x.json", "ai/x.gd", "ai/x.tres"]:
		rel_ok = rel_ok and spec.safe_rel(rel) != ""
	for rel: String in ["ai/wildlife.json", "ai/console.json", "themes/fantasy/ui/dark.json"]:
		rel_ok = rel_ok and spec.safe_rel(rel) == ""
	_check(rel_ok, "paths.one_spelling_on_every_os")
	var is_win := OS.get_name() == "Windows"
	var case_files := {"ai/Wildlife.json": {"animals": []}, "ai/fine.json": {}}
	if not is_win:
		case_files["ai/aux.json"] = {}
	var cased := _make_pack("paths", "case_pack", case_files)
	var cinfo := DataPackScan.scan_pack(cased, spec)
	var want_rej := 1 if is_win else 2
	_check(cinfo.ok and cinfo.files.keys() == ["ai/fine.json"] and cinfo.rejected.size() == want_rej
			and spec.safe_rel("ai/aux.json") != "", "paths.mixed_case_and_device_names_rejected",
			str(cinfo.files.keys()))
	# No query, however it is spelled, reaches outside data/ through the resolver.
	DataPacks.configure({"pack_dirs": [cased]})
	_check(not DataPacks.has_overlay("../mods/x.json") and not DataPacks.has_overlay("ai/Wildlife.json"), "paths.odd_queries_have_no_overlay")
	DataPacks.reset()

	# A flood of stray files refuses the pack instead of filling the report.
	var flood := _make_pack("flood", "flood_pack", {})
	DirAccess.make_dir_recursive_absolute(flood.path_join("notes"))
	for i: int in spec.limit("max_entries_per_pack") + 1:
		var f := FileAccess.open(flood.path_join("notes/n%05d.txt" % i), FileAccess.WRITE)
		f.close()
	var finfo := DataPackScan.scan_pack(flood, spec)
	_check(not finfo.ok and finfo.ignored.size() < 16, "limits.entry_flood_refuses_pack", str(finfo.errors))

	# Folder names are exact; the enabled list is capped.
	var mods := _tmp.path_join("mods_exact")
	_make_pack("mods_exact", "real_pack", {})
	_make_pack("mods_exact", "Shouty_pack", {})
	_write(mods.path_join("enabled.json"), JSON.stringify({"format": "realm-pack-enabled/1", "enabled": ["real_pack", "shouty_pack"]}))
	DataPacks.configure({"mods_dir": mods})
	var ids := DataPacks.layers().map(func(l: Dictionary) -> String: return String(l["id"]))
	_check(ids == ["core", "pack:real_pack"] and _events(DataPacks.report(), "reject").size() == 1, "discover.folder_name_is_exact", str(ids))
	var many: Array = []
	for i: int in spec.limit("max_enabled_ids") + 1:
		many.append("pack_%04d" % i)
	_write(mods.path_join("enabled.json"), JSON.stringify({"format": "realm-pack-enabled/1", "enabled": many}))
	DataPacks.configure({"mods_dir": mods})
	_check(not DataPacks.is_active() and int(DataPacks.report()["errors"]) == 1, "discover.enabled_list_is_capped")

	# Pack order never depends on the order folders are handed over.
	var a := _make_pack("order", "aaa_pack", {"ai/wildlife.json": {"animals": [{"id": "lynx", "spook_dist": 5}]}})
	var b := _make_pack("order", "bbb_pack", {"ai/wildlife.json": {"animals": [{"id": "lynx", "flee_speed": 9}]}})
	var prints: Array = []
	for order: Array in [[a, b], [b, a]]:
		DataPacks.configure({"pack_dirs": order})
		prints.append(DataPacks.fingerprint() + _json(DataPacks.load_json("ai/wildlife.json")) + DataPacks.report_text())
	_check(prints[0] == prints[1], "order.independent_of_folder_order")
	# ... and two packs that add the same new id is a conflict the report names.
	var rep := DataPacks.report()
	var clashes := DataPacks.conflicts(rep["events"])
	_check(int(rep["conflicts"]) == 1 and String(clashes[0]["layer"]) == "pack:bbb_pack"
			and String(clashes[0]["previous"]) == "pack:aaa_pack", "conflict.same_new_id_is_reported")
	_check(DataPacks.report_text().contains("Conflicts between packs (1):")
			and DataPacks.report_text().contains("animals  lynx: pack:bbb_pack wins over pack:aaa_pack (override)"), "conflict.report_text",
			DataPacks.report_text())
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("examples/example_pack")]})
	_check(int(DataPacks.report()["conflicts"]) == 0 and DataPacks.report_text().contains("Conflicts between packs (0):"),
			"conflict.none_with_one_pack")

	# Append-only registries: rows that saves and built-in tables refer to by position stay, in order.
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("tests/fixtures/append_only_breaker")]})
	var mats0 := _ids((DataRoot.load_core_json("crafting/materials.json") as Dictionary)["materials"])
	var mats1 := _ids((DataPacks.load_json("crafting/materials.json") as Dictionary)["materials"])
	_check(mats1.slice(0, mats0.size()) == mats0 and mats1.size() == mats0.size() + 1, "append_only.rows_and_order_kept")
	for rel: String in ["monsters/materials.json", "quests/clocks.json", "structures/_index.json"]:
		_check(_json(DataPacks.load_json(rel)) == _json(DataRoot.load_core_json(rel)), "append_only.unchanged." + rel)
	_check(_events(DataPacks.report(), "remove").is_empty() and _events(DataPacks.report(), "remove_file").is_empty(),
			"append_only.nothing_removed")
	# The material registry keeps every numeric id it had: a pack cannot shift what saved voxels mean.
	var reg_core_names: Array = []
	DataPacks.reset()
	var reg0 := MatterRegistry.new().load_all()
	for i: int in reg0.count():
		reg_core_names.append(reg0.order[i])
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("tests/fixtures/append_only_breaker")]})
	var reg1 := MatterRegistry.new().load_all()
	var stable := reg1.count() >= reg0.count()
	for i: int in reg0.count():
		stable = stable and reg1.order[i] == reg_core_names[i]
	_check(stable, "append_only.matter_ids_stable_under_pack", "%d vs %d" % [reg1.count(), reg0.count()])
	# Crafting materials load before monster and magic ones: a pack's new crafting material must still come
	# after every built-in one, and a pack cannot rename a built-in material away.
	var first := ((DataRoot.load_core_json("crafting/materials.json") as Dictionary)["materials"] as Array)[0] as Dictionary
	var fresh := first.duplicate(true)
	fresh["id"] = "matter_pack.star_iron"
	fresh["matter"] = {"name": "pack_star_iron", "base": String((first["matter"] as Dictionary).get("base", "iron")), "props": {"density": 9.0}}
	var shift_pack := _make_pack("matter", "shift_pack", {"crafting/materials.json": {"materials": [fresh]}})
	DataPacks.configure({"pack_dirs": [shift_pack]})
	var reg2 := MatterRegistry.new().load_all()
	var kept := reg2.count() == reg0.count() + 1 and reg2.id_of("pack_star_iron") == reg0.count()
	for i: int in reg0.count():
		kept = kept and reg2.order[i] == reg_core_names[i]
	_check(kept, "append_only.new_crafting_material_gets_the_next_free_id", "id %d of %d" % [reg2.id_of("pack_star_iron"), reg2.count()])
	DataPacks.reset()

	# Remove is not a cascade: the row goes, rows that refer to it stay as written, no other file is touched.
	var gone := _make_pack("refs", "remove_pack", {"ai/wildlife.json": {"animals": [{"id": "deer", "$pack": "remove"}]}})
	DataPacks.configure({"pack_dirs": [gone]})
	_check(Array(DataPacks.touched()) == ["ai/wildlife.json"] and not _ids((DataPacks.load_json("ai/wildlife.json") as Dictionary)["animals"]).has("deer"),
			"remove.only_the_named_row")
	DataPacks.reset()

	# First use from several threads: each sees the whole layer set, never a half-built one.
	var pack := _tool_dir.path_join("examples/example_pack")
	var seen := []
	var lock := Mutex.new()
	for round: int in 6:
		DataPacks.configure({"pack_dirs": [pack]})
		var threads: Array = []
		for t: int in 4:
			var th := Thread.new()
			th.start(func() -> void:
				var doc := DataPacks.load_json("ai/wildlife.json") as Dictionary
				var ok := _ids(doc["animals"]).has("hare") and DataPacks.layers().size() == 2
				lock.lock()
				seen.append(ok)
				lock.unlock())
			threads.append(th)
		for th: Thread in threads:
			th.wait_to_finish()
	_check(seen.size() == 24 and not seen.has(false), "threads.first_use_is_whole", str(seen.count(false)))
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 10
func _clear_loader_caches() -> void:
	AiData.clear_cache()
	CultureDress.set_dir("")
	UiSkin.clear_cache()
	StructureRegistry.clear_cache()
	InteriorKitAssembler.clear_cache()
	PeopleData._cache.clear()


func _test_more_loaders() -> void:
	DataPacks.reset()
	_clear_loader_caches()
	var biome_ids := BiomeLoader.canonical_biome_ids()
	var biome_id := String(biome_ids[0])
	var biome_rel := "biomes/%s.json" % biome_id
	var new_biome := (DataRoot.load_core_json(biome_rel) as Dictionary).duplicate(true)
	new_biome["id"] = "pack_fen"
	var culture := (DataRoot.load_core_json("cultures/hearthfolk.json") as Dictionary).duplicate(true)
	culture["id"] = "pack_folk"
	var skin := (DataRoot.load_core_json("themes/fantasy/ui/neutral.json") as Dictionary).duplicate(true)
	skin["id"] = "pack_skin"
	var types_dir := DataRoot.path("structures/types")
	var group_file := String(DataPacks.list_json("structures/types")[0])
	var group_rel := "structures/types/" + group_file
	var type_id := String(((DataRoot.load_core_json(group_rel) as Dictionary)["types"] as Array)[0]["id"])
	var people_before := CultureDress.people_cultures().size()
	var catalog_before := StructureRegistry.load_catalog().size()
	var symbols_before := (TextGrammar.new().symbols as Dictionary).size()

	var pack := _make_pack("more", "loader_pack", {
		biome_rel: {"tagline": "pack tagline"},
		"biomes/pack_fen.json": new_biome,
		"cultures/pack_folk.json": culture,
		"themes/fantasy/ui/pack_skin.json": skin,
		group_rel: {"types": [{"id": type_id, "pack_note": 7}]},
		"structures/_vocab.json": {"rooms": {"pack_room": {"doc": "a room from a pack"}}},
		"themes/fantasy/dialogue/pack_lines.json": {"symbols": {"pack_symbol": ["well met"]}},
		"monsters/sim_responses.json": {"pack_marker": 1},
		"audio/sound_requests.json": {"pack_marker": 1},
		"cultures/_shared.json": {"pack_marker": 1},
	})
	DataPacks.configure({"pack_dirs": [pack]})
	_clear_loader_caches()
	_check(int(DataPacks.report()["errors"]) == 0, "more.pack_is_clean", DataPacks.report_text())

	# DataRoot.load_json: every direct call site reads through the layers; load_core_json never does.
	_check(int((DataRoot.load_json("audio/sound_requests.json") as Dictionary).get("pack_marker", 0)) == 1, "more.data_root.layered")
	_check(int((DataRoot.load_json(DataRoot.path("audio/sound_requests.json")) as Dictionary).get("pack_marker", 0)) == 1,
			"more.data_root.absolute_path_layered")
	_check(not (DataRoot.load_core_json("audio/sound_requests.json") as Dictionary).has("pack_marker"), "more.data_root.core_read_is_core")
	_check(_json(DataRoot.load_json("ai/mounts.json")) == _json(DataRoot.load_core_json("ai/mounts.json")), "more.data_root.untouched_identical")
	_check(_json(DataRoot.load_json("res://matter/data/base_materials.json")) == _json(DataRoot.load_core_json("res://matter/data/base_materials.json")),
			"more.data_root.res_paths_never_layered")

	# BiomeLoader, M4BiomeData
	_check(String(BiomeLoader._read_json_file(DataRoot.path(biome_rel))["tagline"]) == "pack tagline", "more.biome_loader.override")
	_check(String(BiomeLoader._read_json_file(DataRoot.path("biomes/pack_fen.json")).get("id", "")) == "pack_fen", "more.biome_loader.new_file")
	_check(String(M4BiomeData._read_json(DataRoot.path(biome_rel))["tagline"]) == "pack tagline", "more.m4_biome_data.override")
	_check(DataPacks.file_exists(DataRoot.path("biomes/pack_fen.json")) and not FileAccess.file_exists(DataRoot.path("biomes/pack_fen.json")),
			"more.file_exists_sees_pack_file")
	# CultureDress (lists the folder)
	_check(CultureDress.people_cultures().has(&"pack_folk") and CultureDress.people_cultures().size() == people_before + 1,
			"more.culture_dress.lists_pack_culture", str(CultureDress.people_cultures().size()))
	_check(String(CultureDress.get_culture(&"pack_folk").get("id", "")) == "pack_folk", "more.culture_dress.reads_pack_culture")
	# UiSkin
	_check(UiSkin.resolve_skin_id("", {"skin_id": "pack_skin"}) == "pack_skin", "more.ui_skin.resolves_pack_skin",
			UiSkin.resolve_skin_id("", {"skin_id": "pack_skin"}))
	_check(String(UiSkin.get_skin_spec("pack_skin").get("source", "")) == "data_json", "more.ui_skin.loads_pack_skin")
	# StructureRegistry (index + listed group files)
	var cat := StructureRegistry.load_catalog()
	_check(cat.size() == catalog_before and int((cat[StringName(type_id)]["type_def"] as Dictionary).get("pack_note", 0)) == 7,
			"more.structure_registry.sees_pack_row", "%d vs %d" % [cat.size(), catalog_before])
	_check(not DataPacks.lists_differ(DataRoot.path("ai")) and DataPacks.lists_differ(types_dir)
			and DataPacks.lists_differ(DataRoot.path("biomes")), "more.lists_differ")
	# InteriorKitAssembler
	_check(((InteriorKitAssembler.load_vocab() as Dictionary)["rooms"] as Dictionary).has("pack_room"), "more.interior_vocab.sees_pack_room")
	# TextGrammar (lists the theme's dialogue folder)
	var tg := TextGrammar.new()
	_check((tg.symbols as Dictionary).has("pack_symbol") and (tg.symbols as Dictionary).size() == symbols_before + 1,
			"more.text_grammar.sees_pack_file", "%d vs %d" % [(tg.symbols as Dictionary).size(), symbols_before])
	# SimReactor, WorldCodexModel, CottageGrammar
	_check(int(SimReactor._read_json_abs(DataRoot.path("monsters/sim_responses.json")).get("pack_marker", 0)) == 1, "more.sim_reactor.layered")
	_check(int((WorldCodexModel._read_json_abs(DataRoot.dir(), "cultures/_shared.json") as Dictionary).get("pack_marker", 0)) == 1,
			"more.codex.layered")
	_check(int(CottageGrammar._load("cultures/_shared.json").get("pack_marker", 0)) == 1, "more.cottage_grammar.layered")
	# A loader given its own data folder is never layered.
	var own := _tmp.path_join("own_data")
	_copy_tree(DataRoot.path("structures"), own.path_join("structures"))
	_check(DataPacks.overlaid_rel(own.path_join("structures/_vocab.json")) == ""
			and not ((InteriorKitAssembler.load_vocab(own) as Dictionary)["rooms"] as Dictionary).has("pack_room"), "more.own_folder_is_not_layered")

	DataPacks.reset()
	_clear_loader_caches()
	_check(CultureDress.people_cultures().size() == people_before and not CultureDress.people_cultures().has(&"pack_folk"),
			"more.culture_dress.core_again")
	_check(UiSkin.resolve_skin_id("", {"skin_id": "pack_skin"}) == "neutral", "more.ui_skin.core_again")
	_check(not (StructureRegistry.load_catalog()[StringName(type_id)]["type_def"] as Dictionary).has("pack_note"), "more.structure_registry.core_again")
	_check((TextGrammar.new().symbols as Dictionary).size() == symbols_before, "more.text_grammar.core_again")
	_check(not ((InteriorKitAssembler.load_vocab() as Dictionary)["rooms"] as Dictionary).has("pack_room"), "more.interior_vocab.core_again")
	_check(not BiomeLoader._read_json_file(DataRoot.path(biome_rel)).get("tagline", "") == "pack tagline", "more.biome_loader.core_again")
	_check(DataPacks.files_at(DataRoot.path("cultures")) == DirAccess.get_files_at(DataRoot.path("cultures")), "more.files_at_is_engine_listing")

	# theme_rel: the active theme's file, or the default theme's when the active theme does not ship it.
	var data := _tmp.path_join("data_theme_rel")
	_write(data.path_join("themes/fantasy/ui/dark.json"), "{}")
	_write(data.path_join("themes/fantasy/ui/neutral.json"), "{}")
	_write(data.path_join("themes/stoneage/ui/dark.json"), "{}")
	DataRoot.reset(data)
	DataPacks.configure({"theme": "stoneage"})
	_check(DataPacks.theme_rel("ui/dark.json") == "themes/stoneage/ui/dark.json"
			and DataPacks.theme_rel("ui/neutral.json") == "themes/fantasy/ui/neutral.json", "more.theme_rel_falls_back_to_default")
	DataRoot.reset()
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 11
## An independent read of a file under the data root: no DataRoot.load_*, no DataPacks.
func _raw(rel: String) -> Variant:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(DataRoot.dir().path_join(rel))) != OK:
		return null
	return parser.data


## One digest over many documents: the text of each as parsed (key order kept) and its typed canonical hash.
func _tree_digest(rels: Array[String], read: Callable) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for rel: String in rels:
		var doc: Variant = read.call(rel)
		h.update(("%s\n%s\n%s\n" % [rel, _json(doc), RealmRng.hash_variant(doc)]).to_utf8_buffer())
	return h.finish().hex_encode()


func _test_identity() -> void:
	DataPacks.reset()
	var files := _all_data_files()
	var raw := func(rel: String) -> Variant: return _raw(rel)
	var through_root := func(rel: String) -> Variant: return DataRoot.load_json(rel)
	var through_packs := func(rel: String) -> Variant: return DataPacks.load_json(rel)
	var want := _tree_digest(files, raw)
	_check(RealmRng.hash_variant({"a": 1}) != RealmRng.hash_variant({"a": 1.0}) and RealmRng.hash_variant({"a": 1}) != "",
			"identity.digest_tells_types_apart")
	_check(_json({"a": 1, "b": 2}) != _json({"b": 2, "a": 1}), "identity.digest_tells_key_order_apart")
	_check(_tree_digest(files, through_root) == want, "identity.nopack.dataroot_equals_raw_bytes", want)
	_check(_tree_digest(files, through_packs) == want, "identity.nopack.datapacks_equals_raw_bytes", want)
	print("data digest, independent read : %s (%d files)" % [want, files.size()])

	# The merge itself is the identity: a pack that lays {} over every open file changes no value, no key order
	# and no type, and reports no change. (Not over the game's world presets: a pack may add one there and touch none,
	# V173; that such a file is refused with words is test_pack_preset_e2e's S4.)
	var blank := {}
	var open_files: Array[String] = []
	var spec := DataPackSpec.from_doc(DataRoot.load_core_json(DataPackSpec.SPEC_REL))
	for rel: String in files:
		if spec.is_closed(rel) or spec.is_add_only(rel) or spec.safe_rel(rel) != "" or not (_raw(rel) is Dictionary):
			continue
		open_files.append(rel)
		blank[rel] = {}
	_check(open_files.size() >= 240 and open_files.size() <= spec.limit("max_files_per_pack"), "identity.blank_pack_covers_open_files",
			"count=%d" % open_files.size())
	DataPacks.configure({"pack_dirs": [_make_pack("identity", "blank_pack", blank)]})
	_check(DataPacks.is_active() and DataPacks.touched().size() == open_files.size(), "identity.blank_pack_is_layered")
	var overlaid := 0
	for rel: String in open_files:
		if DataPacks.has_overlay(rel):
			overlaid += 1
	_check(overlaid == open_files.size(), "identity.blank_pack_goes_through_the_merge", "%d of %d" % [overlaid, open_files.size()])
	_check(_tree_digest(files, through_root) == want, "identity.blank_pack.dataroot_equals_raw_bytes")
	_check(_tree_digest(files, through_packs) == want, "identity.blank_pack.datapacks_equals_raw_bytes")
	var rep := DataPacks.report()
	_check((rep["events"] as Array).is_empty(), "identity.blank_pack_reports_nothing", "events=%d" % (rep["events"] as Array).size())

	# A real pack: every file it does not touch is the raw bytes still; every file it touches differs or is new.
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("examples/example_pack"), _tool_dir.path_join("tests/fixtures/second_pack")]})
	var touched := DataPacks.touched()
	var others: Array[String] = []
	for rel: String in files:
		if not touched.has(rel):
			others.append(rel)
	_check(others.size() == files.size() - 3 and touched.size() == 4, "identity.example_pack_touches_four_files",
			"touched=%d others=%d" % [touched.size(), others.size()])
	_check(_tree_digest(others, through_root) == _tree_digest(others, raw), "identity.untouched_files_equal_raw_bytes")
	var changed := 0
	for rel: String in touched:
		if _json(DataRoot.load_json(rel)) != _json(_raw(rel)):
			changed += 1
	_check(changed == touched.size(), "identity.touched_files_differ", "%d of %d" % [changed, touched.size()])
	DataPacks.reset()
	_check(_tree_digest(files, through_root) == want, "identity.core_again_without_pack")


func _test_siblings_alike() -> void:
	var rows := [
		{"id": "a", "hp": 3, "tags": ["x"], "drops": [{"item": "hide", "n": 1}], "note": null,
			"parts": {"head": {"armour": 1}, "tail": {"armour": 0}}},
		{"id": "b", "hp": 4.5, "tags": [], "drops": [], "note": null, "speed": {"walk": 1}},
	]
	var shape := DataPackMerge.shape_of(rows)
	var cases := [
		[{"id": "c", "hp": 1, "tags": ["y", "z"], "drops": [{"item": "fur", "n": 2}]}, ""],
		[{"id": "c", "brand_new": {"anything": [1, "x", null]}}, ""],
		[{"id": "c", "note": "plain over null is fine"}, ""],
		[{"id": "c", "note": {"but": "not a container"}}, "'note' is object; the rows already there have null"],
		[{"id": "c", "hp": "3"}, "'hp' is text; the rows already there have number"],
		[{"id": "c", "hp": true}, "'hp' is true/false; the rows already there have number"],
		[{"id": "c", "tags": [1]}, "'tags[]' is number; the rows already there have text"],
		[{"id": "c", "drops": [{"item": "fur", "n": "two"}]}, "'drops[].n' is text; the rows already there have number"],
		[{"id": "c", "speed": {"walk": [1]}}, "'speed.walk' is list; the rows already there have number"],
		[{"id": "c", "parts": {"wing": {"armour": 2}}}, ""],
		[{"id": "c", "parts": {"wing": 2}}, "'parts.wing' is number; the rows already there have object"],
		[{"id": "c", "parts": {"wing": {"armour": "thick"}}}, "'parts.wing.armour' is text; the rows already there have number"],
	]
	var ok := 0
	for c: Array in cases:
		var got := DataPackMerge.siblings_alike(c[0], shape, DataPackMerge.ROWS_TAIL)
		if got == String(c[1]):
			ok += 1
		else:
			printerr("  siblings_alike(%s) = '%s', want '%s'" % [_json(c[0]), got, String(c[1])])
	_check(ok == cases.size(), "siblings.unit_cases", "%d of %d" % [ok, cases.size()])
	_check(DataPackMerge.siblings_alike({"x": 1}, null, DataPackMerge.ROWS_TAIL) == ""
			and DataPackMerge.siblings_alike({"x": "1"}, DataPackMerge.shape_of([]), DataPackMerge.ROWS_TAIL) == "",
			"siblings.nothing_to_compare_with_is_free")

	# In the resolver: the fixture's rows (also compared with the Python twin in section 2).
	DataPacks.configure({"pack_dirs": [_tool_dir.path_join("tests/fixtures/hostile_siblings")]})
	var animals := (DataPacks.load_json("ai/wildlife.json") as Dictionary)["animals"] as Array
	var before := (DataRoot.load_core_json("ai/wildlife.json") as Dictionary)["animals"] as Array
	_check(not _ids(animals).has("hare") and _ids(animals).has("vole"), "siblings.bad_new_row_refused_good_one_loads")
	_check(_json(_row(animals, "deer")) == _json(_row(before, "deer")) and _json(_row(animals, "red_deer")) == _json(_row(before, "red_deer")),
			"siblings.bad_override_and_bad_replace_leave_the_row")
	var named := 0
	for e: Dictionary in _events(DataPacks.report(), "reject"):
		if String(e["layer"]) == "pack:hostile_siblings" and String(e["file"]) == "ai/wildlife.json" and String(e["where"]) == "animals" \
				and ["hare", "deer", "red_deer"].has(String(e["id"])) and String(e["reason"]).contains("the rows already there have"):
			named += 1
	_check(named == 3, "siblings.each_reject_names_pack_file_row_and_reason", "named=%d" % named)
	_check(DataPacks.report_text().contains("pack:hostile_siblings  ai/wildlife.json animals  hare: 'flee_m.sneak' is text; the rows already there have number"),
			"siblings.report_line_is_readable")

	# A brand-new file is held to all of its sibling files, at every depth; a new theme's document to the default
	# theme's copy of it.
	var fen := DataRoot.load_core_json("biomes/fen.json") as Dictionary
	var deep := fen.duplicate(true)
	deep["id"] = "pack_bog"
	(deep["terrain"] as Dictionary)["relief_m"] = "steep"
	var good := fen.duplicate(true)
	good["id"] = "pack_mire"
	var nouns := DataRoot.load_core_json("themes/fantasy/quests/nouns.json") as Dictionary
	var bad_nouns := nouns.duplicate(true)
	bad_nouns["cult_doctrines"] = "none"
	DataPacks.configure({"theme": "icebound", "pack_dirs": [_make_pack("siblings", "sibling_files", {
		"biomes/pack_bog.json": deep, "biomes/pack_mire.json": good,
		"themes/icebound/quests/nouns.json": nouns, "themes/sunken/quests/nouns.json": bad_nouns})]})
	_check(DataPacks.load_json("biomes/pack_bog.json") == null and DataPacks.load_json("biomes/pack_mire.json") != null,
			"siblings.new_file_deep_mismatch_refused")
	_check(DataPacks.load_json("themes/icebound/quests/nouns.json") != null and DataPacks.load_json("themes/sunken/quests/nouns.json") == null,
			"siblings.new_theme_document_held_to_default_theme")
	var reasons: Array = _events(DataPacks.report(), "reject").map(func(e: Dictionary) -> String: return String(e["reason"]))
	reasons.sort()
	_check(reasons == ["'cult_doctrines' is text; the game's own files of this kind have object",
			"'terrain.relief_m' is text; the game's own files of this kind have number"], "siblings.new_file_reasons", str(reasons))
	DataPacks.reset()


func _test_theme_documents() -> void:
	# (1) Every document of the default theme, read from disk through the theme address: the old literal path,
	# and the raw bytes.
	DataPacks.reset()
	var subs: Array[String] = []
	for rel: String in _all_data_files("themes/fantasy"):
		subs.append(rel.trim_prefix("themes/fantasy/"))
	_check(subs.size() >= 70, "themedoc.fantasy_files_found", "count=%d" % subs.size())
	var literal := 0
	for sub: String in subs:
		if DataPacks.theme_rel(sub) == "themes/fantasy/" + sub:
			literal += 1
	_check(literal == subs.size(), "themedoc.default_theme_paths_are_the_old_literals", "%d of %d" % [literal, subs.size()])
	var raw := func(sub: String) -> Variant: return _raw("themes/fantasy/" + sub)
	var themed := func(sub: String) -> Variant: return DataPacks.theme_json(sub)
	# What lane c-theme's ThemeData.load_json becomes at its swap point.
	var swap_point := func(sub: String) -> Variant: return DataRoot.load_json(DataPacks.theme_rel(sub))
	var want := _tree_digest(subs, raw)
	_check(_tree_digest(subs, themed) == want, "themedoc.default_theme_documents_equal_raw_bytes", want)
	_check(_tree_digest(subs, swap_point) == want, "themedoc.swap_point_equals_raw_bytes")

	# (2) A second theme on disk that ships two documents: those are its own, every other one is the default
	# theme's (per file, also inside a folder the theme does ship).
	var data := _tmp.path_join("data_themedoc")
	_copy_tree(DataRoot.path("packs"), data.path_join("packs"))
	_copy_tree(DataRoot.path("themes/fantasy/quests"), data.path_join("themes/fantasy/quests"))
	_copy_tree(DataRoot.path("themes/fantasy/combat"), data.path_join("themes/fantasy/combat"))
	var nouns := DataRoot.load_core_json("themes/fantasy/quests/nouns.json") as Dictionary
	var stone := nouns.duplicate(true)
	stone["theme"] = "stoneage"
	_write(data.path_join("themes/stoneage/quests/nouns.json"), JSON.stringify(stone))
	DataRoot.reset(data)
	DataPacks.reset()
	DataPacks.set_active_theme("stoneage")
	_check(DataPacks.active_theme() == "stoneage" and not DataPacks.is_active(), "themedoc.theme_without_overrides_adds_no_layer")
	_check(String((DataPacks.theme_json("quests/nouns.json") as Dictionary)["theme"]) == "stoneage", "themedoc.active_theme_file_is_read")
	_check(DataPacks.theme_rel("quests/text_kinds.json") == "themes/fantasy/quests/text_kinds.json"
			and String((DataPacks.theme_json("quests/text_kinds.json") as Dictionary)["theme"]) == "fantasy", "themedoc.per_file_fallback_in_a_shipped_folder")
	_check(DataPacks.theme_rel("quests") == "themes/stoneage/quests" and DataPacks.theme_rel("combat") == "themes/fantasy/combat",
			"themedoc.folder_fallback")
	_check(DataPacks.theme_json("quests/no_such.json") == null, "themedoc.missing_everywhere_is_null")

	# (3) Packs over theme documents: one patches the active theme's file by key, one ships a document the theme
	# does not have on disk (so it is no longer the default theme's), one is for another theme and is skipped.
	var wounds := DataRoot.load_core_json("themes/fantasy/combat/wounds.json") as Dictionary
	var stone_wounds := wounds.duplicate(true)
	stone_wounds["theme"] = "stoneage"
	var patch := _make_pack("themedoc", "stone_patch", {
		"themes/stoneage/quests/nouns.json": {"doc": "patched by a pack"},
		"themes/stoneage/combat/wounds.json": stone_wounds})
	var foreign := _make_pack("themedoc", "other_theme", {"themes/stoneage/quests/nouns.json": {"doc": "not for this theme"}},
			{"themes": ["icebound"]})
	DataPacks.configure({"theme": "stoneage", "pack_dirs": [foreign, patch]})
	var got := DataPacks.theme_json("quests/nouns.json") as Dictionary
	_check(String(got["doc"]) == "patched by a pack" and String(got["theme"]) == "stoneage"
			and _json(got["cult_doctrines"]) == _json((_raw("themes/stoneage/quests/nouns.json") as Dictionary)["cult_doctrines"]),
			"themedoc.pack_patches_theme_document_by_key")
	_check(DataPacks.theme_rel("combat/wounds.json") == "themes/stoneage/combat/wounds.json"
			and String((DataPacks.theme_json("combat/wounds.json") as Dictionary)["theme"]) == "stoneage", "themedoc.pack_ships_a_theme_document")
	_check(DataPacks.theme_rel("combat") == "themes/stoneage/combat", "themedoc.pack_shipped_folder_is_found")
	_check(DataPacks.theme_rel("combat/weapons.json") == "themes/fantasy/combat/weapons.json", "themedoc.rest_still_falls_back")
	var ids := DataPacks.layers().map(func(l: Dictionary) -> String: return String(l["id"]))
	_check(ids == ["core", "pack:stone_patch"], "themedoc.pack_for_another_theme_is_skipped", str(ids))

	# (4) Back to the default theme through the same call the caller side makes: fantasy's own bytes again.
	DataPacks.configure({"pack_dirs": [foreign, patch]})
	DataPacks.set_active_theme("fantasy")
	_check(String((DataPacks.theme_json("quests/nouns.json") as Dictionary)["theme"]) == "fantasy"
			and _json(DataPacks.theme_json("quests/nouns.json")) == _json(_raw("themes/fantasy/quests/nouns.json")), "themedoc.default_theme_untouched_by_theme_packs")
	DataRoot.reset()
	DataPacks.reset()


func _test_cache_keys() -> void:
	var field := VoxelTerrainField.new()
	field.landscape = ValleyLandscapeBuilder.new()
	field.seed_val = 7
	DataPacks.reset()
	_check(DataPacks.content_key() == "", "cache.no_pack_key_is_empty")
	# The caches shipped in the package. ShippedCache.data_key() is the one key function; what it returns with
	# nothing layered is its owner's business ("" here, a hash of the generators' core data once the perf lane's
	# version is merged). What this lane holds it to: with no pack the default inn still finds its shipped file,
	# and the key is the same every time it is asked.
	var ship0 := {}
	for kind: String in ["field", "craft", "dungeon"]:
		ship0[kind] = Shipped.file_name(kind, "some|identity|7")
	var data0 := Shipped.data_key()
	var inn_id := Dungeon._ship_identity(DungeonSceneConfig.reference_default())
	var inn0 := Shipped.find("dungeon", inn_id)
	var lookups_on := OS.get_environment("REALM_NO_SHIPPED_CACHE") == "" and Shipped.bake_dir() == ""
	_check(data0 == Shipped.data_key() and (inn0 != "" or not lookups_on), "cache.no_pack_still_hits_the_shipped_files",
			"inn='%s' key='%s'" % [inn0, data0.substr(0, 8)])
	var craft0 := CraftJob._sources_hash()
	var field0 := field._cache_path([])
	if craft0 == "" or field0 == "":
		# REALM_NO_FIELD_CACHE, or a build without script sources: there is no cache to key.
		_check(OS.get_environment("REALM_NO_FIELD_CACHE") != "", "cache.keys_exist", "craft='%s' field='%s'" % [craft0, field0])
		return
	var pack_a := _make_pack("cache", "cache_pack", {"structures/_index.json": {"doc": "a"}})
	var pack_b := _make_pack("cache_b", "cache_pack", {"structures/_index.json": {"doc": "b"}})
	DataPacks.configure({"pack_dirs": [pack_a]})
	var key_a := DataPacks.content_key()
	var craft_a := CraftJob._sources_hash()
	var field_a := field._cache_path([])
	_check(key_a.length() == 64 and key_a == DataPacks.content_key(), "cache.pack_key_is_stable")
	_check(craft_a != "" and craft_a != craft0, "cache.craft_key_changes_with_a_pack")
	_check(field_a != "" and field_a != field0, "cache.field_key_changes_with_a_pack")
	var ship_a := {}
	var ship_moved := 0
	for kind: String in ["field", "craft", "dungeon"]:
		ship_a[kind] = Shipped.file_name(kind, "some|identity|7")
		if String(ship_a[kind]) != String(ship0[kind]) and not FileAccess.file_exists(Shipped.DIR.path_join(String(ship_a[kind]))):
			ship_moved += 1
	_check(Shipped.data_key() != data0 and Shipped.data_key() != "" and ship_moved == 3
			and Shipped.find("dungeon", inn_id) == "", "cache.a_pack_misses_every_shipped_file", "moved=%d" % ship_moved)
	var data_a := Shipped.data_key()
	# The same pack id and version with one byte of data changed: another key.
	DataPacks.configure({"pack_dirs": [pack_b]})
	_check(DataPacks.content_key() != key_a and CraftJob._sources_hash() != craft_a and field._cache_path([]) != field_a
			and Shipped.data_key() != data_a and Shipped.data_key() != data0, "cache.keys_follow_pack_content_not_pack_name")
	DataPacks.configure({"pack_dirs": [pack_a]})
	_check(DataPacks.content_key() == key_a and CraftJob._sources_hash() == craft_a and field._cache_path([]) == field_a,
			"cache.same_pack_same_keys")
	# No pack again: exactly the keys the game had before packs existed.
	DataPacks.reset()
	_check(CraftJob._sources_hash() == craft0 and field._cache_path([]) == field0, "cache.no_pack_keys_are_the_old_keys")
	_check(Shipped.file_name("field", "some|identity|7") == String(ship0["field"]) and Shipped.data_key() == data0
			and Shipped.find("dungeon", inn_id) == inn0, "cache.shipped_names_are_the_old_names_again")
	# A pack that is enabled and refused (it holds a script) is no data: the shipped files still hit.
	var refused := _make_pack("cache_refused", "cache_pack", {"structures/_index.json": {"doc": "c"}})
	_write(refused.path_join("data/structures/evil.gd"), "extends Node")
	DataPacks.configure({"pack_dirs": [refused]})
	_check(DataPacks.content_key() == "" and Shipped.data_key() == data0 and Shipped.find("dungeon", inn_id) == inn0,
			"cache.a_refused_pack_changes_no_key")
	DataPacks.reset()

	# Another theme is other data even with no layer; its key follows the bytes of its documents.
	var data := _tmp.path_join("data_cache")
	_copy_tree(DataRoot.path("packs"), data.path_join("packs"))
	_write(data.path_join("themes/stoneage/quests/nouns.json"), "{\"theme\": \"stoneage\"}")
	DataRoot.reset(data)
	DataPacks.reset()
	_check(DataPacks.content_key() == "", "cache.default_theme_key_is_empty_on_any_data_root")
	DataPacks.set_active_theme("stoneage")
	var theme_key := DataPacks.content_key()
	_check(theme_key.length() == 64 and not DataPacks.is_active(), "cache.other_theme_has_a_key")
	_write(data.path_join("themes/stoneage/quests/nouns.json"), "{\"theme\": \"stoneage\", \"more\": 1}")
	DataPacks.configure({"theme": "stoneage"})
	_check(DataPacks.content_key() != theme_key and DataPacks.content_key() != "", "cache.theme_key_follows_theme_bytes")
	DataRoot.reset()
	DataPacks.reset()


# ------------------------------------------------------------------------------------------------ 12
func _conflict_rows(rep: Dictionary) -> Array:
	var out: Array = []
	for e: Dictionary in DataPacks.conflicts(rep["events"] as Array):
		out.append("%s|%s|%s|%s|%s" % [String(e["file"]), String(e["id"]), String(e["action"]), String(e["layer"]),
				String(e["previous"])])
	return out


func _test_fifth_review() -> void:
	var fix := _tool_dir.path_join("tests/fixtures")
	# --- a row or a file put back after another pack removed it
	var undo: Array = [fix.path_join("undo_again"), fix.path_join("remover_pack"), fix.path_join("undo_pack")]
	var texts := {}
	for order: Array in [[0, 1, 2], [2, 1, 0], [1, 2, 0], [2, 0, 1]]:
		DataPacks.configure({"pack_dirs": [undo[order[0]], undo[order[1]], undo[order[2]]]})
		texts[DataPacks.report_text() + DataPacks.fingerprint() + _json(DataPacks.load_json("ai/wildlife.json"))] = true
	_check(texts.size() == 1, "undo.same_result_for_every_hand_over_order", "distinct=%d" % texts.size())
	var rep := DataPacks.report()
	_check(_conflict_rows(rep) == [
		"ai/remover_notes.json||remove_file|pack:undo_pack|pack:remover_pack",
		"ai/remover_notes.json||add_file|pack:undo_again|pack:undo_pack",
		"ai/wildlife.json|fox|add|pack:undo_pack|pack:remover_pack",
		"ai/wildlife.json|rabbit|add|pack:undo_pack|pack:remover_pack",
	] and int(rep["conflicts"]) == 4, "undo.putting_back_is_a_conflict", str(_conflict_rows(rep)))
	var animals := (DataPacks.load_json("ai/wildlife.json") as Dictionary)["animals"] as Array
	_check(_ids(animals) == ["deer", "red_deer", "crow", "fox", "rabbit", "Deer", "boar"], "undo.rows_put_back_go_to_the_end",
			str(_ids(animals)))
	_check(((DataPacks.load_json("ai/remover_notes.json") as Dictionary)["notes"] as Array) == ["Back again."]
			and DataPacks.list_json("ai").count("remover_notes.json") == 1, "undo.file_put_back")
	var warns := {}
	for e: Dictionary in rep["events"] as Array:
		if String(e["severity"]) == "warn":
			warns[String(e["id"])] = String(e["reason"])
	_check(String(warns.get("fox", "")).begins_with("pack:remover_pack removed this row; it is put back without 'flee_m'"),
			"undo.part_of_a_removed_row_is_warned_about", String(warns.get("fox", "")))
	_check(String(warns.get("birds", "")) == "nothing to remove: no such row (pack:remover_pack already removed it)",
			"undo.second_remove_names_the_first")
	_check(String(warns.get("Deer", "")).contains("differs only by letter case from the row 'deer'"), "undo.case_twin_is_warned_about")
	_check(not warns.has("rabbit") and not warns.has("boar"), "undo.whole_rows_put_back_carry_no_warning")
	var boar: Array = []
	for e: Dictionary in rep["events"] as Array:
		if String(e["id"]) == "boar":
			boar.append("%s<%s" % [String(e["action"]), String(e["previous"])])
	_check(boar == ["remove<core", "add<pack:undo_pack"], "undo.remove_then_add_in_one_pack_is_no_conflict", str(boar))
	var text := DataPacks.report_text()
	_check(text.contains("Conflicts between packs (4):")
			and text.contains("ai/wildlife.json  animals  fox: pack:undo_pack wins over pack:remover_pack (add)")
			and text.contains("ai/remover_notes.json  (whole file): pack:undo_again wins over pack:undo_pack (add file)")
			and text.contains("pack:undo_pack (after its own remove)") and not text.contains("pack:undo_pack over pack:undo_pack"),
			"undo.report_text_lists_them", text)

	# A part of a row where the rules ask for more: refused, and the reason names the pack that removed the row.
	var biome := ""
	for fn: String in DataPacks.list_json("biomes"):
		if not fn.begins_with("_"):
			biome = "biomes/" + fn
			break
	var quirk_id := String((((DataRoot.load_core_json(biome) as Dictionary)["quirks"] as Array)[0] as Dictionary)["id"])
	var qa := _make_pack("undo_q", "aaa_pack", {biome: {"quirks": [{"id": quirk_id, "$pack": "remove"}]}})
	var qb := _make_pack("undo_q", "bbb_pack", {biome: {"quirks": [{"id": quirk_id, "doc": "changed"}]}})
	DataPacks.configure({"pack_dirs": [qb, qa]})
	var rej := _events(DataPacks.report(), "reject")
	_check(rej.size() == 1 and String((rej[0] as Dictionary)["reason"])
			== "missing required key 'kind' (pack:aaa_pack removed this row, so it is a new row here and must be whole)",
			"undo.part_of_a_removed_row_is_refused_where_keys_are_required", _json(rej))
	_check(not _ids((DataPacks.load_json(biome) as Dictionary)["quirks"] as Array).has(quirk_id), "undo.refused_row_stays_removed")
	DataPacks.configure({"pack_dirs": [qb]})
	_check(_events(DataPacks.report(), "override").size() == 1 and _events(DataPacks.report(), "reject").is_empty(),
			"undo.the_same_pack_alone_is_a_plain_override")

	# A change inside a value another pack replaced whole is a change over that pack.
	var spawn := ((DataRoot.load_core_json("ai/road_traffic.json") as Dictionary)["spawn"] as Dictionary).duplicate(true)
	var spawn_key := String(spawn.keys()[0])
	var whole := spawn.duplicate(true)
	whole["$pack"] = "replace"
	var wa := _make_pack("whole", "aaa_pack", {"ai/road_traffic.json": {"spawn": whole}})
	var wb := _make_pack("whole", "bbb_pack", {"ai/road_traffic.json": {"spawn": {spawn_key: spawn[spawn_key]}}})
	for pair: Array in [[wa, wb], [wb, wa]]:
		DataPacks.configure({"pack_dirs": pair})
		_check(_conflict_rows(DataPacks.report()) == ["ai/road_traffic.json||set|pack:bbb_pack|pack:aaa_pack"],
				"conflict.inside_a_value_another_pack_replaced", str(_conflict_rows(DataPacks.report())))
	DataPacks.reset()

	# --- what a theme layer may and may not replace
	var data := _tmp.path_join("data_theme5")
	for area: String in ["packs", "ai", "quests"]:
		_copy_tree(DataRoot.path(area), data.path_join(area))
	var ov := data.path_join("themes/stoneage/overrides")
	var kind0 := String((((DataRoot.load_core_json("quests/situation_kinds.json") as Dictionary)["kinds"] as Array)[0] as Dictionary)["id"])
	_write(ov.path_join("ai/wildlife.json"), JSON.stringify({"animals": [{"id": "deer", "spook_dist": 30},
			{"id": "crow", "$pack": "remove"}, {"id": "aurochs", "spook_dist": 9}]}))
	_write(ov.path_join("config/schema.json"), "{}")
	_write(ov.path_join("packs/registries.json"), "{\"limits\": {\"max_packs\": 9999}}")
	_write(ov.path_join("themes/fantasy/quests/nouns.json"), "{\"x\": 1}")
	_write(ov.path_join("quests/situation_kinds.json"), JSON.stringify({"kinds": [{"id": kind0, "$pack": "remove"}]}))
	_write(ov.path_join("ai/evil.gd"), "extends Node")
	DataRoot.reset(data)
	DataPacks.configure({"theme": "stoneage"})
	rep = DataPacks.report()
	var th_ids := _ids((DataPacks.load_json("ai/wildlife.json") as Dictionary)["animals"] as Array)
	_check(not th_ids.has("crow") and th_ids.back() == "aurochs"
			and float(_row((DataPacks.load_json("ai/wildlife.json") as Dictionary)["animals"] as Array, "deer")["spook_dist"]) == 30.0,
			"theme5.adds_overrides_and_removes_rows_as_a_pack_does", str(th_ids))
	var refused := {}
	for e: Dictionary in _events(rep, "reject"):
		refused[String(e["file"])] = String(e["reason"])
	var closed_ok := true
	for rel: String in ["config/schema.json", "packs/registries.json", "themes/fantasy/quests/nouns.json"]:
		closed_ok = closed_ok and String(refused.get(rel, "")) == "a theme cannot override this path"
	_check(closed_ok and refused.size() == 4, "theme5.cannot_touch_closed_folders_the_rules_or_theme_documents", _json(refused))
	_check(String(refused.get("quests/situation_kinds.json", "")).contains(DataPackMerge.APPEND_ONLY_REASON)
			and _json(DataPacks.load_json("quests/situation_kinds.json")) == _json(DataRoot.load_core_json("quests/situation_kinds.json")),
			"theme5.cannot_remove_rows_of_an_append_only_registry", String(refused.get("quests/situation_kinds.json", "")))
	_check(Array(DataPacks.touched()) == ["ai/wildlife.json", "quests/situation_kinds.json"], "theme5.only_json_under_open_paths_is_layered",
			str(DataPacks.touched()))
	var th_layers := 0
	for e: Dictionary in rep["events"] as Array:
		if String(e["layer"]) != "theme:stoneage":
			th_layers += 1
	_check(th_layers == 0 and int(rep["conflicts"]) == 0, "theme5.theme_changes_are_named_and_are_not_pack_conflicts")
	var over_theme := _make_pack("theme5", "over_theme", {"ai/wildlife.json": {"animals": [{"id": "deer", "spook_dist": 31}]}})
	DataPacks.configure({"theme": "stoneage", "pack_dirs": [over_theme]})
	var chain: Array = []
	for e: Dictionary in DataPacks.report()["events"] as Array:
		if String(e["id"]) == "deer":
			chain.append(String(e["previous"]))
	_check(chain == ["core", "theme:stoneage"] and int(DataPacks.report()["conflicts"]) == 0, "theme5.a_pack_wins_over_the_theme_without_a_conflict", str(chain))
	DataRoot.reset()
	DataPacks.reset()

	# --- broken packs beside a good one: the game still gets its data, and the report says why each was dropped
	var good := _make_pack("broken", "good_pack", {"ai/wildlife.json": {"animals": [{"id": "lynx", "spook_dist": 5}]}})
	var bad_json := _make_pack("broken", "bad_json", {})
	_write(bad_json.path_join("pack.json"), "{\"format\": \"realm-pack/1\", ")
	var bad_type := _make_pack("broken", "bad_type", {})
	_write(bad_type.path_join("pack.json"), "[1, 2, 3]")
	var bad_empty := _tmp.path_join("broken/bad_empty")
	DirAccess.make_dir_recursive_absolute(bad_empty)
	var bad_script := _make_pack("broken", "bad_script", {"ai/wildlife.json": {"animals": []}})
	var planted: Array[String] = []
	for ext: String in ["tres", "tscn", "gd", "res"]:
		planted.append(bad_script.path_join("data/ai/thing." + ext))
	_write(planted[0], "[gd_resource type=\"Resource\" format=3]\n\n[resource]\n")
	_write(planted[1], "[gd_scene format=3]\n\n[node name=\"Thing\" type=\"Node\"]\n")
	_write(planted[2], "extends Node\n")
	_write(planted[3], "RSRC")
	DataPacks.configure({"pack_dirs": [bad_script, good, bad_json, bad_empty, bad_type, _tmp.path_join("broken/not_there")]})
	var layer_ids := DataPacks.layers().map(func(l: Dictionary) -> String: return String(l["id"]))
	_check(layer_ids == ["core", "pack:good_pack"], "broken.only_the_good_pack_is_a_layer", str(layer_ids))
	_check(_ids((DataPacks.load_json("ai/wildlife.json") as Dictionary)["animals"] as Array).has("lynx"), "broken.the_good_pack_still_loads")
	var why := {}
	for e: Dictionary in _events(DataPacks.report(), "reject"):
		if not why.has(String(e["layer"])):
			why[String(e["layer"])] = []
		(why[String(e["layer"])] as Array).append(String(e["reason"]))
	var named := why.keys()
	named.sort()
	_check(named == ["pack:bad_empty", "pack:bad_json", "pack:bad_script", "pack:bad_type", "pack:not_there"], "broken.every_dropped_pack_is_named", str(named))
	var all_say := true
	for k: Variant in why:
		for r: Variant in (why[k] as Array):
			all_say = all_say and String(r).begins_with("pack refused: ")
	_check(all_say, "broken.every_reason_says_the_pack_was_refused", _json(why))
	var script_reasons: Array = why.get("pack:bad_script", [])
	var four := script_reasons.size() == 4
	for ext: String in ["tres", "tscn", "gd", "res"]:
		four = four and script_reasons.has("pack refused: data/ai/thing.%s: packs are data only; .%s files are not allowed" % [ext, ext])
	_check(four, "broken.tres_tscn_gd_res_refuse_the_pack_each_by_name", str(script_reasons))
	var none_loaded := true
	for path: String in planted:
		none_loaded = none_loaded and not ResourceLoader.has_cached(path)
	_check(none_loaded, "broken.no_script_or_resource_of_a_pack_was_loaded")
	_check(str(why.get("pack:bad_json", [])).contains("pack.json is not valid JSON")
			and str(why.get("pack:bad_type", [])).contains("pack.json is not a JSON object")
			and str(why.get("pack:bad_empty", [])).contains("pack.json cannot read")
			and (why.get("pack:not_there", []) as Array) == ["pack refused: not a folder"], "broken.reasons_are_the_real_ones", _json(why))
	var fp_all := DataPacks.fingerprint()
	var text_all := DataPacks.report_text()
	_check(text_all.contains("Rejected (") and text_all.contains("pack:bad_json: pack refused: pack.json is not valid JSON"),
			"broken.report_text_says_why", text_all)
	DataPacks.configure({"pack_dirs": [good]})
	_check(fp_all != "" and fp_all == DataPacks.fingerprint(), "broken.refused_packs_are_not_in_the_fingerprint")
	# Through the mods folder, as the game finds them: a broken enabled pack, a missing one, and the good one.
	var mods := _tmp.path_join("broken_mods")
	_copy_tree(good, mods.path_join("good_pack"))
	_copy_tree(bad_script, mods.path_join("bad_script"))
	_write(mods.path_join("enabled.json"), JSON.stringify({"format": "realm-pack-enabled/1", "enabled": ["missing_pack", "bad_script", "good_pack"]}))
	DataPacks.configure({"mods_dir": mods})
	layer_ids = DataPacks.layers().map(func(l: Dictionary) -> String: return String(l["id"]))
	_check(layer_ids == ["core", "pack:good_pack"] and DataPacks.report_text().contains("enabled pack 'missing_pack' has no folder"),
			"broken.mods_folder_with_broken_and_missing_packs_still_serves_the_good_one", str(layer_ids))
	_write(mods.path_join("enabled.json"), "{\"format\": ")
	DataPacks.configure({"mods_dir": mods})
	_check(not DataPacks.is_active() and DataPacks.content_key() == ""
			and _json(DataPacks.load_json("ai/wildlife.json")) == _json(DataRoot.load_core_json("ai/wildlife.json"))
			and DataPacks.report_text().contains("enabled.json is not valid JSON"), "broken.a_broken_enabled_list_means_no_pack_and_says_so")
	DataPacks.reset()

	# --- the creature kit reads species through the resolver
	CreatureSpec.clear_cache()
	var horse0 := _json(CreatureSpec.load_species("horse"))
	var ids0 := CreatureSpec.species_ids()
	_check(horse0 == _json(_raw("creatures/horse.json")) and ids0.has("horse") and not ids0.has("aurochs"), "creature.no_pack_is_the_file")
	var first_bone := String((((_raw("creatures/horse.json") as Dictionary)["bones"] as Array)[0] as Dictionary)["name"])
	var aurochs: Dictionary = (_raw("creatures/cow.json") as Dictionary).duplicate(true)
	aurochs["id"] = "aurochs"
	# A part of a kind the game ships no example of (not a loft, a tube, a wrap or a grid): the rules read no key
	# of a part by name, so it is carried as written.
	(aurochs["parts"] as Array).append({"name": "pack_horn", "kind_of_model": "spline_sweep", "path": [[0, 1, 2], [3, 4, 5]], "radius": 0.5})
	var beasts := _make_pack("creature", "beast_pack", {
		"creatures/horse.json": {"size": 1.25, "bones": [{"name": first_bone, "pack_note": 1}]},
		"creatures/aurochs.json": aurochs,
	})
	DataPacks.configure({"pack_dirs": [beasts]})
	CreatureSpec.clear_cache()
	var horse1 := CreatureSpec.load_species("horse")
	_check(float(horse1.get("size", 0.0)) == 1.25 and int(_row(horse1["bones"] as Array, first_bone, "name").get("pack_note", 0)) == 1
			and (horse1["bones"] as Array).size() == ((_raw("creatures/horse.json") as Dictionary)["bones"] as Array).size(),
			"creature.pack_overrides_a_species_bone_by_name")
	_check(CreatureSpec.species_ids().has("aurochs") and String(CreatureSpec.load_species("aurochs").get("id", "")) == "aurochs",
			"creature.pack_adds_a_species")
	_check(String(_row(CreatureSpec.load_species("aurochs")["parts"] as Array, "pack_horn", "name").get("kind_of_model", "")) == "spline_sweep",
			"creature.a_model_kind_the_game_does_not_ship_is_carried")
	_check(_events(DataPacks.report(), "reject").is_empty(), "creature.pack_is_clean", _json(_events(DataPacks.report(), "reject")))
	DataPacks.reset()
	CreatureSpec.clear_cache()
	_check(_json(CreatureSpec.load_species("horse")) == horse0 and CreatureSpec.species_ids() == ids0, "creature.core_again_without_the_pack")
	CreatureSpec.clear_cache()

	# --- the two readers that were still plain FileAccess: the gear volumes and the valley's biome palettes
	VoxelGear.clear_cache()
	var gear0 := _json(VoxelGear.data())
	_check(gear0 == _json(_raw("combat/voxel_gear_volumes.json")), "gear.no_pack_is_the_file")
	var item0 := String(((_raw("combat/voxel_gear_volumes.json") as Dictionary)["items"] as Dictionary).keys()[0])
	var shared0 := _raw("biomes/_shared_palette.json") as Dictionary
	var group0 := String((shared0["groups"] as Dictionary).keys()[0])
	var world := VoxelWorld.new()
	var stream0: Variant = ValleyWorld._StreamBiomeLoader.new(world, DataRoot.path("biomes"))
	_check(_json(stream0._json("_shared_palette.json")) == _json(shared0) and (stream0._json("no_such_biome.json") as Dictionary).is_empty(),
			"valleybiome.no_pack_is_the_file")
	var gear_pack := _make_pack("gear", "gear_pack", {
		"combat/voxel_gear_volumes.json": {"items": {item0: {"doc": "changed by a pack"}}},
		"biomes/_shared_palette.json": {"groups": {group0: {"pack_note": "seen"}}},
	})
	DataPacks.configure({"pack_dirs": [gear_pack]})
	VoxelGear.clear_cache()
	_check(String(VoxelGear.item(item0).get("doc", "")) == "changed by a pack"
			and (VoxelGear.data()["items"] as Dictionary).size() == ((_raw("combat/voxel_gear_volumes.json") as Dictionary)["items"] as Dictionary).size(),
			"gear.pack_row_is_seen")
	var stream1: Variant = ValleyWorld._StreamBiomeLoader.new(world, DataRoot.path("biomes"))
	_check(String((((stream1._json("_shared_palette.json") as Dictionary)["groups"] as Dictionary)[group0] as Dictionary).get("pack_note", "")) == "seen",
			"valleybiome.pack_row_is_seen")
	_check(_events(DataPacks.report(), "reject").is_empty(), "gear.pack_is_clean", _json(_events(DataPacks.report(), "reject")))
	DataPacks.reset()
	VoxelGear.clear_cache()
	_check(_json(VoxelGear.data()) == gear0, "gear.core_again_without_the_pack")
	VoxelGear.clear_cache()


# ------------------------------------------------------------------------------------------------ 13
## Sixth session: the data files integration abe8c832 added have rule rows, the settlement planner's biome read is
## on the resolver, and a pack that changes terrain data (a biome) misses the shipped field files like one that
## changes prefab data (structures) does in `cache.*`.
func _test_sixth_session() -> void:
	DataPacks.reset()
	var spec := DataPackSpec.from_doc(DataRoot.load_core_json(DataPackSpec.SPEC_REL))
	for rel: String in ["ai/animal_voices.json", "ui/codex_words.json", "world/settlement_people.json",
			"world/settlement_animals.json", "world/settlement_talk.json", "world/settlement_rules.json",
			"world/journey_starts.json", "dungeons/site_kinds.json", "combat/view_framing.json",
			"world/settlement_dress.json"]:
		_check(DataRoot.load_core_json(rel) is Dictionary and spec.registry_for(rel) != null and not spec.is_closed(rel),
				"sixth.rule_row." + rel.get_file().get_basename())

	# SettlementPlanner.biome_settlement: as shipped, exactly the core file's block.
	var biome_id := String(BiomeLoader.canonical_biome_ids()[0])
	var biome_rel := "biomes/%s.json" % biome_id
	var core_biome := DataRoot.load_core_json(biome_rel) as Dictionary
	SettlementPlanner.clear_cache()
	var core_block: Dictionary = core_biome.get("settlement", {})
	_check(_json(SettlementPlanner.biome_settlement(biome_id)) == _json(core_block) and not core_block.is_empty(),
			"sixth.planner.no_pack_is_the_core_block")
	_check(SettlementPlanner.biome_settlement("no_such_biome").is_empty(), "sixth.planner.missing_biome_is_empty")
	var new_biome := core_biome.duplicate(true)
	new_biome["id"] = "pack_marsh"
	(new_biome["settlement"] as Dictionary)["layout_bias"] = "pack_marsh_bias"
	var pack := _make_pack("sixth", "planner_pack", {
		biome_rel: {"settlement": {"layout_bias": "pack_bias"}},
		"biomes/pack_marsh.json": new_biome,
	})
	DataPacks.configure({"pack_dirs": [pack]})
	SettlementPlanner.clear_cache()
	_check(int(DataPacks.report()["errors"]) == 0, "sixth.planner.pack_is_clean", DataPacks.report_text())
	var seen := SettlementPlanner.biome_settlement(biome_id)
	_check(String(seen.get("layout_bias", "")) == "pack_bias" and _json(seen.get("materials")) == _json(core_block.get("materials")),
			"sixth.planner.override_is_seen_and_the_rest_kept")
	_check(String(SettlementPlanner.biome_settlement("pack_marsh").get("layout_bias", "")) == "pack_marsh_bias",
			"sixth.planner.new_biome_is_seen")
	DataPacks.reset()
	SettlementPlanner.clear_cache()
	_check(_json(SettlementPlanner.biome_settlement(biome_id)) == _json(core_block)
			and SettlementPlanner.biome_settlement("pack_marsh").is_empty(), "sixth.planner.core_again_without_the_pack")

	# Terrain data: a pack that only changes one biome's terrain block moves every shipped name and the field key.
	var field := VoxelTerrainField.new()
	field.landscape = ValleyLandscapeBuilder.new()
	field.seed_val = 7
	var field0 := field._cache_path([])
	var data0 := Shipped.data_key()
	var name0 := Shipped.file_name("field", "some|identity|7")
	var terrain: Variant = core_biome.get("terrain")
	_check(terrain is Dictionary and not (terrain as Dictionary).is_empty(), "sixth.terrain_block_exists", biome_rel)
	if terrain is Dictionary and not (terrain as Dictionary).is_empty():
		var tkey := String((terrain as Dictionary).keys()[0])
		var tval: Variant = (terrain as Dictionary)[tkey]
		var changed: Variant = tval
		if tval is float or tval is int:
			changed = float(tval) + 1.0
		elif tval is String:
			changed = String(tval) + "_pack"
		_check(changed != tval, "sixth.terrain_value_changed", "%s = %s" % [tkey, str(tval)])
		if changed != tval:
			var tpack := _make_pack("sixth_terrain", "terrain_pack", {biome_rel: {"terrain": {tkey: changed}}})
			DataPacks.configure({"pack_dirs": [tpack]})
			var name_t := Shipped.file_name("field", "some|identity|7")
			_check(int(DataPacks.report()["errors"]) == 0 and Shipped.data_key() != data0 and name_t != name0
					and not FileAccess.file_exists(Shipped.DIR.path_join(name_t))
					and (field0 == "" or field._cache_path([]) != field0),
					"sixth.terrain_pack_misses_the_shipped_field", DataPacks.report_text())
			DataPacks.reset()
	_check(Shipped.data_key() == data0 and Shipped.file_name("field", "some|identity|7") == name0
			and field._cache_path([]) == field0, "sixth.terrain_keys_back_without_the_pack")
