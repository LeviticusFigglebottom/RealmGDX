extends SceneTree
## People found their towns for a reason one can see: from country number 5 on a town and a city stand at a ford, a harbour, beside a mill's
## water, at a crossroads, in a pass, by a mine, on a hill with a spring, round a shrine (RegionPlanner._whys, _why_site, _bank_site;
## quarter_ground.json region_towns.far.on_river).
##   TR1  over twenty journeys as the menu begins them: about half to two thirds stand on water, most cities do
##   TR2  a ford has its bridge; every one stands on dry, level ground beside the water, not in it
##   TR3  each says why it lies where it does, and it is so: the water's distance, the high ground, the ways that meet there
##   TR4  number 4 knows nothing of it
##   TR5  no two of a journey for the same reason, and none is the reason of more than a third of all
##   TR6  no road runs in the river but over a bridge
##   Planted: towns founded as before (RegionPlanner.tool_dry), and TR5 says so.
##   godot --headless --path game --script res://world/region/tests/test_towns_on_river.gd [-- seeds=1,2,3]

const RegionPlan := preload("res://world/region/region_plan.gd")

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const Planner := preload("res://world/region/region_planner.gd")
const PRESETS: Array[String] = ["old_empire", "free_cities", "frontier_colonies", "dark_age", "shattered_provinces"]
const BEFORE_M := 175.0             # from the town's middle to the water: its lower houses stand on the bank
const BESIDE_M := 230.0
const AT_M := 280.0
const WATER: Array[String] = ["ford", "harbour", "mill"]

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _plan(sd: int, preset: String, rev: int) -> Dictionary:
	var s := JourneyCountry.begin(sd, preset, rev)
	return RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})


## Towns and cities of a plan as they lie: [part, name, water_m, bridge_m, ways, word, radius_m, the highest ground each way, the lowest].
static func _lie(plan: Dictionary) -> Array:
	var out: Array = []
	for h: Dictionary in plan["hamlets"]:
		if not ["town", "city"].has(String(h.get("part", ""))):
			continue
		var p: Vector2 = h["pos"]
		var bridge := INF
		for b: Dictionary in plan["bridges"]:
			bridge = minf(bridge, (b["pos"] as Vector2).distance_to(p))
		var ways := 0
		for rd: Dictionary in plan["roads"]:
			var pts: PackedVector2Array = rd["points"]
			for k in [0, pts.size() - 1]:
				ways += int(pts[k].distance_to(p) < 30.0)
		out.append([String(h["part"]), String(h["name"]), float(RegionPlan.river_at(plan, p.x, p.y)["edge_m"]), bridge, ways, String(h.get("founded_on", "")), float(h["radius_m"]), _round(plan, p, float(h["ground_y"]), 1.0), _round(plan, p, float(h["ground_y"]), -1.0)])
	return out


## The highest (up = 1) or lowest (-1) ground in each of the eight directions, 130 to 300 m off, in whole metres over the town's middle.
static func _round(plan: Dictionary, p: Vector2, y: float, up: float) -> Array:
	var out: Array = []
	for d in 8:
		var best := -INF
		for m: float in [130.0, 180.0, 240.0, 300.0]:
			var q := p + Vector2.from_angle(TAU * float(d) / 8.0) * m
			best = maxf(best, (RegionPlan.elevation_at(plan, q.x, q.y) - y) * up)
		out.append(int(best * up))
	return out


static func _most(all: Array) -> float:
	var by := {}
	for r: Array in all:
		by[r[5]] = int(by.get(r[5], 0)) + 1
	return float(by.values().max()) / float(all.size()) if not all.is_empty() else 0.0


## The points of roads that lie in the river, farther from every bridge than it is long.
static func _swims(plan: Dictionary) -> Array:
	var out: Array = []
	for rd: Dictionary in plan["roads"]:
		var pts: PackedVector2Array = rd["points"]
		for i in range(1, pts.size()):
			for k in 4:
				var p := pts[i - 1].lerp(pts[i], float(k + 1) / 4.0)
				if float(RegionPlan.river_at(plan, p.x, p.y)["edge_m"]) < 0.0 and not (plan["bridges"] as Array).any(func(b: Dictionary) -> bool: return (b["pos"] as Vector2).distance_to(p) <= float(b["length_m"]) * 0.5 + 2.0):
					out.append("%s at %s" % [rd["id"], p])
	return out


