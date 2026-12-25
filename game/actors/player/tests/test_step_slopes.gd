extends SceneTree
## A step is taken only onto ground a man can stand on (RigActor._step_up, floor_max_angle 48 degrees): pressed for eight seconds
## against a hillside he gets no further up it than a slope of that angle lets him.
##   SS1  up 45 degrees he walks, straight and aslant; up 50, 60 and 75 he does not, walking, running or jumping
##   SS2  what a step is for still goes: a stair, a kerb, a low bank with a 40 degree meadow on top, a stair's foot on a slope; and
##        wherever he came up without the asking he comes up with it (57 degrees aslant he slides along a riser, then as now)
##   SS2b a bank of a metre with a side of 55 degrees, as before a dungeon's mouth, is walked up; planted (RigActor.bank_asks off) he stands there
##   SS3  planted: with the ground not asked for (RigActor.steps_ask off) a slope over the limit is climbed
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_step_slopes.gd

const LANE_M := 12.0
const ASLANT := [0.0, 0.5, -0.5, 1.0]
const SLOPES := [45.0, 50.0, 60.0, 75.0]
const GOOD := ["stair", "kerb", "bank", "stair on a slope", "steep low bank"]
const UP_M := 1.0                  # over this he is climbing (a step is 0.25)

var _fails := 0
var _host := Node3D.new()
var _mat := StandardMaterial3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _box(at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.transform = Transform3D(turn, at)
	_host.add_child(b)


## A hillside that begins at (x, y, z) and rises toward -z.
func _slope(x: float, y: float, z: float, deg: float, long := 14.0) -> void:
	var t := Basis(Vector3.RIGHT, deg_to_rad(deg))
	_box(Vector3(x, y, z) + t * Vector3(0, -0.5, -long * 0.5), Vector3(LANE_M - 0.6, 1, long), t)


func _build(k: int) -> void:
	var x := float(k) * LANE_M
	_box(Vector3(x, -0.5, 0), Vector3(LANE_M, 1, 40))
	for side: float in [-0.5, 0.5]:
		_box(Vector3(x + side * LANE_M, 8.0, 0), Vector3(0.5, 18, 40))
	if k < SLOPES.size():
		_slope(x, 0.0, 0.0, SLOPES[k])
		return
	match String(GOOD[k - SLOPES.size()]):
		"stair":
			for i in 12:
				_box(Vector3(x, 0.125 * float(i + 1), -0.3 * float(i) - 3.0), Vector3(LANE_M - 0.6, 0.25 * float(i + 1), 6.0))
		"kerb":
			_box(Vector3(x, 0.125, -6.0), Vector3(LANE_M - 0.6, 0.25, 12.0))
			_box(Vector3(x, 0.6, -9.0), Vector3(LANE_M - 0.6, 1.2, 6.0))
			for i in 4:
				_box(Vector3(x, 0.25 + 0.12 * float(i + 1), -5.0 - 0.4 * float(i)), Vector3(LANE_M - 0.6, 0.24 * float(i + 1), 1.0))
		"bank":
			_box(Vector3(x, -0.9, -6.0), Vector3(LANE_M - 0.6, 2.2, 12.0))
			_slope(x, 0.2, 0.0, 40.0)
		"steep low bank":
			_slope(x, 0.0, 0.0, 55.0, 1.05 / sin(deg_to_rad(55.0)))
			_box(Vector3(x, 0.55, -1.05 / tan(deg_to_rad(55.0)) - 5.0), Vector3(LANE_M - 0.6, 1.0, 10.0))
		"stair on a slope":
			_slope(x, 0.0, 0.0, 30.0, 3.0)
			for i in 10:
				_box(Vector3(x, 1.4 + 0.2 * float(i), -2.5 - 0.35 * float(i) - 3.0), Vector3(LANE_M - 0.6, 0.4, 6.0))


## How high each man came, by lane and way.
func _press(run: bool, jump: bool, lanes: Array) -> Dictionary:
	var men: Array[PlayerController] = []
	var whose: Array = []
	for k: int in lanes:
		for a: float in ASLANT:
			var m := RigWorld.spawn_player(_host, Vector3(float(k) * LANE_M, 0.02, 2.0), 0.0, _mat, _mat)
			m.cam_yaw = a
			m.actor.collision_mask = 1
			men.append(m)
			whose.append([k, a])
	for _i in 10:
		await physics_frame
	Input.action_press(&"move_forward")
	if run:
		Input.action_press(&"sprint")
	var top := {}
	for f in 480:
		if jump and f % 40 == 0:
			for m in men:
				m.actor.command(&"jump")
		await physics_frame
		for i in men.size():
			var a := men[i].actor
			if a.is_on_floor():                      # (in a leap he is higher for a moment)
				top[whose[i]] = maxf(float(top.get(whose[i], 0.0)), a.global_position.y)
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	for m in men:
		m.free()
	await physics_frame
	return top


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.add_child(_host)
	for k in SLOPES.size() + GOOD.size():
		_build(k)
	for how: Array in [["walking", false, false], ["running", true, false], ["jumping", false, true]]:
		var top := await _press(how[1], how[2], range(SLOPES.size()))
		for k in SLOPES.size():
			var seen := ASLANT.map(func(a: float) -> float: return snappedf(float(top.get([k, a], 0.0)), 0.01))
			var steep: bool = SLOPES[k] > RigActor.SLOPE_MAX_ANGLE_DEG
			_ok(seen.max() < UP_M if steep else seen.min() > UP_M, "SS1 %s at %.0f degrees he comes %s m up (aslant %s)" % [how[0], SLOPES[k], str(seen), str(ASLANT)])
	for run: bool in [false, true]:
		var lanes := range(SLOPES.size(), SLOPES.size() + GOOD.size())
		var top := await _press(run, false, lanes)
		RigActor.steps_ask = false
		var bare := await _press(run, false, lanes)
		RigActor.steps_ask = true
		for g in GOOD.size():
			var seen := ASLANT.map(func(a: float) -> float: return snappedf(float(top.get([SLOPES.size() + g, a], 0.0)), 0.01))
			var old := ASLANT.map(func(a: float) -> float: return snappedf(float(bare.get([SLOPES.size() + g, a], 0.0)), 0.01))
			var good := true
			for i in ASLANT.size():
				good = good and seen[i] > (UP_M if absf(ASLANT[i]) < 0.9 else minf(UP_M, float(old[i]) - 0.1))
			_ok(good, "SS2 %s, %s: %s m up; without the asking %s" % ["running" if run else "walking", GOOD[g], str(seen), str(old)])
	RigActor.bank_asks = false
	var bank := SLOPES.size() + GOOD.find("steep low bank")
	var held := await _press(false, false, [bank])
	RigActor.bank_asks = true
	_ok(float(held.get([bank, 0.0], 0.0)) < UP_M, "SS2b planted: with every steep side refused he comes %.2f m up the low bank" % float(held.get([bank, 0.0], 0.0)))
	RigActor.steps_ask = false
	var was := await _press(false, false, range(1, SLOPES.size()))
	RigActor.steps_ask = true
	var up := was.keys().filter(func(w: Array) -> bool: return float(was[w]) > UP_M).map(func(w: Array) -> String: return "%.0f at %.1f" % [SLOPES[w[0]], w[1]])
	_ok(not up.is_empty(), "SS3 planted: without asking he climbs %s" % str(up))
	print("STEP SLOPES %s, %d fails" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
