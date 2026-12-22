extends SceneTree
## The way a rider or a cart takes, on the collision itself (the lead's rule, 2026-12-22): along every road of the country, through
## every gate of its towns and over every bridge, nothing stands up more than LIP_M, no slope is steeper than a cart climbs, and
## nothing bars the way. The country is built as the game builds it, without pictures; rays go down on three tracks every ten
## centimetres and feel what a hoof would meet.
##   godot --headless --path game --script res://world/region/tests/test_ways_ridden.gd -- [set=0..4] [only=gates]
## A horse's own bulk goes along the middle too (a rail or a leaf that stands too near). A set is a seed and three places; the first four
## hold all ten peoples. Belorgard's own bridge has a test of its own (test_hub_bridge_ridden). Planted: a sill laid across a way, and a step in it.

const Lab := preload("res://world/settlement/tools/town_lab.gd")
const SETS := [[1, "town:hearthfolk", "town:fjordfolk", "village:clanfolk"], [2, "town:fenfolk", "city:imperial", "village:hedgefolk"],
	[3, "town:wellfolk", "town:steppe_riders", "village:hearthfolk"], [4, "town:forgefolk", "town:canopy_kin", "village:imperial"],
	[1, "village:clanfolk", "village:clanfolk", "village:clanfolk"]]            # the lead's ride of 2026-12-22
const LIP_M := 0.10
const GRADE := 0.32                  # over a metre: the lanes are laid at 1 in 4 at most, and a little for the cells
const STEP_M := 0.1
const TRACKS := [0.0, 0.7, -0.7]
const HEAD_M := 2.4                  # a rider's head and shoulders above the way

var fails := 0
var judged := 0
var rounds := {}                      # settlement id -> how far from its middle one rides round what stands there; INF: no way round


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## What stands under a point: its height, or INF.
static func ground(space: PhysicsDirectSpaceState3D, p: Vector2, y: float) -> float:
	for off: Vector2 in [Vector2.ZERO, Vector2(0.02, 0.013), Vector2(-0.02, -0.013)]:      # a ray that falls exactly on the seam of two blocks finds neither
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x + off.x, y + HEAD_M, p.y + off.y), Vector3(p.x + off.x, y - 3.0, p.y + off.y), 1))
		if not r.is_empty():
			return (r["position"] as Vector3).y
	return INF


## The widest ring round `c`, up to 5.5 m, on which a horse goes at least half way round, on level enough ground (what stands inside
## it, a well and its bench, is gone round); failing that the first one beyond; 0 where the middle itself is free; INF: none in nine metres.
func _round(rg: RegionPager, space: PhysicsDirectSpaceState3D, d: RegionDesign, c: Vector2) -> float:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		var live := true
		for k in 8:
			var q := c + Vector2.from_angle(float(k) * TAU / 8.0) * 9.0
			live = live and (maxf(absf(q.x), absf(q.y)) < RegionDesign.HALF_B or rg.collision_live(q.x, q.y))
		if live:
			break
		await process_frame
	await physics_frame
	await physics_frame
	var y := rg.ground_y(c.x, c.y)
	var barred := true
	var t1 := Time.get_ticks_msec()
	while barred and Time.get_ticks_msec() - t1 < 120000:      # the pager's own barriers, till the walls round the square are in
		barred = false
		for k2 in 16:
			var q2 := c + Vector2.from_angle(float(k2) * TAU / 8.0) * (4.0 if k2 < 8 else 8.0)
			barred = barred or bulk(space, q2, Vector2.RIGHT, rg.ground_y(q2.x, q2.y)).contains(", 90.0, ")
		if barred:
			await physics_frame
	var g := ground(space, c, y)
	if absf(g - y) < 0.2 and bulk(space, c, Vector2.RIGHT, g) == "":
		return 0.0
	for r: float in [5.5, 4.5, 3.5, 2.5, 6.5, 7.5, 8.5]:
		var n := int(ceil(TAU * r / 0.8))
		var run := 0
		var best := 0
		var was := INF
		for k in n * 2:                                    # twice round, so that a run may cross the start
			var a := float(k) * TAU / float(n)
			var p := c + Vector2.from_angle(a) * r
			var h := ground(space, p, rg.ground_y(p.x, p.y))
			var free := not is_inf(h) and bulk(space, p, Vector2.from_angle(a + PI * 0.5), h) == "" and (is_inf(was) or absf(h - was) <= LIP_M + GRADE * 0.8)
			run = run + 1 if free else 0
			was = h
			best = maxi(best, run)
		if best * 2 >= n:
			return r
	return INF


