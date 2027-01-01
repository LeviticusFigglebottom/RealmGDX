extends SceneTree
## Cloud DB: water that rises in a mounted room (LordTide, docs/cloud/db/LORDS_THREE.md): the trial before the queen is built on it.
##   TI1 he stands on the floor; it rises to his knee: he stands and wades; over his chest: he is lifted and swims; it falls: he stands again
##   TI2 a quay of one metre is dry when the water is at his knee, and he gets onto it out of deep water by W and Space
##   TI3 outside its box, and in the level's own pools, everything is as it was
##   TI4 what it costs: a step of it, and a question, under a hundredth of a frame
## Planted: TP1 with the water said to be where it was before it rose, he stays on the floor and does not swim
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_tide.gd

const DT := 1.0 / 60.0
const Pool := preload("res://world/dungeons/db/tests/test_db_pool_exit.gd")

var _pass := 0
var _fail := 0


func _ok(cond: bool, what: String, more := "") -> void:
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, " -- " + more if more != "" else ""])
	_pass += int(cond)
	_fail += int(not cond)


func _initialize() -> void:
	_run.call_deferred()


class Pools:
	extends RefCounted
	func query_world_y(p: Vector3) -> float:
		return -0.4 if p.x > 20.0 else -INF


func _hero(tide: LordTide, stale: bool) -> RigActor:
	var mat := StandardMaterial3D.new()
	var hero := RigWorld.spawn_actor(root, Vector3(0, 0.02, 0), PI * 0.5, mat, mat, {}, &"blade", 811 + int(stale))
	hero.slot = 0
	hero.set_swim_controller(SwimController.new((func(_p: Vector3) -> float: return -INF) if stale else tide.query_world_y))
	hero.leap_out = true
	hero.set_physics_process(false)
	return hero


func _go(hero: RigActor, tide: LordTide, secs: float, dir := Vector3.ZERO, up := 0.0) -> float:
	var worst := 0
	for i in int(secs / DT):
		if dir != Vector3.ZERO:
			hero.command(&"move", {"dir": dir})
		if up != 0.0:
			hero.command(&"swim", {"vertical": up})
		var t0 := Time.get_ticks_usec()
		tide.tick(DT)
		worst = maxi(worst, Time.get_ticks_usec() - t0)
		hero.tick(DT)
		if i % 6 == 0:
			await physics_frame
	return worst / 1000.0


func _run() -> void:
	var hall := Node3D.new()
	root.add_child(hall)
	Pool._box(hall, Vector3(-10, -1, -10), Vector3(10, 0, 10))
	Pool._box(hall, Vector3(3, 0, -10), Vector3(6, 1.0, 10))
	var tide := LordTide.make(Pools.new(), Vector3(-160, 0, -160), Vector3(160, 96, 160), Vector3.ZERO)
	tide.draw(hall, null)
	var hero := _hero(tide, false)
	for _i in 3:
		await physics_frame
	await _go(hero, tide, 0.5)
	var dry := hero.global_position.y
	tide.mps = 1.0
	tide.to = 0.45
	await _go(hero, tide, 2.0)
	var knee := hero.global_position.y
	tide.to = 1.9
	await _go(hero, tide, 4.0, Vector3.ZERO, 1.0)
	var deep := hero.global_position.y
	var sheet_y := tide.sheet.position.y
	tide.to = 0.0
	await _go(hero, tide, 4.0)
	var again := hero.global_position.y
	_ok(absf(dry) < 0.1 and absf(knee) < 0.1 and deep > 0.35 and absf(sheet_y - 1.9) < 0.01 and absf(again) < 0.1, "TI1 he stands, wades, is lifted, stands again", "feet at %.2f, %.2f, %.2f, %.2f m" % [dry, knee, deep, again])
	tide.y = 0.45
	tide.to = 0.45
	var dry_quay := tide.query_world_y(Vector3(4.5, 1.0, 0)) < 1.0
	tide.y = 0.9
	tide.to = 0.9
	hero.global_position = Vector3(1.5, 0.1, 0)
	var on := false
	tide.to = 1.6
	await _go(hero, tide, 1.0, Vector3.ZERO, 1.0)
	for _i in 8:
		await _go(hero, tide, 0.75, Vector3(1, 0, 0), 1.0)
		on = on or hero.global_position.x > 3.4 and hero.global_position.y > 0.9
	_ok(dry_quay and on, "TI2 the quay is dry at first, and out of deep water he gets onto it", "at (%.1f, %.1f)" % [hero.global_position.x, hero.global_position.y])
	_ok(tide.query_world_y(Vector3(12, 0, 0)) == -INF and tide.query_world_y(Vector3(25, -1, 0)) == -0.4 and tide.query_world_y(Vector3(0, 20, 0)) == -INF, "TI3 outside it all is as it was")
	var worst := await _go(hero, tide, 1.0)
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		tide.query_world_y(Vector3(0, 0.5, i * 0.001))
	var ask := (Time.get_ticks_usec() - t0) / 1000.0
	_ok(worst < 0.16 and ask < 10.0, "TI4 a step %.3f ms at the worst, a question %.4f ms" % [worst, ask / 1000.0])
	root.remove_child(hero)
	hero.free()
	tide.y = 0.0
	tide.to = 1.9
	hero = _hero(tide, true)
	await _go(hero, tide, 4.0, Vector3.ZERO, 1.0)
	_ok(absf(hero.global_position.y) < 0.6, "TP1 planted: told of no water he stays on the floor", "%.2f" % hero.global_position.y)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)
