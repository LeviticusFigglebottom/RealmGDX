extends SceneTree
## The open country's waters as test_horse_river asks the basin's: a brook on a hillside, a ford under a bank. From the water she
## can stand in with the steepest ground about it she comes out again, on the country's own ground as it is built.
##   CR0  the valley boots with the region on, and there is water of that sort in it
##   CR1  wherever a rider can get in from the land there is a way out again; and mostly riding straight on finds it
##   CR2  out of the water he can get down: beside her on the bank there is a place; where no man can stand
##        there, he is told which way such a place lies, and riding that way he comes to it
##   CR3  PLANTED: with the old rule (HorseBody.scramble off) she is caught at one spot or more
##   CR4  up the steepest straight stretch of the country's roads, and up a steep hillside off them, she gallops as straight and as
##        fast as if she looked for no wall at all (its half-metre steps are none); PLANTED: looking level she does not
##   CR5  galloped at water no horse swims she stops on the bank; through a shallow she wades and comes out on the other side
##   only=hills  leaves CR1 to CR3 out
##   godot --headless --path game --script res://mounts/tests/test_horse_river_country.gd

const LJ := preload("res://tests/life/life_journey.gd")
const River := preload("res://mounts/tests/test_horse_river.gd")
const RR := preload("res://tests/roadlife/test_region_ride.gd")
const DT := 1.0 / 60.0
const CLIMB_M := 36.0
const GRID_M := 8.0
const APART_M := 70.0
const SPOTS := 16
const WAIT_MS := 240000

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail.left(400)])
	return ok


## [steepness (m of rise within 6 m), Vector2], the steepest first, no two nearer than APART_M.
func _waters(v: LivingValley) -> Array:
	var dz: RegionDesign = v.world.region.design
	var b: Rect2 = v.world.world_bounds
	var all: Array = []
	var x := b.position.x + 40.0
	while x < b.end.x - 40.0:
		var z := b.position.y + 40.0
		while z < b.end.y - 40.0:
			if maxf(absf(x), absf(z)) > 290.0:              # (the basin's own water is the other test's)
				var y := dz.sample_height(x, z)
				var d := dz.water_at(x, z) - y
				if d > MountData.rf("wade_m", 0.35) and d <= MountData.rf("deep_m", 1.1):
					var hi := y
					for k in 8:
						hi = maxf(hi, dz.sample_height(x + sin(TAU * k / 8.0) * 6.0, z + cos(TAU * k / 8.0) * 6.0))
					all.append([hi - y, Vector2(x, z)])
			z += GRID_M
		x += GRID_M
	all.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) > float(q[0]))
	var out: Array = []
	for r: Array in all:
		if out.all(func(o: Array) -> bool: return (o[1] as Vector2).distance_to(r[1]) > APART_M):
			out.append(r)
			if out.size() == SPOTS:
				break
	print("  %d wadeable spots on an %.0f m grid in %s; the steepest: %s" % [all.size(), GRID_M, str(b), str(out)])
	return out


