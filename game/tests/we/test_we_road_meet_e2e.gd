extends SceneTree
## Cloud WE gate: he rides head on at a cart on the highroad (RoadTraffic `meet`), New Journey, by his keys: W held, the horse kept to
## the middle of the road, which is where a newcomer rides. Where he and the cart begin is set, and that is written.
##   ME1  at a walk's end or a gallop they pass: he never stands, he keeps clear of its wheels, the carter speaks
##   ME2  on foot as well
##   ME3  (planted) as it was: nose to nose in the middle of the road
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_road_meet_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ROAD := "east_caravan_highroad"

var checks := 0
var fails := 0
var v: LivingValley = null
var tr: RoadTraffic = null
var cart: RoadTraffic.Group = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(500)])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


## The cart at `s`, coming home; he `off` metres before it, facing it.
func _set_out(s: float, off: float) -> void:
	var r: Dictionary = tr.roads[ROAD]
	var span := float(r["s1"]) - float(r["s0"])
	var base := (float(cart.slot) + cart.phase * 0.6) / float(tr._slots_on(cart)) * span * 2.0
	cart.s_offset = base + cart.speed * tr._time_s - (span * 2.0 - (s - float(r["s0"])))
	cart.slow = 1.0
	cart.aside = 0.0
	cart.waited = 0.0
	cart.yields = false
	var a := tr.road_point(ROAD, s - off)["p"] as Vector2
	var b := tr.road_point(ROAD, s - off + 4.0)["p"] as Vector2
	LJ.stand(v, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y))
	await _frames(20)


## Along the road's middle by the keys till he is past it or `secs` are over.
func _ride(secs: float, sprint: bool) -> Dictionary:
	var out := {"passed": false, "stood": 0.0, "near": INF, "said": "", "cart_stood": 0.0, "aside": 0.0}
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	var a := v.player_actor
	var was := a.global_position
	var set_off := false
	for _i in int(secs * 60.0):
		var p2 := Vector2(a.global_position.x, a.global_position.z)
		var r: Dictionary = tr.roads[ROAD]
		var s := float(r["s0"])
		var best := INF
		var pts: PackedVector2Array = r["pts"]
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(p2, pts[i - 1], pts[i])
			if q.distance_to(p2) < best:
				best = q.distance_to(p2)
				s = float(r["cum"][i - 1]) + q.distance_to(pts[i - 1])
		var to := tr.road_point(ROAD, s + 6.0)["p"] as Vector2
		v.player_ctrl.cam_yaw = atan2(-(to.x - p2.x), -(to.y - p2.y))
		await physics_frame
		var mps := a.global_position.distance_to(was) * 60.0
		was = a.global_position
		set_off = set_off or mps > 2.0
		if s < cart.s + 2.0:
			out["stood"] += 1.0 / 60.0 if set_off and mps < 0.3 else 0.0
			out["cart_stood"] += 1.0 / 60.0 if cart.slow < 0.05 else 0.0
		out["aside"] = maxf(out["aside"], cart.aside)
		if absf(cart.s - s) < 4.0:
			out["near"] = minf(out["near"], absf((p2 - Vector2(cart.pos.x, cart.pos.z)).dot(Vector2(-cos(cart.yaw), sin(cart.yaw)))))      # from its middle line
		if out["said"] == "" and cart.spoke:
			out["said"] = String(v.ai_director.gate.last_record.get("text", ""))
		if s > cart.s + 8.0:
			out["passed"] = true
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _frames(30)
	return out


func _run() -> void:
	var j := await LJ.begin(self, "we_road_meet")
	v = j.get("v")
	if not bool(j["ok"]):
		_ok("ME0", false, "New Journey boots", j.get("error"))
		quit(1)
		return
	await _frames(60)
	LJ.dry_sky(v)
	ValleyOrientation.pass_minutes(v, posmod(10 * 60 - int(v.ai_director.clock.minute_f()), 1440))
	await _frames(30)
	tr = v.ai_director.traffic
	for g: RoadTraffic.Group in tr.groups:
		if g.road == ROAD and g.is_cart:
			cart = g
	if cart == null or not cart.moving:
		_ok("ME0", false, "a cart on the highroad")
		quit(1)
		return
	var at := lerpf(float(tr.roads[ROAD]["s0"]), float(tr.roads[ROAD]["s1"]), 0.75)
	await _set_out(at, 55.0)
	var foot := await _ride(40.0, false)
	_ok("ME2", bool(foot["passed"]) and float(foot["stood"]) < 0.3 and float(foot["near"]) > 1.4 and String(foot["said"]) != "", "on foot they pass, and the carter speaks", foot)
	var m := ValleyMounts.of(v)
	m.grant_horse(v.local_slot, "bramble", "earned")
	for run: bool in [false, true]:
		await _set_out(at, 60.0)
		await _up(m)
		var r := await _ride(40.0, run)
		_ok("ME1", m.is_mounted(v.local_slot) and bool(r["passed"]) and float(r["stood"]) < 0.3 and float(r["near"]) > 1.4 and float(r["cart_stood"]) == 0.0, "riding%s they pass, neither stands" % (" hard" if run else ""), r)
		m.dismount(v.local_slot, true)
		await _frames(20)
	tr.meets = false
	await _set_out(at, 60.0)
	await _up(m)
	var old := await _ride(25.0, false)
	_ok("ME3", not bool(old["passed"]) or float(old["cart_stood"]) > 0.5, "(planted) as it was they stand nose to nose", old)
	print("WE ROAD MEET: %d/%d passed" % [checks - fails, checks])
	await LJ.finish(self, j)
	quit(1 if fails > 0 else 0)


func _up(m: ValleyMounts) -> void:
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		m.body(v.local_slot).mode = &"idle"
		m.body(v.local_slot).place(LJ.ground(v, v.player_actor.global_position + side), v.player_actor.face_yaw)
		await _frames(10)
		if bool(m.mount(v.local_slot)["ok"]):
			break
	await _frames(20)
