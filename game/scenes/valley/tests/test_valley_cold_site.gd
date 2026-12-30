extends SceneTree
## A cottage's matter that nobody needs any more makes room for the next one's, and no frame waits for the worker that is stepping it.
##   CS1  while a step is in flight the site is told to go, there is room, and the worker is not waited for
##   CS2  it is gone when the step is in
##   CS3  a site that somebody has set sparks on since stays
##   CS4  with no step in flight it goes at once
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_cold_site.gd

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")

var fails := 0
var opened := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


## A step in flight that ends when the gate is opened, or after three seconds were somebody to wait for it.
func _slow_step(c: ValleySpellCaster) -> Array:
	opened = false
	var gate := Semaphore.new()
	c._job = {"sites": c.sites.duplicate(), "results": {}, "ms": 0.0, "sim": 0.0,
		"task": WorkerThreadPool.add_task(func() -> void: gate.wait(), false, "a slow step")}
	var help := Thread.new()
	help.start(func() -> void:
		OS.delay_msec(3000)
		opened = true
		gate.post())
	return [help, int(c._job["task"])]


func _end(c: ValleySpellCaster, slow: Array) -> void:
	(slow[0] as Thread).wait_to_finish()
	while not WorkerThreadPool.is_task_completed(int(slow[1])):
		await process_frame
	c.tick(0.001)
	c.join_step()


func _run() -> void:
	var c := ValleySpellCaster.new().setup({"async_step": true})
	root.add_child(c)
	c.set_process(false)
	for k in 2:
		var at: Dictionary = Rig.SITE.duplicate()
		at["pos"] = Vector2(-27.0 + 60.0 * k, 11.5)
		var s := c.add_site({"id": "cottage_%d" % k, "kind": at["type"], "seed": at["seed"], "xf": c.site_xf(at)})
		s.lit_tick = s.region.tick - 1000
	var first := c.sites[0]
	var full := not c._has_room()
	var slow := _slow_step(c)
	var may := c._drop_cold_site()
	_ok("CS1", full and may and not opened and c.sites.has(first) and c._has_room(), "it is told to go and nobody waits for its step (room before %s, now %s)" % [not full, c._has_room()])
	await _end(c, slow)
	_ok("CS2", not c.sites.has(first) and c.sites.size() == 1 and c._leaving == null, "it is gone when the step is in: %d left" % c.sites.size())
	var last := c.sites[0]
	slow = _slow_step(c)
	c._drop_cold_site()
	c.fire_wind.heat[last.site_id] = {}
	await _end(c, slow)
	_ok("CS3", c.sites.has(last) and c._leaving == null, "sparks have come upon it: it stays")
	c.fire_wind.heat.erase(last.site_id)
	c.join_step()
	_ok("CS4", c._drop_cold_site() and c.sites.is_empty(), "with no step in flight it goes at once")
	c.queue_free()
	await process_frame
	print("COLD SITE: %d failed" % fails)
	quit(mini(fails, 1))
