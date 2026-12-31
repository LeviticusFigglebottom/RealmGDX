extends SceneTree
## Cloud DB, the lead's order of 25 December: which dungeon of the country is the first a new hero meets. For each seed the
## mouths nearest to the home's square, by the road and by the crow, with kind, size, tier, plan and what they ask of him;
## `--play=1` has the looker, a fresh hero, play the first of each whole. One JSON line a mouth. (The home's own barrow stands
## in every world and is no mouth of the country: docs/cloud/db/HOME_SITE.md.)
## godot --headless --path game --script res://world/dungeons/db/tools/run_db_first.gd -- [--seeds=1,2] [--near=3] [--play=1] [--out=<file>]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(n: String, or_else := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return or_else


## Metres along the country's roads from `from` to `to`: the roads' own points a graph (points within 12 m of each other joined),
## the ends joined to the nearest point; INF when no road leads there.
static func by_road(roads: Array, from: Vector2, to: Vector2) -> float:
	var pts: PackedVector2Array = []
	var links: Array = []
	for rd: Dictionary in roads:
		var p: PackedVector2Array = rd["points"]
		var last := -1
		for i in p.size():
			if last >= 0 and pts[last].distance_to(p[i]) < 6.0 and i < p.size() - 1:
				continue
			pts.append(p[i])
			links.append([])
			if last >= 0:
				var d := pts[last].distance_to(p[i])
				(links[last] as Array).append([pts.size() - 1, d])
				(links[-1] as Array).append([last, d])
			last = pts.size() - 1
	var cells := {}
	for i in pts.size():
		var c := Vector2i((pts[i] / 12.0).floor())
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for j: int in cells.get(c + Vector2i(dx, dy), []):
					var d := pts[i].distance_to(pts[j])
					if d < 12.0:
						(links[i] as Array).append([j, d])
						(links[j] as Array).append([i, d])
		(cells.get_or_add(c, []) as Array).append(i)
	var near := func(q: Vector2) -> int:
		var b := -1
		for i in pts.size():
			if b < 0 or pts[i].distance_squared_to(q) < pts[b].distance_squared_to(q):
				b = i
		return b
	var a: int = near.call(from)
	var z: int = near.call(to)
	if a < 0:
		return INF
	var dist := {a: 0.0}
	var open: Array = [[0.0, a]]
	while not open.is_empty():
		var k := 0
		for i in open.size():
			if float(open[i][0]) < float(open[k][0]):
				k = i
		var n: Array = open[k]
		open.remove_at(k)
		if int(n[1]) == z:
			return float(n[0]) + pts[a].distance_to(from) + pts[z].distance_to(to)
		if float(n[0]) > float(dist[n[1]]):
			continue
		for l: Array in links[n[1]]:
			var d := float(n[0]) + float(l[1])
			if d < float(dist.get(l[0], INF)):
				dist[l[0]] = d
				open.append([d, l[0]])
	return INF


func _run() -> void:
	var f := FileAccess.open(_arg("out"), FileAccess.WRITE) if _arg("out") != "" else null
	var firsts: Array = []
	for ss: String in _arg("seeds", "1,2,3,4,5,6,7,8").split(","):
		var s := int(ss)
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.setup(bel, s, RegionDesign.make_plan(s, [], 0, {}), true)
		var ro := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {})
		var rows: Array = []
		for e: Dictionary in d.entrances:
			var plan: Dictionary = (ro.plans_by_site_id as Dictionary).get(String(e.plan_site), {})
			if plan.is_empty():
				continue
			var mouth: Vector2 = e.mouth
			var occ: Array = (plan.get("occupants", {}) as Dictionary).get("packs", [])
			var L0: Dictionary = plan.levels[0]
			rows.append({seed = s, at = [roundi(mouth.x), roundi(mouth.y)], crow_m = roundi(mouth.length()), road_m = by_road(d.plan.get("roads", []), Vector2.ZERO, mouth),
				site = String(e.plan_site), kind = String(plan.kind), size = String(plan.size), tier = int(plan.tier), levels = (plan.levels as Array).size(), layout = String(L0.get("layout", plan.get("layout", ""))),
				rooms0 = (L0.rooms as Dictionary).size(), packs = occ.map(func(p: Dictionary) -> String: return "%s:%s" % [p.get("role", ""), p.get("species", "")]),
				puzzles = (plan.get("puzzles", []) as Array).map(func(p: Dictionary) -> String: return String(p.get("model", p.get("kind", "")))), lord = String(DbBossBook.pick(plan).get("id", "")), plan = plan})
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.road_m) < float(b.road_m) if a.road_m != b.road_m else int(a.crow_m) < int(b.crow_m))
		for i in mini(int(_arg("near", "3")), rows.size()):
			var r: Dictionary = rows[i].duplicate()
			r["nth"] = i + 1
			r.erase("plan")
			r.road_m = roundi(r.road_m) if is_finite(r.road_m) else -1
			print("FIRST ", JSON.stringify(r))
			if f != null:
				f.store_line(JSON.stringify(r))
		if not rows.is_empty():
			firsts.append(rows[0])
	if _arg("play") == "1":
		var vs := DelveBotRun.boot("")
		var world := DelveBotWorld.new()
		root.add_child(world)
		world.setup(vs)
		for r: Dictionary in firsts:
			var plan: Dictionary = r.plan
			plan.site_id = "first%d_%s" % [r.seed, plan.site_id]
			DelveBotRun.play(world, [{plan = plan, kind = r.kind, size = r.size, tier = r.tier, seed = r.seed, minutes_band = []}], ["looker"], DelveBotRun.config(), "", func(x: Dictionary) -> void:
				x["seed"] = r.seed
				print("PLAYED ", JSON.stringify(DelveBotRun.json_safe(x)))
				if f != null:
					f.store_line(JSON.stringify(DelveBotRun.json_safe(x)))
					f.flush())
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	quit(0)
