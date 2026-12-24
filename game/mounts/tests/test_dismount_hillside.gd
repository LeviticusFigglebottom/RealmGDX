extends SceneTree
## Getting down on a hillside: wherever she can be ridden to (max_climb_deg), he can get out of the saddle there.
##   HILL   on slopes up to the steepest she climbs, whichever way she stands, there is a place beside her, on the ground, and
##          the ground runs to it without a step
##   LEDGE  a drop or a bank all round her is not a place to get down, as before
##   WALLS  between walls there is none either
##   PLANT  by the old rule (no more than 0.6 m above or below her) there is nowhere to get down on the steep ones
## Exit code = failures. Run: godot --headless --path game --script res://mounts/tests/test_dismount_hillside.gd

var _n := 0
var _bad := 0


class Ground extends HorseTerrain:
	var rise := 0.0
	var ledge := 0.0

	func ground_y(x: float, z: float) -> float:
		return x * rise + (ledge if Vector2(x, z).length() > 0.9 else 0.0)

	func water_y(_p: Vector3) -> float:
		return -INF

	func on_road(_x: float, _z: float) -> bool:
		return false

	func inside(_x: float, _z: float) -> bool:
		return true


class Host extends Node:
	var local_slot := 0
	var player_actor: RigActor = null


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, what: String, good: bool, seen := "") -> void:
	_n += 1
	if not good:
		_bad += 1
	print("  [%s] %s :: %s%s" % ["PASS" if good else "FAIL", gate, what, (" -- " + seen) if seen != "" else ""])


func _solid(at: Transform3D, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	root.add_child(b)
	b.global_transform = at
	return b


func _run() -> void:
	var host := Host.new()
	root.add_child(host)
	var vm := ValleyMounts.new()
	vm.host = host
	host.add_child(vm)
	var g := Ground.new()
	vm.terrain = g
	var hb := HorseBody.new()
	vm.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", g, false)
	vm.bodies[0] = {}
	for id: String in MountData.horse_ids():
		(vm.bodies[0] as Dictionary)[id] = hb
	vm.riding[0] = "bramble"
	for deg: float in [0.0, 15.0, 25.0, 30.0, 35.0]:
		g.rise = tan(deg_to_rad(deg))
		var hill := _solid(Transform3D(Basis(Vector3.BACK, deg_to_rad(deg)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.0, -1.0, 0.0)), Vector3(40.0, 2.0, 40.0))
		await physics_frame
		await physics_frame
		var none: Array[String] = []
		var off := 0.0
		for k in 8:
			hb.place(Vector3.ZERO, k * PI * 0.25)
			var at := vm.dismount_spot(0)
			if at == Vector3.INF:
				none.append("%d" % (k * 45))
			else:
				off = maxf(off, absf(at.y - g.ground_y(at.x, at.z)))
		_ok("HILL", "%.0f degrees: he can get down whichever way she stands" % deg, none.is_empty() and off < 0.1, "nowhere at headings %s; %.2f m off the ground" % [str(none), off])
		hill.free()
	g.rise = tan(deg_to_rad(35.0))
	ValleyMounts.hillside = false
	var kept_up := 0
	for k in 8:
		hb.place(Vector3.ZERO, k * PI * 0.25)
		kept_up += int(vm.dismount_spot(0) == Vector3.INF)
	_ok("PLANT", "by the old rule a hill of 35 degrees keeps him in the saddle", kept_up > 0, "%d of 8 headings" % kept_up)
	ValleyMounts.hillside = true
	g.rise = 0.0
	for up: float in [0.8, -0.8]:
		g.ledge = up
		await physics_frame
		hb.place(Vector3.ZERO, 0.0)
		_ok("LEDGE", "a step of %.1f m all round her is no place to get down" % up, vm.dismount_spot(0) == Vector3.INF, str(vm.dismount_spot(0)))
	g.ledge = 0.0
	var walls: Array[StaticBody3D] = []
	for x: float in [-1.0, 1.0]:
		walls.append(_solid(Transform3D(Basis.IDENTITY, Vector3(x * 1.6, 1.0, 0.0)), Vector3(1.6, 3.0, 12.0)))
		walls.append(_solid(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, x * 3.0)), Vector3(4.0, 3.0, 2.6)))
	await physics_frame
	await physics_frame
	hb.place(Vector3.ZERO, 0.0)
	_ok("WALLS", "between walls there is none", vm.dismount_spot(0) == Vector3.INF, str(vm.dismount_spot(0)))
	vm.riding.clear()
	host.free()
	print("DISMOUNT HILLSIDE: %d checks, %d failed" % [_n, _bad])
	quit(_bad)
