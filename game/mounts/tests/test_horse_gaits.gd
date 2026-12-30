extends SceneTree
## Her gaits carry her: at every pace she can reach, on the level and on a hill, a hoof that is down stays where it landed and
## on the ground; the legs go at a horse's beat; and the pace is worth the horse.
##   CHANGE the same from one gait to the next, at every moment of the stride
##   HOOF   slide and height of a planted hoof, strides a second, each gait, slow and fast end, level, up and down 15 degrees
##   HILL   ridden up and down a hill at the gallop she runs on it, not in it or over it
##   PACE   the trot outruns a man who runs his best; a gallop has wind for half a minute, a canter for as long as it is asked, and the wind
##          comes back at the trot; a better horse is better in just that
##   ROAD   2 km with sprint held, as a newcomer rides, against the same 2 km run: she wins clearly
##   BEND   a road with bends of 60 degrees every 40 m, sprint held, the rider looking as far ahead as he goes in 0.8 s: she gathers
##          herself for the bends and stays within 4 m of it; planted, as she was, she is carried wide
##   godot --headless --path game --script res://mounts/tests/test_horse_gaits.gd [-- plant=1]
const DT := 1.0 / 60.0
const SLIDE := 0.09                 # m a hoof may creep in one stance
const OFF := 0.07                   # m a planted hoof may be over or under the ground
const BEAT := {&"walk": [0.6, 1.5], &"trot": [1.1, 2.1], &"canter": [1.4, 2.3], &"gallop": [1.6, 2.6]}      # strides a second

var _n := 0
var _bad := 0
var _plant := false


class Hill extends HorseTerrain:
	var rise := 0.0
	var road := false

	func ground_y(x: float, _z: float) -> float:
		return x * rise

	func water_y(_p: Vector3) -> float:
		return -INF

	func on_road(_x: float, _z: float) -> bool:
		return road

	func inside(_x: float, _z: float) -> bool:
		return true


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, what: String, good: bool, seen := "") -> void:
	_n += 1
	if not good:
		_bad += 1
	print("  [%s] %s: %s%s" % ["PASS" if good else "FAIL", gate, what, " -- " + seen if seen != "" else ""])


func _run() -> void:
	_plant = "plant=1" in OS.get_cmdline_user_args()
	HorseBody.hill = not _plant
	for deg: float in [0.0, 15.0, -15.0]:
		for g: StringName in BEAT:
			for end: float in [0.0, 1.0]:
				_hooves(g, end, deg)
	for deg: float in [0.0, 15.0, -15.0]:
		for two: Array in [[&"walk", &"trot"], [&"trot", &"canter"], [&"canter", &"gallop"]]:
			_change(two[0], two[1], deg)
			_change(two[1], two[0], deg)
	for deg: float in [15.0, -15.0, 25.0]:
		_hill(deg)
	_pace()
	_road()
	_bends()
	print("HORSE GAITS: %d checks, %d failed%s" % [_n, _bad, " (planted)" if _plant else ""])
	quit(1 if _bad > 0 else 0)


func _horse(rise := 0.0, id := "bramble", road := false) -> HorseBody:
	var g := Hill.new()
	g.rise = rise
	g.road = road
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.set_physics_process(false)
	hb.setup(id, g, false)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, PI * 0.5)
	return hb


## The slow end of a gait is where she breaks into it, the fast end its own pace with a road under her, a fast breed and a rider who
## knows her (15 per cent, 12, 30).
func _hooves(g: StringName, end: float, deg: float) -> void:
	var hb := _horse(tan(deg_to_rad(deg)))
	var v := lerpf(float(MountData.gait(g)["from"]) + 0.1, MountData.gait_speed(g) * 1.15 * 1.12 * 1.3, end)
	if g == &"walk":
		v = lerpf(1.2, MountData.gait_speed(g) * 1.15 * 1.12, end)
	hb.gait = g
	hb.rig.play(String(HorseBody.CLIP_OF[g]), 0.0)
	var lands := {}
	var slide := 0.0
	var off := 0.0
	var p0 := 0.0
	var clip: CreatureMotion.Clip = hb.rig.motion.clips[String(HorseBody.CLIP_OF[g])]
	var turns := 6.0
	var i := 0
	while hb.stride_phase() - p0 < turns and i < 1200:
		i += 1
		hb.speed = v
		hb.gait = g
		var x := hb.global_position.x + v * DT
		hb.global_position = Vector3(x, x * tan(deg_to_rad(deg)), 0.0)
		hb._apply_visual(DT)
		if _plant:
			hb.rig.stretch = 1.0
		hb.rig.speed = v
		hb.rig.play(String(HorseBody.CLIP_OF[g]), 0.0, hb.stride_phase())
		hb.rig.set_phase(hb.stride_phase())
		hb.rig.advance(DT, true)
		if i < 40:
			p0 = hb.stride_phase()
			continue
		var duty := clip.duty * pow(hb.rig.stretch, -0.7)
		for l in hb.rig.motion.legs.size():
			var s := fposmod(hb.stride_phase() - clip.contact[l], 1.0)
			if s > duty * 0.7 or s < 0.0:                       # (rolling over the toe, the sole's middle leaves the ground)
				lands.erase(l)
				continue
			var at := hb.global_transform * hb.rig.motion.sole_at(l)
			off = maxf(off, absf(at.y - at.x * tan(deg_to_rad(deg))) * cos(deg_to_rad(deg)))
			if lands.has(l):
				slide = maxf(slide, at.distance_to(lands[l]))
			else:
				lands[l] = at
	var hz := v / cos(deg_to_rad(deg)) / MountData.stride_of(g, v / cos(deg_to_rad(deg)))
	_ok("HOOF", "%s at %.1f m/s, %d degrees" % [g, v, int(deg)], slide <= SLIDE and off <= OFF and hz >= float(BEAT[g][0]) and hz <= float(BEAT[g][1]),
		"a planted hoof creeps %.1f cm, is %.1f cm off the ground, %.2f strides a second" % [slide * 100.0, off * 100.0, hz])
	hb.queue_free()


