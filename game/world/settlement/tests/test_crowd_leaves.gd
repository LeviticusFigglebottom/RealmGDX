extends SceneTree
## Whoever rides away from a town while a worker is still busy with it does not wait for the worker (SettlementCrowd.at_work): the town goes to
## sleep in the first frame after the worker is done, and it is the same town for whoever comes back.
##   CR1  a worker needs half a second (the streets, the day, the doorways, each in turn): the tick after he left does not wait, the town is awake still
##   CR2  the worker is done: the next tick sends it to sleep, nothing of it is left
##   CR3  he turns round while the worker is busy, and he comes back after it slept: the same people at the same places as if he had never left
## -- --planted: as it was, the tick waits (CR1 is red).
##   godot --headless --path game --script res://world/settlement/tests/test_crowd_leaves.gd

const Cost := preload("res://world/region/tools/wide_cost.gd")
const WORK_MS := 500

var failed := 0


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	failed += 0 if c else 1
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _busy() -> int:
	return WorkerThreadPool.add_task(func() -> void: OS.delay_msec(WORK_MS))


func _who(sc: SettlementCrowd) -> String:
	return var_to_str(sc.roster_at(600.0))


func _run() -> void:
	var dz: RegionDesign = Cost.lay("old_empire", 1, 1)["design"]
	var rg := FakeRegion.new()
	rg.design = dz
	var w := FakeWorld.new()
	w.region = rg
	root.add_child(w)
	var sc := SettlementCrowd.new()
	root.add_child(sc)
	sc.setup(w, ValleyClock.new(), dz, {"visuals": false, "world_seed": 1})
	sc.waits_nobody = not OS.get_cmdline_user_args().has("--planted")
	var tw: SettlementCrowd.Town = sc.towns[0]
	var c: Vector2 = tw.rec["pos"]
	var here: Array = [Vector3(c.x, 0.0, c.y)]
	var away: Array = [Vector3(c.x, 0.0, c.y) + Vector3(90000.0, 0.0, 0.0)]
	sc.tick(0.016, here)
	var folk := _who(sc)
	var there := tw.agents.size()
	_ok(tw.live and there > 0, "(he is there: %d people in it)" % there)
	var waited := PackedStringArray()
	var asleep := PackedStringArray()
	for what: String in ["wake_task", "lay_task", "door_task"]:
		if not tw.live:
			sc.tick(0.016, here)
		tw.set(what, _busy())
		var t0 := Time.get_ticks_msec()
		sc.tick(0.016, away)
		var ms := Time.get_ticks_msec() - t0
		if ms > WORK_MS / 2 or not tw.live:
			waited.append("%s: %d ms, awake %s" % [what, ms, tw.live])
		if what == "door_task" and tw.live:
			sc.tick(0.016, here)                 # he turns round
			_ok(_who(sc) == folk, "CR3 he turned round while the worker was busy: the same %d people" % there)
		OS.delay_msec(WORK_MS + 200)
		sc.tick(0.016, away)
		sc.tick(0.016, away)
		if tw.live or not tw.agents.is_empty() or int(tw.get(what)) >= 0:
			asleep.append(what)
	_ok(waited.is_empty(), "CR1 nobody waits for a worker of a town he leaves %s" % [waited])
	_ok(asleep.is_empty(), "CR2 the worker done, the town sleeps %s" % [asleep])
	sc.tick(0.016, here)
	_ok(_who(sc) == folk, "CR3 he came back: the same people")
	sc.teardown()
	print("CROWD LEAVES: %s" % ("PASS" if failed == 0 else "FAIL"))
	quit(0 if failed == 0 else 1)
