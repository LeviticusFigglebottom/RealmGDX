extends SceneTree
## The way a rider or a cart takes, on the collision itself (the lead's rule, 2026-12-22): along every road of the country, through
## every gate of its towns and over every bridge, nothing stands up more than LIP_M, no slope is steeper than a cart climbs, and
## nothing bars the way. The country is built as the game builds it, without pictures; rays go down on three tracks every ten
## centimetres and feel what a hoof would meet.
##   godot --headless --path game --script res://world/region/tests/test_ways_ridden.gd -- [set=0..6] [only=gates] [part=1/4]
## part: every fourth way and gate only, beginning with the first; the four parts together are the whole (a New Journey's wide country has
## some 40 km of them).
## A horse's own bulk goes along the middle too (a rail or a leaf that stands too near). A set is a seed and three places; the first four
## hold all ten peoples. No way ends short of a dungeon's mouth or of a square's middle: both stand beside it. Belorgard's own bridge has a test of its own (test_hub_bridge_ridden). Through every
## gate, both ways, goes a cart's box and a horse with her rider, whether or not a way was felt there.
## Planted: a sill laid across a way, a step in it, and in a gate a rail at a horse's chest and a beam at the rider's head.

const Lab := preload("res://world/settlement/tools/town_lab.gd")
const SETS := [[1, "town:hearthfolk", "town:fjordfolk", "village:clanfolk"], [2, "town:fenfolk", "city:imperial", "village:hedgefolk"],
	[3, "town:wellfolk", "town:steppe_riders", "village:hearthfolk"], [4, "town:forgefolk", "town:canopy_kin", "village:imperial"],
	[1, "village:clanfolk", "village:clanfolk", "village:clanfolk"],            # the lead's ride of 2026-12-22
	[1], [3]]                                                                  # New Journeys' own countries, no towns set into them: the first is what a player gets who touches nothing (Fenothas)
const LIP_M := 0.10
const GRADE := 0.32                  # over a metre: the lanes are laid at 1 in 4 at most, and a little for the cells
const STEP_M := 0.1
const TRACKS := [0.0, 0.7, -0.7]
const HEAD_M := 2.4                  # a rider's head and shoulders above the way

var fails := 0
var judged := 0
var longest := 0                     # the longest wait for ground, ms, and what it was for: in the summary, so that a slower country shows
var longest_for := ""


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


## Where the ground is after all, for a place where a ray from a rider's head found none.
func _where(p: Vector2, d: RegionDesign) -> String:
	var y := d.sample_height(p.x, p.y)
	var r := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 120.0, p.y), Vector3(p.x, y - 60.0, p.y), 1))
	return " (planned at %.1f, %s)" % [y, "nothing there at all" if r.is_empty() else "found at %.1f" % (r["position"] as Vector3).y]


## Waits till `there` says so. A slow machine is not a missing ground: it gives up when the pager has done nothing for `still_ms`,
## or after five minutes. Says how long it took and, if long, what the place waited for. False: it never came.
func _come(rg: RegionPager, there: Callable, at: Vector2, who: String, still_ms := 60000) -> bool:
	var t0 := Time.get_ticks_msec()
	var f0 := Engine.get_process_frames()          # what waits for the main thread's next frame is told by their number, not by the clock
	var moved := t0
	var done := -1
	var want := ""
	while not there.call():
		var n := 0
		for step: String in rg.stats.get("steps", {}):
			if not step.begins_with("_want") and not step.begins_with("_caster"):
				n += int(rg.stats["steps"][step][0])
		var now := Time.get_ticks_msec()
		if n != done:
			done = n
			moved = now
		if want == "" and now - t0 > 3000:
			want = "after 3 s it waited for: " + _waits_for(rg, at)
		if now - t0 > 20000 and not want.contains("after 20 s"):
			want += "; after 20 s and %d frames for: " % (Engine.get_process_frames() - f0) + _waits_for(rg, at)
			print("       (%.1f, %.1f), %s, %s" % [at.x, at.y, who, want])
		if now - moved > still_ms or now - t0 > 300000:
			print("       never came, %d s, (%.1f, %.1f), %s: %s" % [(now - t0) / 1000, at.x, at.y, who, _waits_for(rg, at)])
			return false
		await process_frame
	if Time.get_ticks_msec() - t0 > longest:
		longest = Time.get_ticks_msec() - t0
		longest_for = "%s at (%.1f, %.1f), %d frames, %s" % [who, at.x, at.y, Engine.get_process_frames() - f0, want if want != "" else "nothing long"]
	return true