## Where the ground is after all, for a place where a ray from a rider's head found none.
func _where(p: Vector2, d: RegionDesign) -> String:
	var y := d.sample_height(p.x, p.y)
	var r := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 120.0, p.y), Vector3(p.x, y - 60.0, p.y), 1))
	return " (planned at %.1f, %s)" % [y, "nothing there at all" if r.is_empty() else "found at %.1f" % (r["position"] as Vector3).y]


## What a horse's trunk and her rider's knees would strike, standing at `p` on ground `y` and facing along the way: its name, or "".
static func bulk(space: PhysicsDirectSpaceState3D, p: Vector2, along: Vector2, y: float) -> String:
	if is_inf(y):
		return ""
	var horse := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.6, 1.5, 1.1)
	horse.shape = bx
	horse.collision_mask = 1
	horse.transform = Transform3D(Basis(Vector3(along.x, 0, along.y), Vector3.UP, Vector3(-along.y, 0, along.x)), Vector3(p.x, y + 0.6 + 0.75, p.y))
	var hit := space.intersect_shape(horse, 1)
	if hit.is_empty():
		return ""
	var co: CollisionObject3D = hit[0]["collider"]
	var o := co.shape_find_owner(int(hit[0]["shape"]))
	var sh: Shape3D = null
	var n := 0
	for ow in co.get_shape_owners():
		for q in co.shape_owner_get_shape_count(ow):
			if n == int(hit[0]["shape"]):
				sh = co.shape_owner_get_shape(ow, q)
			n += 1
	var c := co.global_transform * co.shape_owner_get_transform(o)
	return "%s %s %s, %.1f m off" % [String(co.name).left(34), sh.get_class(), str((sh as BoxShape3D).size.snappedf(0.1)) if sh is BoxShape3D else "", Vector2(c.origin.x, c.origin.z).distance_to(p)]


## Faults along a stretch of heights taken STEP_M apart: [[metres along, what]].
static func judge(hs: PackedFloat64Array) -> Array:
	var out: Array = []
	var last := -INF
	for i in range(1, hs.size()):
		var at := float(i) * STEP_M
		if at - last < 2.0:                          # one fault a place
			continue
		if is_inf(hs[i]) or is_inf(hs[i - 1]):
			if is_inf(hs[i]):
				out.append([at, "no ground"])
				last = at
			continue
		var d := absf(hs[i] - hs[i - 1])
		if d > LIP_M:
			out.append([at, "a lip of %.2f m" % d])
			last = at
		elif i >= 10 and not is_inf(hs[i - 10]) and absf(hs[i] - hs[i - 10]) > GRADE:
			out.append([at, "a slope of %.2f in a metre" % absf(hs[i] - hs[i - 10])])
			last = at
	return out