## Is it so? By the plan's own water and ways, and the land's heights round the town (metres over its middle, eight directions).
static func _is_so(r: Array) -> bool:
	var water := float(r[2])
	var land: Array = r[7]
	if water < float(r[6]):
		return false
	match String(r[5]):
		"ford", "harbour":
			return water <= BEFORE_M
		"mill":
			return water <= BESIDE_M
		"crossroads":
			return int(r[4]) >= 3
		"mine":
			return land.max() >= 5
		"spring":
			return (r[8] as Array).filter(func(y: int) -> bool: return y < 0).size() >= 5
		"pass":
			return range(4).any(func(k: int) -> bool: return mini(land[k], land[k + 4]) >= 3)
		"shrine", "market":
			return int(r[4]) >= 2
	return false


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var seeds: Array = ["1", "2", "3", "4"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(","))
	var all: Array = []
	var wrong: Array = []
	var twice: Array = []
	var swims: Array = []
	for sd: String in seeds:
		for preset: String in PRESETS:
			var plan := _plan(int(sd), preset, RegionSwitch.TOWNED)
			var here := _lie(plan)
			swims.append_array(_swims(plan).map(func(w: String) -> String: return "%s %s %s" % [preset, sd, w]))
			for r: Array in here:
				all.append(r)
				print("     %s %s: %s %s, why here: %s; water %.0f m, bridge %s, %d ways, land round it %s" % [preset, sd, r[0], r[1], r[5], r[2], "%.0f m" % r[3] if r[3] < 5000.0 else "none", r[4], r[7]])
				if not _is_so(r):
					wrong.append("%s %s %s: %s, water %.0f m, %d ways, %s" % [preset, sd, r[1], r[5], r[2], r[4], r[7]])
			if here.size() > 1 and here[0][5] == here[1][5]:
				twice.append("%s %s: %s" % [preset, sd, here[0][5]])
	var wet := all.filter(func(r: Array) -> bool: return WATER.has(r[5])).size() / maxf(float(all.size()), 1.0)
	var cities := all.filter(func(r: Array) -> bool: return r[0] == "city")
	var wet_c := cities.filter(func(r: Array) -> bool: return WATER.has(r[5])).size() / maxf(float(cities.size()), 1.0)
	_ok("TR1", wet >= 0.45 and wet <= 0.7 and wet_c >= 0.5, "on water: %.0f %% of all %d, %.0f %% of the cities" % [wet * 100.0, all.size(), wet_c * 100.0])
	var fords := all.filter(func(r: Array) -> bool: return r[5] == "ford")
	var over := fords.filter(func(r: Array) -> bool: return float(r[3]) <= AT_M).size()
	_ok("TR2", over == fords.size() and over > 0, "%d of %d fords have their bridge at the town" % [over, fords.size()])
	_ok("TR3", wrong.is_empty(), "each says why it lies there, and it is so", ", ".join(wrong))
	_ok("TR5", twice.is_empty() and _most(all) <= 0.34, "no two of a journey alike; the commonest reason is that of %.0f %%" % (_most(all) * 100.0), ", ".join(twice))
	_ok("TR6", swims.is_empty(), "no road in the river but over its bridge", ", ".join(swims.slice(0, 8)))
	var four := _plan(int(seeds[0]), PRESETS[0], RegionSwitch.QUARTERED)
	_ok("TR4", (four["hamlets"] as Array).all(func(h: Dictionary) -> bool: return not h.has("founded_on") and not h.has("bridge")), "number 4 has no such word")
	Planner.tool_dry = true
	OS.set_environment("REALM_NO_FIELD_CACHE", "1")      # (a plan kept on disk knows nothing of the fault)
	var before: Array = []
	for preset2: String in PRESETS:
		before.append_array(_lie(_plan(int(seeds[0]), preset2, RegionSwitch.TOWNED)))
	Planner.tool_dry = false
	OS.set_environment("REALM_NO_FIELD_CACHE", "")
	_ok("TR5", _most(before) > 0.34, "(fault) founded as before is caught", "%.0f %% for one reason" % (_most(before) * 100.0))
	print("TOWNS ON THE RIVER: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
