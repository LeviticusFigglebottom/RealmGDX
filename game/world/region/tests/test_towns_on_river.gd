extends SceneTree
## People found their towns at fords, bridges and landings: from country number 5 on a town and a city stand on the river that runs through the
## country, or for a reason with a name (RegionPlanner._wants_river, _bank_site, _town_bridges; quarter_ground.json region_towns.far.on_river).
##   TR1  over twenty journeys as the menu begins them: nearly every city and every second town at least has the river before its houses
##   TR2  most of those have a road over a bridge at the town; every one stands on dry, level ground beside the water, not in it
##   TR3  every other one says why it lies where it does, and it is so: the Chronicle's mine or quarry, a hill, a crossing of roads
##   TR4  number 4 knows nothing of it
##   Planted: towns founded as before (RegionPlanner.tool_dry), and TR1 says so.
##   godot --headless --path game --script res://world/region/tests/test_towns_on_river.gd [-- seeds=1,2,3]

const RegionPlan := preload("res://world/region/region_plan.gd")

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const Planner := preload("res://world/region/region_planner.gd")
const PRESETS: Array[String] = ["old_empire", "free_cities", "frontier_colonies", "dark_age", "shattered_provinces"]
const BEFORE_M := 175.0             # from the town's middle to the water: its lower houses stand on the bank
const AT_M := 280.0

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _plan(sd: int, preset: String, rev: int) -> Dictionary:
	var s := JourneyCountry.begin(sd, preset, rev)
	return RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})


## Towns and cities of a plan as they lie: [part, name, water_m, bridge_m, ways, word].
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
		out.append([String(h["part"]), String(h["name"]), float(RegionPlan.river_at(plan, p.x, p.y)["edge_m"]), bridge, ways, String(h.get("founded_on", "")), float(h["radius_m"])])
	return out


static func _share(all: Array, part: String) -> float:
	var of := all.filter(func(r: Array) -> bool: return r[0] == part)
	return float(of.filter(func(r: Array) -> bool: return float(r[2]) <= BEFORE_M).size()) / maxf(float(of.size()), 1.0)


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var seeds: Array = ["1", "2", "3", "4"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(","))
	var all: Array = []
	var wrong: Array = []
	for sd: String in seeds:
		for preset: String in PRESETS:
			for r: Array in _lie(_plan(int(sd), preset, RegionSwitch.TOWNED)):
				all.append(r)
				print("     %s %s: %s %s, %s; water %.0f m, bridge %s, %d ways" % [preset, sd, r[0], r[1], r[5], r[2], "%.0f m" % r[3] if r[3] < 5000.0 else "none", r[4]])
				var on := float(r[2]) <= BEFORE_M
				if on != (r[5] == "river") or r[5] == "crossroads" and int(r[4]) < 2 or r[5] == "" or float(r[2]) < float(r[6]):
					wrong.append("%s %s %s: %s, water %.0f m, %d ways" % [preset, sd, r[1], r[5], r[2], r[4]])
	_ok("TR1", _share(all, "city") >= 0.8 and _share(all, "town") >= 0.5, "on the river: %.0f %% of the cities, %.0f %% of the towns (%d places)" % [_share(all, "city") * 100.0, _share(all, "town") * 100.0, all.size()])
	var on_it := all.filter(func(r: Array) -> bool: return r[5] == "river")
	var over := on_it.filter(func(r: Array) -> bool: return float(r[3]) <= AT_M).size()
	_ok("TR2", over * 3 >= on_it.size() * 2 and not on_it.is_empty(), "%d of %d of them have a bridge at the town" % [over, on_it.size()])
	_ok("TR3", wrong.is_empty(), "each says why it lies there, and it is so", ", ".join(wrong))
	var four := _plan(int(seeds[0]), PRESETS[0], RegionSwitch.QUARTERED)
	_ok("TR4", (four["hamlets"] as Array).all(func(h: Dictionary) -> bool: return not h.has("founded_on") and not h.has("bridge")), "number 4 has no such word")
	Planner.tool_dry = true
	OS.set_environment("REALM_NO_FIELD_CACHE", "1")      # (a plan kept on disk knows nothing of the fault)
	var before: Array = []
	for preset2: String in PRESETS:
		before.append_array(_lie(_plan(int(seeds[0]), preset2, RegionSwitch.TOWNED)))
	Planner.tool_dry = false
	OS.set_environment("REALM_NO_FIELD_CACHE", "")
	_ok("TR1", _share(before, "city") < 0.8, "(fault) founded as before is caught", "%.0f %% of the cities" % (_share(before, "city") * 100.0))
	print("TOWNS ON THE RIVER: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