## From gait `a` to gait `b` at eight moments of her stride: a hoof that is down when she changes stays where it is, and none goes
## into the ground. What is down is asked of the legs themselves; that they do come over to the new gait is asked too.
func _change(a: StringName, b: StringName, deg: float) -> void:
	var rise := tan(deg_to_rad(deg))
	var v := maxf(float(MountData.gait(a)["from"]), float(MountData.gait(b)["from"])) + 0.05
	var slide := 0.0
	var off := 0.0
	var under := 0.0
	var late := 0
	var seen := 0
	for k in 8:
		var hb := _horse(rise)
		hb.speed = v
		hb.gait = a
		var lands := {}
		var changed := -1
		for i in 180:
			if changed < 0 and i > 40 and int(fposmod(hb.stride_phase(), 1.0) * 8.0) == k:
				changed = i
				hb.gait = b
			var x := hb.global_position.x + v * DT
			hb.global_position = Vector3(x, x * rise, 0.0)
			hb._apply_visual(DT)
			hb.rig.speed = v
			hb.rig.play(String(HorseBody.CLIP_OF[hb.gait]), 0.3, hb.stride_phase())
			hb.rig.set_phase(hb.stride_phase())
			hb.rig.advance(DT, true)
			if i < 40:
				continue
			for l in hb.rig.motion.legs.size():
				var at := hb.global_transform * hb.rig.motion.sole_at(l)
				var h := (at.y - at.x * rise) * cos(deg_to_rad(deg))
				under = maxf(under, -h)
				var s := hb.rig.stance(l)
				if s < 0.0 or s > 0.7:
					lands.erase(l)
					continue
				seen += 1
				off = maxf(off, absf(h))
				if lands.has(l):
					slide = maxf(slide, at.distance_to(lands[l]))
				else:
					lands[l] = at
			if changed > 0 and i == changed + 60 and not hb.rig._changed():
				late += 1
		if changed < 0:
			late += 1
		hb.queue_free()
	_ok("CHANGE", "%s to %s at %.1f m/s, %d degrees" % [a, b, v, int(deg)], slide <= SLIDE and off <= OFF and under <= OFF and late == 0 and seen > 100,
		"a planted hoof creeps %.1f cm, is %.1f cm off the ground, none more than %.1f cm in it; %d of 8 not in the new gait after a second" % [slide * 100.0, off * 100.0, under * 100.0, late])


func _hill(deg: float) -> void:
	var hb := _horse(tan(deg_to_rad(deg)))
	var worst := 0.0
	for i in 600:
		hb.stamina = 100.0
		_go(hb, true)
		if i > 90:
			worst = maxf(worst, absf(hb.global_position.y - hb.global_position.x * tan(deg_to_rad(deg))))
	_ok("HILL", "%d degrees, sprint held" % int(deg), worst <= OFF and hb.speed > 6.0, "%.1f m/s, %.1f cm off the ground at worst" % [hb.speed, worst * 100.0])
	hb.queue_free()


func _go(hb: HorseBody, sprint: bool) -> void:
	hb._step(Vector3.RIGHT, sprint, false, DT, true)


func _wind(id: String) -> Dictionary:
	var out := {}
	var hb := _horse(0.0, id)
	for i in 300:
		_go(hb, false)
	out.trot = hb.speed
	var t := 0.0
	while hb.gait != &"gallop" and t < 20.0:
		_go(hb, true)
		t += DT
	hb.stamina = 100.0
	t = 0.0
	while hb.gait == &"gallop" and t < 600.0:
		_go(hb, true)
		t += DT
	out.gallop = t
	t = 0.0
	while not hb.blown and t < 1200.0:
		_go(hb, true)
		t += DT
	out.canter = t
	for i in 300:
		_go(hb, false)
	var s := hb.stamina
	for i in 600:
		_go(hb, false)
	out.back = (hb.stamina - s) / 10.0
	hb.queue_free()
	return out


