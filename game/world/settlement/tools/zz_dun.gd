extends SceneTree
# the dungeons of a journey by their way from home: PRESET:SEED:NUMBER ...
const JC := preload("res://world/settlement/tools/journey_country.gd")
const JK := preload("res://core/journey_knobs.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var tot := {"sites": 0, "up": 0, "up_near": 0, "preset_up": 0, "journeys": 0, "row": 0}
	for a: String in OS.get_cmdline_user_args():
		var s := JC.begin(int(a.get_slice(":", 1)), a.get_slice(":", 0), int(a.get_slice(":", 2)))
		var p := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
		var ov: Dictionary = JK.overrides_of(s)
		var ro := SiteDungeonRoster.from_region_plan(p, DungeonRoster.resolve_knobs(ov), {}, ov)
		var home := ""
		for h: Dictionary in p["hamlets"]:
			if bool(h.get("hub", false)):
				home = String(h["node"])
		var g := {}
		for r: Dictionary in p["roads"]:
			for e: Array in [[r["from"], r["to"]], [r["to"], r["from"]]]:
				(g.get_or_add(String(e[0]), []) as Array).append([String(e[1]), float(r["length_m"])])
		var far := {home: 0.0}
		var open := [home]
		while not open.is_empty():
			var b := 0
			for i in open.size():
				if far[open[i]] < far[open[b]]:
					b = i
			var at: String = open.pop_at(b)
			for e2: Array in g.get(at, []):
				if far[at] + e2[1] < float(far.get(e2[0], INF)):
					far[e2[0]] = far[at] + e2[1]
					if not open.has(e2[0]):
						open.append(e2[0])
		var list: Array = []
		for site: Dictionary in p["sites"]:
			var pl: Dictionary = (ro["plans_by_site_id"] as Dictionary).get(String(site["id"]), {})
			if pl.is_empty():
				continue
			var rec: Dictionary = ro["records_by_site_id"][String(site["id"])]
			list.append([float(far.get(String(site["node"]), 99999.0)), int(pl["tier"]), int(rec["tier"]), String(pl.get("preset", "")), String(pl["kind"]), site["pos"]])
		list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		tot["journeys"] += 1
		var line := ""
		var ups: Array = []
		var last_up := false
		for i2 in list.size():
			var e3: Array = list[i2]
			line += " %d:t%d%s" % [e3[0], e3[1], "(%s, site t%d)" % [e3[3], e3[2]] if e3[3] != "" else ""]
			var by: Array = []
			for k in range(maxi(i2 - 2, 0), mini(i2 + 3, list.size())):
				if k != i2:
					by.append(int(list[k][1]))
			by.sort()
			tot["sites"] += 1
			var mid := (float(by[(by.size() - 1) / 2]) + float(by[by.size() / 2])) * 0.5 if not by.is_empty() else 9.0
			var up := float(e3[1]) >= mid + 2.0
			if up:
				ups.append("no %d at %d m: %s t%d among %s%s" % [i2 + 1, e3[0], e3[4], e3[1], by, " PRESET " + e3[3] + " site t%d" % e3[2] if e3[3] != "" else ""])
				tot["up"] += 1
				tot["up_near"] += int(i2 < 6)
				tot["preset_up"] += int(e3[3] != "")
				tot["row"] += int(last_up)
			last_up = up
		print("DUN ", a, " home ", home, " n ", list.size(), " |", line)
		for u: String in ups:
			print("  UP ", u)
	print("TOTAL ", tot)
	quit(0)
