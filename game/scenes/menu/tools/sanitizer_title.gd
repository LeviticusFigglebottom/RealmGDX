extends SceneTree
## Builds the title's live backdrop as a window does, for tools/ci/sanitizer_run.sh. Headless the menu shows its painted still, so no
## run without a window ever meshed that settlement: on 30 December every task of its group wrote one volume's cover, and the game
## closed on Windows (0xC0000374).
##   --script res://scenes/menu/tools/sanitizer_title.gd -- [times=3] [plant=1]
## plant=1: after it, tasks of one group mark ONE volume, the fault itself; the thread sanitizer must then report.

const Backdrop := preload("res://scenes/menu/title_backdrop.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var times := 3
	var plant := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("times="):
			times = maxi(int(a.trim_prefix("times=")), 1)
		plant = plant or a == "plant=1"
	var built := 0
	for k in times:
		var b: Control = Backdrop.new()
		root.add_child(b)
		await process_frame
		if bool(b.call(&"build_live")):
			built += 1
		else:
			print("sanitizer_title: %s" % String(b.get("status")))
		b.call(&"teardown")
		b.queue_free()
		await process_frame
		await process_frame
	if plant:
		_plant()
	print("SANITIZER_TITLE %s built=%d/%d" % ["PASS" if built == times else "FAIL", built, times])
	quit(0 if built == times else 1)


func _plant() -> void:
	var v := VoxelVolume.new()
	v.create(Vector3i(256, 64, 256))
	v.fill_box(Vector3i.ZERO, Vector3i(255, 20, 255), 1)
	var g := WorkerThreadPool.add_group_task(func(_i: int) -> void: v.call(&"mark_cover"), 16, -1, true, "planted: one volume, many writers")
	WorkerThreadPool.wait_for_group_task_completion(g)
