extends SceneTree
## Gates for the great water (GreatWater): about four countries in ten have one and the player may ask for or against it; the river
## reaches it and is level with it; its shore has more than one kind, in the cold a fjord's; one can stand on the strand, swim a few
## strokes out, and a boat floats further out; no settlement, road or site stands in it; it goes on past the pages, with no
## mountain and no rim behind it; the kernel's ground is the script's, bit for bit; a country without one is what it was.
## godot --headless --path game --script res://world/region/tests/test_great_water.gd -- [seeds=N] [map=DIR] [plant=mountain|puddle|dry|turf|walls]

const D := preload("res://world/region/region_design.gd")
var fails := 0
var plant := ""


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


static func _plan(seed_v: int, climate: String, size: String, ask: String) -> Dictionary:
	return D.make_plan(seed_v, [], 0, {"world.climate": climate, "world.size": size, "world.great_water": ask}, "?", RegionSwitch.QUARTERED)


## Does a man on foot get on into the land from `from`: 25 m further from the water, or over `least` square metres of it (an island)?
## Step by step on a grid of 1 m, always first where the water is farthest; no step over 45 degrees, up or down.
static func _gets_in(d: RegionDesign, from: Vector2, h_at: Callable, least := 1500) -> bool:
	var want := d.great_edge(from.x, from.y) + 25.0
	var o := Vector2i(from.round())
	var seen := {o: float(h_at.call(o.x, o.y))}
	var open: Array = [[d.great_edge(o.x, o.y), o]]
	while not open.is_empty() and seen.size() < least:
		var bi := 0
		for i in open.size():
			if float(open[i][0]) > float(open[bi][0]):
				bi = i
		var at: Vector2i = open[bi][1]
		if float(open[bi][0]) >= want:
			return true
		open[bi] = open[open.size() - 1]
		open.pop_back()
		for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := at + w
			if seen.has(q):
				continue
			var h := float(h_at.call(q.x, q.y))
			if absf(h - float(seen[at])) > 1.0:
				continue
			var e := d.great_edge(q.x, q.y)
			if e < 0.5:
				continue
			seen[q] = h
			open.append([e, q])
	return seen.size() >= least


