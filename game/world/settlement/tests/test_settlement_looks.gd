extends SceneTree
## Gates for the settlements' inns, looks and plots (docs/slice/b1/SETTLEMENTS.md 18):
##   1 inn variants: every settlement's inn is one of rules.inns, no two inns of a valley share a variant while
##     variants last, and over the seeds at least three inn models stand;
##   2 looks: no house look (model, walls, roof) on more than looks.max_each buildings, or a third, of a settlement, and the houses of
##     two settlements of a valley do not look alike (their sets of looks differ);
##   3 the plot hook: SettlementPlanner.plots_of gives one plot per building with a counter-clockwise polygon that holds
##     its house's centre and door, a door cell on the 0.5 m lattice, a path from the door to the street, and keep_free
##     rects that hold the door's apron; no plot's house stands in another plot's keep_free;
##   4 a house's look reaches the grammar: two looks of one model and seed grow different materials, and a part
##     without a look keys exactly as before (Belorgard's keys).
## godot --headless --path game --script res://world/settlement/tests/test_settlement_looks.gd

const D := preload("res://world/region/region_design.gd")
const Job := preload("res://world/grammar/voxel_craft_job.gd")
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]

var fails := 0
var checks := 0
var bel: ValleyLandscapeBuilder


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _design(seed_v: int) -> RegionDesign:
	var d := RegionDesign.new()
	d.setup(bel, seed_v, D.make_plan(seed_v, [], 0, {}), true)
	return d


## The hearthfolk build with what the land gives: no straw in the snow or under a hot sun, thatch at home.
func _warmth(r: Dictionary) -> void:
	var home := SettlementCity.culture_rules(r, "hearthfolk")
	var straw := {}
	for land: String in ["cactus_scrub", "savanna", "olive_terraces", "taiga", "tundra", "temperate_meadow", "steppe"]:
		straw[land] = _straw(r, home, land)
	_ok(straw["cactus_scrub"] == 0 and straw["savanna"] == 0 and straw["olive_terraces"] == 0, "no thatch in the hot and warm lands %s" % str(straw))
	_ok(straw["taiga"] == 0 and straw["tundra"] == 0, "no thatch in the frozen lands")
	_ok(straw["temperate_meadow"] > 0 and straw["steppe"] > 0, "thatch in the cool lands, as at home")
	var stiff := home.duplicate(true)
	stiff.erase("by_warmth")
	_ok(_straw(r, stiff, "cactus_scrub") > 0, "planted: a people that builds alike everywhere is caught")


func _straw(r: Dictionary, rules_of: Dictionary, land: String) -> int:
	var b := SettlementCity.Build.new()
	b.r = r
	b.cr = rules_of
	b.style = {"culture": "hearthfolk", "biome": land, "wealth": 1}
	b.setup_looks({"culture": "hearthfolk", "trade": "grain"}, {}, {}, 1, 2)
	return b.looks.filter(func(l: Dictionary) -> bool: return String(l["roof"]).contains("thatch")).size()


func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].x * poly[(i + 1) % poly.size()].y - poly[(i + 1) % poly.size()].x * poly[i].y
	return a * 0.5


