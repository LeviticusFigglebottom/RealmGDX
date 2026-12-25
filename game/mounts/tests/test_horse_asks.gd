extends SceneTree
## A horse's step asks for what it needs once:
##   HA1  ridden straight on and round, at every pace, from her second step on she asks the ground and the water of no spot twice in one step (what may have
##        changed between two steps she asks anew). Planted: without her note of where she stands she does
##   HA2  a number a pack or a setting changes in the mounts' document reaches her at the next step. Planted: a horse who keeps to the
##        document she knows goes on as before
## Run: godot --headless --path game --script res://mounts/tests/test_horse_asks.gd

var fails := 0


class Counted extends HorseTerrain:
	var ground := {}
	var water := {}
	var twice := 0
	var asked := 0

	func ground_y(x: float, z: float) -> float:
		var k := Vector2(x, z)
		twice += int(ground.has(k))
		ground[k] = true
		asked += 1
		return sin(x * 0.05) * 0.5

	func water_y(p: Vector3) -> float:
		var k := Vector2(p.x, p.z)
		twice += int(water.has(k))
		water[k] = true
		asked += 1
		return -INF

	func on_road(_x: float, _z: float) -> bool:
		return false


class Forgets extends HorseBody:
	func _ask_here(p: Vector3) -> void:
		_here_at = Vector2.INF
		super(p)


class Keeps extends HorseBody:
	func _read_rules() -> void:
		if _doc.is_empty():
			super()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _horse(hb: HorseBody, ter: HorseTerrain) -> HorseBody:
	hb.setup("bramble", ter, false)
	root.add_child(hb)
	hb.set_physics_process(false)
	hb.place(Vector3.ZERO, 0.0)
	return hb


## -> [spots asked twice in a step, questions a step]
func _twice(hb: HorseBody, ter: Counted) -> Array:
	hb.mode = &"ridden"
	# The first step is not counted: from a stand and dead straight on, her look past things and her look before her are the same line.
	hb._step(hb.forward(), false, false, 1.0 / 60.0, true)
	ter.twice = 0
	ter.asked = 0
	for i in 400:
		ter.ground.clear()
		ter.water.clear()
		hb._step(hb.forward().rotated(Vector3.UP, sin((i + 1) * 0.03) * 0.8), i > 100, i > 300, 1.0 / 60.0, true)
	return [ter.twice, ter.asked / 400.0]


## The speed she comes to in four seconds when the document changes under her.
func _pace_after(hb: HorseBody) -> float:
	hb.mode = &"ridden"
	for _i in 10:
		hb._step(hb.forward(), false, false, 1.0 / 60.0, true)
	var other: Dictionary = MountData.doc().duplicate(true)
	((other["gaits"] as Dictionary)["trot"] as Dictionary)["speed"] = 2.0
	(other["ride"] as Dictionary)["accel"] = 50.0
	AiData.clear_cache()
	AiData._cache["mounts"] = other
	for _i in 240:
		hb._step(hb.forward(), false, false, 1.0 / 60.0, true)
	AiData.clear_cache()
	return hb.speed


func _run() -> void:
	var ter := Counted.new()
	var got := _twice(_horse(HorseBody.new(), ter), ter)
	var ter2 := Counted.new()
	var plant := _twice(_horse(Forgets.new(), ter2), ter2)
	_ok(int(got[0]) == 0 and int(plant[0]) > 0, "HA1 spots asked twice in a step: %d of 400 steps, %.1f questions a step; planted %d, %.1f a step" % [got[0], got[1], plant[0], plant[1]])
	var a := _pace_after(_horse(HorseBody.new(), Counted.new()))
	var b := _pace_after(_horse(Keeps.new(), Counted.new()))
	_ok(a < 2.6 and b > 3.0, "HA2 the trot made 2 m/s in the document: she goes %.2f; planted, keeping the old one, %.2f" % [a, b])
	print("HORSE ASKS: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
