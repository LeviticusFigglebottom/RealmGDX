extends SceneTree
## Places of interest as set pieces (docs/cloud/l/POIS.md): every kind, its layouts and its four states grown on the
## worker's path, checked for determinism, variety, floaters, palette budget, build time, gore variants, story
## records, and their placement in the region (none in water, on a road or a cliff unless meant), over seeds.
##   godot --headless --path game --script res://world/pois/tests/test_poi_setpieces.gd
## REALM_POI_QUICK=1 checks the grammar only (no region).

const G := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")
const Check := preload("res://world/pois/tests/poi_place_check.gd")
const Probe := preload("res://world/region/tools/landform_probe.gd")
const PlanInputs := preload("res://world/region/region_plan_inputs.gd")

var _fails := 0
var _passes := 0
var _region_done := false
var _grammar_done := false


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
	_ok(_grammar_done, "the grammar checks ran to their end")
	if not quick:
		_region_checks()
		_ok(_region_done, "the region checks ran to their end")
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
	_ok(kinds.size() >= 18, "%d kinds in the data (15 asked, 3 more in round two)" % kinds.size())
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
	_grammar_done = true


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
	print("-- region")
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null, "region opened")
	if rg == null:
		return
	var seeds := [1, 2, 3, 4, 5, 6]
	var all_kinds := {}
	var lists := {}
	var bad_place: Array = []
	var bad_story := 0
	var total := 0
	var plan_ms: Array = []
	var keys := ["kind", "culture", "biome", "era", "cause", "state", "hook", "leads_to"]
	var first: RegionDesign = null
	for sd: int in seeds:
		var d := RegionDesign.new()
		d.setup(vw.landscape, sd, RegionDesign.make_plan(sd), rg.use_native)
		if first == null:
			first = d
		var recs := PoiSetpiecePlan.records(d)
		plan_ms.append(snappedf(float(d.get_meta(&"poi_plan_ms", 0.0)), 0.1))
		var seq: Array = []
		for st: Dictionary in recs:
			total += 1
			var poi: Dictionary = st["poi"]
			all_kinds[poi["kind"]] = int(all_kinds.get(poi["kind"], 0)) + 1
			seq.append("%s/%s/%s@%d,%d" % [poi["kind"], poi["layout"], poi["state"], int((st["pos"] as Vector2).x), int((st["pos"] as Vector2).y)])
			for k: String in keys:
				if not poi.has(k) or String(poi[k]) == "":
					bad_story += 1
			var why := _placement_fault(d, st)
			if why != "":
				bad_place.append("seed %d %s: %s" % [sd, st["id"], why])
			for p in range(0, (st["pads"] as PackedFloat64Array).size(), 8):
				if not RegionSites.pad_allowed(d, st["pads"], p):
					bad_place.append("seed %d %s: pad not allowed" % [sd, st["id"]])
		lists[sd] = seq
		print("  seed %d: %d places (want %d) in %.1f ms; why not more: %s" % [sd, recs.size(), int((d.get_meta(&"poi_why", {}) as Dictionary).get("want", 0)), plan_ms[-1], JSON.stringify(d.get_meta(&"poi_why", {}))])
		if sd <= 2:
			for st2: Dictionary in recs:
				var c: Vector2 = st2["pos"]
				var poi2: Dictionary = st2["poi"]
				var fwd := PoiSetpiecePlan.turn_yaw(PoiSetpiecePlan.yaw_of(st2), Vector2(0.0, 22.0))
				var y2 := float(st2["y"])
				print("CAMERA seed %d  %-16s %-16s %-9s place (%.1f, %.2f, %.1f) yaw %.0f deg  camera (%.1f, %.1f, %.1f) look_at (%.1f, %.1f, %.1f)  | %s %s, era %s (%d y), cause %s, hook %s/%s, leads %s, history %s" % [sd, poi2["kind"], poi2["layout"], poi2["state"], c.x, y2, c.y, rad_to_deg(PoiSetpiecePlan.yaw_of(st2)), c.x + fwd.x, y2 + 11.0, c.y + fwd.y, c.x, y2 + 2.0, c.y, poi2["culture"], poi2["biome"], poi2["era"], int(poi2["years_ago"]), poi2["cause"], poi2["hook"], poi2["hook_detail"], poi2["leads_to"], poi2["history_source"]])
	_ok(all_kinds.size() >= 17, "all kinds stand somewhere over %d seeds: %d kinds, %s" % [seeds.size(), all_kinds.size(), JSON.stringify(all_kinds)])
	_ok(total >= seeds.size() * 12, "%d places over %d seeds (>= 12 a valley)" % [total, seeds.size()])
	_ok(bad_place.is_empty(), "placement: none in water, on a road or a cliff unless meant, pads allowed (%d faults) %s" % [bad_place.size(), str(bad_place.slice(0, 6))])
	_ok(bad_story == 0, "every place carries a story record {kind, culture, biome, era, cause, state, hook, leads_to} (%d missing)" % bad_story)
	var same := 0
	for i in range(seeds.size() - 1):
		var a: Array = lists[seeds[i]]
		var b: Array = lists[seeds[i + 1]]
		for e: String in a:
			if e in b:
				same += 1
	_ok(same == 0, "two seeds in a row never give the same place twice (kind, layout, state and spot): %d repeats" % same)
	var repeat_in_world := 0
	for sd2: int in seeds:
		var seen := {}
		for e2: String in lists[sd2]:
			var kls := e2.split("@")[0]
			if seen.has(kls):
				repeat_in_world += 1
			seen[kls] = true
	_ok(repeat_in_world == 0, "no valley holds the same kind, layout and state twice (%d)" % repeat_in_world)
	var d2 := RegionDesign.new()
	d2.setup(vw.landscape, 1, RegionDesign.make_plan(1), rg.use_native)
	_ok(RegionSites.digest(d2) == RegionSites.digest(first), "determinism: seed 1 twice gives the same sites (%s)" % RegionSites.digest(first))
	# Knobs: world.poi_density and content.dark_places, through the design's knobs.
	var none := _with_knobs(vw, rg, {"density": 0.0, "dark": 1.0, "gore": "low"})
	_ok(none.size() == 0, "world.poi_density 0: no places (%d)" % none.size())
	var many := _with_knobs(vw, rg, {"density": 2.0, "dark": 1.0, "gore": "low"})
	_ok(many.size() > PoiSetpiecePlan.records(first).size(), "world.poi_density 2: more places (%d vs %d)" % [many.size(), PoiSetpiecePlan.records(first).size()])
	var light := _with_knobs(vw, rg, {"density": 1.0, "dark": 0.0, "gore": "low"})
	var darks := light.filter(func(x: Dictionary) -> bool: return bool((x["poi"] as Dictionary)["dark"]))
	_ok(darks.is_empty() and not light.is_empty(), "content.dark_places 0: no dark places (%d of %d)" % [darks.size(), light.size()])
	var off := _with_knobs(vw, rg, {"density": 1.0, "dark": 1.0, "gore": "off"})
	var gore_same := true
	var offs := {}
	for st3: Dictionary in off:
		offs[st3["id"]] = String(st3["parts"][0]["spec"]["gore"])
	for st4: Dictionary in PoiSetpiecePlan.records(first):
		if offs.get(st4["id"], "") != "off":
			gore_same = false
	_ok(gore_same, "content.gore reaches every place's spec, and the places stand where they stood (display only)")
	# Build time per place on the worker path (the block task calls RegionSites.prefab -> PoiSetpieceGrammar.prefab).
	var ms: Array = []
	var worst := 0.0
	var worst_id := ""
	for st5: Dictionary in PoiSetpiecePlan.records(first):
		var pf := rg.sites_kit.prefab(st5["parts"][0])
		ms.append(float(pf.get("grow_ms", 0.0)))
		if float(pf.get("grow_ms", 0.0)) > worst:
			worst = float(pf.get("grow_ms", 0.0))
			worst_id = st5["id"]
		_ok((pf.get("mesh") != null or not rg.sites_kit._surfaces(RegionSites.part_key(st5["parts"][0])).is_empty()) and (pf["col"] as PackedVector3Array).size() > 0, "%s grows on the site kit (mesh, %d collision triangles, %.0f ms)" % [st5["id"], (pf["col"] as PackedVector3Array).size() / 3, float(pf.get("grow_ms", 0.0))])
	print("  worker ms per place (seed 1): %s" % str(ms))
	_ok(worst < 1000.0, "worker build per place: worst %.0f ms (%s); the main thread only adds the node" % [worst, worst_id])
	var built := rg.sites_kit.build(PoiSetpiecePlan.records(first)[0], false, null, null)
	_ok(float(built["ms"]) < 100.0, "RegionSites.build of a place once its prefab is grown: %.1f ms (< 100)" % float(built["ms"]))
	(built["node"] as Node).free()
	(built["body"] as Node).free()
	_hook_checks(vw, rg)
	_layout_checks(lists, seeds)
	_signpost_checks(vw, rg)
	_landform_checks(vw, rg)
	_chronicle_checks(vw, rg)
	_live_chronicle_checks(vw, rg)
	_region_done = true