func _run() -> void:
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var r := SettlementPlanner.rules_of(_design(1))      # the rules of the country it looks at
	var inn_ids := {}
	for v: Dictionary in r.get("inns", []):
		inn_ids[String(v["id"])] = String(v["model"])
	_ok(inn_ids.size() >= 3, "rules.inns holds %d variants (3 or more)" % inn_ids.size())
	var max_each := int((r.get("looks", {}) as Dictionary).get("max_each", 2))
	var models_seen := {}
	var inn_dupes := 0
	var over_cap: Array = []
	var alike_pairs: Array = []
	var plot_bad: Array = []
	var plots_n := 0
	var no_inn := 0
	for s in SEEDS:
		var d := _design(s)
		var used := {}
		var look_sets: Array = []
		for rec: Dictionary in d.settlement_recs:
			var inn := String(rec.get("inn", ""))
			var has_inn := false
			for b: Dictionary in rec["buildings"]:
				if String(b["role"]) == "inn":
					has_inn = true
					models_seen[String(b["model"])] = true
					# the variant's model, or the form its people give an inn (rules town_cultures.swap)
					var own := String((SettlementCity.culture_rules(r, String(rec["culture"]), String(rec.get("tier", ""))).get("swap", {}) as Dictionary).get(String(b["type"]), ""))
					if String(b["model"]) != String(inn_ids.get(inn, "?")) and String(b["model"]) != own and not bool(b.get("let", false)):      # (in six houses somebody has a bed to let: a house as the others are)
						plot_bad.append("seed %d %s: inn grows %s, variant %s" % [s, rec["id"], b["model"], inn])
			if not has_inn:
				no_inn += 1
			if used.has(inn) and used.size() < inn_ids.size():
				inn_dupes += 1
			used[inn] = true
			var sig: Dictionary = rec["signature"]
			var looks := {}
			for mk: String in sig["models"]:
				if int(sig["models"][mk]) > maxi(max_each, ceili(float((rec["buildings"] as Array).size()) * 0.34)) and mk.contains("/"):
					over_cap.append("seed %d %s: %s x%d" % [s, rec["id"], mk, int(sig["models"][mk])])
				if mk.contains("/"):
					looks[mk.get_slice(" ", 1)] = true
			look_sets.append(looks)
			# ---- 3 plots
			var plots := SettlementPlanner.plots_of(rec)
			plots_n += plots.size()
			if plots.size() != (rec["buildings"] as Array).size():
				plot_bad.append("seed %d %s: %d plots for %d buildings" % [s, rec["id"], plots.size(), (rec["buildings"] as Array).size()])
			for pl: Dictionary in plots:
				var poly: PackedVector2Array = pl["poly"]
				var b2: Dictionary = {}
				for b3: Dictionary in rec["buildings"]:
					if String(b3["id"]) == String(pl["id"]):
						b2 = b3
				var why := ""
				if poly.size() != 4 or _area(poly) <= 0.0:
					why = "polygon not counter-clockwise"
				elif not Geometry2D.is_point_in_polygon(b2["pos"], poly):
					why = "house centre outside its plot"
				elif not Geometry2D.is_point_in_polygon((pl["door"] as Vector2) + (pl["front"] as Vector2) * 0.2, poly):
					why = "door outside its plot"
				elif (pl["door_cell"] as Vector2i) != Vector2i(floori((pl["door"] as Vector2).x / 0.5), floori((pl["door"] as Vector2).y / 0.5)):
					why = "door cell"
				elif (pl["path"] as PackedVector2Array).is_empty():
					why = "no path"
				elif (pl["path"] as PackedVector2Array)[-1].distance_to(pl["street_edge"]) > 1.0:
					why = "path ends %.1f m from the street" % (pl["path"] as PackedVector2Array)[-1].distance_to(pl["street_edge"])
				else:
					var apron := false
					for kr: Rect2 in pl["keep_free"]:
						if kr.has_point((pl["door"] as Vector2) + (pl["front"] as Vector2) * 0.8):
							apron = true
					if not apron:
						why = "no keep_free before the door"
				for pl2: Dictionary in plots:
					if pl2 == pl or why != "":
						continue
					for kr2: Rect2 in pl2["keep_free"]:
						if kr2.has_point(b2["pos"]):
							why = "house centre in the keep_free of %s" % pl2["id"]
				if why != "":
					plot_bad.append("seed %d %s: %s" % [s, pl["id"], why])
		for i in look_sets.size():
			for j in range(i + 1, look_sets.size()):
				if not (look_sets[i] as Dictionary).is_empty() and (look_sets[i] as Dictionary).keys() == (look_sets[j] as Dictionary).keys():
					alike_pairs.append("seed %d: settlements %d and %d have one set of looks" % [s, i, j])
	_warmth(r)
	print("  inn models over %d seeds: %s; settlements without an inn: %d" % [SEEDS.size(), ", ".join(models_seen.keys()), no_inn])
	_ok(inn_dupes == 0, "no two inns of a valley share a variant while variants last (%d repeats)" % inn_dupes)
	_ok(models_seen.size() >= 3, "at least three inn models stand over the seeds (%d)" % models_seen.size())
	for l in over_cap.slice(0, 8):
		print("       " + l)
	_ok(over_cap.is_empty(), "no look on more than %d buildings of a settlement (%d over)" % [max_each, over_cap.size()])
	for l2 in alike_pairs.slice(0, 8):
		print("       " + l2)
	_ok(alike_pairs.is_empty(), "no two settlements of a valley share their set of looks")
	for l3 in plot_bad:
		print("       " + l3)
	_ok(plot_bad.is_empty() and plots_n > 0, "plots_of: %d plots, every one sound (%d faults)" % [plots_n, plot_bad.size()])
	# ---- 4 the look reaches the grammar; no look keys as before
	var bare := {"kind": "structure", "type": "cottage", "seed": 7}
	_ok(Job.key_of(bare) == "structure|cottage|7", "a part without style keys as before (%s)" % Job.key_of(bare))
	var st1 := {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 1}
	var with_s := {"kind": "structure", "type": "cottage", "seed": 7, "style": st1}
	_ok(Job.key_of(with_s) == "structure|cottage|7|hearthfolk|mixed_forest|1", "a part with style and no look keys as before (%s)" % Job.key_of(with_s))
	var p_a := CottageGrammar.plan_for({type = "cottage", plan_seed = 7}, {culture = "hearthfolk", biome = "mixed_forest", wealth = 1, look = {walls = "logwall", roof = "shingle"}})
	var p_b := CottageGrammar.plan_for({type = "cottage", plan_seed = 7}, {culture = "hearthfolk", biome = "mixed_forest", wealth = 1, look = {walls = "drystone", roof = "slate"}})
	var p_0 := CottageGrammar.plan_for({type = "cottage", plan_seed = 7}, {culture = "hearthfolk", biome = "mixed_forest", wealth = 1})
	print("  look logwall/shingle: walls %s roof %s; drystone/slate: walls %s roof %s; none: walls %s roof %s" % [p_a.materials.plaster, p_a.roof.style,
		p_b.materials.plaster, p_b.roof.style, p_0.materials.plaster, p_0.roof.style])
	_ok(p_a.materials.plaster != p_b.materials.plaster and p_a.roof.style != p_b.roof.style, "two looks grow different walls and roofs")
	_ok(p_a.bays_x == p_b.bays_x and p_a.bays_z == p_b.bays_z and p_a.bays_x == p_0.bays_x, "a look changes materials, not the massing")
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