## The country's ground is built all over the window round `p`.
func _come(v: LivingValley, p: Vector2) -> bool:
	LJ.stand(v, Vector3(p.x, 0.0, p.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS:
		await physics_frame
		if v.world.is_held(v.player_actor):
			continue
		var up := true
		for c: Vector2 in [Vector2(-24, -24), Vector2(24, -24), Vector2(-24, 24), Vector2(24, 24), Vector2.ZERO]:
			up = up and v.world.region.page_field(p.x + c.x, p.y + c.y) != null
		if up:
			return true
	return false


## What is against each of the places beside, behind and before her (as ValleyMounts.dismount_spot takes them).
func _why(mo: ValleyMounts, hb: HorseBody) -> String:
	var c := hb.global_position
	var f := hb.forward()
	var r := Vector3(f.z, 0.0, -f.x)
	var out: Array[String] = []
	for row: Array in [["l", -r * 1.2], ["r", r * 1.2], ["l2", -r * 1.8], ["r2", r * 1.8], ["back", -f * (HorseBody.BODY_HALF + 1.0)], ["front", f * (HorseBody.BODY_HALF + 1.0)]]:
		var q: Vector3 = c + (row[1] as Vector3)
		q.y = hb.terrain.ground_y(q.x, q.z)
		var w := hb.terrain.water_y(q)
		out.append("%s %+.1f m%s%s%s" % [row[0], q.y - hb.terrain.ground_y(c.x, c.z), "" if mo.world.is_walkable(q) else " unwalkable", " water" if is_finite(w) and w - q.y > 0.5 else "",
			"" if mo._room_at(q, hb) else " no room"])
	return ", ".join(out)


## She has come out on a ledge or a hillside where no man can stand (he is told there is no room): is he told of a place near by, and
## does he come to it by riding the way he is told? Where he could stand beside her there must be a place at once: then this is false.
func _place_near(mo: ValleyMounts, hb: HorseBody) -> bool:
	var c := hb.global_position
	var f := hb.forward()
	var r := Vector3(f.z, 0.0, -f.x)
	for q0: Vector3 in [r * 1.2, r * -1.2, r * 1.8, r * -1.8, f * (HorseBody.BODY_HALF + 1.0), f * -(HorseBody.BODY_HALF + 1.0)]:
		var q := c + q0
		q.y = hb.terrain.ground_y(q.x, q.z)
		var w := hb.terrain.water_y(q)
		if absf(q.y - hb.terrain.ground_y(c.x, c.z)) <= 0.6 and mo.world.is_walkable(q) and not (is_finite(w) and w - q.y > 0.5):
			return false
	var there := mo.place_near(hb)
	if there.is_empty():
		return false
	var was := hb.mode
	var t := 0.0
	while t < 12.0 and mo.dismount_spot(0) == Vector3.INF:        # the way he is told, Forward pressed
		hb._step(there["dir"], false, true, 1.0 / 30.0, true, true)
		t += 1.0 / 30.0
	var found := mo.dismount_spot(0) != Vector3.INF
	print("  no man can stand beside her at %s; he is told of a place %s, %d m on; ridden there in %.1f s: %s" % [str(c.snapped(Vector3.ONE * 0.1)), there["way"], there["dist"], t, found])
	hb.mode = was
	return found


## Ridden straight on from `p` twelve ways: how far she comes, how high the ground there, and what stops her.
func _stops(hb: HorseBody, p: Vector2) -> String:
	var out: Array[String] = []
	for k in 12:
		var a := TAU * k / 12.0
		var y0 := hb.terrain.ground_y(p.x, p.y)
		hb.global_position = Vector3(p.x, y0, p.y)
		hb.heading = a
		hb.speed = 0.0
		hb.yaw_rate = 0.0
		hb._wet_at = p
		var t := 0.0
		var stood := 0.0
		while t < 20.0 and stood <= River.BALK_S:
			hb._step(Vector3(sin(a), 0.0, cos(a)), false, false, 1.0 / 30.0, true, true)
			t += 1.0 / 30.0
			stood = stood + 1.0 / 30.0 if hb.speed == 0.0 and hb.refusal != &"" else 0.0
		var at := hb.global_position
		out.append("%.0fm%+.1f%s%s" % [Vector2(at.x, at.z).distance_to(p), at.y - y0, _what(hb, a) if hb.refusal != &"" else "time", "~" if hb.water_depth >= 0.1 else ""])
	return " ".join(out)


## Her refusal in a word; for a wall, what it is.
func _what(hb: HorseBody, a: float) -> String:
	if hb.refusal != &"wall":
		return String(hb.refusal)
	var from := hb.global_position + Vector3.UP * HorseBody.WALL_RAY_Y
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(sin(a), 0.0, cos(a)) * (HorseBody.BODY_HALF + 1.6), 1, hb.exclude)
	var hit := hb.get_world_3d().direct_space_state.intersect_ray(q)
	return "wall" if hit.is_empty() else "wall:%s/%s" % [(hit["collider"] as Node).get_parent().name, (hit["collider"] as Node).name]


## The nearest dry ground she can come to from `p` at all, turning as she must: how far and which way (0 = +z, 90 = +x).
func _nearest(asks: Object, hb: HorseBody, p: Vector2) -> String:
	hb._wet_at = p
	var here: Array[Vector2i] = [Vector2i(roundi(p.x), roundi(p.y))]
	var seen: Dictionary = asks.call(&"_reach", hb, here, p, false)
	var best := INF
	var at := p
	for c: Vector2i in seen:
		if Vector2(c).distance_to(p) < best and float(asks.call(&"_depth", hb, c.x, c.y)) < 0.05:
			best = Vector2(c).distance_to(p)
			at = Vector2(c)
	return "dry ground %.0f m off at %.0f degrees" % [best, rad_to_deg(atan2(at.x - p.x, at.y - p.y))]


## Straight stretches of CLIMB_M that climb, the steepest first: [rise, from, to]. `roads`: along the country's roads, else across country
## where nothing on the way is steeper than she climbs, wet, or near a road.
func _climbs(dz: RegionDesign, b: Rect2, roads: bool) -> Array:
	var all: Array = []
	if roads:
		for rd: Dictionary in (dz.plan["roads"] as Array):
			if bool(rd["basin"]) or not dz.road_splines.has(String(rd["id"])):
				continue
			var pts: PackedVector2Array = RR._points(dz, [[String(rd["id"]), true]])
			for i in pts.size():
				var run := 0.0
				var k := i
				while k + 1 < pts.size() and run < CLIMB_M:
					run += pts[k].distance_to(pts[k + 1])
					k += 1
				var aside := 0.0
				for m in range(i, k + 1):
					aside = maxf(aside, Geometry2D.get_closest_point_to_segment(pts[m], pts[i], pts[k]).distance_to(pts[m]))
				if run >= CLIMB_M and aside < 0.8:
					var rise := dz.sample_height(pts[k].x, pts[k].y) - dz.sample_height(pts[i].x, pts[i].y)
					all.append([absf(rise), pts[i] if rise > 0.0 else pts[k], pts[k] if rise > 0.0 else pts[i]])
	else:
		var x := b.position.x + 60.0
		while x < b.end.x - 60.0:
			var z := b.position.y + 60.0
			while z < b.end.y - 60.0:
				if maxf(absf(x), absf(z)) > 290.0:
					for n in 8:
						var d := Vector2.from_angle(TAU * n / 8.0)
						var was := dz.sample_height(x, z)
						var y0 := was
						var fits := true
						for s in range(1, int(CLIMB_M / 3.0) + 1):
							var q := Vector2(x, z) + d * 3.0 * s
							var y := dz.sample_height(q.x, q.y)
							if y < was or (y - was) / 3.0 > 0.5 or dz.water_at(q.x, q.y) > y:
								fits = false
								break
							was = y
						if fits:
							all.append([was - y0, Vector2(x, z), Vector2(x, z) + d * CLIMB_M])
				z += 24.0
			x += 24.0
	all.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) > float(q[0]))
	return all