func _run() -> void:
	var set_i := -1
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("set="):
			set_i = clampi(a.get_slice("=", 1).to_int(), 0, SETS.size() - 1)
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
	for i in SETS.size():
		if set_i < 0 or set_i == i:
			await _ride(i, only)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _ride(set_i: int, only: String) -> void:
	var spec: Array = SETS[set_i]
	judged = 0
	rounds = {}
	SettlementPlanner.tool_facts = spec.slice(1).map(func(p: String) -> Dictionary: return Lab.facts_of(p))
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false, "seed": int(spec[0])})
	SettlementPlanner.tool_facts = []
	var rg: RegionPager = vw.region
	_ok(rg != null, "set %d: a country opened, seed %d" % [set_i, rg.design.seed_val if rg != null else -1])
	if rg == null:
		vw.queue_free()
		return
	var d := rg.design
	_ok(d.settlement_recs.size() >= 1 and int(d.seed_val) == int(spec[0]), "its seed is the one asked for, %d towns" % d.settlement_recs.size())
	var at := [Vector3(1.0e6, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	var space := vw.get_world_3d().direct_space_state
	var gates: Array = []
	for rec: Dictionary in d.settlement_recs:
		for w: Dictionary in rec.get("walls", []):
			if bool(w["gate"]):
				gates.append([w["pos"], "%s %s %s" % [rec["culture"], rec["tier"], rec["hamlet_id"]]])
	print("       %s; %d gates, %d bridges" % [str(spec.slice(1)), gates.size(), d.bridges.size()])
	# ---- the ways: every road, and every town's main streets
	var ways: Array = []
	for rd: Dictionary in d.plan.get("roads", []):
		ways.append([String(rd["id"]), rd["points"]])
	for rec2: Dictionary in d.settlement_recs:
		for i in (rec2["streets"] as Array).size():
			var st: Dictionary = rec2["streets"][i]
			if int(st.get("level", 1)) == 0 and not bool(st["real"]):
				ways.append(["%s street %d" % [rec2["hamlet_id"], i], st["points"]])
	var faults := {}
	var looked := 0.0
	var plant_at := Vector2.INF
	var barred := Vector2.INF
	var late := 0
	for way: Array in ways:
		var pts: PackedVector2Array = way[1]
		var L := SettlementPlanner.poly_len(pts)
		var hs: Array = TRACKS.map(func(_t: float) -> Array: return [])       # plain arrays: a packed one would be copied
		var k := 0.0
		while k <= L:
			var pa: Array = SettlementPlanner.poly_at(pts, k)
			var p: Vector2 = pa[0]
			var skip := maxf(absf(p.x), absf(p.y)) < RegionDesign.HALF_B + 1.0            # Belorgard's own ground
			if only == "gates" and not skip:
				skip = not gates.any(func(g: Array) -> bool: return (g[0] as Vector2).distance_to(p) < 45.0) and not d.bridges.any(func(b: Dictionary) -> bool: return (b["pos"] as Vector2).distance_to(p) < float(b["half_len"]) + 15.0)
			if not skip:
				# Two places where a way is not ridden on its middle line: at a dungeon's mouth it ends, and what stands in the middle of
				# a square (a well, a fountain) is gone round, if there is a way round.
				skip = d.sites.any(func(st: Dictionary) -> bool: return String(st["kind"]) == "entrance" and (st["pos"] as Vector2).distance_to(p) < 12.0)
				for rec3: Dictionary in d.settlement_recs:
					if skip or (rec3["pos"] as Vector2).distance_to(p) > 9.0:
						continue
					var rid := String(rec3["id"])
					if not rounds.has(rid):
						at[0] = Vector3(p.x, 5, p.y)
						rounds[rid] = await _round(rg, space, d, rec3["pos"])
						if is_inf(rounds[rid]):
							_note(faults, rec3["pos"], "no way round the middle of the square", way, d, gates)
					skip = (rec3["pos"] as Vector2).distance_to(p) < (float(rounds[rid]) if is_finite(rounds[rid]) else 0.0) + 0.6
			if skip:
				for h0: Array in hs:
					h0.append(INF)
				_close(hs, faults, way, k, d, gates)
				k += STEP_M
				continue
			var side := Vector2(-(pa[1] as Vector2).y, (pa[1] as Vector2).x) * 0.8
			var live := func() -> bool:
				for sp: Vector2 in [p, p + side, p - side]:
					if maxf(absf(sp.x), absf(sp.y)) > RegionDesign.HALF_B and not rg.collision_live(sp.x, sp.y):
						return false
				return true
			if not live.call() or at[0].distance_to(Vector3(p.x, 5, p.y)) > 40.0:
				at[0] = Vector3(p.x, 5, p.y)
				var t0 := Time.get_ticks_msec()
				while not (live.call() and rg.collision_live(p.x + (pa[1] as Vector2).x * 12.0, p.y + (pa[1] as Vector2).y * 12.0)) and Time.get_ticks_msec() - t0 < (60000 if late < 4 else 500):
					await process_frame
				if Time.get_ticks_msec() - t0 >= 500 and not live.call():
					late += 1
					if late <= 4:
						print("       not live after its wait: (%.1f, %.1f), %s" % [p.x, p.y, way[0]])
				await physics_frame
				await physics_frame
			var n := Vector2(-(pa[1] as Vector2).y, (pa[1] as Vector2).x)
			var deck := d.deck_y_at(p.x, p.y)
			var y := deck if is_finite(deck) else rg.ground_y(p.x, p.y)
			for t in TRACKS.size():
				(hs[t] as Array).append(ground(space, p + n * float(TRACKS[t]), y))
			looked += STEP_M
			if int(round(k / STEP_M)) % 4 == 0:
				var bar := bulk(space, p, pa[1], float((hs[0] as Array)[-1]))
				var t1 := Time.get_ticks_msec()
				while bar.contains(", 90.0, ") and Time.get_ticks_msec() - t1 < 120000:      # the pager's own barrier, till a site's walls are in
					await physics_frame
					bar = bulk(space, p, pa[1], float((hs[0] as Array)[-1]))
				if bar != "" and p.distance_to(barred) > 2.0:
					barred = p
					_note(faults, p, "%s in the way" % bar, way, d, gates)
			if not is_finite(plant_at.x) and looked > 30.0:
				plant_at = p
				await _planted(vw, space, p, pa[1], y)
			k += STEP_M
		_close(hs, faults, way, L, d, gates)
	var n_bad := 0
	for kind: String in faults:
		n_bad += (faults[kind] as Array).size()
		for q in mini((faults[kind] as Array).size(), 12):
			print("         %s: %s" % [kind, faults[kind][q]])
	print("       %.0f m of way felt, three tracks" % looked)
	_ok(looked > 500.0 and float(judged) * STEP_M > looked * 2.5, "every track felt was judged (%d heights)" % judged)
	_ok(late == 0, "the ground was there under every step (%d places it was not)" % late)
	for kind2: String in ["gate", "bridge", "town", "road"]:
		_ok((faults.get(kind2, []) as Array).is_empty(), "%s: %d places a cart would stop at" % [kind2, (faults.get(kind2, []) as Array).size()])
	print("       set %d: %d places in all" % [set_i, n_bad])
	vw.queue_free()
	await process_frame
	await process_frame


## Judges the heights gathered up to `k` metres along the way and starts anew.
func _close(hs: Array, faults: Dictionary, way: Array, k: float, d: RegionDesign, gates: Array) -> void:
	var said: Array[Vector2] = []
	for t in hs.size():
		var h: Array = hs[t]
		var m := h.size()
		while m > 0 and is_inf(h[m - 1]):
			m -= 1
		judged += m
		if m > 10:
			for f: Array in judge(PackedFloat64Array(h.slice(0, m))):
				var p: Vector2 = SettlementPlanner.poly_at(way[1], k - float(h.size() - 1) * STEP_M + float(f[0]))[0]
				if said.any(func(o: Vector2) -> bool: return o.distance_to(p) < 1.5):
					continue
				said.append(p)
				var what := String(f[1])
				if what == "no ground":                       # where is it, then
					what += _where(p, d)
				_note(faults, p, what, way, d, gates)
		h.clear()


func _note(faults: Dictionary, p: Vector2, what: String, way: Array, d: RegionDesign, gates: Array) -> void:
	var kind := "road"
	var where := String(way[0])
	for rec: Dictionary in d.settlement_recs:
		if (rec.get("own_ground", PackedVector2Array()) as PackedVector2Array).size() > 2 and Geometry2D.is_point_in_polygon(p, rec["own_ground"]):
			kind = "town"
			where = "%s %s, %s" % [rec["culture"], rec["tier"], way[0]]
	for b: Dictionary in d.bridges:
		if (b["pos"] as Vector2).distance_to(p) < float(b["half_len"]) + 3.0:
			kind = "bridge"
	for g: Array in gates:
		if (g[0] as Vector2).distance_to(p) < 6.0:
			kind = "gate"
			where = g[1]
	if what.contains("in the way") or kind == "gate":                                 # whose it may be
		var best := 9.0
		var of := ""
		for site: Dictionary in d.sites:
			for part: Dictionary in site.get("parts", []):
				var pp: Variant = part.get("pos")
				var q: Vector2 = Vector2((pp as Vector3).x, (pp as Vector3).z) if pp is Vector3 else pp if pp is Vector2 else Vector2.INF
				if q.distance_to(p) < best and String(part.get("of", "")) != "wall":
					best = q.distance_to(p)
					of = "%s %.1f m off" % [part.get("type", part.get("id", "?")), best]
		where += " [near: %s]" % of
	(faults.get_or_add(kind, []) as Array).append("%s at (%.1f, %.1f), %s" % [what, p.x, p.y, where])


## A sill 0.14 m high laid across the way, and a block a rider's height up: both must be felt.
func _planted(vw: ValleyWorld, space: PhysicsDirectSpaceState3D, p: Vector2, along: Vector2, y: float) -> void:
	for hi: float in [0.14, 0.9]:
		var g := ground(space, p, y)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.5, hi, 4.0)
		cs.shape = bx
		body.add_child(cs)
		vw.add_child(body)
		body.global_transform = Transform3D(Basis(Vector3(along.x, 0, along.y), Vector3.UP, Vector3(-along.y, 0, along.x)), Vector3(p.x, g + hi * 0.5, p.y))
		await physics_frame
		await physics_frame
		var hs := PackedFloat64Array()
		for i in 40:
			hs.append(ground(space, p + along * (float(i) - 20.0) * STEP_M, y))
		_ok(not judge(hs).is_empty(), "a sill %.2f m high across the way is felt" % hi)
		_ok((bulk(space, p, along, g) != "") == (hi > 0.6), "%s a horse's bulk" % ("and stands in the way of" if hi > 0.6 else "and is under"))
		body.free()
		await physics_frame
