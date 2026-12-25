extends SceneTree
## Cloud Z: the cost of a frame's logic in Belorgard after New Journey (not a pass/fail test: a measurement to run
## on two trees and compare). It uses only what trial-stage3 already had (the Flagon door test's wizard), so the
## same file measures the base and the merged tree. Headless: process and physics time are logic only, no render.
##
##   godot --headless --path game --script res://tests/z/z_frame_cost.gd
## Prints "Z FRAME COST: process <mean> ms (p95 <p95>), physics <mean> ms over <n> frames".

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const WARM := 300
const N := 900
const SQUARE := Vector3(-6.0, 0.0, -16.0)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("z_frame_cost")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, "z_frame_cost")
	for _i in 3:
		await process_frame
	var j: Dictionary = FD.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null:
		print("Z FRAME COST: no valley (%s)" % String(j.get("error", "")))
		quit(2)
		return
	var p := Vector3(SQUARE.x, float(v.world.landscape.ground_y_at(SQUARE.x, SQUARE.z)) + 0.1, SQUARE.z)
	v.world.teleport_player(v.player_actor, p)
	for _i in WARM:
		await process_frame
	var proc: Array[float] = []
	var phys := 0.0
	for _i in N:
		await process_frame
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var sorted := proc.duplicate()
	sorted.sort()
	var tot := 0.0
	for x in proc:
		tot += x
	print("Z FRAME COST: process %.3f ms (p95 %.3f), physics %.3f ms over %d frames" % [tot / N, sorted[int(N * 0.95)], phys / N, N])
	launcher.queue_free()
	for _i in 3:
		await process_frame
	quit(0)
