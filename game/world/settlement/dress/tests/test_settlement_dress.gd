extends SceneTree
## Gates for the settlements' dressing (game/world/settlement/dress/settlement_dress.gd):
##   1 the same seed gives the same dressing (digest), another seed another;
##   2 the rule holds on the plan (SettlementDress.audit): nothing on a street, a door path, a door cell, a centre
##     piece or in a house; every ring closed but for its gate; every plot dressed; an inn has its rail; a name board
##     at the road;
##   3 each of those is proven by a planted fault: the audit must name it;
##   4 the planner's own cells are untouched: every pad the planner laid is still in the design, in order, and the
##     dressing's pads keep off the streets and door paths (their material and level stay the planner's).
## godot --headless --path game --script res://world/settlement/dress/tests/test_settlement_dress.gd

const D := preload("res://world/region/region_design.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const DressProps := preload("res://world/settlement/dress/dress_props.gd")

var fails := 0
var bel: ValleyLandscapeBuilder


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _design(seed_v: int) -> RegionDesign:
	var d := RegionDesign.new()
	d.setup(bel, seed_v, D.make_plan(seed_v, [], 0, {}), true)
	return d


func _dress_sites(d: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	for st: Dictionary in d.sites:
		if st.has("dress") and String(st.get("settlement", "")) == String(rec["id"]):
			out.append(st)
	return out


func _first_prop(d: RegionDesign, rec: Dictionary) -> Dictionary:
	for st: Dictionary in _dress_sites(d, rec):
		for p: Dictionary in st["dress"]["props"]:
			return p
	return {}


func _near_pads(d: RegionDesign, p: Vector2) -> void:
	for st: Dictionary in d.sites:
		if st.has("dress"):
			var pads: PackedFloat64Array = st["dress"]["pads"]
			for q in range(0, pads.size(), 8):
				var at := Vector2(pads[q], pads[q + 1])
				if at.distance_to(p) < pads[q + 2] + maxf(pads[q + 5], pads[q + 6]) + 6.0:
					print("       dress pad at %s r %.2f y %.2f ground %d half (%.1f, %.1f) apron %.1f, %.2f m away" % [str(at), pads[q + 2], pads[q + 3], int(pads[q + 4]), pads[q + 5], pads[q + 6], pads[q + 7], at.distance_to(p)])


func _top_of(arrays: Array) -> float:
	var top := 0.0
	for v: Vector3 in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		top = maxf(top, v.y)
	return top


func _caught(d: RegionDesign, needle: String) -> bool:
	for line: String in SettlementDress.audit(d):
		if line.contains(needle):
			return true
	return false


func _run() -> void:
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var t0 := Time.get_ticks_usec()
	var d1 := _design(1)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var d1b := _design(1)
	var d2 := _design(2)
	# ---- 1
	_ok(SettlementDress.digest(d1) == SettlementDress.digest(d1b), "seed 1 twice gives one dressing (%s)" % SettlementDress.digest(d1))
	_ok(SettlementDress.digest(d1) != SettlementDress.digest(d2), "seed 2 gives another (%s)" % SettlementDress.digest(d2))
	_ok(RegionSites.digest(d1) == RegionSites.digest(d1b), "and one set of sites and pads (%s)" % RegionSites.digest(d1))
	# ---- 2
	for sd: int in [1, 2, 3]:
		var d := d1 if sd == 1 else (d2 if sd == 2 else _design(sd))
		var bad := SettlementDress.audit(d)
		for line: String in bad.slice(0, 12):
			print("     " + line)
		_ok(bad.is_empty() and not d.settlement_recs.is_empty(), "seed %d: the rule holds on %d settlements (%d breaches)" % [sd, d.settlement_recs.size(), bad.size()])
		for rec: Dictionary in d.settlement_recs:
			var sum: Dictionary = rec.get("dress", {})
			var chains := 0
			var trees := 0
			var pads := 0
			for st: Dictionary in _dress_sites(d, rec):
				chains += (st["dress"]["chains"] as Array).size()
				trees += (st["dress"]["trees"] as Array).size()
				pads += (st["dress"]["pads"] as PackedFloat64Array).size() / 8
			var homes := 0
			for b: Dictionary in rec["buildings"]:
				if String(b["role"]) == "home":
					homes += 1
			print("     %s %s (%s, %s): %d buildings, %d homes, %d ringed yards, %d paddocks, %d rings built, %d props, %d trees, %d pads, rails %d, stalls %d, model repeats %d; rings %s" % [
				String(rec["id"]), String(rec["name"]), String(rec["trade"]), String(rec["pattern"]), (rec["buildings"] as Array).size(), homes,
				(sum.get("yards", []) as Array).size(), (sum.get("paddocks", []) as Array).size(), chains, int(sum.get("props", 0)), trees, pads,
				int(sum.get("rails", 0)), int(sum.get("stalls", 0)), int(sum.get("repeats", 0)), str(sum.get("ring_why", {}))])
	# ---- 3 planted faults, each on a fresh design
	var rec0: Dictionary = {}
	var f := _design(1)
	rec0 = f.settlement_recs[0]
	var st0: Dictionary = rec0["streets"][0]
	_first_prop(f, rec0)["pos"] = SettlementPlanner.poly_at(st0["points"], 10.0)[0]
	_ok(_caught(f, "stands on street"), "planted: a prop moved onto a street is named")
	f = _design(1)
	rec0 = f.settlement_recs[0]
	var b0: Dictionary = rec0["buildings"][0]
	_first_prop(f, rec0)["pos"] = b0["door"]
	_ok(_caught(f, "blocks the door"), "planted: a prop on a door cell is named")
	f = _design(1)
	rec0 = f.settlement_recs[0]
	var turned: Array = (rec0["buildings"] as Array).filter(func(x: Dictionary) -> bool: return x.has("dir") and minf(absf((x["dir"] as Vector2).x), absf((x["dir"] as Vector2).y)) > 0.1)
	b0 = turned[0] if not turned.is_empty() else rec0["buildings"][0]
	# a metre into its back wall, by the house's true outline
	_first_prop(f, rec0)["pos"] = (b0["pos"] as Vector2) - SettlementDress._facing(b0) * (SettlementPlanner.own_half(b0).y - 1.0)
	_ok(_caught(f, "stands in the house"), "planted: a prop in a house%s is named" % (" at an angle" if not turned.is_empty() else ""))
	f = _design(1)
	rec0 = f.settlement_recs[0]
	var far := -INF
	for x: Dictionary in rec0["buildings"]:                 # the house with the longest way to its street: at another's door there is no path to stand on
		var stx: Dictionary = rec0["streets"][int(x["street"])]
		var way := SettlementPlanner.poly_dist(x["door"], stx["points"]) - float(stx["half_width"])
		if way > far:
			far = way
			b0 = x
	# (a house stands half a metre to four from its street: the prop goes as near before the door as is not yet "blocks the door")
	var pr0 := _first_prop(f, rec0)
	var fd0 := SettlementDress._facing(b0)                   # (at an angle its upright rectangle comes nearer the door than it does itself)
	pr0["pos"] = (b0["door"] as Vector2) + fd0 * (0.8 + maxf((pr0["half"] as Vector2).x, (pr0["half"] as Vector2).y)) / maxf(absf(fd0.x), absf(fd0.y))
	pr0["half"] = Vector2.ONE * maxf((pr0["half"] as Vector2).x, (pr0["half"] as Vector2).y)
	_ok(_caught(f, "door path"), "planted: a prop on a door path is named")
	f = _design(1)
	rec0 = f.settlement_recs[0]
	var pl0: Dictionary = SettlementPlanner.plots_of(rec0)[0]
	var pth: PackedVector2Array = pl0["path"]
	_first_prop(f, rec0)["pos"] = pth[pth.size() / 2] if not pth.is_empty() else (pl0["door"] as Vector2) + (pl0["front"] as Vector2)
	_ok(_caught(f, "keeps free"), "planted: a prop on a step of the planner's door path (plots_of keep_free) is named")
	f = _design(1)
	rec0 = f.settlement_recs[0]
	_first_prop(f, rec0)["pos"] = rec0["centre_pieces"][0]["pos"]
	_ok(_caught(f, "stands on the %s" % String(rec0["centre_pieces"][0]["type"])), "planted: a prop on the %s is named" % String(rec0["centre_pieces"][0]["type"]))
	f = _design(1)
	var holed := false
	for rec: Dictionary in f.settlement_recs:
		for yd: Dictionary in rec["dress"]["yards"]:
			if not holed:
				var cells: PackedVector2Array = yd["cells"]
				# (a slanting fence goes in steps: one cell out of its corner leaves the two beside it touching, and no hole)
				for k in range(cells.size() / 2, cells.size() - 1):
					if not holed and cells[k - 1].distance_to(cells[k + 1]) > 0.99:
						cells.remove_at(k)
						holed = true
						break
				yd["cells"] = cells
	_ok(holed and _caught(f, "is not closed"), "planted: a ring with one cell out is named")
	f = _design(1)
	var cut := false
	for st: Dictionary in f.sites:
		for ch: Dictionary in (st["dress"]["chains"] if st.has("dress") else []):
			if (ch["cells"] as PackedVector2Array).size() > 30:
				ch["cells"] = (ch["cells"] as PackedVector2Array).slice(0, 15)       # half a ring
				cut = true
	_ok(cut and _caught(f, "ends in the open"), "planted: a fence that stops half way round is named")
	f = _design(1)
	var unboarded := false
	for st: Dictionary in f.sites:
		if st.has("dress") and not unboarded:
			var props: Array = st["dress"]["props"]
			for q in props.size():
				if String(props[q]["type"]) == "name_post" and not unboarded:
					props.remove_at(q)                     # the board left out (round three: Ithenholt had none)
					unboarded = true
					break
	_ok(unboarded and _caught(f, "0 name boards"), "planted: a settlement with no board standing is named")
	f = _design(1)
	var misnamed := false
	for st: Dictionary in f.sites:
		if st.has("dress") and not misnamed:
			for p: Dictionary in st["dress"]["props"]:
				if String(p["type"]) == "name_post" and not misnamed:
					p["label"] = "Elsewhere"
					misnamed = true
	_ok(misnamed and _caught(f, "its board reads"), "planted: a board with another name is named")
	# The wattle hurdle is no taller than a rail fence's post (round three's first hurdle read as a tall screen).
	var craft := Craft.new()
	var wat := _top_of(DressProps.wattle(craft, 0))
	var post := _top_of(craft.boundary_piece("rail_post", 0))
	_ok(wat > 0.9 and wat <= post + 0.07, "the wattle hurdle stands %.2f m, a rail fence post %.2f m" % [wat, post])
	f = _design(1)
	rec0 = f.settlement_recs[0]
	var victim := ""
	for b: Dictionary in rec0["buildings"]:
		if String(b["role"]) != "landmark" and victim == "":
			victim = String(b["id"])
	for st: Dictionary in _dress_sites(f, rec0):
		for p: Dictionary in st["dress"]["props"]:
			if String(p["of"]) == victim:
				p["of"] = ""
	(rec0["dress"]["yards"] as Array).assign((rec0["dress"]["yards"] as Array).filter(func(y: Dictionary) -> bool: return String(y["building"]) != victim))
	_ok(_caught(f, "is bare"), "planted: a plot stripped of its dressing is named")
	f = _design(1)
	f.settlement_recs[0]["dress"]["entrance"] = Vector2.INF
	f.settlement_recs[0]["dress"]["rails"] = 0
	f.settlement_recs[0]["dress"]["inn_pen"] = false
	_ok(_caught(f, "no name board"), "planted: a settlement without its name board is named")
	var has_inn := false
	for b: Dictionary in f.settlement_recs[0]["buildings"]:
		has_inn = has_inn or String(b["role"]) == "inn"
	_ok(not has_inn or _caught(f, "no hitching rail"), "planted: an inn without its rail is named")
	# ---- 4 the planner's cells
	var plain := RegionDesign.new()
	SettlementDress._doc = {}
	SettlementDress._doc_key = DataRoot.path(SettlementDress.DATA_REL)      # the dressing off: the planner alone
	plain.setup(bel, 1, D.make_plan(1, [], 0, {}), true)
	SettlementDress._doc_key = ""
	var same := plain.site_pads.size() <= d1.site_pads.size()
	var moved := 0
	var checked := 0
	for rec: Dictionary in plain.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			var door: Vector2 = b["door"]
			var stq: Dictionary = rec["streets"][int(b["street"])]
			var fdir := SettlementDress._facing(b)
			var reach := maxf(SettlementPlanner.poly_dist(door, stq["points"]) - float(stq["half_width"]), 0.0)
			for k in int(reach) + 1:
				var p := door + fdir * float(k)
				checked += 1
				if absf(plain.sample_height(p.x, p.y) - d1.sample_height(p.x, p.y)) > 0.001 or plain.pads_mat(p.x, p.y) != d1.pads_mat(p.x, p.y):
					moved += 1
					print("     door path of %s at %s: height %.2f -> %.2f, ground %d -> %d" % [String(b["id"]), str(p), plain.sample_height(p.x, p.y), d1.sample_height(p.x, p.y), plain.pads_mat(p.x, p.y), d1.pads_mat(p.x, p.y)])
					_near_pads(d1, p)
		for stt: Dictionary in rec["streets"]:
			var L := SettlementPlanner.poly_len(stt["points"])
			var a := 0.0
			while a < L:
				var p2: Vector2 = SettlementPlanner.poly_at(stt["points"], a)[0]
				checked += 1
				if absf(plain.sample_height(p2.x, p2.y) - d1.sample_height(p2.x, p2.y)) > 0.001 or plain.pads_mat(p2.x, p2.y) != d1.pads_mat(p2.x, p2.y):
					moved += 1
					print("     street point %s: height %.2f -> %.2f, ground %d -> %d" % [str(p2), plain.sample_height(p2.x, p2.y), d1.sample_height(p2.x, p2.y), plain.pads_mat(p2.x, p2.y), d1.pads_mat(p2.x, p2.y)])
				a += 1.0
	_ok(same and moved == 0 and checked > 100, "the planner's streets and door paths keep their level and ground under the dressing (%d points, %d changed)" % [checked, moved])
	print("     design setup with the dressing %.0f ms" % ms)
	print("SETTLEMENT DRESS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