## Each hook kind walked end to end on a real plan: found at its anchor, its set piece holds the thing, and using it
## does what it says (loot into the ledger once per slot, a clue and a person that point to the place's lead).
func _hook_checks(vw: ValleyWorld, rg: RegionPager) -> void:
	var by_hook := {}
	var designs := {}
	for sd: int in [1, 2, 3, 4, 5, 6]:
		var d := RegionDesign.new()
		d.setup(vw.landscape, sd, RegionDesign.make_plan(sd), rg.use_native)
		for st: Dictionary in PoiSetpiecePlan.records(d):
			var hk := String(st["poi"]["hook"])
			var lead := String(st["poi"]["leads_to"])
			var key := hk if not (hk != "loot" and lead.begins_with("dungeon:")) else hk + "_dungeon"
			if not by_hook.has(key):
				by_hook[key] = st
				designs[key] = d
			if not by_hook.has(hk):
				by_hook[hk] = st
				designs[hk] = d
	_ok(by_hook.has("loot") and by_hook.has("clue") and by_hook.has("person"), "every hook kind stands somewhere (%s)" % str(by_hook.keys()))
	var ledger := ItemLedger.new(null, 77, 100, 2880)
	ledger.join_player(0, 30001, "Wayfarer_Zero")
	ledger.join_player(1, 30002, "Wayfarer_One")
	for key: String in by_hook:
		var st: Dictionary = by_hook[key]
		var hooks := PoiHooks.new()          # its own claims: one place may stand for two keys (the first clue of all leads to a dungeon)
		var d2: RegionDesign = designs[key]
		var poi: Dictionary = st["poi"]
		var hp: Vector2 = poi["hook_pos"]
		var at := Vector3(hp.x + 0.8, float(poi["hook_y"]) + 0.9, hp.y - 0.6)
		var found := PoiHooks.find(d2, at)
		_ok(String(found.get("id", "")) == String(st["id"]), "%s: the hook of %s is found from a step beside it" % [key, st["id"]])
		_ok(PoiHooks.find(d2, at + Vector3(6.0, 0.0, 0.0)).get("id", "") != String(st["id"]), "%s: and not from 6 m away" % key)
		var pf := PoiSetpieceGrammar.prefab(st["parts"][0]["spec"])
		var bare := PoiSetpieceGrammar.prefab(st["parts"][0]["spec"], true)       # as the region merges it: arrays, no mesh to read back
		var read := preload("res://world/grammar/voxel_craft_job.gd").prefab_surfaces(pf)
		var alike: bool = not bare.has("mesh") and not read.is_empty() and read.size() == (bare.get("surfaces", []) as Array).size()
		for si in (read.size() if alike else 0):
			for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
				alike = alike and read[si][0][slot] == bare["surfaces"][si][0][slot] and read[si][1] == bare["surfaces"][si][1]
		_ok(alike, "%s: its surfaces come without a mesh, the same as read back from one" % key)
		var hk := String(poi["hook"])
		if hk != "person":
			var near := false
			var loc: Vector2 = st["parts"][0]["spec"]["hook_local"]
			for h: Dictionary in pf["hooks"]:
				if String(h["kind"]) == hk and Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z).distance_to(loc) < 1.0:
					near = true
			_ok(near, "%s: its set piece holds the %s (%s) at the anchor" % [key, hk, poi["hook_detail"]])
		var r0 := hooks.use(d2, st, 0, ledger, 10)
		match hk:
			"loot":
				var n0 := ledger.list_items(0).size()
				_ok(bool(r0["ok"]) and (r0["item_ids"] as Array).size() + int(r0["coin_cp"]) > 0 and n0 > 0, "loot: %s's chest (%s) mints into slot 0's ledger: %s" % [poi["kind"], r0.get("hoard", ""), r0.get("text", r0.get("error", ""))])
				var again := hooks.use(d2, st, 0, ledger, 11)
				_ok(not bool(again["ok"]) and ledger.list_items(0).size() == n0, "loot: a second search by slot 0 finds nothing (%s)" % again.get("error", ""))
				var r1 := hooks.use(d2, st, 1, ledger, 12)
				_ok(bool(r1["ok"]) and ledger.list_items(1).size() > 0 and ledger.list_items(0).size() == n0, "loot: slot 1 searches once for itself; slot 0's pack untouched")
				var saved := hooks.export_state_dict()
				var h2 := PoiHooks.new()
				h2.import_state_dict(saved)
				_ok(not bool(h2.use(d2, st, 1, ledger, 13)["ok"]), "loot: the claims survive a save round trip")
				h2.free()
			_:
				var lead := String(poi["leads_to"])
				var txt := String(r0.get("text", ""))
				var points := true
				if lead.begins_with("dungeon:"):
					var says := PoiHooks.pointer(d2, st)
					points = txt.contains(says) and says.contains("paces") and says.left(1) == says.left(1).to_upper()
				elif lead.begins_with("quest:"):
					var qt := String((PoiHooks.data()["text"]["quests"] as Dictionary).get(lead.substr(6), "?"))
					points = txt.contains(qt)
				_ok(bool(r0["ok"]) and bool(r0["journal"]) and txt.length() > 20 and points, "%s: %s (%s) reads and points to %s: \"%s\"" % [key, poi["kind"], poi["hook_detail"], lead, txt])
				var r0b := hooks.use(d2, st, 0, ledger, 14)
				_ok(bool(r0b["ok"]) and not bool(r0b["journal"]) and String(r0b["text"]) == txt, "%s: read again, the same words, journalled once" % key)
				if hk == "person":
					var view := PoiPeopleView.new()
					view.setup(null, d2, {"visuals": false})
					view.tick(0.1, [Vector3(hp.x + 20.0, 0.0, hp.y)])
					var near_ids := view.drawn.map(func(e: Array) -> String: return String(e[0]))
					view.tick(0.1, [Vector3(hp.x + 900.0, 0.0, hp.y + 900.0)])
					var far_n := view.drawn.filter(func(e: Array) -> bool: return String(e[0]) == String(st["id"])).size()
					_ok(String(st["id"]) in near_ids and far_n == 0, "person: %s stands at %s for a viewer 20 m off (%d people in the valley), gone for one far away" % [poi["hook_detail"], st["id"], view.person_count()])
					view.free()
		hooks.free()


