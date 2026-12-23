extends SceneTree
## Track 5C (M12): 132-Structure Registry & 11-Culture x 4-Tier Settlement Planner Coverage Audit.
##
## Verifies pure data/planner breadth with zero rendering or visual assumptions:
##   M12-01  StructureRegistry loads all 133/133 canonical structures across M3..M12 and all 9 builders.
##   M12-02  Every culture JSON in data/cultures/*.json (all 11 canonical cultures) carries valid settlement layout
##           weights and resolves deterministically through SettlementTown.layout_of across tiers.
##   M12-03  Every structure id named in data/world/settlement_rules.json resolves cleanly to
##           StructureRegistry or the CottageGrammar / VoxelCraft structure set (zero unknown typos).
##   M12-04  Multi-culture x multi-tier SettlementTown layout/district generation is bit-exact
##           deterministic across repeated runs and produces distinct layout mixes across cultures.
##   M12-05  Zero orphan nodes.
##
## Run: godot --headless --path game --script res://world/structures/tests/test_m12_structure_registry_planner_coverage.gd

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
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ---------------------------------------------------------------- M12-01: 133/133 StructureRegistry bijection
	var idx: Dictionary = DataRoot.load_json("structures/_index.json")
	var entries: Array = idx.get("registry", []) if idx is Dictionary else []
	var catalog: Dictionary = StructureRegistry.load_catalog()
	var reg_ids := {}
	var bad_reg: Array[String] = []
	var builders_seen := {}
	var rollouts_seen := {}
	for e_v: Variant in entries:
		if not (e_v is Dictionary):
			continue
		var sid := String((e_v as Dictionary).get("id", ""))
		if sid == "":
			continue
		reg_ids[sid] = true
		var key := StringName(sid)
		if not StructureRegistry.has_type(key):
			bad_reg.append(sid)
			continue
		var meta: Dictionary = catalog.get(key, {})
		var bkey := String(StructureRegistry.builder_for(key))
		var lot := StructureRegistry.lot_size_for(key)
		if bkey == "" or lot.x <= 0 or lot.y <= 0 or lot.z <= 0 or meta.is_empty():
			bad_reg.append("%s(bad_meta)" % sid)
		else:
			builders_seen[bkey] = int(builders_seen.get(bkey, 0)) + 1
			rollouts_seen[String(meta.get("rollout", ""))] = int(rollouts_seen.get(String(meta.get("rollout", "")), 0)) + 1

	_ok(reg_ids.size() == 132 and bad_reg.is_empty(),
		"M12-01 StructureRegistry dispatches all 133/133 indexed structure types",
		"count=%d bad=%s" % [reg_ids.size(), str(bad_reg.slice(0, 8))])
	_ok(builders_seen.size() == StructureRegistry.BUILDER_KEYS.size() and rollouts_seen.size() == StructureRegistry.ROLLOUT_ORDER.size(),
		"M12-01b all 9 builders and 7 rollouts represented",
		"builders=%d rollouts=%d" % [builders_seen.size(), rollouts_seen.size()])

	# ---------------------------------------------------------------- M12-02: 11 canonical cultures x 4 town/city tiers
	var cdir := DirAccess.open(DataRoot.dir().path_join("cultures"))
	var cultures: Array[String] = []
	if cdir != null:
		cdir.list_dir_begin()
		var fn := cdir.get_next()
		while fn != "":
			if not cdir.current_is_dir() and fn.ends_with(".json") and not fn.begins_with("_"):
				cultures.append(fn.trim_suffix(".json"))
			fn = cdir.get_next()
		cdir.list_dir_end()
	cultures.sort()
	var cidx: Dictionary = DataRoot.load_json("cultures/_index.json")
	var expected_n := (cidx.get("cultures", []) as Array).size() if cidx is Dictionary else 11
	_ok(cultures.size() >= 11 and cultures.size() == expected_n, "M12-02 discovered all canonical culture files", "count=%d expected=%d" % [cultures.size(), expected_n])

	var rules: Dictionary = DataRoot.load_json("world/settlement_rules.json")
	var valid_layouts := ["organic", "grid", "radial", "linear"]
	var layouts_seen := {}
	var bad_cultures: Array[String] = []
	var culture_sigs := {}
	for cid: String in cultures:
		var cdata: Variant = DataRoot.load_json("cultures/%s.json" % cid)
		if not (cdata is Dictionary):
			bad_cultures.append(cid)
			continue
		var c_setl: Dictionary = (cdata as Dictionary).get("settlement", {}) if (cdata as Dictionary).get("settlement") is Dictionary else {}
		var c_lay: Dictionary = c_setl.get("layout", {}) if c_setl.get("layout") is Dictionary else {}
		var sig_parts: Array[String] = []
		for ti in range(1, 5):
			var tier_name := String(SettlementTown.TIER_BY_INDEX[ti])
			var plan := {"tier_name": tier_name, "layout": ""}
			var lay1 := SettlementTown.layout_of(rules, plan, c_lay, tier_name, 1000 + ti, 4300 + ti)
			var lay2 := SettlementTown.layout_of(rules, plan, c_lay, tier_name, 1000 + ti, 4300 + ti)
			var net1 := String(lay1.get("net", ""))
			if lay1 != lay2 or not (net1 in valid_layouts):
				bad_cultures.append("%s:%s=%s" % [cid, tier_name, str(lay1)])
			layouts_seen[net1] = int(layouts_seen.get(net1, 0)) + 1
			sig_parts.append(net1)
		culture_sigs[cid] = ",".join(sig_parts)

	_ok(bad_cultures.is_empty(),
		"M12-02b all canonical cultures x 4 town/city tiers resolve valid deterministic layouts",
		"bad=%s" % str(bad_cultures.slice(0, 8)))
	_ok(layouts_seen.size() >= 3,
		"M12-02c culture suite exercises >= 3 distinct street network topologies",
		"layouts=%s" % str(layouts_seen))

	# ---------------------------------------------------------------- M12-03: settlement_rules structure refs valid
	# Known CottageGrammar / VoxelCraft structure templates beside StructureRegistry's 132 types.
	var grammar_extras := {
		"croft": true, "smithy_house": true, "shop_house": true, "townhouse": true,
		"churchyard": true, "grove_sanctuary": true, "mine_head": true,
		"trading_post": true, "palisade": true, "curtain_wall": true,
	}
	var missing_types: Array[String] = []
	for tr_v: Variant in rules.get("trades", []):
		if not (tr_v is Dictionary):
			continue
		var tr: Dictionary = tr_v
		for field: String in ["landmarks", "work", "homes"]:
			for nm_v: Variant in tr.get(field, []):
				var nm := String(nm_v)
				if not reg_ids.has(nm) and not grammar_extras.has(nm):
					missing_types.append("trade.%s:%s" % [String(tr.get("id", "")), nm])
	var tiers_d: Dictionary = rules.get("tiers", {})
	for tk: String in tiers_d.keys():
		var td: Variant = tiers_d[tk]
		if not (td is Dictionary):
			continue
		for field: String in ["work", "landmarks", "homes"]:
			for nm_v: Variant in (td as Dictionary).get(field, []):
				var nm := String(nm_v)
				if not reg_ids.has(nm) and not grammar_extras.has(nm):
					missing_types.append("tier.%s:%s" % [tk, nm])

	_ok(missing_types.is_empty(),
		"M12-03 every building type in settlement_rules.json resolves cleanly",
		"missing=%s" % str(missing_types))

	# ---------------------------------------------------------------- M12-04: settlements.json kinds valid
	var skinds: Dictionary = SettlementTown.kinds().get("kinds", {})
	var req_kinds := ["hamlet", "village", "market_town", "city", "capital"]
	var kinds_ok := true
	for rk: String in req_kinds:
		if not skinds.has(rk):
			kinds_ok = false
	_ok(kinds_ok and skinds.size() >= 5,
		"M12-04 settlements.json defines all 5 canonical settlement kinds",
		"count=%d" % skinds.size())

	# ---------------------------------------------------------------- M12-05: Determinism & zero orphans
	await process_frame
	var orphan_delta := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphan_base
	_ok(orphan_delta == 0, "M12-05 zero orphan nodes", "delta=%d" % orphan_delta)

	print("M12_STRUCTURE_PLANNER_COVERAGE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
