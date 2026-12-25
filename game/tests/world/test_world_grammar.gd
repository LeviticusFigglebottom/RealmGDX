extends SceneTree
## Headless test for WorldGrammar (game/world/grammar/world_grammar.gd), the GDScript port of
## tools/world_grammar/plan_vignettes.py.
##
##   (a) RealmRng against docs/world-grammar/rng_golden.json
##   (b) seed 1 plan == docs/world-grammar/valley_plan_seed1.json (whole document)
##   (c) check_rules() for seeds 1..8: max gap <= 75 m, no type repeated within 150 m
##   (d) two builds give identical output
##   (e) contract W-1 shape (anchors, sample, length, road_class)
##
## Run: godot --headless --path game --script res://tests/world/test_world_grammar.gd

const NUM_EPS := 1e-9
const MAX_GAP_M := 75.0
const MIN_SAME_TYPE_M := 150.0

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		print("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred("_run")


func _repo_path(rel: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").path_join(rel).simplify_path()


func _read_text(rel: String) -> String:
	var p := _repo_path(rel)
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)


static func _is_num(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool)


## Appends "path: got X, want Y" lines to out for every difference (numbers compare within NUM_EPS).
func _diff(got: Variant, want: Variant, path: String, out: Array[String]) -> void:
	if out.size() >= 40:
		return
	if _is_num(got) and _is_num(want):
		if absf(float(got) - float(want)) > NUM_EPS:
			out.append("%s: got %s, want %s" % [path, str(got), str(want)])
	elif got is Dictionary and want is Dictionary:
		for k: Variant in want:
			if not (got as Dictionary).has(k):
				out.append("%s.%s: missing (want %s)" % [path, str(k), JSON.stringify(want[k])])
			else:
				_diff(got[k], want[k], "%s.%s" % [path, str(k)], out)
		for k: Variant in got:
			if not (want as Dictionary).has(k):
				out.append("%s.%s: extra (got %s)" % [path, str(k), JSON.stringify(got[k])])
	elif got is Array and want is Array:
		if (got as Array).size() != (want as Array).size():
			out.append("%s: got %d items, want %d" % [path, (got as Array).size(), (want as Array).size()])
		for i in mini((got as Array).size(), (want as Array).size()):
			_diff(got[i], want[i], "%s[%d]" % [path, i], out)
	elif typeof(got) != typeof(want) or got != want:
		out.append("%s: got %s, want %s" % [path, JSON.stringify(got), JSON.stringify(want)])


## Plain-JSON copy (typed arrays and ints flattened) so two plans compare as documents.
static func _jsonable(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


func _test_rng_golden() -> void:
	print("-- (a) RealmRng golden vectors")
	var text := _read_text("docs/world-grammar/rng_golden.json")
	var doc_v: Variant = JSON.parse_string(text) if text != "" else null
	_check(doc_v is Dictionary, "[WG-01] rng_golden.json readable")
	if not (doc_v is Dictionary):
		return
	var doc: Dictionary = doc_v
	# 64-bit ids do not survive a float JSON number, so read seeds and entity ids from the text, in file order.
	var re_ent := RegEx.create_from_string("\"entity_id\":\\s*(-?\\d+)")
	var re_seed := RegEx.create_from_string("\"seed\":\\s*(-?\\d+)")
	var re_x := RegEx.create_from_string("\"x\":\\s*(-?\\d+)")
	var ents: Array[int] = []
	for m: RegExMatch in re_ent.search_all(text):
		ents.append(m.get_string(1).to_int())
	var seeds: Array[int] = []
	for m: RegExMatch in re_seed.search_all(text):
		seeds.append(m.get_string(1).to_int())
	var xs: Array[int] = []
	for m: RegExMatch in re_x.search_all(text):
		xs.append(m.get_string(1).to_int())

	var bad: Array[String] = []
	var sm: Array = doc["splitmix64"]
	for i in sm.size():
		var hex := RealmRng.to_hex64(RealmRng.splitmix64(xs[i]))
		if hex != String(sm[i]["hex"]):
			bad.append("splitmix64(%d) got %s want %s" % [xs[i], hex, sm[i]["hex"]])
	_check(bad.is_empty() and sm.size() == xs.size() and sm.size() > 0, "[WG-02] splitmix64 vectors", "; ".join(bad))

	bad.clear()
	for row: Dictionary in doc["hash_string"]:
		var hex := RealmRng.to_hex64(RealmRng.hash_string(String(row["s"])))
		if hex != String(row["hex"]):
			bad.append("hash_string(%s) got %s want %s" % [row["s"], hex, row["hex"]])
	_check(bad.is_empty(), "[WG-03] hash_string vectors", "; ".join(bad))

	var du: Array = doc["draw_u64"]
	var df: Array = doc["draw_f01"]
	var pw: Array = doc["pick_weighted"]
	var count_ok := ents.size() == du.size() + df.size() + pw.size() and seeds.size() == ents.size()
	_check(count_ok, "[WG-04] golden case counts line up", "entity ids=%d seeds=%d cases=%d" % [ents.size(), seeds.size(), du.size() + df.size() + pw.size()])
	if not count_ok:
		return
	bad.clear()
	var at := 0
	for row: Dictionary in du:
		var hex := RealmRng.to_hex64(RealmRng.draw_u64(seeds[at], ents[at], int(row["stream"]), int(row["key"]), int(row["n"])))
		if hex != String(row["hex"]):
			bad.append("draw_u64 case %d got %s want %s" % [at, hex, row["hex"]])
		at += 1
	_check(bad.is_empty(), "[WG-05] draw_u64 vectors", "; ".join(bad))
	bad.clear()
	for row: Dictionary in df:
		var f := RealmRng.draw_f01(seeds[at], ents[at], int(row["stream"]), int(row["key"]), int(row["n"]))
		if absf(f - String(row["value"]).to_float()) > 1e-15 or f < 0.0 or f >= 1.0:
			bad.append("draw_f01 case %d got %.17g want %s" % [at, f, row["value"]])
		at += 1
	_check(bad.is_empty(), "[WG-06] draw_f01 vectors", "; ".join(bad))
	bad.clear()
	for row: Dictionary in pw:
		var idx := RealmRng.pick_weighted_index(row["weights"], seeds[at], ents[at], int(row["stream"]), int(row["key"]), int(row["n"]))
		if idx != int(row["index"]):
			bad.append("pick_weighted case %d got %d want %d" % [at, idx, int(row["index"])])
		at += 1
	_check(bad.is_empty(), "[WG-07] pick_weighted vectors", "; ".join(bad))


func _test_inputs(lb: ValleyLandscapeBuilder) -> void:
	print("-- inputs")
	var data_v: Variant = DataRoot.load_json(WorldGrammar.VALLEY_INPUTS_REL)
	_check(data_v is Dictionary, "[WG-08] data/world/valley_grammar_inputs.json loads through DataRoot")
	_check(DataRoot.load_json(WorldGrammar.CATALOGUE_REL) is Dictionary, "[WG-09] data/world/roadside_vignettes.json loads through DataRoot")
	var tool_text := _read_text("tools/world_grammar/valley.json")
	if tool_text != "":
		var same := JSON.stringify(JSON.parse_string(tool_text)) == JSON.stringify(data_v)
		_check(same, "[WG-10] data copy equals tools/world_grammar/valley.json")
	# Spline points must be exact in 32 bits (multiples of 1/1024) or the port cannot match the Python doubles.
	var exact := true
	var polys: Array = lb.road_splines.values()
	polys.append(lb.river_spline)
	for poly: PackedVector2Array in polys:
		for p: Vector2 in poly:
			var fx := float(p.x) * 1024.0
			var fz := float(p.y) * 1024.0
			if fx != round(fx) or fz != round(fz):
				exact = false
	_check(exact and lb.road_splines.size() == 6, "[WG-11] builder spline points are exact (multiples of 1/1024), 6 roads")


func _test_golden_plan(lb: ValleyLandscapeBuilder) -> Dictionary:
	print("-- (b) seed 1 against the golden plan")
	var text := _read_text("docs/world-grammar/valley_plan_seed1.json")
	var want_v: Variant = JSON.parse_string(text) if text != "" else null
	_check(want_v is Dictionary, "[WG-12] valley_plan_seed1.json readable")
	var g := WorldGrammar.plan_for(lb, 1)
	var got: Dictionary = g.to_plan_dict()
	if want_v is Dictionary:
		var diffs: Array[String] = []
		_diff(_jsonable(got), want_v, "plan", diffs)
		for d: String in diffs:
			print("    DIFF %s" % d)
		_check(diffs.is_empty(), "[WG-13] seed 1 plan equals docs/world-grammar/valley_plan_seed1.json",
			"%d placed, %d differences" % [g.placements.size(), diffs.size()])
		var pd: Array[String] = []
		_diff(_jsonable(got["placed"]), want_v["placed"], "placed", pd)
		_check(pd.is_empty(), "[WG-14] seed 1 placed list: same types, roads, s, side, positions")
	return got


func _test_rules(lb: ValleyLandscapeBuilder) -> void:
	print("-- (c) rules for seeds 1..8")
	for world_seed in range(1, 9):
		var g := WorldGrammar.plan_for(lb, world_seed)
		var r := g.check_rules()
		var max_gap := float(r["max_gap_m"])
		var min_same := float(r["min_same_type_m"])
		print("seed=%d placed=%d max_gap_m=%.3f min_same_type_m=%.3f violations=%d" % [
			world_seed, g.placements.size(), max_gap, min_same, (r["violations"] as Array).size()])
		for v: String in r["violations"]:
			print("    VIOLATION %s" % v)
		_check(max_gap <= MAX_GAP_M, "[WG-15.%d] seed %d max road gap <= 75 m" % [world_seed, world_seed], "%.3f" % max_gap)
		_check(min_same >= MIN_SAME_TYPE_M, "[WG-16.%d] seed %d no type repeats within 150 m" % [world_seed, world_seed], "%.3f" % min_same)
		_check((r["violations"] as Array).is_empty() and g.placements.size() >= 12,
			"[WG-17.%d] seed %d no rule violations, at least 12 placed" % [world_seed, world_seed])
	var off := WorldGrammar.plan_for(lb, 3, {"dark_places": false})
	var any_dark := false
	for pl: Dictionary in off.placements:
		if String(pl["register"]) == "dark":
			any_dark = true
	_check(not any_dark and off.placements.size() >= 12, "[WG-18] dark_places off places no dark vignette")


func _test_determinism(lb: ValleyLandscapeBuilder, first: Dictionary) -> void:
	print("-- (d) determinism")
	var again := WorldGrammar.plan_for(lb, 1)
	_check(JSON.stringify(again.to_plan_dict()) == JSON.stringify(first), "[WG-19] two builds of seed 1 give the same document")
	var lb2 := ValleyLandscapeBuilder.new()
	lb2.prepare(1)
	var fresh := WorldGrammar.plan_for(lb2, 1)
	_check(JSON.stringify(fresh.to_plan_dict()) == JSON.stringify(first), "[WG-20] a fresh landscape gives the same document")
	_check(str(fresh.placements) == str(again.placements) and str(fresh.get_vignette_anchors()) == str(again.get_vignette_anchors()),
		"[WG-21] placements and anchors identical across builds")
	_check(JSON.stringify(WorldGrammar.plan_for(lb, 2).to_plan_dict()) != JSON.stringify(first), "[WG-22] seed 2 differs from seed 1")


func _test_contract(lb: ValleyLandscapeBuilder) -> void:
	print("-- (e) contract W-1")
	var g := WorldGrammar.plan_for(lb, 1)
	var keys_ok := true
	var ids: Dictionary = {}
	for pl: Dictionary in g.placements:
		for k: String in ["id", "type", "number", "register", "road_id", "s_along_m", "side", "pos", "yaw", "footprint", "hooks", "filler"]:
			if not pl.has(k):
				keys_ok = false
		if not (pl["pos"] is Vector2 and pl["footprint"] is Vector2 and (int(pl["side"]) == 1 or int(pl["side"]) == -1)):
			keys_ok = false
		ids[pl["id"]] = true
		# Local +Z (sin yaw, cos yaw) must point from the footprint centre at the road.
		var smp := g.sample(String(pl["road_id"]), float(pl["s_along_m"]))
		var to_road: Vector2 = (smp["pos"] as Vector2) - (pl["pos"] as Vector2)
		var fwd := Vector2(sin(float(pl["yaw"])), cos(float(pl["yaw"])))
		if to_road.length() < 0.5 or fwd.dot(to_road.normalized()) < 0.999:
			keys_ok = false
	_check(keys_ok and ids.size() == g.placements.size() and not g.placements.is_empty(), "[WG-23] placements carry the agreed keys, unique ids, yaw faces the road")

	var anchors := g.get_vignette_anchors()
	var a_ok := anchors.size() == g.placements.size()
	var inside := true
	var campfire_seen := false
	for i in anchors.size():
		var a := anchors[i]
		for k: String in ["id", "type", "pos", "yaw", "road_id", "s_along_m", "seats", "fire", "cart_bay", "work_points"]:
			if not a.has(k):
				a_ok = false
		var pos: Vector3 = a["pos"]
		if absf(pos.y - lb.ground_y_at(pos.x, pos.z)) > 1e-4:
			a_ok = false
		var fp: Vector2 = g.placements[i]["footprint"]
		var reach := 0.5 * fp.length() + 1e-3
		var pts: Array[Vector3] = []
		for s: Dictionary in a["seats"]:
			pts.append(s["pos"])
		for w: Dictionary in a["work_points"]:
			pts.append(w["pos"])
			if String(w["kind"]) == "":
				a_ok = false
		if a["cart_bay"] != null:
			pts.append(a["cart_bay"]["pos"])
		if a["fire"] != null:
			pts.append(a["fire"])
		for p: Vector3 in pts:
			if Vector2(p.x - pos.x, p.z - pos.z).length() > reach:
				inside = false
		if String(a["type"]) == "campfire":
			campfire_seen = true
			if a["fire"] == null or (a["seats"] as Array).size() != 4:
				a_ok = false
	_check(a_ok, "[WG-24] get_vignette_anchors: schema, ground height, one per placement")
	_check(inside, "[WG-25] seats, fire, cart bay and work points sit inside the footprint")
	_check(campfire_seen, "[WG-26] roadside campfire is returned under the AI type name `campfire`")

	var len_west := g.length("west_bridge_mill")
	var s0 := g.sample("west_bridge_mill", 0.0)
	var s_end := g.sample("west_bridge_mill", len_west + 50.0)
	var api_ok := absf(len_west - 264.645) < 1e-3 and (s0["pos"] as Vector2).is_equal_approx(Vector2.ZERO) \
		and (s_end["pos"] as Vector2).is_equal_approx(Vector2(-254.0, 56.0)) and absf((s0["tangent"] as Vector2).length() - 1.0) < 1e-5
	_check(api_ok, "[WG-27] sample() and length() on west_bridge_mill", "length=%.3f" % len_west)
	_check(g.road_class("east_caravan_highroad") == "arterial" and g.road_class("east_farmland_lane") == "lane"
		and g.road_class("deepwood_glade_trail") == "trail" and g.road_class("south_watchtower_switchback") == "trail"
		and g.road_class("nope") == "" and g.length("nope") == 0.0 and g.sample("nope", 1.0).is_empty(),
		"[WG-28] road_class(): arterial, lane, trail; unknown road is empty")


func _run() -> void:
	print("==========================================================================")
	print("WORLD GRAMMAR (ROADSIDE VIGNETTE PLANNER) SUITE")
	print("==========================================================================")
	_test_rng_golden()
	var t0 := Time.get_ticks_msec()
	var lb := ValleyLandscapeBuilder.new()
	lb.prepare(1)
	print("landscape prepare: %d ms" % (Time.get_ticks_msec() - t0))
	_test_inputs(lb)
	t0 = Time.get_ticks_msec()
	var first := _test_golden_plan(lb)
	print("seed 1 plan + compare: %d ms" % (Time.get_ticks_msec() - t0))
	_test_rules(lb)
	_test_determinism(lb, first)
	_test_contract(lb)
	print("WORLD_GRAMMAR_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