func _with_knobs(vw: ValleyWorld, rg: RegionPager, knobs: Dictionary) -> Array:
	var d := RegionDesign.new()
	d.set_meta(&"poi_knobs", knobs)
	d.setup(vw.landscape, 1, RegionDesign.make_plan(1), rg.use_native)
	return PoiSetpiecePlan.records(d)


## Why a placed place breaks the rules, or "" (tests/poi_place_check.gd: water of any kind, roads, cliffs, edges,
## bounds, road posts off their road).
func _placement_fault(d: RegionDesign, st: Dictionary) -> String:
	return Check.fault(d, st)


## Two seeds in a row never give a kind the same layout (its first place in each valley).
func _layout_checks(lists: Dictionary, seeds: Array) -> void:
	var repeats: Array = []
	var compared := 0
	for i in range(seeds.size() - 1):
		var a := _first_layouts(lists[seeds[i]])
		var b := _first_layouts(lists[seeds[i + 1]])
		for k: String in a:
			if b.has(k):
				compared += 1
				if a[k] == b[k]:
					repeats.append("%s %s seeds %d/%d" % [k, a[k], seeds[i], seeds[i + 1]])
	_ok(repeats.is_empty() and compared >= 40, "no kind shows the same layout in two seeds in a row (%d pairs compared): %d repeats %s" % [compared, repeats.size(), str(repeats.slice(0, 4))])