## What the country cost by its own clocks: the pager's steps on the main thread, the growth of the houses, the jobs of blocks and
## sites. The box may be shared; the counts are the same everywhere, and the times can be told apart by kind.
func _cost(rg: RegionPager) -> void:
	var per: Dictionary = rg.stats.get("steps", {})
	var names := per.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(per[a][2]) > int(per[b][2]))
	var said := PackedStringArray()
	for k: String in names.slice(0, 9):
		said.append("%s %d x, %.0f ms" % [k, per[k][0], per[k][2] / 1000.0])
	print("       cost, steps: ", "; ".join(said))
	var g: Dictionary = rg.sites_kit.get("grow_ms")
	var gk := g.keys()
	gk.sort_custom(func(a: String, b: String) -> bool: return float(g[a]) > float(g[b]))
	var sum := 0.0
	for k2: String in gk:
		sum += float(g[k2])
	print("       cost, prefabs: %d grown in %.0f ms; the longest %s" % [gk.size(), sum, ", ".join(gk.slice(0, 6).map(func(k3: String) -> String: return "%s %.0f" % [k3.left(60), g[k3]]))])
	for of: String in ["block_job_ms", "site_ms", "site_shape_us", "site_step_us"]:
		var v: Array = rg.stats.get(of, [])
		if not v.is_empty():
			print("       cost, %s: %d, in all %.0f, the longest %.0f" % [of, v.size(), v.reduce(func(a: float, b: float) -> float: return a + b, 0.0), v.max()])


func _waits_for(rg: RegionPager, p: Vector2) -> String:
	var b := rg.block_at(p.x, p.y)
	if b == null:
		return "no block there"
	var out := "field %s, block state %d" % ["ready" if b.page.ready else "not ready", b.state]
	for run in rg.site_runs:
		if run.state != RegionPager.LIVE and run.rect.has_point(p):
			var owed := run.keys.filter(func(k: String) -> bool: return int(rg._key_state.get(k, 0)) != 3)
			out += "; a site in state %d, its block %d, %d m off, prefabs owed %d of %d" % [run.state, run.block.state, int(run.block.rect.get_center().distance_to(p)), owed.size(), run.keys.size()]
	return out + "; steps in line %d, prefabs growing %d" % [rg._misc_steps.size() + rg._commit.size(), rg._grow.size()]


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
	return _what(hit[0], p)


## What was struck: its body, the shape, the plant it is (RegionPager.plant_of) and how far its middle lies.
static func _what(hit: Dictionary, p: Vector2) -> String:
	var co: CollisionObject3D = hit["collider"]
	var o := co.shape_find_owner(int(hit["shape"]))
	var sh: Shape3D = null
	var n := 0
	for ow in co.get_shape_owners():
		for q in co.shape_owner_get_shape_count(ow):
			if n == int(hit["shape"]):
				sh = co.shape_owner_get_shape(ow, q)
			n += 1
	var c := co.global_transform * co.shape_owner_get_transform(o)
	var plant := (co.get_parent() as RegionPager).plant_of(sh) if co.get_parent() is RegionPager else ""
	return "%s %s %s %s, %.1f m off" % [String(co.name).left(34), plant, sh.get_class(), str((sh as BoxShape3D).size.snappedf(0.1)) if sh is BoxShape3D else "", Vector2(c.origin.x, c.origin.z).distance_to(p)]