## Galloped from `a` toward `b`: {s, aside, there, why, wet (deepest water she stood in), afloat, m (from `a`)}.
func _gallop(hb: HorseBody, a: Vector2, b: Vector2, most_s: float) -> Dictionary:
	var d := (b - a).normalized()
	hb.global_position = Vector3(a.x, hb.terrain.ground_y(a.x, a.y), a.y)
	hb.heading = atan2(d.x, d.y)
	hb.travel = hb.forward()
	hb.speed = 0.0
	hb.yaw_rate = 0.0
	hb.stamina = MountData.rf("stamina_max", 100.0)
	hb.winded = false
	hb.blown = false
	hb._wet_at = Vector2.INF
	hb._passing = false
	hb.reset_physics_interpolation()
	var out := {"s": 0.0, "aside": 0.0, "there": false, "why": "", "wet": 0.0, "afloat": false, "m": 0.0}
	var stood := 0.0
	while float(out["s"]) < most_s and stood < 1.5:
		hb._step(Vector3(d.x, 0.0, d.y), true, false, DT, true)
		var at := Vector2(hb.global_position.x, hb.global_position.z)
		out["s"] = float(out["s"]) + DT
		out["m"] = (at - a).dot(d)
		out["aside"] = maxf(float(out["aside"]), absf((at - a).cross(d)))
		out["wet"] = maxf(float(out["wet"]), hb.water_depth)
		out["afloat"] = bool(out["afloat"]) or hb.afloat()
		stood = stood + DT if hb.speed == 0.0 and hb.refusal != &"" else 0.0
		if float(out["m"]) >= a.distance_to(b):
			out["there"] = true
			break
	out["why"] = String(hb.refusal)
	return out


