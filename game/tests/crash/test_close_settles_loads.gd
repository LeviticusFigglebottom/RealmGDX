extends SceneTree
## Closing a world right after its start leaves nothing loading behind it (ROOMS, 1 January: in a window the program died 8 times of 8 when it
## was closed at "ready", headless never: only a start in a window asks for the inn's scene on the loader's threads and for its voxels on a
## worker). Headless starts ask for neither, so both are asked for here as launcher.gd _start_and_prewarm does.
##   CL1  the launcher goes: the inn's scene is no longer loading, and no worker makes its voxels
##   CL2  PLANTED: as it was, both run on
## It does not show that this was the death: that takes the window of a PC, close_at_ready.gd.
##   godot --headless --path game --script res://tests/crash/test_close_settles_loads.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const DungeonT := preload("res://scenes/dungeon/dungeon.gd")

var _fails := 0
var _slow: Array = [false]


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## {scene: the loader still has it, voxels: the worker is still known} after the launcher went.
func _closed(tag: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("close_settles")
	var la: RealmLauncher = FD.make_launcher(self, tmp, tag)
	for _i in 3:
		await process_frame
	ResourceLoader.load_threaded_request(RealmLauncher.PATH_INN, "PackedScene", true)
	la._inn_scene_requested = true
	_slow[0] = false
	var task := WorkerThreadPool.add_task(func() -> void:          # (the real voxels take a minute here: a worker that is busy for two seconds)
		OS.delay_msec(2000)
		_slow[0] = true)
	DungeonT._gen_pre = {"key": "test", "task": task, "out": [null]}
	la.queue_free()
	for _i in 2:
		await process_frame
	return {"scene": ResourceLoader.load_threaded_get_status(RealmLauncher.PATH_INN) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "voxels": not DungeonT._gen_pre.is_empty(), "worker_done": _slow[0]}


func _go() -> void:
	RealmLauncher.planted_leaves_loads = true
	var was := await _closed("was")
	_ok("CL2", was.scene and was.voxels and not was.worker_done, "PLANTED: as it was, both run on when the launcher is gone", was)
	ResourceLoader.load_threaded_get(RealmLauncher.PATH_INN)
	DungeonT.settle_prefetch()
	RealmLauncher.planted_leaves_loads = false
	var now := await _closed("now")
	_ok("CL1", not now.scene and not now.voxels and now.worker_done, "the launcher goes, and nothing loads behind it", now)
	print("CLOSE SETTLES LOADS: %d failed" % _fails)
	quit(1 if _fails > 0 else 0)
