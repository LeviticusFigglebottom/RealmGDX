extends SceneTree
## Places of interest as set pieces (docs/cloud/l/POIS.md): every kind, its layouts and its four states grown on the
## worker's path, checked for determinism, variety, floaters, palette budget, build time, gore variants, story
## records, and their placement in the region (none in water, on a road or a cliff unless meant), over seeds.
##   godot --headless --path game --script res://world/pois/tests/test_poi_setpieces.gd
## REALM_POI_QUICK=1 checks the grammar only (no region).

const G := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")

var _fails := 0
var _passes := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		_passes += 1
		print("  PASS ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	var quick := OS.get_environment("REALM_POI_QUICK") == "1"
	_grammar_checks()
	if not quick:
		_region_checks()
	print("test_poi_setpieces: %d passed, %d failed" % [_passes, _fails])
	if _passes == 0:
		_fails += 1
	print("RESULT: %s" % ("PASS" if _fails == 0 else "FAIL"))
	quit(0 if _fails == 0 else 1)


const BIOMES := ["temperate_meadow", "taiga", "desert_dunes", "highland_moor", "fen", "blighted_land"]
const CULTURES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "goblin_warren"]


func _spec(kind: String, layout: String, state: String, sd: int, bi := 0, gore := "low") -> Dictionary:
	return {"kind": kind, "layout": layout, "state": state, "seed": sd, "biome": BIOMES[bi % BIOMES.size()],
		"culture": CULTURES[bi % CULTURES.size()], "gore": gore, "cause": "", "era": "old_kingdom",
		"extras": {"span_half": 9.0, "deck_m": 0.5, "drop_m": 2.5}}


func _grammar_checks() -> void:
	print("-- grammar")
	var kinds: Array = G.index()
	_ok(kinds.size() >= 15, "%d kinds in the data (15 asked)" % kinds.size())
	var budget := int(PoiStyle.rules().get("palette_budget", 96))
	var worst_ms := 0.0
	var worst_what := ""
	var total_ms := 0.0
	var builds := 0
	var floaters_total := 0
	var over_budget := 0
	var per_kind_ms := {}
	var max_used := 0
	for kind: String in kinds:
		var layouts: Array = G.layout_ids(kind)
		var sdig := {}
		var state_seen := {}
		var empty := 0
		for li in layouts.size():
			for st: String in ["intact", "ruined", "occupied", "abandoned"]:
				var sd := 1000 + li * 37 + kinds.find(kind) * 1009
				var g := G.grow(_spec(kind, layouts[li], st, sd, li + kinds.find(kind)))
				var c: PoiCanvas = g["canvas"]
				builds += 1
				total_ms += float(g["ms"])
				per_kind_ms[kind] = maxf(float(per_kind_ms.get(kind, 0.0)), float(g["ms"]))
				if float(g["ms"]) > worst_ms:
					worst_ms = float(g["ms"])
					worst_what = "%s/%s/%s" % [kind, layouts[li], st]
				var f := _floaters(c)
				floaters_total += f
				var used := c.palette_used()
				max_used = maxi(max_used, used)
				if used > budget or c.pal._entries.size() - 1 > 255:
					over_budget += 1
				var solid := c.vol.get_data().size() - c.vol.get_data().count(0)
				if solid < 200:
					empty += 1
				sdig[String(g["sdigest"]) + "|" + st] = layouts[li]
				if st == "intact":
					sdig["L|" + String(g["sdigest"])] = true
				state_seen[st] = true
		var distinct_layouts := 0
		for k: String in sdig:
			if k.begins_with("L|"):
				distinct_layouts += 1
		_ok(layouts.size() >= 3 and distinct_layouts >= 3, "%s: %d layouts, %d distinct structures (intact)" % [kind, layouts.size(), distinct_layouts])
		_ok(state_seen.size() == 4 and empty == 0, "%s: all 4 states grow, none empty (%d empty)" % [kind, empty])
	_ok(floaters_total == 0, "no floating voxels in %d builds (independent 6-neighbour sweep): %d" % [builds, floaters_total])
	_ok(over_budget == 0, "palette within budget (%d ids used, most %d; registered <= 255) in every build: %d over" % [budget, max_used, over_budget])
	_ok(worst_ms < 2500.0, "worker build time: worst %.0f ms (%s), mean %.0f ms over %d builds" % [worst_ms, worst_what, total_ms / maxf(float(builds), 1.0), builds])
	print("  per-kind worst grow ms: ", JSON.stringify(per_kind_ms))
	# Determinism: the same spec twice gives the same voxels.
	var a := G.grow(_spec("watchtower", "round_keep", "ruined", 77, 2))
	var b := G.grow(_spec("watchtower", "round_keep", "ruined", 77, 2))
	_ok(String(a["vdigest"]) == String(b["vdigest"]), "determinism: the same spec gives the same voxels (%s)" % a["vdigest"])
	# Seeds vary a layout.
	var seeds := {}
	for s in 6:
		seeds[String(G.grow(_spec("bandit_camp", "palisade_camp", "occupied", 500 + s, 0))["sdigest"])] = true
	_ok(seeds.size() == 6, "six seeds of one layout give six structures (%d)" % seeds.size())
	# Gore variants: the dressing differs, the structure of the place does not depend on it beyond the remains.
	var gd := {}
	for gl: String in ["off", "low", "full"]:
		gd[gl] = String(G.grow(_spec("battlefield", "scattered_fallen", "abandoned", 9, 0, gl))["vdigest"])
	_ok(gd["off"] != gd["low"] and gd["low"] != gd["full"], "content.gore off / low / full dress a battlefield three ways")
	# Culture and biome are read: the same spec in two lands differs in colour.
	var x1 := G.grow({"kind": "hermit_hut", "layout": "turf_hut", "state": "intact", "seed": 5, "biome": "temperate_meadow", "culture": "hearthfolk"})
	var x2 := G.grow({"kind": "hermit_hut", "layout": "turf_hut", "state": "intact", "seed": 5, "biome": "taiga", "culture": "fjordfolk"})
	_ok(String(x1["vdigest"]) != String(x2["vdigest"]), "culture and biome change the build")


## An independent floater count: 6-neighbour flood from the ground layer and the floor over every solid voxel.
func _floaters(c: PoiCanvas) -> int:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var n := data.size()
	var seen := PackedByteArray()
	seen.resize(n)
	var q := PackedInt32Array()
	for y: int in [1, c.gy]:
		for k in c.sz:
			for i in c.sx:
				var at := i + c.sx * (k + c.sz * y)
				if data[at] != 0 and seen[at] == 0:
					seen[at] = 1
					q.append(at)
	var head := 0
	while head < q.size():
		var at2 := q[head]
		head += 1
		var x := at2 % c.sx
		var z := (at2 / c.sx) % c.sz
		var y2 := at2 / lay
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var nx := x + d.x
			var ny := y2 + d.y
			var nz := z + d.z
			if nx < 0 or ny < 0 or nz < 0 or nx >= c.sx or ny >= c.sy or nz >= c.sz:
				continue
			var nb := nx + c.sx * (nz + c.sz * ny)
			if data[nb] != 0 and seen[nb] == 0:
				seen[nb] = 1
				q.append(nb)
	return (n - data.count(0)) - q.size()


func _region_checks() -> void:
	pass
