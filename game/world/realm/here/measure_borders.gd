extends SceneTree
## Tool (not a test): how often the walked country of a New Journey lies in more than one realm. For each preset and seed the
## Chronicle is grown as New Journey grows it (WarWorlds.grow, a newcomer in the largest town, the near country) and the design's plan
## is asked which settlements it walks to; then the owners are counted at the opening and `years` later, and the borders the war's own
## rule finds between neighbours by road (WarPlaces._borders).
##   godot --headless --path game --script res://world/realm/here/measure_borders.gd -- [presets=a,b] [seeds=1,2] [years=5,20]

const WW := preload("res://tests/war/war_worlds.gd")
const Knobs := preload("res://core/journey_knobs.gd")

const PRESETS := "old_empire,shattered_provinces,free_cities,dark_age,frontier_colonies,daggerfall_classic"      # theme-lint: ok (the presets' ids)
const SEEDS := "1,2,3,5,7,11,13,42"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {"presets": PRESETS, "seeds": SEEDS, "years": "5,20"}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var years: Array = Array(String(a["years"]).split(",")).map(func(x: String) -> int: return int(x))
	for preset: String in String(a["presets"]).split(","):
		var tally := {}
		for sd: String in String(a["seeds"]).split(","):
			var ch := WW.grow(preset, int(sd), "")
			var home := int(Knobs.first_town(ch).get("id", 0))
			WW.open(ch, home)
			var t0 := int(ch.call(&"get_tick"))
			var plan := RegionDesign.make_plan(int(sd), ch.call(&"get_settlements"), home, {}, "?", RegionSwitch.NEW_JOURNEYS)
			for y: int in [0] + years:
				if y > 0:
					ch.call(&"run_to_tick", t0 + y * int(ch.call(&"ticks_per_year")) if ch.has_method(&"ticks_per_year") else t0 + y * 360 * 1440)
				var r := look(ch, plan)
				print("%-20s seed %-3s +%-2d y  %d towns walked, %d realms of %d alive, %d borders (%d at war)  %s" % [preset, sd, y, r["towns"], r["realms"], r["alive"], r["borders"], r["war"], str(r["who"])])
				var k: Array = tally.get_or_add(y, [0, 0, 0, 0])
				k[0] += 1
				k[1] += 1 if int(r["realms"]) > 1 else 0
				k[2] += 1 if int(r["borders"]) > 0 else 0
				k[3] += 1 if int(r["war"]) > 0 else 0
		for y: int in tally:
			print("SUM %-20s +%-2d y  of %d journeys %d walk in more than one realm, %d have a border on a road, %d one at war" % [preset, y, tally[y][0], tally[y][1], tally[y][2], tally[y][3]])
	quit(0)


## The walked towns' owners now, and the borders on the plan's own roads.
static func look(ch: Object, plan: Dictionary) -> Dictionary:
	var roads := {}
	var at := {}
	for nd: Dictionary in plan.get("nodes", []):
		at[String(nd["id"])] = Vector2(nd["pos"]) if nd.has("pos") else Vector2(float(nd.get("x", 0)), float(nd.get("z", 0)))
	for rd: Dictionary in plan.get("roads", []):
		var p := PackedVector2Array([at.get(String(rd["from"]), Vector2.ZERO), at.get(String(rd["to"]), Vector2.ONE)])
		roads[String(rd["id"])] = {"pts": p, "len": maxf(float(rd.get("length_m", 0.0)), p[0].distance_to(p[1]))}
	var net := RoadRoutes.graph(roads, plan)
	var w := WarPlaces.read(ch, net, plan, Rect2())
	var who := {}
	for sid: int in w["towns"]:
		var o := int(w["towns"][sid]["owner"])
		who[o] = int(who.get(o, 0)) + 1
	var rows := WarPlaces._borders(w, net, roads)
	var alive := (ch.call(&"get_realms") as Array).filter(func(r: Dictionary) -> bool: return bool(r.get("alive", true))).size()
	return {"towns": (w["towns"] as Dictionary).size(), "realms": who.size(), "alive": alive, "borders": rows.size(),
		"war": rows.filter(func(r: Dictionary) -> bool: return bool(r["site"]["war"])).size(),
		"who": who.keys().map(func(o: int) -> String: return "%s x%d" % [String((w["realms"].get(o, {}) as Dictionary).get("name", "nobody")), who[o]])}