func _hills(v: LivingValley, hb: HorseBody) -> void:
	var worse := 0
	for roads: bool in [true, false]:
		var where := "the steepest road" if roads else "a hillside off the roads"
		var tried := 0
		var done := false
		for c: Array in _climbs(v.world.region.design, v.world.world_bounds, roads):
			if tried >= 6:
				break
			tried += 1
			if not await _come(v, (c[1] as Vector2).lerp(c[2], 0.5)):
				continue
			hb.sees_walls = false                             # what the hill itself lets her do
			var bare := _gallop(hb, c[1], c[2], 20.0)
			hb.sees_walls = true
			if not bool(bare["there"]):                       # (a tree or a ledge stands in it: no ground for this row)
				print("  %s, %s to %s, %.1f m up: shut after %.0f m, %s" % [where, c[1], c[2], c[0], bare["m"], bare["why"]])
				continue
			var now := _gallop(hb, c[1], c[2], 20.0)
			hb.along_ground = false
			var level := _gallop(hb, c[1], c[2], 20.0)
			hb.along_ground = true
			var said := "%s to %s, %.1f m up in %.0f: %.1f s and %.2f m aside, without the look %.1f s; looking level %.1f s, %.2f m aside, there %s" % [
				c[1], c[2], c[0], CLIMB_M, now["s"], now["aside"], bare["s"], level["s"], level["aside"], level["there"]]
			_gate("CR4", bool(now["there"]) and float(now["s"]) < float(bare["s"]) * 1.05 + 0.1 and float(now["aside"]) < float(bare["aside"]) + 0.3,
				"up %s she gallops straight on" % where, said)
			worse += int(not bool(level["there"]) or float(level["s"]) > float(bare["s"]) * 1.05 + 0.1 or float(level["aside"]) > float(bare["aside"]) + 0.3)
			done = true
			break
		if not done:
			_gate("CR4", false, "there is ground for %s" % where, "%d tried" % tried)
	_gate("CR4", worse > 0, "planted: looking level she takes a hill's steps for walls", "%d of 2" % worse)


## Lines from dry land into water, by the design: [from, to]. `deep`: water over her head 14 m on; else a shallow with land behind it.
func _lines(dz: RegionDesign, b: Rect2, deep: bool) -> Array:
	var out: Array = []
	var wade := MountData.rf("wade_m", 0.35)
	var x := b.position.x + 60.0
	while x < b.end.x - 60.0:
		var z := b.position.y + 60.0
		while z < b.end.y - 60.0:
			var here := dz.water_at(x, z) - dz.sample_height(x, z)
			if maxf(absf(x), absf(z)) > 290.0 and (here > 2.0 if deep else here > wade + 0.1 and here < 0.8):
				for n in 8:
					var d := Vector2.from_angle(TAU * n / 8.0)
					var from := Vector2.INF
					var to := Vector2.INF
					var fits := true
					var was := dz.sample_height(x, z)
					for s in range(1, 25):                       # back to the land she comes from
						var q := Vector2(x, z) - d * float(s)
						var y := dz.sample_height(q.x, q.y)
						if absf(y - was) > 0.4 or not deep and dz.water_at(q.x, q.y) - y > 0.8:
							fits = false
							break
						was = y
						if dz.water_at(q.x, q.y) <= y and from == Vector2.INF:
							from = q
						elif from != Vector2.INF and q.distance_to(from) >= 12.0:
							from = q
							break
					was = dz.sample_height(x, z)
					for s in range(1, 25):
						if deep or not fits:
							break
						var q := Vector2(x, z) + d * float(s)
						var y := dz.sample_height(q.x, q.y)
						if absf(y - was) > 0.4 or dz.water_at(q.x, q.y) - y > 0.8:
							fits = false
							break
						was = y
						if dz.water_at(q.x, q.y) <= y and to == Vector2.INF:
							to = q + d * 4.0
							break
					if fits and from != Vector2.INF and (deep or to != Vector2.INF):
						out.append([from, Vector2(x, z) if deep else to])
						break
			z += 16.0
		x += 16.0
	return out


func _waters_ridden(v: LivingValley, hb: HorseBody) -> void:
	for deep: bool in [true, false]:
		var lines := _lines(v.world.region.design, v.world.world_bounds, deep)
		var asked := 0
		var bad: Array[String] = []
		var said: Array[String] = []
		var last := Vector2.INF
		var tried := 0
		for c: Array in lines:
			if asked >= 3 or tried >= 14:
				break
			var a: Vector2 = c[0]
			var b: Vector2 = c[1]
			if last.is_finite() and last.distance_to(a) < 60.0:
				continue
			last = a
			tried += 1
			if not await _come(v, a.lerp(b, 0.5)):
				continue
			var q := Vector3(b.x, hb.terrain.ground_y(b.x, b.y), b.y)
			if deep and hb.terrain.swims(q) == &"":
				continue                                       # (a river she swims when she is asked to)
			var got := _gallop(hb, a, b, 40.0)
			var word := "%s to %s: %.1f m of %.1f, %s, %.2f m of water" % [a, b, got["m"], a.distance_to(b), got["why"] if not bool(got["there"]) else "there", got["wet"]]
			if String(got["why"]) in ["wall", "slope", "drop"] and not bool(got["there"]):
				print("  the way to the water is shut: " + word)
				continue
			if not deep and float(got["wet"]) <= MountData.rf("wade_m", 0.35) and bool(got["there"]):
				continue                                       # (built, there is no water to speak of)
			asked += 1
			said.append(word)
			if bool(got["afloat"]) or bool(got["there"]) == deep:
				bad.append(word)
		_gate("CR5", asked > 0 and bad.is_empty(), "galloped at water no horse swims she stops before it" if deep else "through a shallow she wades and comes out beyond it",
			"%d lines, %d ridden; bad %s; all %s" % [lines.size(), asked, str(bad), str(said)])