func _run() -> void:
	var seeds := 3
	var map := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
		elif a.begins_with("map="):
			map = a.trim_prefix("map=")
		elif a.begins_with("plant="):
			plant = a.trim_prefix("plant=")
	var have := 0
	for s in range(1, 61):
		have += 1 if GreatWater._f01(s, 0, 0) < 0.4 else 0
	_ok(have >= 15 and have <= 33, "its own draw gives one to %d countries of 60" % have)
	_ok(not _plan(2, "temperate", "small", "never").has("great_water") and not _plan(2, "temperate", "small", "").has("great_water"), "none where none is asked for")
	var forms := {}
	var native_n := 0
	var kinds := {}
	for climate: String in ["frozen", "temperate", "hot"]:
		for s in range(1, seeds + 1):
			var size: String = ["small", "medium", "large"][s % 3]
			var label := "%s %s seed %d" % [climate, size, s]
			var bel := ValleyLandscapeBuilder.new()
			bel.prepare(s)
			var plan := _plan(s, climate, size, "always")
			_ok(plan.has("great_water") and String(plan["digest"]) == String(_plan(s, climate, size, "always")["digest"]), "%s: it is laid, and twice the same" % label)
			var d := RegionDesign.new()
			d.setup(bel, s, plan, false)
			var lv := float(d.great_water["level"])
			kinds[String(d.great_water["kind"])] = true
			# the ground, on a lattice of 13 m over the south half, and past the pages
			var wet := 0
			var all := 0
			var dry_in_it := 0
			var under := 0
			var steep_out := 0.0
			var strand := 0
			var swim := 0
			var boat := 0
			var h_of := func(x: float, z: float) -> float:
				var h := d.design_height(x, z)
				if plant == "mountain" and d.great_edge(x, z) < -400.0:
					h = 40.0
				if plant == "puddle" and d.great_edge(x, z) < 0.0:
					h = maxf(h, lv - 0.4)
				return h
			var x := -d.half
			while x <= d.half:
				var z := 0.0
				while z <= d.half:
					var e := d.great_edge(x, z)
					var sh := d.shore_at(x, z)
					all += 1
					if maxf(absf(x), absf(z)) > 300.0:
						var h: float = h_of.call(x, z)
						if e < 0.0:
							wet += 1
							dry_in_it += 1 if h > lv - 0.05 else 0
							if absf(d.water_at(x, z) - lv) > 0.001:
								under += 1
							swim += 1 if e > -40.0 and h < lv - 1.4 else 0
							boat += 1 if e < -45.0 and h < lv - 2.0 else 0
						elif e < 30.0:
							forms[sh["form"]] = true
							strand += 1 if h > lv and h < lv + 2.5 else 0
					z += 13.0
				x += 13.0
			_ok(wet > all / 40 and dry_in_it == 0 and under == 0, "%s: %.0f%% of the south is water, everywhere over its bed (%d places not) and at one level (%d not)" % [label, 100.0 * wet / all, dry_in_it, under])
			_ok(strand > 10 and swim > 10 and boat > 100, "%s: strand to land on (%d), water to swim in near it (%d), to sail on further out (%d)" % [label, strand, swim, boat])
			# a beach is sand and bears no wood; a fjord's bank is rock here and a slope there; no benches run down to the water
			var sand := 0
			var bare := 0
			var shores := 0
			var wall := 0
			var ease := 0
			var o := PackedFloat64Array()
			o.resize(D.O_N)
			for k in 4000:
				var sx := (GreatWater._f01(s, 92, k) * 2.0 - 1.0) * d.half
				var sz := GreatWater._f01(s, 93, k) * d.half
				var se := d.great_edge(sx, sz)
				if se < 1.0 or se > 26.0 or maxf(absf(sx), absf(sz)) < 330.0:
					continue
				var sh2 := d.shore_at(sx, sz)
				if float(sh2["weight"]) < 0.95:
					continue
				var h2 := d.node(sx, sz, o)
				if sh2["form"] == "beach":
					shores += 1
					sand += 1 if o[D.O_DRY] > 1.9 and plant != "turf" else 0
					bare += 1 if o[D.O_FOREST] < 0.05 else 0
				elif sh2["form"] == "fjord" and se > 5.0 and se < 9.0:
					wall += 1 if h2 > lv + 3.4 else 0
					ease += 1 if h2 < lv + 2.4 else 0
			_ok(sand == shores and bare == shores, "%s: a beach is sand (%d of %d places) and no wood stands on it (%d)" % [label, sand, shores, bare])
			if climate == "frozen" and wall + ease > 12:
				_ok(wall * 5 > wall + ease and ease * 5 > wall + ease, "%s: along a fjord the bank is rock in %d places and a slope in %d" % [label, wall, ease])
			# out of the water again: along rock a landing at least every 80 m, two at least on an island, two strides wide, under
			# 45 degrees from where one feels the ground to the end of its way inland, and from there a man finds his way on into the land
			var ls: PackedFloat32Array = d.great_water["landings"]
			var steep := 0
			var shut := 0
			var walled_in := false
			var lands := 0
			var spots := PackedVector2Array()
			for k in range(0, ls.size(), 5):
				var lp := Vector2(ls[k], ls[k + 1])
				if maxf(absf(lp.x), absf(lp.y)) > d.half - 30.0:
					continue
				var way := Vector2(ls[k + 2], ls[k + 3])
				var good := true
				for off: float in [-0.8, 0.8]:
					var was := INF
					for q in range(-6, int(ls[k + 4]) + 1):
						var on := lp + way * float(q) + way.orthogonal() * off
						var hq := d.design_height(on.x, on.y)
						good = good and (was == INF or hq - was <= 1.0)
						was = hq
				# (an island's landing ends at its heart: a third of the island, by the shorter way across, is his)
				var room := 1500 if ls[k + 4] >= 60.0 else clampi(int(PI * ls[k + 4] * ls[k + 4] / 3.0), 60, 1500)
				var top := lp + way * ls[k + 4]
				var on_in := _gets_in(d, top, d.design_height, room)
				if on_in and not walled_in:              # planted: the same place with a wall round it is no way in
					walled_in = not _gets_in(d, top, func(x: float, z: float) -> float: return d.design_height(x, z) + (3.0 if top.distance_to(Vector2(x, z)) > 3.0 else 0.0), room)
				if not on_in:
					shut += 1
				if not good or not on_in:
					# where it is worst, on which side, and what lies there: the great water's edge and forms, the river, a road
					var most := 0.0
					var bad_at := 0
					var bad_off := 0.0
					for off3: float in [-0.8, 0.0, 0.8]:
						for q3 in range(-5, int(ls[k + 4]) + 1):
							var a3 := lp + way * float(q3) + way.orthogonal() * off3
							var rise3 := d.design_height(a3.x, a3.y) - d.design_height(a3.x - way.x, a3.y - way.y)
							if rise3 > most:
								most = rise3
								bad_at = q3
								bad_off = off3
					var w3 := lp + way * float(bad_at)
					var river3 := INF
					for i3 in d._rx.size():
						river3 = minf(river3, Vector2(d._rx[i3], d._rz[i3]).distance_to(w3))
					var hs: Array = range(bad_at - 4, bad_at + 5).map(func(q: int) -> float: return snappedf(d.design_height(lp.x + way.x * q, lp.y + way.y * q) - lv, 0.1))
					print("FAIL-LIST landing %s, %s %.0f m long, on into the land %s, worst rise %.1f at %d m, %.1f aside: %s; edge %.1f, %s, river %.0f m, mouth %s" % [
						lp.round(), way.snappedf(0.01), ls[k + 4], on_in, most, bad_at, bad_off, hs, d.great_edge(w3.x, w3.y), d.shore_at(w3.x, w3.y), river3, (d.great_water["mouth"] as Vector2).round()])
				good = good and on_in
				lands += 1
				if good and plant != "walls":
					spots.append(lp)
				else:
					steep += 1
					if steep <= 3:
						print("     no way up: %s, %s, %.0f m in, %s" % [lp.round(), d.shore_at(lp.x, lp.y)["form"], ls[k + 4], "too steep" if on_in else "shut in above"])
			_ok(steep == 0 and lands > 8, "%s: %d landings, all of them walkable from the water and on into the land (%d not, %d of them shut in above)" % [label, lands, steep, shut])
			_ok(walled_in, "%s: planted: a landing with a wall round its upper end is found" % label)
			var lone := 0
			var asked := 0
			var worst := 0.0
			for k in 6000:
				var p6 := Vector2((GreatWater._f01(s, 94, k) * 2.0 - 1.0) * (d.half - 60.0), GreatWater._f01(s, 95, k) * (d.half - 60.0))
				if absf(d.great_edge(p6.x, p6.y)) > 2.5 or not String(d.shore_at(p6.x, p6.y)["form"]) in ["cliff", "fjord"]:
					continue
				asked += 1
				var near := INF
				for lp2 in spots:
					near = minf(near, lp2.distance_to(p6))
				for a6 in 24:                                    # or a beach or a marsh as near
					var b6 := p6 + Vector2.from_angle(float(a6) * TAU / 24.0) * 32.0
					if absf(d.great_edge(b6.x, b6.y)) < 5.0 and String(d.shore_at(b6.x, b6.y)["form"]) in ["beach", "marsh"]:
						near = minf(near, 32.0)
				worst = maxf(worst, near)
				lone += 1 if near > 42.0 else 0
			_ok(lone == 0, "%s: from every place on a rock shore a landing within 40 m or so (%d of %d not, worst %.0f m)" % [label, lone, asked, worst])
			var isles: PackedFloat32Array = d.great_water["isles"]
			var poor := 0
			var beyond := 0
			for k in range(0, isles.size(), 5):
				var n6 := 0
				var here := Vector2(isles[k], isles[k + 1])
				if maxf(absf(here.x), absf(here.y)) - isles[k + 2] > d.half:
					# Laid past the country's bounds: it is none only if nothing of it stands out, in the ground one swims to and in the far view.
					var top6 := -INF
					for r6 in range(0, int(isles[k + 2]) + 12, 2):
						for q6 in 24:
							var w6 := here + Vector2.from_angle(TAU * q6 / 24.0) * r6
							top6 = maxf(top6, maxf(d.design_height(w6.x, w6.y), d.sample_vista_height(w6.x, w6.y)) - lv)
					print("     %s: an isle laid %.0f m past the bounds at %s: its highest point %.1f m over the water" % [label, maxf(absf(here.x), absf(here.y)) - d.half, here.round(), top6])
					if top6 < 0.0:
						beyond += 1
						continue
				for j6 in range(0, ls.size(), 5):
					n6 += 1 if Vector2(ls[j6], ls[j6 + 1]).distance_to(here) <= isles[k + 2] + 1.0 else 0
				poor += 1 if n6 < 2 else 0
				if n6 < 2:
					var bare_at: Array = []
					for q6 in 12:                            # its shore every 30 degrees: a third out from the middle, and two metres in from its edge
						var w6 := Vector2.from_angle(TAU * q6 / 12.0)
						bare_at.append([snappedf(d.design_height(here.x + w6.x * isles[k + 2] * 0.33, here.y + w6.y * isles[k + 2] * 0.33) - lv, 0.1), snappedf(d.great_edge(here.x + w6.x * (isles[k + 2] - 2.0), here.y + w6.y * (isles[k + 2] - 2.0)), 0.1)])
					print("FAIL-LIST isle %s, %.0f m wide, flat %.2f: %d landings, half %.0f, middle %.1f m over the water, round it [height, edge] %s" % [here.round(), isles[k + 2], isles[k + 3], n6, d.half, d.design_height(here.x, here.y) - lv, bare_at])
			_ok(poor == 0, "%s: %d islands in the country, each with two landings or more (%d not); %d past its bounds and no land" % [label, isles.size() / 5 - beyond, poor, beyond])
			# past the pages: open water to the haze
			for k in 40:
				var q := GreatWater.STEP_M * float(k - 20) * 12.0
				var far := Vector2(float(d.great_water["mouth"].x) + q, d.ext + 900.0)
				if d.great_edge(far.x, far.y) < -300.0:
					var vh: float = d.sample_vista_height(far.x, far.y) if plant != "mountain" else h_of.call(far.x, far.y)
					steep_out = maxf(steep_out, vh - lv)
			_ok(steep_out <= 0.0, "%s: past the pages there is no land in it (%.1f m over the water)" % [label, steep_out])
			# the river comes down to it
			var mouth: Vector2 = d.great_water["mouth"]
			var up := d.water_at(mouth.x, mouth.y - 60.0)
			var rx := d._rx
			var gap := INF
			for i in rx.size():
				if absf(d._rz[i] - mouth.y) < 14.0:
					gap = minf(gap, absf(rx[i] - mouth.x))
			if plant == "dry":
				gap = 99.0
			_ok(gap < 14.0 and absf(d.water_at(mouth.x, mouth.y + 25.0) - lv) < 0.01 and up <= lv + 0.76, "%s: the river runs into it, level with it (%.1f m aside, %.2f over it 60 m before)" % [label, gap, up - lv])
			# nobody lives, rides or digs in it
			var drowned := 0
			var who: Array = []
			for hm: Dictionary in plan["hamlets"]:
				if not bool(hm["hub"]) and d.great_edge(hm["pos"].x, hm["pos"].y) < float(hm["radius_m"]):
					who.append([hm["id"], hm.get("part", ""), hm["pos"], hm["radius_m"], d.great_edge(hm["pos"].x, hm["pos"].y)])
			for st: Dictionary in plan["sites"]:
				if d.great_edge(st["pos"].x, st["pos"].y) < 20.0:
					who.append([st["id"], st["pos"], d.great_edge(st["pos"].x, st["pos"].y)])
			for rd: Dictionary in plan["roads"]:
				for p: Vector2 in rd["points"]:
					if d.great_edge(p.x, p.y) < 8.0:
						who.append([rd["id"], p, d.great_edge(p.x, p.y)])
			for rec: Dictionary in d.settlement_recs:
				for b: Dictionary in rec["buildings"]:
					if d.great_edge(b["pos"].x, b["pos"].y) < 4.0:
						who.append([rec.get("id", ""), b.get("kind", ""), b["pos"], d.great_edge(b["pos"].x, b["pos"].y)])
			drowned = who.size()
			if drowned > 0:
				print("FAIL-LIST in the water: ", who.slice(0, 12))
			_ok(drowned == 0 and (plan["hamlets"] as Array).size() >= 4, "%s: %d places, no town, road, site or house in the water (%d)" % [label, (plan["hamlets"] as Array).size() - 1, drowned])
			var v := RegionPlanValidatorT.validate(plan, RegionPlanInputs.build(s, [], 0, {"world.climate": climate, "world.size": size, "world.great_water": "always"}, "?", RegionSwitch.QUARTERED))
			_ok((v["errors"] as Array).is_empty(), "%s: the plan is sound %s" % [label, (v["errors"] as Array).slice(0, 3)])
			if RegionPageField.kernel_ok() and ClassDB.class_has_method(&"RegionDesignKernel", &"great_edge"):
				var nat := RegionDesign.new()
				nat.setup(bel, s, plan, true)
				var off := 0
				for k in 3000:
					var a := (GreatWater._f01(s, 90, k) * 2.0 - 1.0) * (d.ext + 300.0)
					var b := GreatWater._f01(s, 91, k) * (d.ext + 300.0)
					if maxf(absf(a), absf(b)) > 257.0:
						off += 1 if nat.design_height(a, b) != d.design_height(a, b) or nat.water_at(a, b) != d.water_at(a, b) else 0
				_ok(off == 0, "%s: the kernel's ground and water are the script's in 3000 places (%d not)" % [label, off])
				native_n += 1
			if map != "":
				_map(d, map.path_join("gw_%s_%d.png" % [climate, s]))
	_ok(forms.size() == 4, "all four kinds of shore are met: %s; %s" % [forms.keys(), kinds.keys()])
	print("     kernel compared in %d countries" % native_n)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RegionPlanValidatorT := preload("res://world/region/region_plan_validator.gd")