func _first_layouts(seq: Array) -> Dictionary:
	var out := {}
	for e: String in seq:
		var kls := e.split("@")[0].split("/")
		if not out.has(kls[0]):
			out[kls[0]] = kls[1]
	return out


## The landforms in the ground (docs/cloud/l/LANDFORMS.md): forced biome mixes over six seeds. No place in water (a
## lake, a pool, a mire, the river), on a road, a cliff or an edge; the grown set pieces neither float nor sink into
## the page ground (two seeds a mix); wrecks on a lake's shore where there is a lake; bridges and road posts turned
## freely.
func _landform_checks(vw: ValleyWorld, rg: RegionPager) -> void:
	print("-- landforms")
	var mixes := ["badlands", "desert_dunes", "alpine", "fen", "lakeland", "coastal_cliffs", "redrock_canyon"]
	var faults: Array = []
	var places := 0
	var fit := {"columns": 0, "floating": 0, "buried": 0}
	var fit_bad: Array = []
	var lake_wrecks := 0
	var lake_designs := 0
	var wrecks_lake_world := 0
	var free_turns := 0
	var kinds_ms := {}
	for mix: String in mixes:
		for sd: int in [1, 2, 3, 4, 5, 6]:
			var d := Probe.design_for(vw.landscape, sd, Probe.forced_plan(RegionDesign.make_plan(sd), [mix]), rg.use_native)
			var recs := PoiSetpiecePlan.records(d)
			places += recs.size()
			if not d.lakes.is_empty():
				lake_designs += 1
			for st: Dictionary in recs:
				var kind := String(st["poi"]["kind"])
				var why := Check.fault(d, st)
				if why != "":
					faults.append("%s %d %s: %s" % [mix, sd, st["id"], why])
				if kind == "shipwreck" and not d.lakes.is_empty():
					wrecks_lake_world += 1
					if String(st.get("shore_of", "")) == "lake":
						lake_wrecks += 1
				if st.has("yaw") and absf(fmod(absf(float(st["yaw"])), PI * 0.5) - PI * 0.25) < PI * 0.25 - deg_to_rad(20.0):
					free_turns += 1
				if sd <= 2:
					var t0 := Time.get_ticks_usec()
					var f := Check.fit(d, st)
					kinds_ms[kind] = maxf(float(kinds_ms.get(kind, 0.0)), (Time.get_ticks_usec() - t0) / 1000.0)
					for k: String in fit:
						fit[k] = int(fit[k]) + int(f[k])
					if int(f["floating"]) > 0 or int(f["buried"]) > 0:
						fit_bad.append("%s %d %s: %d floating (gap %.2f m), %d buried (%.2f m)" % [mix, sd, st["id"], f["floating"], f["worst_gap"], f["buried"], f["worst_bury"]])
	_ok(faults.is_empty(), "landforms (%s, seeds 1-6): %d places, none in water, on a road, a cliff or an edge: %d faults %s" % [",".join(mixes), places, faults.size(), str(faults.slice(0, 5))])
	_ok(fit_bad.is_empty(), "landforms: grown set pieces on the page ground (seeds 1-2): %d columns at 0.5 m, %d floating, %d buried %s" % [fit["columns"], fit["floating"], fit["buried"], str(fit_bad.slice(0, 5))])
	_ok(lake_designs == 0 or (lake_wrecks > 0 and lake_wrecks * 2 >= wrecks_lake_world), "wrecks on lake shores where there are lakes: %d of %d wrecks in %d valleys with a lake" % [lake_wrecks, wrecks_lake_world, lake_designs])
	_ok(free_turns > 0, "free turns: %d places stand more than 20 degrees off every axis (bridges, road posts, roadside places, wrecks)" % free_turns)
	print("  check+grow ms per kind (worst): ", JSON.stringify(kinds_ms))


