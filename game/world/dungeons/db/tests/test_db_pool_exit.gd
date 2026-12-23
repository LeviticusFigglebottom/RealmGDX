extends SceneTree
## Cloud DB play (found by playing by keys): a pool can be left. A sheer-sided basin as a site level has it, the hero in it,
## W held against the bank and Space (swim up): he must stand on the rim within six seconds.
##   PX1 every depth from hip to over the head, the water level with the rim or up to 0.45 m under it
##   PX2 he does not climb what is no bank: a wall two metres over the water holds him
##   PX3 a hero who only wades beside a wall is not lifted by the same keys (he jumps, and comes down)
## Planted: PP1 with the climb ended as his chest leaves the water (what it was) the cove's pool (1.33 m, 0.15 m) holds him.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_pool_exit.gd

const DT := 1.0 / 60.0
const DEEP := [0.9, 1.33, 1.6, 2.4]
const UNDER := [0.0, 0.15, 0.3, 0.45]

var _pass := 0
var _fail := 0
var _n := 0


class OldSwim:
	extends SwimController
	## The controller as it was: no longer swimming once his chest is out.
	func step_actor(slot_key: int, actor: CharacterBody3D, want_xz: Vector3, vertical_cmd: float, want_jump: bool, dt: float) -> Dictionary:
		var st := ensure_slot(slot_key)
		var wy := query_water_y(actor.global_position)
		if (wy - actor.global_position.y) / BODY_HEIGHT < SWIM_SUBMERSION:
			st["swimming"] = false
		return super.step_actor(slot_key, actor, want_xz, vertical_cmd, want_jump, dt)


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)


func _initialize() -> void:
	_run.call_deferred()


static func _box(parent: Node, lo: Vector3, hi: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = hi - lo
	cs.shape = sh
	b.add_child(cs)
	b.position = (lo + hi) * 0.5
	parent.add_child(b)


## A hero at the bottom of a basin `deep` under its rim (y 0), the water `under` below the rim: {out, y, high}
func _try(deep: float, under: float, wall := 0.0, old := false) -> Dictionary:
	_n += 1
	var at := Vector3(40.0 * _n, 0.0, 0.0)
	var pool := Node3D.new()
	pool.position = at
	root.add_child(pool)
	_box(pool, Vector3(-2.0, -deep - 1.0, -2.0), Vector3(2.0, -deep, 2.0))
	_box(pool, Vector3(2.0, -deep - 1.0, -2.0), Vector3(6.0, wall, 2.0))
	_box(pool, Vector3(-6.0, -deep - 1.0, -2.0), Vector3(-2.0, 0.0, 2.0))
	var query := func(p: Vector3) -> float: return -under if absf(p.x - at.x) < 2.0 else -INF
	var swim: SwimController = OldSwim.new(query) if old else SwimController.new(query)
	var mat := StandardMaterial3D.new()
	var hero := RigWorld.spawn_actor(root, at + Vector3(1.5, -deep + 0.02, 0.0), PI * 0.5, mat, mat, {}, &"blade", 700 + _n)
	hero.slot = 0
	hero.set_swim_controller(swim)
	hero.set_physics_process(false)
	for _i in 3:
		await physics_frame
	var high := -INF
	var out := false
	for _i in 360:
		hero.command(&"move", {"dir": Vector3(1.0, 0.0, 0.0)})
		hero.command(&"swim", {"vertical": 1.0})
		hero.tick(DT)
		high = maxf(high, hero.global_position.y)
		if _i % 6 == 0:
			await physics_frame
		if hero.global_position.y > wall - 0.05 and hero.global_position.x > at.x + 2.2:
			out = true
			break
	var y := hero.global_position.y
	root.remove_child(hero)
	hero.free()
	root.remove_child(pool)
	pool.free()
	return {out = out, y = y, high = high}


func _run() -> void:
	print("== test_db_pool_exit ==")
	var held: Array[String] = []
	for deep: float in DEEP:
		for under: float in UNDER:
			if deep - under < 0.85:
				continue                               # no swimming there: he wades, and jumps out
			var r: Dictionary = await _try(deep, under)
			if not bool(r.out):
				held.append("%.2f m deep, water %.2f under the rim (rose to %.2f)" % [deep, under, float(r.high)])
	_ok("PX1", held.is_empty(), "every pool can be left by W and Space %s" % "; ".join(held))
	var w: Dictionary = await _try(1.6, 0.15, 2.0)
	_ok("PX2", not bool(w.out) and float(w.high) < 0.9, "a wall two metres over the water is not climbed (he rose to %.2f)" % float(w.high))
	var wade: Dictionary = await _try(0.6, 0.15, 2.0)
	_ok("PX3", not bool(wade.out) and float(wade.high) < 0.3, "wading beside a wall, the same keys do not lift him (%.2f)" % float(wade.high))
	var was: Dictionary = await _try(1.33, 0.15, 0.0, true)
	_ok("PP1", not bool(was.out), "planted: as it was, the cove's pool holds him (he rose to %.2f under a rim at 0)" % float(was.high))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)