func _pace() -> void:
	var man := RigActor.SPRINT
	var w := _wind("bramble")
	_ok("PACE", "her trot outruns a man who runs his best", float(w.trot) >= man * 1.2, "%.1f m/s, he %.1f" % [w.trot, man])
	_ok("PACE", "she gallops for half a minute and more", float(w.gallop) >= 30.0, "%.0f s" % w.gallop)
	_ok("PACE", "winded, she holds the canter for as long as sprint is held (twenty minutes)", float(w.canter) >= 1199.0, "%.0f s" % w.canter)
	_ok("PACE", "her wind comes back at the trot", float(w.back) >= 1.0, "%.1f a second" % w.back)
	var r := _wind("sale_runner")
	_ok("PACE", "the runner trots faster and lasts longer", float(r.trot) > float(w.trot) and float(r.gallop) > float(w.gallop) * 1.1, "%.1f m/s, %.0f s" % [r.trot, r.gallop])


func _road() -> void:
	var t := {}
	for road: bool in [false, true]:
		var hb := _horse(0.0, "bramble", road)
		var s := 0.0
		while hb.global_position.x < 2000.0 and s < 2000.0:
			_go(hb, true)
			s += DT
		t[road] = s
		hb.queue_free()
	var foot := 2000.0 / RigActor.SPRINT
	_ok("ROAD", "2 km with sprint held, on her and on foot: she needs less than two thirds of his time", float(t[false]) < foot * 0.66 and float(t[true]) < foot * 0.66,
		"off the road %.0f s, on it %.0f s, he %.0f s" % [t[false], t[true], foot])


## [the furthest she comes from the road's line, seconds] along the bends.
func _wide(gathers: bool) -> Array:
	HorseBody.gathers = gathers
	var pts := PackedVector2Array()
	var at := Vector2.ZERO
	for leg in 12:
		var d := Vector2.from_angle(deg_to_rad(30.0 if leg % 2 == 0 else -30.0))
		for k in 20:
			pts.append(at)
			at += d * 2.0
	var hb := _horse(0.0, "bramble", true)
	var i := 1
	var s := 0.0
	var off := 0.0
	while i < pts.size() and s < 200.0:
		var me := Vector2(hb.global_position.x, hb.global_position.z)
		while i < pts.size() and me.distance_to(pts[i]) < maxf(6.0, hb.speed * 0.8):
			i += 1
		if i >= pts.size():
			break
		var to := pts[i] - me
		hb._step(Vector3(to.x, 0.0, to.y), true, false, DT, true, true)
		s += DT
		var near := INF
		for k in range(maxi(1, i - 14), i + 1):
			near = minf(near, me.distance_to(Geometry2D.get_closest_point_to_segment(me, pts[k - 1], pts[k])))
		off = maxf(off, near)
	hb.queue_free()
	HorseBody.gathers = true
	return [off, s]


func _bends() -> void:
	var now := _wide(not _plant)
	var was := _wide(false)
	for from: float in [MountData.gait_speed(&"trot"), MountData.gait_speed(&"gallop")]:
		var hb := _horse(0.0, "bramble", false)
		hb.speed = from
		var out := 0.0
		var wide := 0.0
		HorseBody.gathers = not _plant
		for i in 360:
			hb._step(Vector3.LEFT, false, false, DT, true, true)
			out = maxf(out, hb.global_position.x)
			wide = maxf(wide, absf(hb.global_position.z))
		_ok("BEND", "asked right round at %.1f m/s she comes about in a lane's room" % from, out < 3.0 + from * from / 8.0 and hb.forward().dot(Vector3.LEFT) > 0.98, "%.1f m on before she turned" % out)
		_ok("BEND", "and beside the line she came by no more than 4 m, at %.1f m/s" % from, wide < 4.0, "%.1f m" % wide)
		HorseBody.gathers = true
		hb.queue_free()
	# From a stand and at a walk she turns as she did, without a wait.
	for from: float in [0.0, MountData.gait_speed(&"walk")]:
		var took: Array[float] = []
		for g: bool in [true, false]:
			HorseBody.gathers = g
			var hb := _horse(0.0, "bramble", false)
			hb.speed = from
			var s := 0.0
			while hb.forward().dot(Vector3.LEFT) < 0.98 and s < 20.0:
				hb._step(Vector3.LEFT, false, false, DT, true, true)
				s += DT
			took.append(s)
			hb.queue_free()
		HorseBody.gathers = true
		_ok("BEND", "from %.1f m/s she turns about no slower than ever" % from, took[0] < took[1] + 0.3, "%.1f s, as it was %.1f s" % [took[0], took[1]])
	_ok("BEND", "in a road's bends with sprint held she keeps within 4 m of it", float(now[0]) < 4.0, "%.1f m in %.0f s; as it was %.1f m in %.0f s" % [now[0], now[1], was[0], was[1]])