## What stops a horse and her rider, or a cart, in the gate at `pos` that faces `dir`: they go in, and they go out. The horse feels
## ahead as HorseBody does, a ray from her chest 1.7 m on; the cart is 1.9 m wide, the rider's head 2.7 m up.
static func gate_bars(space: PhysicsDirectSpaceState3D, pos: Vector2, dir: Vector2, y0: float) -> Array:
	var out: Array = []
	for on: Vector2 in [-dir, dir]:
		var n := Vector2(-on.y, on.x)
		var said := {}
		var y := y0
		for i in 51:
			var p := pos + on * (float(i) * 0.2 - 5.0)
			var g := ground(space, p, y)
			if is_inf(g):
				if not said.has("ground"):
					out.append([p, "no ground in the gate"])
				said["ground"] = true
				continue
			y = g
			var turned := Basis(Vector3(on.x, 0, on.y), Vector3.UP, Vector3(-on.y, 0, on.x))
			for of: Array in [["a cart", Vector3(2.2, 1.4, 1.9), 0.65], ["a rider's head", Vector3(0.5, 1.0, 0.6), 1.7]]:
				var shape := BoxShape3D.new()
				shape.size = of[1]
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = shape
				q.collision_mask = 1
				q.transform = Transform3D(turned, Vector3(p.x, g + float(of[2]) + shape.size.y * 0.5, p.y))
				var hit := space.intersect_shape(q, 1)
				if not hit.is_empty() and not said.has(of[0]):
					said[of[0]] = true
					out.append([p, "%s strikes %s" % [of[0], _what(hit[0], p)]])
			for side: float in [0.0, 0.5, -0.5]:
				var from := Vector3(p.x + n.x * side, g + HorseBody.WALL_RAY_Y, p.y + n.y * side)
				var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(on.x, 0, on.y) * (HorseBody.BODY_HALF + 0.6), 1))
				if not ray.is_empty() and not said.has("horse"):
					said["horse"] = true
					out.append([p, "a horse refuses %s, %.2f m over the ground at %s" % [_what(ray, p), (ray["position"] as Vector3).y - g, str((ray["position"] as Vector3).snappedf(0.1))]])
	return out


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


var part := [1, 1]


func _run() -> void:
	var set_i := -1
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("set="):
			set_i = clampi(a.get_slice("=", 1).to_int(), 0, SETS.size() - 1)
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
		elif a.begins_with("part="):
			part = [maxi(a.get_slice("=", 1).get_slice("/", 0).to_int(), 1), maxi(a.get_slice("/", 1).to_int(), 1)]
	for i in SETS.size():
		if set_i < 0 or set_i == i:
			await _ride(i, only)
	print("SUMMARY %s (the longest wait for ground %.1f s: %s)" % ["PASS" if fails == 0 else "%d FAILED" % fails, longest / 1000.0, longest_for])
	quit(0 if fails == 0 else 1)