func _run() -> void:
	var j := await LJ.begin(self, "horse_river_country")
	var v := j.get("v") as LivingValley
	if not _gate("CR0", bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null, "the valley boots with the region on", String(j.get("error", ""))):
		quit(1)
		return
	v.world.arrival_timeout_s = 300.0
	var mo := ValleyMounts.of(v)
	mo.grant_horse(0, "bramble", "earned")
	var hb := mo.body(0)
	hb.set_physics_process(false)
	hb.mode = &"stabled"
	hb.mode = &"ridden"
	await _hills(v, hb)
	await _waters_ridden(v, hb)
	hb.mode = &"stabled"
	if "only=hills" in OS.get_cmdline_user_args():
		OS.set_environment("REALM_REGION", "")
		await LJ.finish(self, j)
		quit(1 if fails > 0 else 0)
		return
	var asks: Object = River.new()                       # (for its questions; it never runs)
	var spots := _waters(v)
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("spot="):                       # spot=x,z: that one alone
			spots = [[0.0, Vector2(float(s.trim_prefix("spot=").get_slice(",", 0)), float(s.trim_prefix("spot=").get_slice(",", 1)))]]
	_gate("CR0", spots.size() >= 6, "there is water with steep ground about it", "%d spots" % spots.size())
	var lost: Array[String] = []
	var trap: Array[String] = []
	var held: Array[String] = []
	var up_there: Array[String] = []
	var old := 0
	var asked := 0
	for r: Array in spots:
		var p: Vector2 = r[1]
		if not await _come(v, p):
			lost.append(str(p))
			continue
		var d := float(asks.call(&"_depth", hb, p.x, p.y))
		if d <= 0.1 or d > MountData.rf("deep_m", 1.1):
			continue                                      # (built, it is dry here, or too deep)
		var word := String(asks.call(&"_asked", hb, p))
		print("  %s, %.1f m of bank within 6 m, %.2f deep: %s" % [str(p), float(r[0]), d, word])
		if word == "closed":
			continue
		asked += 1
		if word == "trap":
			trap.append(str(p))
		if not bool(asks.call(&"_rides_out", hb, p)):
			held.append("%s %s: %s" % [str(p), _nearest(asks, hb, p), _stops(hb, p)])
			for q in range(0, held[-1].length(), 380):       # (the cloud shows a failing line only so far)
				print("  [FAIL] HELD " + held[-1].substr(q, 380))
		else:
			mo.riding[0] = "bramble"
			if mo.dismount_spot(0) == Vector3.INF and not _place_near(mo, hb):
				up_there.append("%s at %s: %s" % [str(p), str(hb.global_position.snapped(Vector3.ONE * 0.1)), _why(mo, hb)])
			mo.riding.clear()
			HorseBody.scramble = false
			old += int(not bool(asks.call(&"_rides_out", hb, p)))
			HorseBody.scramble = true
	asks.free()
	_gate("CR0", lost.is_empty() and asked >= 4, "the ground came at each, and riders can get into the water", "%d asked; no ground at %s" % [asked, str(lost)])
	_gate("CR1", trap.is_empty(), "wherever she can get in there is a way out", "no way out %s" % str(trap))
	_gate("CR1", held.size() * 4 <= asked, "and mostly riding straight on finds it", "%d of %d not: %s" % [held.size(), asked, str(held)])
	_gate("CR2", up_there.is_empty(), "on the bank he can get down", str(up_there))
	_gate("CR3", old > 0, "planted: with the old rule she is caught", "%d of %d" % [old, asked])
	OS.set_environment("REALM_REGION", "")
	await LJ.finish(self, j)
	print("HORSE RIVER COUNTRY: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)
