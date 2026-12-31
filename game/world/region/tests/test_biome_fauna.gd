extends SceneTree
## Gates for the region's fauna (docs/cloud/l/FAUNA.md):
##   1 determinism: the same seed gives the same plan (digest, twice in this run; the digest is printed so two runs
##     can be compared), another seed another;
##   2 each biome has its own species: the kinds planned where a biome rules differ from biome to biome;
##   3 no ground animal stands in water, on a road, on a site pad, in a site or POI footprint, in a hamlet or Belorgard;
##   4 the drawn pool stays within every class's cap, near a viewer; nothing is drawn far from every viewer;
##   5 two viewers far apart each get life near them;
##   6 a herd bolts from a viewer who comes close, to a spot where every member may stand;
##   7 night and weather: nocturnal kinds at night, fewer birds in a storm, none in a blizzard;
##   9 a gallop: the short list of near groups gives the very choice that walking every planned cell gives, frame by frame;
##   8 region off: the AI director makes no fauna node; region on it does.
## godot --headless --path game --script res://world/region/tests/test_biome_fauna.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


## On a slope the fore and the hind feet are on the ground: the middle carried level (planted) is far off it.
func _leans() -> void:
	var worst := 0.0
	var flat := 0.0
	for grade: float in [0.0, 0.2, 0.35]:
		var hill := func(_x: float, z: float) -> float: return z * grade
		for sp: String in ["deer", "stag", "wild_antelope", "horse"]:
			var r := CreatureGround.feet(sp)
			for k in 8:
				var yaw := TAU * float(k) / 8.0
				var l := RegionFaunaView.lean(hill, Vector2(3, 5), yaw, r)
				var fwd := Vector2(sin(yaw), cos(yaw))
				for reach: float in [r.y * 0.85, -r.z * 0.85]:
					var up := l.x - sin(l.y) * reach
					var on := Vector2(3, 5) + fwd * reach * cos(l.y)
					worst = maxf(worst, absf(up - float(hill.call(on.x, on.y))))
					flat = maxf(flat, absf(5.0 * grade - float(hill.call(on.x, on.y))))
	_ok(worst < 0.03 and flat > 0.1, "on a slope of up to 35 in 100 a herd's fore and hind feet are within %.0f mm of the ground (planted: carried level, %.0f mm)" % [worst * 1000.0, flat * 1000.0])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null and rg.look != null, "region opened with its look")
	if rg == null or rg.look == null:
		quit(1)
		return
	CreatureSpec.add_dir(DataRoot.path(String(RegionFauna.load_rules()["creature_dir"])))
	_leans()
	var d := rg.design
	var whole := Rect2(-d.half, -d.half, d.half * 2.0, d.half * 2.0)
	# ---- 1 determinism
	var a := RegionFauna.new()
	a.setup(d, rg.look, rg.seed_val)
	var t0 := Time.get_ticks_usec()
	var da := a.digest(whole)
	var plan_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var b := RegionFauna.new()
	b.setup(d, rg.look, rg.seed_val)
	var db := b.digest(whole)
	var cells := pow(ceil(d.half * 2.0 / a.cell_m) + 1.0, 2.0)
	print("FAUNA_DIGEST seed %d %s" % [rg.seed_val, da])
	_ok(da == db, "the same seed gives the same fauna (digest %s; %d cells planned in %.0f ms, %.2f ms a cell)" % [da, int(cells), plan_ms, plan_ms / cells])
	var s2 := rg.seed_val + 41
	var d2 := RegionDesign.new()
	d2.setup(vw.landscape, s2, RegionDesign.make_plan(s2), rg.use_native)
	var lk2 := RegionBiomeLook.new()
	lk2.start(d2)
	var c := RegionFauna.new()
	c.setup(d2, lk2, s2)
	var dc := c.digest(whole)
	_ok(dc != da, "another seed gives other fauna (%s)" % dc)
	c = null
	lk2.wait()                             # join the second look's map workers now, not at exit
	lk2 = null
	d2 = null
	# ---- 2, 3 over every cell of the valley
	var per_biome := {}
	var ground_n := 0
	var bad: Array = []
	var groups := {"ground": 0, "flock": 0, "motes": 0}
	var c0 := a.cell_at(-d.half, -d.half)
	var c1 := a.cell_at(d.half, d.half)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var cc := Vector2i(cx, cz)
			var plan := a.cell_plan(cc)
			var ctr := a.cell_centre(cc)
			var ws := rg.look.weights_at(Vector3(ctr.x, 0, ctr.y))
			var dom := rg.look.biome_at(Vector3(ctr.x, 0, ctr.y))
			for g: Dictionary in plan:
				groups[g["cls"]] = int(groups[g["cls"]]) + 1
				if float(ws.get(dom, 0.0)) >= 0.85 and not g.has("site"):
					if not per_biome.has(dom):
						per_biome[dom] = {}
					(per_biome[dom] as Dictionary)[String(g["kind"])] = true
				if String(g["cls"]) != "ground":
					continue
				for m: Dictionary in g["m"]:
					ground_n += 1
					var why := _where_bad(d, m["p"] as Vector2, a, FaunaLife.life(a.kinds[g["kind"]] as Dictionary).has("home"))
					if why != "":
						bad.append("%s at %s: %s" % [g["kind"], m["p"], why])
	print("groups: %s; ground animals %d" % [groups, ground_n])
	var ids: Array = per_biome.keys()
	ids.sort()
	for id: String in ids:
		var ks: Array = (per_biome[id] as Dictionary).keys()
		ks.sort()
		print("  %-18s %s" % [id, ", ".join(ks)])
	var differ := true
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if str(_sorted_keys(per_biome[ids[i]])) == str(_sorted_keys(per_biome[ids[j]])):
				differ = false
				print("  same set: %s / %s" % [ids[i], ids[j]])
	_ok(ids.size() >= 4 and differ, "each of %d biomes has its own species set" % ids.size())
	_ok(ground_n > 50 and bad.is_empty(), "none of %d ground animals in water, on a road or pad, in a site, hamlet or Belorgard%s" % [ground_n, ("" if bad.is_empty() else ": " + "; ".join(bad.slice(0, 5)))])
	# ---- carrion over the battlefields
	var carrion := 0
	for k: int in a._carrion:
		carrion += (a._carrion[k] as Array).size()
	var fields := d.sites.filter(func(st: Dictionary) -> bool: return (a.rules["carrion"]["sites"] as Array).has(String(st.get("kind", "")))).size()
	_ok(carrion == fields, "carrion birds circle over each of %d battlefield/nest site(s) (%d flocks)" % [fields, carrion])
	# ---- 4 the drawn pool near one viewer
	var hour := [12.0]
	var weather := ["clear"]
	var view := RegionFaunaView.new()
	root.add_child(view)
	view.setup(a, {"visuals": true, "threaded": true, "ground_fn": func(x: float, z: float) -> float: return d.sample_height(x, z),
		"hour_fn": func() -> float: return hour[0], "weather_fn": func() -> Dictionary: return {"state": weather[0], "wind": Vector2(1, 0)}})
	var spot := _busy_spot(a, d)
	var vp := Vector3(spot.x, d.sample_height(spot.x, spot.y), spot.y)
	var caps := {}
	for cls: String in a.classes:
		caps[cls] = int(a.classes[cls]["max"])
	var most := {"ground": 0, "flock": 0, "motes": 0}
	var most_calls := 0
	var t_wait := Time.get_ticks_msec()
	while not view._models_ready and Time.get_ticks_msec() - t_wait < 60000:
		view.tick(1.0 / 30.0, [vp])
		await process_frame
	var built_ms := Time.get_ticks_msec() - t_wait
	view.tick_ms_max = 0.0
	for f in 90:
		view.tick(1.0 / 30.0, [vp])
		await process_frame
		for cls: String in most:
			most[cls] = maxi(int(most[cls]), int(view.counts[cls]))
		most_calls = maxi(most_calls, view.drawn_mesh_count())
	var within := true
	for cls: String in most:
		within = within and int(most[cls]) <= int(caps[cls])
	var far_ok := true
	for e: Dictionary in view.drawn:
		var cd: Dictionary = a.classes[e["cls"]]
		far_ok = far_ok and float(e["d"]) <= float(cd["drop_m"])
	_ok(not view.drawn.is_empty() and within and far_ok,
		"near a viewer at %s the pool draws %d group(s): %s of caps %s, %d draw call(s) at most; models ready in %d ms" % [spot, view.drawn.size(), most, caps, most_calls, built_ms])
	print("  drawn: %s" % ", ".join(view.drawn.map(func(e: Dictionary) -> String: return "%s x%d @%.0fm" % [e["kind"], e["n"], e["d"]])))
	var told := view.heard(vp)
	var stray := 0
	for w: Array in told:
		stray += 1 if not CreatureLibrary.has(String(w[1])) or String(w[3]) == "" or absf((w[2] as Vector3).y - d.sample_height((w[2] as Vector3).x, (w[2] as Vector3).z)) > 120.0 else 0
	_ok(not told.is_empty() and stray == 0 and view.heard(Vector3(5000, 0, 5000)).is_empty(), "the voices are told of %d beasts that are drawn, each with its body, its place and what it does (%d astray); far off, of none" % [told.size(), stray])
	_ok(view.tick_ms_max < 12.0, "a tick costs at most %.2f ms on the main thread %s (cells planned off it; worker batch %.1f ms)" % [view.tick_ms_max, view.tick_parts, view.plan_ms_max])
	view.tick(1.0 / 30.0, [Vector3(5000, 0, 5000)])
	_ok(view.drawn.is_empty(), "far from every viewer nothing is drawn")
	var stale := 0
	for k: int in view._cells:
		var kc := a.cell_centre(Vector2i((k >> 13) - 4096, (k & 0x1fff) - 4096))
		if kc.distance_to(Vector2(5000, 5000)) > 300.0:
			stale += 1
	_ok(stale == 0, "and the cells near nobody are let go (%d of %d kept cells are near no viewer)" % [stale, view._cells.size()])
	# ---- 5 two viewers
	var spot2 := _busy_spot(a, d, spot, 600.0)
	var v2 := Vector3(spot2.x, d.sample_height(spot2.x, spot2.y), spot2.y)
	for f2 in 90:
		view.tick(1.0 / 30.0, [vp, v2])
		await process_frame
	var near1 := 0
	var near2 := 0
	for e2: Dictionary in view.drawn:
		var gc := _group_centre(view, int(e2["id"]))
		if gc.distance_to(Vector2(vp.x, vp.z)) <= 240.0:
			near1 += 1
		if gc.distance_to(Vector2(v2.x, v2.z)) <= 240.0:
			near2 += 1
	_ok(near1 > 0 and near2 > 0, "two viewers %.0f m apart each get life near them (%d and %d groups)" % [spot.distance_to(spot2), near1, near2])
	# ---- 6 a herd bolts
	var herd: Dictionary = {}
	for e3: Dictionary in view.drawn:
		if String(e3["cls"]) == "ground":
			herd = _group(view, int(e3["id"]))
			break
	if not herd.is_empty():
		var hc: Vector2 = herd["c"]
		var hv := Vector3(hc.x + 3.0, 0.0, hc.y + 3.0)
		for f3 in 120:
			view.tick(1.0 / 30.0, [{"pos": hv, "gait": "sprint"}, vp, v2])
			await process_frame
		var hs: Dictionary = view._herds.get(int(herd["id"]), {})
		var off: Vector2 = hs.get("off", Vector2.ZERO)
		var stand_ok := true
		for m: Dictionary in herd["m"]:
			stand_ok = stand_ok and _where_bad(d, (m["p"] as Vector2) + off, a) == ""
		_ok(off.length() > 5.0 and stand_ok, "a %s herd bolts %.1f m from a sprinting viewer, every member to good ground" % [herd["kind"], off.length()])
	else:
		_ok(false, "a ground herd is drawn near the viewers")
	# ---- 9 the short list: a gallop past the herds and back, one viewer standing, night falling on the way
	var other := 0
	var asked := 0
	var bolts := 0
	for f7 in 480:
		var along := float(f7 if f7 < 240 else 480 - f7) * 14.0 / 30.0
		var at := Vector3(spot.x - 56.0 + along, 0.0, spot.y + 4.0 * sin(float(f7) * 0.05))
		hour[0] = 12.0 if f7 < 400 else 23.5
		view.tick(1.0 / 30.0, [{"pos": at, "gait": "sprint"}, v2])
		var pts: Array[Vector3] = [at, v2]
		asked += 1
		if _ids(view._choose(_all_groups(view), pts)) != _ids(view._choose(view._near, pts)):
			other += 1
		for hs2: Dictionary in view._herds.values():
			bolts += 1 if bool(hs2["moving"]) else 0
		await process_frame
	hour[0] = 12.0
	_ok(other == 0 and bolts > 0, "at a gallop the short list chooses the very groups the whole grid would, in %d frames (%d differ; herds were running in them: %s)" % [asked, other, bolts > 0])
	for f8 in 60:
		view.tick(1.0 / 30.0, [vp, v2])
		await process_frame
	var planned := int(view.counts["planned"])
	var held_cells := view._cells.size()
	view._scan_at.clear()
	for f9 in 30:
		view.tick(1.0 / 30.0, [vp, v2])
		await process_frame
	_ok(int(view.counts["planned"]) == planned and view._cells.size() == held_cells, "and with the viewers at rest a new walk of the grid finds nothing missing (%d cells)" % held_cells)
	var short_us := _cost(view, [vp, v2], false)
	var whole_us := _cost(view, [vp, v2], true)
	print("  choosing for two viewers at rest: %d us a frame, walking everything %d us (a hint: this PC is shared)" % [short_us, whole_us])
	# ---- 7 night and weather
	var day_kinds := _kinds_drawn(view)
	hour[0] = 23.5
	for f4 in 20:
		view.tick(1.0 / 30.0, [vp, v2])
		await process_frame
	var night_kinds := _kinds_drawn(view)
	var nocturnal := true
	for k2: String in night_kinds:
		nocturnal = nocturnal and (a.kinds[k2]["when"] as Array).has("night")
	_ok(nocturnal and str(night_kinds) != str(day_kinds), "at night only nocturnal kinds show (%s; by day %s)" % [", ".join(night_kinds), ", ".join(day_kinds)])
	hour[0] = 12.0
	var flocks := {}
	for wst: String in ["clear", "storm", "blizzard"]:
		weather[0] = wst
		view._weather_wait = 0.0
		for f5 in 6:
			view.tick(1.0 / 30.0, [vp, v2])
		flocks[wst] = view.drawn.filter(func(e: Dictionary) -> bool: return String(e["cls"]) == "flock").size()
	_ok(int(flocks["storm"]) < int(flocks["clear"]) and int(flocks["blizzard"]) == 0, "fewer birds in a storm, none in a blizzard (flocks %s)" % flocks)
	view.teardown()
	view.free()
	# ---- 8 the AI director, region on and off
	var ai_on := AiDirector.new()
	root.add_child(ai_on)
	ai_on.setup(null, vw, {"visuals": false, "ai_residents": false, "ai_traffic": false, "ai_yard": false, "ai_settlements": false, "ai_poi_people": false, "ai_roadside": false, "world_seed": rg.seed_val})
	_ok(ai_on.region_fauna != null and ai_on.find_child("RegionFauna", false, false) != null, "region on: the AI director draws the region's fauna")
	ai_on.teardown()
	ai_on.free()
	vw.queue_free()
	await process_frame
	await process_frame
	var off_w := ValleyWorld.new()
	root.add_child(off_w)
	off_w.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var ai_off := AiDirector.new()
	root.add_child(ai_off)
	ai_off.setup(null, off_w, {"visuals": false, "ai_residents": false, "ai_traffic": false, "ai_yard": false, "world_seed": 1})
	_ok(off_w.region == null and ai_off.region_fauna == null and root.find_child("RegionFauna", true, false) == null, "region off: no fauna node anywhere")
	ai_off.teardown()
	ai_off.free()
	off_w.queue_free()
	for f6 in 10:
		await process_frame
	print("BIOME FAUNA: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


static func _sorted_keys(dct: Dictionary) -> Array:
	var ks: Array = dct.keys()
	ks.sort()
	return ks


## Why a ground animal may not stand at p, checked here on its own terms ("" = fine). `swims`: its home is the water.
static func _where_bad(d: RegionDesign, p: Vector2, a: RegionFauna, swims := false) -> String:
	if ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p):
		return "in Belorgard"
	if not swims and (d._query_river_info(p.x, p.y) as Vector2).x < 1.0:
		return "in water"
	if not swims and d.water_at(p.x, p.y) > d.sample_height(p.x, p.y):
		return "under water"
	if (d._query_road_info(p.x, p.y) as Vector2).x < 1.0:
		return "on a road"
	if not d._pads_at(p.x, p.y).is_empty():
		return "on a pad"
	for st: Dictionary in d.sites:
		for rc: Rect2 in st["keep_rects"]:
			if rc.has_point(p):
				return "in site " + String(st.get("id", ""))
		for kc: Vector3 in st["keep_clear"]:
			if p.distance_to(Vector2(kc.x, kc.y)) < kc.z:
				return "in the clearing of " + String(st.get("id", ""))
	for hm: Dictionary in d.hamlets:
		if p.distance_to(hm["pos"] as Vector2) < float(hm["radius_m"]):
			return "in a hamlet"
	return ""