## A fake Chronicle in the RECORDS.md section 4 format: its sites become places (history_source chronicle, its plan
## seed, its history's cause), the seed fills the rest; rows of no kind or outside the region are left out; a
## Chronicle without get_sites gives none.
class FakeChronicle extends RefCounted:
	var settlements: Array = []
	var sites: Array = []
	func get_settlements() -> Array:
		return settlements
	func get_sites(_kind := "") -> Array:
		return sites
	func get_date() -> Dictionary:
		return {"year": 1200, "day": 1}


class OldChronicle extends RefCounted:
	func get_settlements() -> Array:
		return []


func _chronicle_checks(vw: ValleyWorld, rg: RegionPager) -> void:
	print("-- chronicle sites")
	var demo: Array = PlanInputs.demo_settlements()
	var focus := int(demo[0]["id"])
	var plan := RegionDesign.make_plan(1, demo, focus)
	var ch := FakeChronicle.new()
	ch.settlements = demo
	var fx := int(demo[0]["x"])
	var fz := int(demo[0]["z"])
	var near_id := 0
	for hm: Dictionary in plan["hamlets"]:
		if not bool(hm.get("hub", false)) and int(hm.get("settlement_id", 0)) != 0:
			near_id = int(hm["settlement_id"])
			break
	var near_v := Vector2.ZERO
	for st: Dictionary in demo:
		if int(st["id"]) == near_id:
			near_v = Vector2(float(st["x"]), float(st["z"]))
	ch.sites = [
		{"id": 9001, "kind": "battlefield", "poi": "battlefield", "x": fx + 16 * 520, "z": fz - 16 * 430, "biome": "", "realm": 1, "near": focus,
			"history": [{"kind_token": "battle", "years_ago": 95}], "plan_seed": 123457, "dark": true},
		{"id": 9002, "kind": "plague_pit", "poi": "plague_pit", "x": int(near_v.x) + 16 * 170, "z": int(near_v.y) + 16 * 140, "biome": "", "realm": 1,
			"near": near_id, "history": [{"kind_token": "plague", "year": 1180}], "plan_seed": 765433},
		{"id": 9003, "kind": "landmark", "poi": "", "x": fx - 16 * 540, "z": fz + 16 * 470, "near": focus, "history": [], "plan_seed": 42},
		{"id": 9004, "kind": "dungeon", "poi": "cave_mouth", "x": fx + 16 * 300, "z": fz + 16 * 300, "near": focus, "history": [], "plan_seed": 7},
		{"id": 9005, "kind": "ruin", "poi": "ruined_tower", "x": fx + 16 * 9000, "z": fz, "near": 0, "history": [], "plan_seed": 8},
	]
	var rows := PoiSetpiecePlan.sites_from(ch, plan)
	var ids := rows.map(func(r: Dictionary) -> int: return int(r["id"]))
	_ok(ids == [9001, 9002, 9003], "get_sites rows for this region: %s (a dungeon row and one outside the cut left out)" % str(ids))
	var kinds_of := rows.map(func(r: Dictionary) -> String: return String(r["kind"]))
	_ok(kinds_of == ["battlefield", "mass_grave", "pilgrim_cairn"], "registry POI / site role -> kind (data): %s" % str(kinds_of))
	_ok(PoiSetpiecePlan.sites_from(OldChronicle.new(), plan).is_empty() and PoiSetpiecePlan.sites_from(null, plan).is_empty(), "a Chronicle without get_sites (today's) gives no rows")
	var d := RegionDesign.new()
	d.set_meta(&"poi_sites", rows)
	d.setup(vw.landscape, 1, plan, rg.use_native)
	var recs := PoiSetpiecePlan.records(d)
	var chron := {}
	var seed_made := 0
	for st: Dictionary in recs:
		if String(st["poi"]["history_source"]) == "chronicle" and st["poi"].has("chronicle_id"):
			chron[int(st["poi"]["chronicle_id"])] = st
		else:
			seed_made += 1
	_ok(chron.size() == 3, "every row stands as a place of its kind (%d of 3); the seed fills the rest (%d more, %d in all)" % [chron.size(), seed_made, recs.size()])
	_ok(seed_made >= 10, "seed-made places fill what the Chronicle leaves (%d)" % seed_made)
	for row: Dictionary in rows:
		var st2: Dictionary = chron.get(int(row["id"]), {})
		if st2.is_empty():
			continue
		var poi: Dictionary = st2["poi"]
		var at := PoiSetpiecePlan._row_pos(d, row)
		var dist := (st2["pos"] as Vector2).distance_to(at)
		var spec: Dictionary = st2["parts"][0]["spec"]
		_ok(String(poi["kind"]) == String(row["kind"]) and int(spec["seed"]) == int(row["plan_seed"]) and dist <= 160.0,
			"row %d: a %s %.0f m from its recorded spot, grown from its plan seed %d (%s, %s, cause %s, era %s %d years)" % [row["id"], poi["kind"], dist, spec["seed"], poi["layout"], poi["state"], poi["cause"], poi["era"], poi["years_ago"]])
		match int(row["id"]):
			9001:
				_ok(String(poi["cause"]) == "battle" and String(poi["state"]) == "ruined" and int(poi["years_ago"]) == 95 and String(poi["era"]) == "the_long_war", "row 9001: the battle of 95 years ago (chronicle_causes, chronicle_states, eras)")
			9002:
				_ok(String(poi["cause"]) == "plague" and String(poi["state"]) == "abandoned" and int(poi["years_ago"]) == 20 and String(poi["layout"]) == "lime_pit" and String(poi["registry_poi"]) == "plague_pit", "row 9002: the plague of year 1180, twenty years before the Chronicle's date, a lime pit beside its settlement's hamlet")
	var d2 := RegionDesign.new()
	d2.set_meta(&"poi_sites", rows)
	d2.setup(vw.landscape, 1, plan, rg.use_native)
	_ok(RegionSites.digest(d2) == RegionSites.digest(d), "Chronicle-made places are deterministic (%s)" % RegionSites.digest(d))


