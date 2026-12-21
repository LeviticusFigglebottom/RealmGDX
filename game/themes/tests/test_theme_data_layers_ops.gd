extends SceneTree
## B5 generic capabilities, each with a planted fault:
##   L1  ThemeData.over_default: a theme document with "layer": "over_default" is merged onto the default theme's copy
##       (dictionaries key by key, arrays replaced); a document without it is returned as it is
##   L2  QuestData under a theme with over_default quest files: the theme's quest titles and nouns, the default
##       theme's rumours for what it does not write; the default theme reads exactly what it read before
##   O1  ThemeOpRegistry.register_data_ops registers ops declared as data and runs them on a canvas (voxels written,
##       anchors, lights); planted faults: an unknown step kind and an op without steps are refused
##   O2  a pack naming `structures.data_ops` gets them through register_pack_module
##   R1  ThemeRegistry.build_default discovers the data themes (data/themes/<id>/theme.json) and lists the default first
##   godot --headless --path game --script res://themes/tests/test_theme_data_layers_ops.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	var u = U.new("theme_data_layers_ops")
	# L1
	var base := {"a": {"x": 1, "y": [1, 2]}, "b": "keep", "c": 3}
	var top := {"layer": "over_default", "a": {"y": [9]}, "c": 4, "d": "new"}
	var m: Dictionary = ThemeData.merge_over(base, top)
	u.check(m["a"]["x"] == 1 and m["a"]["y"] == [9] and m["b"] == "keep" and m["c"] == 4 and m["d"] == "new" and base["c"] == 3,
		"L1: merge_over merges dictionaries key by key, replaces arrays and values, leaves the base untouched", m)
	var plain := {"labels": {"CROWN": "x"}}
	u.check(ThemeData.over_default(plain, "chronicle/tags.json") == plain, "L1: a document without the layer key is returned as it is")
	var lay: Variant = ThemeData.over_default({"layer": "over_default", "goods_by_tag": {"food": ["planted"]}}, "quests/nouns.json")
	var fan_nouns: Dictionary = DataRoot.load_json("themes/%s/quests/nouns.json" % ThemeData.DEFAULT_ID)
	u.check(lay is Dictionary and (lay as Dictionary).get("goods_by_tag", {}).get("food", []) == ["planted"]
		and (lay as Dictionary).get("roles", {}) == fan_nouns.get("roles", {}) and not (lay as Dictionary).has("layer"),
		"L1: an over_default layer keeps the default theme's keys it does not name, and drops the layer key")

	# L2
	var theme_id := ""
	for id: String in ThemeRegistry.data_theme_ids():
		if id != ThemeData.DEFAULT_ID and FileAccess.file_exists(DataRoot.path("themes/%s/quests/text_kinds.json" % id)):
			theme_id = id
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	var q_def := QuestData.new()
	q_def.load_all()
	var raw_def: Dictionary = DataRoot.load_json("themes/%s/quests/text_kinds.json" % ThemeData.DEFAULT_ID)
	u.check(str(q_def.text_kinds) == str(raw_def), "L2: the default theme's quest text is read exactly as shipped")
	ThemeData.set_active(theme_id)
	var q_th := QuestData.new()
	q_th.load_all()
	var raw_th: Dictionary = DataRoot.load_json("themes/%s/quests/text_kinds.json" % theme_id)
	var t_title: Array = ((raw_th.get("quest_kinds", {}) as Dictionary).get("relieve_shortage", {}) as Dictionary).get("title", [])
	u.check(theme_id != "" and not t_title.is_empty() and (q_th.text_kinds.get("quest_kinds", {}) as Dictionary).get("relieve_shortage", {}).get("title", []) == t_title
		and q_th.text_kinds.get("kinds", {}) == raw_def.get("kinds", {}),
		"L2: under '%s' the quest titles are the theme's and the rumours it does not write are the default theme's" % theme_id)
	ThemeData.set_active("")

	# O1
	var ops := ThemeOpRegistry.new()
	var good := {"ops": {"t_ring": {"params": {"r": 6}, "steps": [
		{"ring": [16, 16, "$r", 2, 0, 3], "role": "stone_primary"},
		{"posts": [16, 16, 10, 4, 6, 1], "role": "wood_primary", "cap_role": "stone_primary"},
		{"box": [2, 0, 2, 4, 1, 4], "role": "soil"},
		{"line": [0, 0, 0, 8, 4, 0, 0], "role": "wood_primary"},
		{"anchor": [16, 0, 16], "name": "interior"},
		{"light": [16, 4, 16, 1.0, 5.0]}]}}}
	var reg_ok := ops.register_data_ops("t_pack", good)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(32, 32, 32))
	var c := ThemeOpRegistry.VoxelCanvas.new(vol, Vector3i(32, 32, 32), Vector3i.ZERO, Vector3i(0, 0, 1), 7, 4)
	c.load_theme_palette((DataRoot.load_json(ThemeRegistry.data_manifest_rel(theme_id)) as Dictionary).get("palettes", {}))
	var rep := ops.execute_op(&"t_ring", {"canvas": c, "params": {}})
	u.check(bool(reg_ok.ok) and reg_ok.registered == ["t_ring"] and bool(ops.get_op_meta(&"t_ring").get("data_defined", false))
		and bool(rep.get("ok", false)) and int(rep.get("voxels_written", 0)) > 0 and c.anchors.has("interior") and c.lights.size() == 1,
		"O1: a data op registers and runs (%d voxels, anchor, light)" % int(rep.get("voxels_written", 0)), rep)
	var bad_kind := ops.register_data_ops("t_pack", {"ops": {"t_bad": {"steps": [{"teleport": [1, 2, 3]}]}}})
	var no_steps := ops.register_data_ops("t_pack", {"ops": {"t_empty": {"steps": []}}})
	u.check(not bool(bad_kind.ok) and not ops.has_op(&"t_bad") and str(bad_kind.errors).contains("op_unknown_step")
		and not bool(no_steps.ok) and not ops.has_op(&"t_empty"),
		"O1: planted faults are refused (an unknown step kind, an op without steps)", [bad_kind.errors, no_steps.errors])

	# O2 + R1
	var reg := ThemeRegistry.build_default()
	var ids := reg.ordered_ids()
	u.check(ids.size() >= 2 and ids[0] == ThemeData.DEFAULT_ID and ids.has(theme_id), "R1: the default theme first, the data themes discovered", ids)
	var ops2 := ThemeOpRegistry.new()
	var mod := ops2.register_pack_module(reg.get_pack(theme_id))
	var data_ops: Array = []
	for oid: StringName in ops2.list_ops():
		if bool(ops2.get_op_meta(oid).get("data_defined", false)):
			data_ops.append(String(oid))
	u.check(bool(mod.get("ok", false)) and not data_ops.is_empty(), "O2: the data theme's structures.data_ops are registered with its pack", data_ops)
	quit(u.finish())
