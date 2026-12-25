extends SceneTree
## Whoever closes the game straight out of the valley leaves nobody at work: a task that nobody waited for runs on while the engine
## takes itself apart. The valley as a journey opens it is closed, each time in a program of its own, some seconds after it stands.
##   CV1  closed 1, 3 and 8 s after it stands: the program ends with 0, and the engine finds no task and no group left in its pool
##   CV2  each time a sheet of the map was still being read (one is begun in the last frame if none is), or the row says nothing
##   CV3  the planted fault, the sheets left at work: the engine does find a group left
## The planted fault for the whole test (`-- --planted`): CV1 must fail.
##   godot --headless --path game --script res://world/region/tests/test_closed_in_the_valley.gd [-- --planted]   (exit = failures)

const ChartGround := preload("res://ui/map/chart_ground.gd")
const MOMENTS: Array[float] = [1.0, 3.0, 8.0]

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	_fails += int(not ok)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var planted := "--planted" in args
	for a: String in args:
		if a.begins_with("after="):
			ChartGround.planted_left = planted
			await _closed(a.trim_prefix("after=").to_float())
			return
	for s: float in MOMENTS:
		_told(s, planted, false)
	if not planted:
		_told(1.0, true, true)
	print("CLOSED IN THE VALLEY: %s" % ("PASS" if _fails == 0 else "FAIL (%d)" % _fails))
	quit(_fails)


func _told(s: float, planted: bool, wanted: bool) -> void:
	var out: Array = []
	var all: Array[String] = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://world/region/tests/test_closed_in_the_valley.gd", "--", "after=%.1f" % s]
	if planted:
		all.append("--planted")
	var rc := OS.execute(OS.get_executable_path(), all, out, true)
	var said := ""
	var pool: Array[String] = []
	for line: String in String(out[0]).split("\n"):
		if line.begins_with("CLOSED "):
			said = line.strip_edges()
		if line.contains("PagedAllocator") and line.contains("WorkerThreadPool") or line.contains("N16WorkerThreadPool"):
			pool.append(line.strip_edges())
	if wanted:
		_check(not pool.is_empty(), "CV3 planted, the sheets left at work: the engine finds %s (%s)" % [pool, said])
		return
	_check(rc == 0 and pool.is_empty(), "CV1 closed %.0f s after the valley stands: ends with %d, left in the pool %s" % [s, rc, pool])
	_check(said != "" and not said.contains(" 0 sheets"), "CV2 %s" % said)


## The valley, as a journey opens it, left by the window's cross.
func _closed(after: float) -> void:
	OS.set_environment("REALM_REGION", "1")
	var v: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var dir := OS.get_user_data_dir().path_join("closed_in_the_valley")
	v.autosave_root = dir
	v.prefs_dir = dir
	v.enable_autosave = false
	v.apply_session_config({"seed": 1})
	root.add_child(v)
	while not bool(v.get(&"_ready_done")):
		await process_frame
	await create_timer(after).timeout
	var home: Object = ChartGround.of(v.world, "valley")
	var whole: Object = ChartGround.of(v.world, "country")
	var at_work := int(not home.get(&"ready")) + int(whole != null and not whole.get(&"ready"))
	if at_work == 0:
		ChartGround.finer(v.world, Rect2(-100, -100, 200, 200))
		at_work = (v.world.landscape.get_meta(ChartGround.LANDS, []) as Array).filter(func(g: Object) -> bool: return not g.get(&"ready")).size()
	print("CLOSED after %.1f s: %d sheets of the map at work" % [after, at_work])
	quit(0)
