extends SceneTree
# Where realms' capitals lie from the first town of a journey, and how much of the wide country's far band would hold a seat of 180/220/260 m.
const JC := preload("res://world/settlement/tools/journey_country.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for a: String in OS.get_cmdline_user_args():
		var preset := a.get_slice(":", 0)
		var sd := int(a.get_slice(":", 1))
		var s := JC.begin(sd, preset, 4)
		var towns := {}
		for t: Dictionary in s.chronicle.get_settlements():
			towns[int(t["id"])] = t
		var fid: int = s.active_settlement_id
		var f: Dictionary = towns[fid]
		var at := Vector2(f["x"], f["z"])
		var order: Array = towns.keys().filter(func(i: int) -> bool: return i != fid)
		order.sort_custom(func(x: int, y: int) -> bool: return at.distance_to(Vector2(towns[x]["x"], towns[x]["z"])) < at.distance_to(Vector2(towns[y]["x"], towns[y]["z"])))
		var caps: Array = []
		for r: Dictionary in s.chronicle.get_realms():
			var c := int(r.get("capital", 0))
			if bool(r.get("alive", false)) and towns.has(c):
				caps.append([order.find(c) + 1, roundi(at.distance_to(Vector2(towns[c]["x"], towns[c]["z"]))), int(towns[c].get("tier", 0)), int(towns[c].get("population", 0)), String(towns[c]["name"]), String(towns[c].get("culture", "")), "own" if int(f.get("owner", -1)) == int(r["id"]) else ""])
		caps.sort()
		print("SEAT %s s%d home %s tier %d, %d places; capitals [rank, Chronicle distance, tier, people]: %s" % [preset, sd, f["name"], int(f.get("tier", 0)), towns.size(), caps.slice(0, 5)])
		var over: Dictionary = s.game_session.config_overrides if s.get("game_session") != null and s.game_session.get("config_overrides") is Dictionary else {}
		var inp: Dictionary = RegionPlanInputs.build(s.world_seed, s.chronicle.get_settlements(), fid, over, String(s.home_land), 4)
		var pl: RefCounted = load("res://world/region/region_planner.gd").new()
		var plan: Dictionary = pl.run(inp)
		if plan.has("error"):
			print("SEAT error ", plan["error"])
			continue
		var cap_ids := {}
		for r: Dictionary in s.chronicle.get_realms():
			if bool(r.get("alive", false)):
				cap_ids[int(r.get("capital", 0))] = true
		for fp: Dictionary in pl.far_places:
			if String(fp["role"]) != "village":
				print("SEAT   %s %s tier %d people %d capital %s at %.0f m" % [fp["role"], fp["rec"].get("name", ""), int(fp["rec"].get("tier", 0)), int(fp["rec"].get("population", 0)), cap_ids.has(int(fp["rec"].get("id", 0))), (fp["at"] as Vector2).length()])
		# ground: nodes of the far band clear of river and rim whose land rises and falls no more than a city's rule allows
		var n: int = pl.n
		var cell: float = pl.cell
		for R: float in [180.0, 220.0, 260.0]:
			var asked := 0
			var ok := 0
			var ok15 := 0
			var hill := 0
			for j in range(0, n, 4):
				for i in range(0, n, 4):
					var x: float = pl._gx(i)
					var z: float = pl._gx(j)
					var r2 := sqrt(x * x + z * z)
					if r2 < 2500.0 or r2 > 3500.0 or maxf(absf(x), absf(z)) + R + 40.0 > pl.half:
						continue
					asked += 1
					if pl.g_redge[j * n + i] < R + 20.0:
						continue
					var rough: float = pl._pad_range(i, j, R)
					ok += int(rough <= 18.0)
					ok15 += int(rough <= 27.0)
					hill += int(rough <= 27.0 and rough >= 8.0)
			print("SEAT   outline %d m: %d of %d spots within 18 m of relief, %d within 27 m, %d of those with a hill of 8 m or more; half %d m, cell %.0f" % [R, ok, asked, ok15, hill, pl.half, cell])
	quit(0)
