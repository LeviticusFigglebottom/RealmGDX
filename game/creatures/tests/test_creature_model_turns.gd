extends SceneTree
## A creature's model is shared, and whoever asks first fills its mesh and coats: the country's worker (RegionFaunaView), a lair's worker
## (WildMonsters, DungeonBestiary.warm) or the frame (CreatureCrowd.make, CreatureRig).
##   CM1  while one has it nobody else fills it; planted without the turns: a second one does
##   CM3  a frame that wants the mesh a worker is at does not wait: its beasts are drawn from the frame it is there (planted: asked plainly it waits)
##   CM4  while a worker loads or builds one model the frame reads any beast's data and gets any model that is made (planted: under the tables' own
##        lock, as it was, it stands still)
##   CM2  eight that ask at once all get the one mesh, with its coats in it
## godot --headless --path game --script res://creatures/tests/test_creature_model_turns.gd

const ASKS: Array[StringName] = [&"crowd_mesh", &"skin_mesh", &"texture"]
const HOLDS := {&"crowd_mesh": &"_crowd", &"skin_mesh": &"_skin", &"texture": &"_tex"}

var _bad := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_bad += int(not c)


func _fresh() -> CreatureModel:
	CreatureLibrary.clear_cache()
	return CreatureLibrary.get_model("wolf")


## Whether a worker that asks for `what` while the frame has the model fills it all the same.
func _pushes_in(what: StringName) -> bool:
	var m := _fresh()
	m._turn.lock()
	var id := WorkerThreadPool.add_task(func() -> void: m.call(what))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500 and not WorkerThreadPool.is_task_completed(id):
		OS.delay_msec(5)
	var filled := WorkerThreadPool.is_task_completed(id)
	m._turn.unlock()
	WorkerThreadPool.wait_for_task_completion(id)
	return filled


## A worker takes the model for `ms`; true when it has it.
func _held(m: CreatureModel, ms: int) -> int:
	var has := Semaphore.new()
	var id := WorkerThreadPool.add_task(func() -> void:
		m._turn.lock()
		has.post()
		OS.delay_msec(ms)
		m._turn.unlock())
	has.wait()
	return id


func _no_waiting() -> void:
	var m := _fresh()
	var id := _held(m, 1200)
	var t0 := Time.get_ticks_msec()
	var c := CreatureCrowd.make("Pack", "wolf", [], 2)
	c.begin()
	c.add(Transform3D.IDENTITY, CreatureCrowd.Play.new())
	c.finish()
	var took := Time.get_ticks_msec() - t0
	_ok("CM3", took < 600 and c.multimesh.mesh == null, "the frame goes on without it (%d ms)" % took)
	WorkerThreadPool.wait_for_task_completion(id)
	c.finish()
	_ok("CM3", c.multimesh.mesh != null and is_same(c.multimesh.mesh, m.crowd_mesh()), "and has it as soon as it is there")
	c.free()
	m = _fresh()
	id = _held(m, 1200)
	t0 = Time.get_ticks_msec()
	m.crowd_mesh()
	_ok("CM3", Time.get_ticks_msec() - t0 > 900, "planted: asked plainly it stands still for %d ms" % (Time.get_ticks_msec() - t0))
	WorkerThreadPool.wait_for_task_completion(id)


func _reads_on() -> void:
	_fresh()
	for planted: bool in [false, true]:
		var by: Mutex = CreatureLibrary._lock if planted else CreatureLibrary._making
		var has := Semaphore.new()
		var id := WorkerThreadPool.add_task(func() -> void:
			by.lock()
			has.post()
			OS.delay_msec(1200)
			by.unlock())
		has.wait()
		var t0 := Time.get_ticks_msec()
		var got := not CreatureLibrary.spec_of("deer").is_empty() and is_instance_valid(CreatureLibrary.get_model("wolf"))
		var took := Time.get_ticks_msec() - t0
		_ok("CM4", got and (took > 900 if planted else took < 600), "%s (%d ms)" % ["planted: under the tables' lock the frame stands still" if planted else "a frame reads on while one is made", took])
		WorkerThreadPool.wait_for_task_completion(id)


func _initialize() -> void:
	for what in ASKS:
		CreatureModel.takes_turns = true
		_ok("CM1", not _pushes_in(what), "%s: a second one waits while the first has it" % what)
		CreatureModel.takes_turns = false
		_ok("CM1", _pushes_in(what), "%s: planted, without the turns it fills it beside him" % what)
	CreatureModel.takes_turns = true
	for what in ASKS:
		var m := _fresh()
		var got: Array = []
		got.resize(8)
		var g := WorkerThreadPool.add_group_task(func(i: int) -> void: got[i] = m.call(what), 8, 8, true)
		var mine: Variant = m.call(what)
		WorkerThreadPool.wait_for_group_task_completion(g)
		_ok("CM2", mine != null and got.all(func(x: Variant) -> bool: return is_same(x, mine)) and is_same(m.get(HOLDS[what]), mine), "%s: eight workers and the frame get the same one" % what)
	var w := _fresh()
	w.crowd_mesh()
	var coats: Texture2DArray = (w.crowd_mesh().surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"coats")
	_ok("CM2", is_same(coats, w.texture()) and coats.get_layers() == w.coats.size(), "its coats are in it (%d)" % coats.get_layers())
	_no_waiting()
	_reads_on()
	print("SUMMARY: %d FAIL" % _bad)
	quit(1 if _bad > 0 else 0)