func _ride(set_i: int, only: String) -> void:
	var spec: Array = SETS[set_i]
	judged = 0
	SettlementPlanner.tool_facts = spec.slice(1).map(func(p: String) -> Dictionary: return Lab.facts_of(p))
	var vw := ValleyWorld.new()
	root.add_child(vw)
	var journey: ValleySession = null
	if spec.size() == 1:
		journey = await _new_journey(int(spec[0]))
	var opts := {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false}
	if journey == null:                               # (LivingValley names no seed: its ground is the same in every journey)
		opts["seed"] = int(spec[0])
	vw.build_valley(journey, 0, opts)
	SettlementPlanner.tool_facts = []
	var rg: RegionPager = vw.region
	_ok(rg != null, "set %d: a country opened, seed %d" % [set_i, rg.design.seed_val if rg != null else -1])
	if rg == null:
		vw.queue_free()
		return
	var d := rg.design
	_ok(d.settlement_recs.size() >= 1 and (int(d.seed_val) if journey == null else journey.world_seed) == int(spec[0]), "its seed is the one asked for, %d towns" % d.settlement_recs.size())
	_beside(d)
	var at := [Vector3(1.0e6, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	var space := vw.get_world_3d().direct_space_state
	var gates: Array = []
	for rec: Dictionary in d.settlement_recs:
		for w: Dictionary in rec.get("walls", []):
			if bool(w["gate"]):
				gates.append([w["pos"], "%s %s %s" % [rec["culture"], rec["tier"], rec["hamlet_id"]], w["dir"]])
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
	var all_ways := ways.size()
	var all_gates := gates.size()
	ways = range(ways.size()).filter(func(q: int) -> bool: return q % int(part[1]) == int(part[0]) - 1).map(func(q: int) -> Array: return ways[q])
	var mine: Array = range(gates.size()).filter(func(q: int) -> bool: return q % int(part[1]) == int(part[0]) - 1).map(func(q: int) -> Array: return gates[q])
	if int(part[1]) > 1:
		print("       part %d of %d: %d of %d ways, %d of %d gates" % [part[0], part[1], ways.size(), all_ways, mine.size(), all_gates])
	var faults := {}
	var looked := 0.0
	var plant_at := Vector2.INF
	var barred := Vector2.INF
	var late := 0
	var gate_planted := false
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
				var on := p + (pa[1] as Vector2) * 12.0
				if maxf(absf(on.x), absf(on.y)) <= RegionDesign.HALF_B or maxf(absf(on.x), absf(on.y)) >= d.half:      # Belorgard's own ground, or past the last page
					on = p
				await _come(rg, func() -> bool: return live.call() and rg.collision_live(on.x, on.y),
					p, String(way[0]), 60000 if late < 4 else 500)
				if not live.call():
					late += 1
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
			if not is_finite(plant_at.x) and looked > 30.0 and bulk(space, p, pa[1], float((hs[0] as Array)[-1])) == "":      # where nothing stands yet
				plant_at = p
				await _planted(vw, space, p, pa[1], y)
			k += STEP_M
		_close(hs, faults, way, L, d, gates)
	# ---- through every gate, in and out
	var through := 0
	for gt: Array in mine:
		var gp: Vector2 = gt[0]
		var gd: Vector2 = (gt[2] as Vector2).normalized()
		at[0] = Vector3(gp.x, 5, gp.y)
		var t2 := Time.get_ticks_msec()
		await _come(rg, func() -> bool: return [gp, gp + gd * 7.0, gp - gd * 7.0].all(func(q: Vector2) -> bool: return rg.collision_live(q.x, q.y)), gp, "a gate")
		await physics_frame
		await physics_frame
		var bars := gate_bars(space, gp, gd, rg.ground_y(gp.x, gp.y))
		while bars.any(func(b0: Array) -> bool: return String(b0[1]).contains(", 90.0, ")) and Time.get_ticks_msec() - t2 < 180000:      # the pager's own barrier, till the site's walls are in
			await physics_frame
			bars = gate_bars(space, gp, gd, rg.ground_y(gp.x, gp.y))
		through += 1
		for b1: Array in bars:
			(faults.get_or_add("gate", []) as Array).append("%s at (%.1f, %.1f), %s, gate at (%.1f, %.1f)" % [b1[1], (b1[0] as Vector2).x, (b1[0] as Vector2).y, gt[1], gp.x, gp.y])
		if bars.is_empty() and through > 0 and not gate_planted:
			gate_planted = true
			var gy := ground(space, gp, rg.ground_y(gp.x, gp.y))
			for beam: Array in [["a rail at a horse's chest", 0.9, "a horse"], ["a beam at the rider's head", 2.4, "a rider's head"]]:
				var body := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(0.2, 0.2, 6.0)
				cs.shape = bx
				body.add_child(cs)
				vw.add_child(body)
				body.global_transform = Transform3D(Basis(Vector3(gd.x, 0, gd.y), Vector3.UP, Vector3(-gd.y, 0, gd.x)), Vector3(gp.x, gy + float(beam[1]), gp.y))
				await physics_frame
				await physics_frame
				var felt := gate_bars(space, gp, gd, gy).filter(func(b2: Array) -> bool: return String(b2[1]).begins_with(String(beam[2])))
				_ok(felt.size() == 2, "%s across a gate stops them going in and going out" % beam[0])
				body.free()
				await physics_frame
	_ok(mine.is_empty() or gate_planted, "a gate stood clear for the planted beams (%d gates gone through)" % through)
	var n_bad := 0
	for kind: String in faults:
		n_bad += (faults[kind] as Array).size()
		for q in mini((faults[kind] as Array).size(), 12):
			print("         %s: %s" % [kind, faults[kind][q]])
	print("       %.0f m of way felt, three tracks" % looked)
	_ok(looked > (40.0 if only == "gates" else 500.0) and float(judged) * STEP_M > looked * 2.5, "every track felt was judged (%d heights)" % judged)
	_ok(is_finite(plant_at.x), "a clear place was found for the planted sills")
	_cost(rg)
	var off := Vector2(d.half + 4000.0, 0.0)              # where no page can ever come
	_ok(not await _come(rg, func() -> bool: return rg.collision_live(off.x, off.y), off, "planted: outside the country", 2000), "ground that never comes is told from ground that comes late")
	_ok(late == 0, "the ground was there under every step (%d places it was not)" % late)
	for kind2: String in ["gate", "bridge", "town", "road"]:
		_ok((faults.get(kind2, []) as Array).is_empty(), "%s: %d places a cart would stop at" % [kind2, (faults.get(kind2, []) as Array).size()])
	print("       set %d: %d places in all" % [set_i, n_bad])
	vw.queue_free()
	await process_frame
	await process_frame


## The session a player gets who takes New Journey, asks for this seed (1 is the menu's own) and touches nothing else: the menu's own
## launch, and the boot LivingValley makes of it.
func _new_journey(seed_v: int) -> ValleySession:
	var menu := MainMenu.new()
	root.add_child(menu)
	await process_frame
	menu.start_new_game_flow(1)
	menu.set_world_seed(seed_v)
	var cfg := menu.launch_new_world()
	_ok(bool(cfg.get("ok", false)), "the menu begins a journey %s" % String(cfg.get("error", "")))
	var s := ValleySession.new()
	var got := s.boot({"preset": String(cfg.get("preset", "old_empire")), "seed": int(cfg.get("seed", seed_v)), "jump_in_year": 2, "player_slots": [0],
		"config_overrides": cfg.get("overrides", {}), "settlement_id": int(cfg.get("settlement_id", 0)), "background": cfg.get("background", {}),
		"chronicle": cfg.get("chronicle"), "chronicle_state_hash": String(cfg.get("state_hash", "")), "opening_start": true, "journey_mode": "new_game"})
	_ok(bool(got.get("ok", false)), "its session opens %s" % String(got.get("error", "")))
	menu.queue_free()
	await process_frame
	return s


## A dungeon's mouth and a farmstead stand beside their road, and the check knows one put back on it.
func _beside(d: RegionDesign) -> void:
	var across := RegionSites.across_roads(d)
	_ok(across.is_empty(), "no mouth and no farmstead stands in a road%s" % ("" if across.is_empty() else ": " + "; ".join(across)))
	for st: Dictionary in d.sites:
		if String(st["kind"]) != "entrance":
			continue
		var was: Vector2 = st["pos"]
		for ps: Dictionary in d.plan["sites"]:
			if String(st["id"]) == "entrance_%s" % String(ps["id"]):
				st["pos"] = ps["pos"]                      # where they all stood until 2026-12-22: on the road's own point
		var caught := not RegionSites.across_roads(d).is_empty()
		st["pos"] = was
		_ok(caught, "%s put back on its road is caught" % st["id"])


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