## A point of the country with many groups around it (and at least one herd), at least `apart` from `other`.
static func _busy_spot(a: RegionFauna, d: RegionDesign, other := Vector2.INF, apart := 0.0) -> Vector2:
	var best := Vector2.ZERO
	var best_n := -1
	for i in 24:
		var ang := float(i) * 0.9
		var r := 300.0 + float(i % 4) * 140.0
		var p := Vector2(cos(ang), sin(ang)) * r
		if other != Vector2.INF and p.distance_to(other) < apart:
			continue
		var n := 0
		var herds := 0
		var c := a.cell_at(p.x, p.y)
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				for g: Dictionary in a.cell_plan(c + Vector2i(dx, dz)):
					n += 1
					if String(g["cls"]) == "ground" and (g["phases"] as Array).has("day"):
						herds += 1
		if herds > 0 and n > best_n:
			best_n = n
			best = p
	return best


static func _all_groups(view: RegionFaunaView) -> Array:
	var out: Array = []
	for k: int in view._cells:
		out.append_array(view._cells[k] as Array)
	return out


static func _ids(chosen: Array) -> Array:
	return chosen.map(func(e: Array) -> int: return int((e[1] as Dictionary)["id"]))


## The middle cost of _stream and _pick over 200 frames, `whole` = with the grid walked and the list made anew each frame.
static func _cost(view: RegionFaunaView, at: Array, whole: bool) -> int:
	var pts: Array[Vector3] = []
	pts.assign(at)
	var us: Array[int] = []
	for i in 200:
		if whole:
			view._scan_at.clear()
			view._near_at.clear()
		var t := Time.get_ticks_usec()
		view._stream(pts)
		view._pick(pts, 1.0 / 60.0)
		us.append(Time.get_ticks_usec() - t)
	us.sort()
	return us[100]


static func _group(view: RegionFaunaView, id: int) -> Dictionary:
	for k: int in view._cells:
		for g: Dictionary in view._cells[k]:
			if int(g["id"]) == id:
				return g
	return {}


static func _group_centre(view: RegionFaunaView, id: int) -> Vector2:
	var g := _group(view, id)
	return g.get("c", Vector2.INF) as Vector2


static func _kinds_drawn(view: RegionFaunaView) -> Array:
	var ks := {}
	for e: Dictionary in view.drawn:
		ks[String(e["kind"])] = true
	var out: Array = ks.keys()
	out.sort()
	return out
