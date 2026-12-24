extends SceneTree
## The open country's waters as test_horse_river asks the basin's: a brook on a hillside, a ford under a bank. From the water she
## can stand in with the steepest ground about it she comes out again, on the country's own ground as it is built.
##   CR0  the valley boots with the region on, and there is water of that sort in it
##   CR1  wherever a rider can get in from the land there is a way out again; and mostly riding straight on finds it
##   CR2  out of the water he can get down: beside her on the bank there is a place; where no man can stand
##        there, she can walk to such a place within ON_M
##   CR3  PLANTED: with the old rule (HorseBody.scramble off) she is caught at one spot or more
##   godot --headless --path game --script res://mounts/tests/test_horse_river_country.gd

const LJ := preload("res://tests/life/life_journey.gd")
const River := preload("res://mounts/tests/test_horse_river.gd")
const GRID_M := 8.0
const APART_M := 70.0
const SPOTS := 16
const ON_M := 12.0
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


## She has come out on a ledge or a hillside where no man can stand (he is told there is no room): is there a place where he can get
## down within ON_M that she can walk to? Where he could stand beside her there must be a place at once: then this is false.
func _place_near(asks: Object, mo: ValleyMounts, hb: HorseBody) -> bool:
	var c := hb.global_position
	var f := hb.forward()
	var r := Vector3(f.z, 0.0, -f.x)
	for q0: Vector3 in [r * 1.2, r * -1.2, r * 1.8, r * -1.8, f * (HorseBody.BODY_HALF + 1.0), f * -(HorseBody.BODY_HALF + 1.0)]:
		var q := c + q0
		q.y = hb.terrain.ground_y(q.x, q.z)
		var w := hb.terrain.water_y(q)
		if absf(q.y - hb.terrain.ground_y(c.x, c.z)) <= 0.6 and mo.world.is_walkable(q) and not (is_finite(w) and w - q.y > 0.5):
			return false
	var mid := Vector2(c.x, c.z)
	var here: Array[Vector2i] = [Vector2i(roundi(c.x), roundi(c.z))]
	var seen: Dictionary = asks.call(&"_reach", hb, here, mid, false)
	var best := INF
	for n: Vector2i in seen:
		var d := Vector2(n).distance_to(mid)
		if d < best and d <= ON_M:
			hb.global_position = Vector3(n.x, hb.terrain.ground_y(n.x, n.y), n.y)
			if mo.dismount_spot(0) != Vector3.INF:
				best = d
	hb.global_position = c
	print("  no man can stand beside her at %s; the nearest place to get down is %.1f m on" % [str(c.snapped(Vector3.ONE * 0.1)), best])
	return best <= ON_M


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
			if mo.dismount_spot(0) == Vector3.INF and not _place_near(asks, mo, hb):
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