## From above: water by its depth, land by its height, shaded from the north-west; roads and places on it.
func _map(d: RegionDesign, path: String) -> void:
	const N := 640
	var img := Image.create_empty(N, N, false, Image.FORMAT_RGB8)
	var step := d.ext * 2.0 / float(N)
	var lv := float(d.great_water["level"])
	for j in N:
		var last := 0.0
		for i in N:
			var x := -d.ext + (float(i) + 0.5) * step
			var z := -d.ext + (float(j) + 0.5) * step
			var h := d.design_height(x, z)
			var w := d.water_at(x, z)
			var c := Color(0.45, 0.55, 0.32).lerp(Color(0.72, 0.66, 0.52), clampf((h - lv) / 60.0, 0.0, 1.0))
			var e := d.great_edge(x, z)
			if e > 0.0 and e < 40.0:
				c = {"beach": Color(0.9, 0.82, 0.58), "cliff": Color(0.5, 0.47, 0.44), "marsh": Color(0.4, 0.5, 0.25), "fjord": Color(0.36, 0.38, 0.42)}[d.shore_at(x, z)["form"]]
			c = c.lightened(clampf((h - last) * 0.12, 0.0, 0.4)) if h > last else c.darkened(clampf((last - h) * 0.12, 0.0, 0.4))
			if w > h:
				c = Color(0.45, 0.68, 0.75).lerp(Color(0.08, 0.2, 0.36), clampf((w - h) / 8.0, 0.0, 1.0))
			last = h
			img.set_pixel(i, j, c)
	for rd: Dictionary in d.plan["roads"]:
		for p: Vector2 in rd["points"]:
			img.set_pixel(clampi(int((p.x + d.ext) / step), 0, N - 1), clampi(int((p.y + d.ext) / step), 0, N - 1), Color(0.85, 0.3, 0.15))
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			img.set_pixel(clampi(int((b["pos"].x + d.ext) / step), 0, N - 1), clampi(int((b["pos"].y + d.ext) / step), 0, N - 1), Color(0.1, 0.05, 0.05))
	img.save_png(path)