## The live Chronicle (old_empire, seed 1, 60 years): its own get_sites() rows and get_poi_events() in a journey's
## region, as SettlementPlanner.journey_inputs hands them to the design. The Chronicle's places stand as places of
## their kind (history_source chronicle); a seed-made ruin or abandoned place whose own history says nothing takes its
## cause from the region's real events where chronicle_causes allows (no longer only the seed's).
func _live_chronicle_checks(vw: ValleyWorld, rg: RegionPager) -> void:
	print("-- live chronicle")
	if not ClassDB.class_exists("Chronicle"):
		_ok(true, "live Chronicle not registered: skipped")
		return
	var data := DataRoot.path("config")
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	if not ch.create(data.path_join("presets/old_empire.json"), 1, data.path_join("schema.json")):
		_ok(false, "live Chronicle create: %s" % str(ch.get_error()))
		return
	ch.run_years(60)
	var setl: Array = ch.call(&"get_settlements")
	var best := {}
	var best_n := -1
	var all_sites: Array = ch.call(&"get_sites")
	for st: Dictionary in setl:
		var n := 0
		for row: Dictionary in all_sites:
			if int(row.get("near", 0)) == int(st["id"]):
				n += 1
		if n > best_n:
			best_n = n
			best = st
	var focus := int(best.get("id", 0))
	var plan := RegionDesign.make_plan(1, setl, focus)
	_ok(not plan.has("error"), "a region plan round the live Chronicle's settlement %d (%d sites near it) %s" % [focus, best_n, str(plan.get("error", ""))])
	if plan.has("error"):
		return
	var rows := PoiSetpiecePlan.sites_from(ch, plan)
	var evs := PoiSetpiecePlan.events_from(ch, plan)
	_ok(not rows.is_empty() and not evs.is_empty(), "live get_sites() and get_poi_events() reach the region: %d site rows, %d events" % [rows.size(), evs.size()])
	var d := RegionDesign.new()
	d.set_meta(&"poi_sites", rows)
	d.set_meta(&"poi_events", evs)
	d.setup(vw.landscape, 1, plan, rg.use_native)
	var recs := PoiSetpiecePlan.records(d)
	var placed := 0
	var by_events := 0
	var seed_ruins := 0
	for st: Dictionary in recs:
		var poi: Dictionary = st["poi"]
		if poi.has("chronicle_id"):
			placed += 1
			continue
		if String(poi["state"]) in ["ruined", "abandoned"]:
			seed_ruins += 1
			if String(poi["history_source"]) == "chronicle":
				by_events += 1
	_ok(placed >= 1, "the Chronicle's own places stand in the region (%d of %d rows; %d places in all)" % [placed, rows.size(), recs.size()])
	_ok(seed_ruins == 0 or by_events >= 1, "seed-made ruins take their cause from the region's real events: %d of %d" % [by_events, seed_ruins])
	var d2 := RegionDesign.new()
	d2.set_meta(&"poi_sites", PoiSetpiecePlan.sites_from(ch, plan))
	d2.set_meta(&"poi_events", PoiSetpiecePlan.events_from(ch, plan))
	d2.setup(vw.landscape, 1, plan, rg.use_native)
	_ok(RegionSites.digest(d2) == RegionSites.digest(d), "the live Chronicle's places are deterministic (%s)" % RegionSites.digest(d))
	_ok(PoiSetpiecePlan.events_from(null, plan).is_empty(), "no Chronicle, no events")


## Fingerposts may name a place of interest on or beside the arm's road (roadside.json signposts.poi_names).
func _signpost_checks(vw: ValleyWorld, rg: RegionPager) -> void:
	var named: Array = []
	var posts := 0
	for sd: int in [1, 2, 3, 4, 5, 6]:
		var d := RegionDesign.new()
		d.setup(vw.landscape, sd, RegionDesign.make_plan(sd), rg.use_native)
		var rr := RegionRoadside.new()
		rr.setup(d, sd)
		for it: Dictionary in rr.items:
			if String(it["kind"]) != "signpost":
				continue
			posts += 1
			for a: Dictionary in it["arms"]:
				if String(a["ref"]).begins_with("poi_"):
					named.append("seed %d: %s" % [sd, a["text"]])
	_ok(not named.is_empty(), "fingerposts name places of interest on their roads: %d arms of %d posts %s" % [named.size(), posts, str(named.slice(0, 6))])
