extends SceneTree
## Worldgen lane check: map_layers()/cell_at() on a classic and a v2 world (old_empire seed 1). Prints MAPCHK lines;
## exits 1 on a failed check. Run through tools/gdrun.sh (see docs/prod/worldgen/RECORDS.md).

var _fail := 0


func _check(name: String, ok: bool, msg: String) -> void:
	print("MAPCHK %s %s %s" % ["PASS" if ok else "FAIL", name, msg])
	if not ok:
		_fail += 1


func _make(gen: String) -> Object:
	var ch: Object = ClassDB.instantiate("Chronicle")
	var ok: bool = false
	if gen == "classic":
		ok = bool(ch.create(DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path()))
	else:
		ok = bool(ch.create_with(DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path(), {"world.generator": gen}))
	_check("create_" + gen, ok, str(ch.get_error()) if not ok else "ok")
	return ch


func _initialize() -> void:
	var c: Object = _make("classic")
	var h0 := str(c.state_hash())
	# The year-0 golden of chronicle/tests/goldens/old_empire.golden. It moved from 0x5b9e0046949f886f on 2026-12-21, by two
	# blessed commits (61344e4ce politics.model, 64f531cf1 economy.model): a new knob is part of the hashed KNOB chunk. The
	# history did not move: event logs of every preset byte-identical before each bless (goldens/CHANGELOG.md).
	_check("classic_y0_hash", h0 == "0x70b775e428ccd866", h0)
	var lc: Dictionary = c.map_layers()
	_check("classic_layers", str(lc.get("generator", "")) == "classic" and int(lc.get("size", 0)) == 250 and (lc.get("height_m") as PackedFloat32Array).size() == 62500, "size=%d" % int(lc.get("size", 0)))
	var v: Object = _make("v2")
	var lv: Dictionary = v.map_layers()
	var ids: PackedStringArray = lv.get("biome_ids", PackedStringArray())
	var bi: PackedByteArray = lv.get("biome", PackedByteArray())
	var wa: PackedByteArray = lv.get("water", PackedByteArray())
	var seen := {}
	var rivers := 0
	for i in bi.size():
		if wa[i] == 0 or wa[i] == 3:
			if bi[i] < ids.size():
				seen[ids[bi[i]]] = true
		if wa[i] == 3:
			rivers += 1
	_check("v2_layers", str(lv.get("generator", "")) == "v2" and ids.size() >= 12 and seen.size() >= 6 and rivers > 100, "biome_ids=%d present=%d river_cells=%d" % [ids.size(), seen.size(), rivers])
	var s: Array = v.get_settlements()
	var on_water := 0
	for st in s:
		var cell: Dictionary = v.cell_at(int(st["x"]), int(st["z"]))
		if int(cell.get("water", 0)) != 0:
			on_water += 1
	_check("v2_settlements_on_land", s.size() > 0 and on_water == 0, "settlements=%d on_water=%d" % [s.size(), on_water])
	var c0: Dictionary = v.cell_at(100 * 256, 100 * 256)
	_check("v2_cell_at", c0.has("biome") and c0.has("temperature_c"), str(c0))
	var realms: Array = v.get_realms()
	var govs := {}
	var with_story := 0
	for r in realms:
		govs[str(r.get("government", ""))] = true
		if str(r.get("story", "")).length() > 20 and int(r.get("founded_year", 0)) < 0:
			with_story += 1
	_check("v2_realms_story", realms.size() >= 2 and with_story == realms.size(), "realms=%d with_story=%d govs=%s first=%s" % [realms.size(), with_story, str(govs.keys()), str(realms[0].get("story", "")) if realms.size() > 0 else ""])
	var fc: Object = ClassDB.instantiate("Chronicle")
	var fc_ok: bool = bool(fc.create_with(DataRoot.preset_path("free_cities"), 1, DataRoot.schema_path(), {"world.generator": "v2"}))
	var fc_govs := {}
	for r in fc.get_realms():
		fc_govs[str(r.get("government", ""))] = true
	_check("v2_free_cities_governments", fc_ok and fc_govs.has("free_city"), str(fc_govs.keys()))
	var kinds := {}
	var plans := 0
	for st in s:
		var js := str(v.get_site_descriptor_json(int(st["id"])))
		var parsed: Variant = JSON.parse_string(js)
		if parsed is Dictionary and (parsed as Dictionary).get("plan") is Dictionary:
			var plan: Dictionary = (parsed as Dictionary)["plan"]
			kinds[str(plan.get("kind_id", ""))] = true
			if (plan.get("structures", []) as Array).size() > 0:
				plans += 1
	_check("v2_site_plans", plans == s.size() and kinds.size() >= 3, "plans=%d/%d kinds=%s" % [plans, s.size(), str(kinds.keys())])
	v.run_years(5)
	_check("v2_runs", int(v.get_summary().get("year", 0)) == 5, str(v.get_summary().get("year", -1)))
	print("MAPCHK DONE fail=%d" % _fail)
	quit(1 if _fail > 0 else 0)
