extends SceneTree
## SPEC_LEDGER S08: what climbing teaches is the same at any frame rate. The hero's real body (RigActor) goes up and down
## a stair and over a wall in a yard of the test's own, stepped at 30, 60 and 120 ticks a second; the grit hook reads him
## as the valley does, four times a second, and its credit is what is held against the other rates.
##   CLB1  a rough stair, a fine one and one with treads twice as deep as high, up and down again: a metre up teaches FOOT_CLIMB_PER_M,
##         and at 30 and at 120 what it teaches at 60, within SAME (the low treads taught nothing until 30 December: no step is made)
##   CLB2  planted fault: counted by the step, as it was, the fine stair teaches by the frame rate
##   CLB3  a ledge taken by hand teaches as well (it taught nothing), by its height, the same at each rate
##   CLB4  level ground teaches no climbing
## Run: godot --headless --path game --script res://tests/sk/test_sk_climb.gd

const GH := preload("res://scenes/valley/sk/hooks/sk_hooks_grit.gd")
const RATES: Array[int] = [30, 60, 120]
const SAME := 0.04
const S := 1.0 / 16.0
const STAIRS_X: Array[float] = [0.0, 40.0, 50.0]      # rough, fine (a voxel up, a voxel deep), a voxel up and two deep

var checks := 0
var fails := 0
var _yard: Node3D = null
var _swim: SwimController = null
var _n := 0


## What the hook asks of a valley: whose body it is.
class Host:
	extends Node
	var player_actor: RigActor = null


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _box(lo: Vector3, hi: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_yard.add_child(b)
	b.position = (lo + hi) * 0.5


## The credit of one walk at `hz` ticks a second: `s` seconds along `way` (seconds in -> direction), a jump at `jump` s.
func _credit(at: Vector3, hz: int, s: float, way: Callable, jump := -1.0) -> float:
	_n += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_yard, at, 0.0, mat, mat, RigParts.villager(), &"blade", 7600 + _n)
	a.standalone = false
	a.slot = 0
	a.set_swim_controller(_swim)
	_swim.ensure_slot(0)
	var book := SkillBook.new()
	book.load_data()
	book.register_slot(0)
	var host := Host.new()
	root.add_child(host)
	host.player_actor = a
	var hook := GH.new()
	hook.book = book
	hook.slot = 0
	await physics_frame
	await physics_frame
	var was := a.global_position.y
	_height = 0.0
	for i in int(s * hz):
		a.move_dir = way.call(float(i) / hz)
		if jump >= 0.0 and i == int(jump * hz):
			a.want_jump = true
		a.tick(1.0 / hz)
		_height += maxf(a.global_position.y - was, 0.0)
		was = a.global_position.y
		if i % maxi(1, roundi(hz * ValleySkillBookLife.TICK_S)) == 0:
			hook.tick(host, ValleySkillBookLife.TICK_S)
		await physics_frame
	hook.tick(host, ValleySkillBookLife.TICK_S)
	var got := hook.counted_today("stride:climb") + float(hook._acc.get("stride:climb", 0.0))
	hook._on_unbind()
	host.queue_free()
	a.queue_free()
	return got


var _height := 0.0                 # metres his feet rose in the last walk


## Credit by rate; `per_m`: for each metre he truly rose (how many he does in a time hangs on the ticks a little: that is the walk's
## matter, not the lesson's).
func _all(at: Vector3, s: float, way: Callable, jump := -1.0, per_m := false) -> Dictionary:
	var out := {}
	for hz in RATES:
		var got := await _credit(at, hz, s, way, jump)
		if per_m:
			print("INFO %d ticks a second: %.2f m up, credit %.2f" % [hz, _height, got])
		out[hz] = got / maxf(_height, 0.001) if per_m else got
	return out


static func _apart(r: Dictionary) -> float:
	return maxf(absf(float(r[30]) / maxf(float(r[60]), 0.001) - 1.0), absf(float(r[120]) / maxf(float(r[60]), 0.001) - 1.0))


func _run() -> void:
	_yard = Node3D.new()
	root.add_child(_yard)
	_swim = SwimController.new(func(_p: Vector3) -> float: return -INF)
	_box(Vector3(-20.0, -1.0, -10.0), Vector3(60.0, 0.0, 40.0))
	# A stair of uneven treads, 1 to 4 voxels up and 2 to 6 deep, as the valley's banks and paths are.
	var rise: Array[int] = [1, 3, 2, 1, 4, 1, 2, 3, 1, 1, 2, 4, 1, 3]
	var deep: Array[int] = [2, 4, 3, 2, 6, 2, 3, 5, 2, 2, 3, 6, 2, 4]
	var y := 0.0
	var z := 2.0
	for i in rise.size():
		y += rise[i] * S
		_box(Vector3(-2.0, -0.5, z), Vector3(2.0, y, 14.0))
		z += deep[i] * S
	for k in 2:
		y = 0.0
		z = 2.0
		while z < 7.0:
			y += S
			_box(Vector3(STAIRS_X[k + 1] - 2.0, -0.5, z), Vector3(STAIRS_X[k + 1] + 2.0, y, 14.0))
			z += (k + 1) * S
	_box(Vector3(10.0, 0.0, 2.0), Vector3(14.0, 1.4, 6.0))
	await physics_frame
	var up_down := func(t: float) -> Vector3: return Vector3(0.0, 0.0, 1.0 if fmod(t, 6.0) < 3.0 else -1.0)
	var on := func(_t: float) -> Vector3: return Vector3(0.0, 0.0, 1.0)

	var by := {}
	var good := true
	for x: float in STAIRS_X:
		var stair := await _all(Vector3(x, 0.02, 0.5), 6.0, up_down, -1.0, true)
		by[x] = stair
		good = good and absf(float(stair[60]) - GH.FOOT_CLIMB_PER_M) < 0.1 and _apart(stair) < SAME
	_gate("CLB1", good, "a metre of any stair teaches the same at 30, 60 and 120 ticks a second", str(by))

	GH.planted_by_steps = true
	var old := await _all(Vector3(STAIRS_X[1], 0.02, 0.5), 6.0, up_down, -1.0, true)
	GH.planted_by_steps = false
	_gate("CLB2", float(old[60]) > 0.0 and _apart(old) > SAME * 2.0, "planted fault: counted by the step it hangs on the frames", str(old))

	var wall := await _all(Vector3(12.0, 0.02, 1.0), 3.0, on, 0.8)
	_gate("CLB3", absf(float(wall[60]) - 1.4 * GH.HAND_CLIMB_PER_M) < 0.3 and _apart(wall) < SAME, "a wall of 1.4 m taken by hand teaches by its height, the same at each rate", str(wall))

	var flat := await _all(Vector3(30.0, 0.02, 0.5), 6.0, up_down)
	_gate("CLB4", float(flat[30]) == 0.0 and float(flat[60]) == 0.0 and float(flat[120]) == 0.0, "level ground teaches no climbing", str(flat))
	print("SK climb: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
