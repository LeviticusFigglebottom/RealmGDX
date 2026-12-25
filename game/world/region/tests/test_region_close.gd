extends SceneTree
## The world closed while its towns still grow: back to the menu (the world freed) ten times, and the game quit with the world standing
## five times. RegionPager once waited for a worker that waited for the renderer, which answers only on the main thread: the game stood
## still for ever, with no error. So a watch beside the main thread gives a close SLOW_S and then ends the run as failed.
## godot --headless --path game --script res://world/region/tests/test_region_close.gd [-- quit=<n>]

const SLOW_S := 60.0
const CLOSES := 10
const QUITS := 5

var _beat := 0
var _closing := false
var _watch := Thread.new()
var _over := false


func _initialize() -> void:
	_run.call_deferred()


func _watching() -> void:
	while not _over:
		OS.delay_msec(500)
		if _closing and Time.get_ticks_msec() - _beat > int(SLOW_S * 1000.0):
			print("FAIL the world did not close in %.0f s: the main thread stands still" % SLOW_S)
			OS.kill(OS.get_process_id())


## A world with the country on, run until towns are being grown on the pool and `more` frames past that.
func _world(more: int) -> ValleyWorld:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var rg := vw.region
	var town := Vector2(-480.0, -300.0)
	for rec: Dictionary in rg.design.settlement_recs:
		town = rec["pos"]
	rg.focus_fn = func() -> Array[Vector3]: return [Vector3(town.x, 10.0, town.y)] as Array[Vector3]
	var t := Time.get_ticks_msec()
	while rg._grow.is_empty() and Time.get_ticks_msec() - t < 60000:
		await process_frame
	if rg._grow.is_empty():
		print("FAIL no town began to grow in 60 s: nothing was tested")
	for i in more:
		await process_frame
	return vw


func _run() -> void:
	_watch.start(_watching)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("quit="):
			await _world(int(a.get_slice("=", 1)) * 12)
			_beat = Time.get_ticks_msec()
			_over = true
			_watch.wait_to_finish()
			print("QUIT with the world standing")
			quit()
			return
	var fails := 0
	var busy := 0
	var worst := 0
	for i in CLOSES:
		var vw := await _world(i * 7)
		busy += vw.region._grow.size()
		_beat = Time.get_ticks_msec()
		_closing = true
		vw.free()
		_closing = false
		worst = maxi(worst, Time.get_ticks_msec() - _beat)
		await process_frame
	print("ok   closed %d worlds over growing towns (%d parts in growth as they closed), the slowest in %d ms" % [CLOSES, busy, worst])
	if busy == 0:
		fails += 1
		print("FAIL no part was in growth at any close: nothing was tested")
	for i in QUITS:
		var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://world/region/tests/test_region_close.gd", "--", "quit=%d" % i])
		var t := Time.get_ticks_msec()
		while OS.is_process_running(pid) and Time.get_ticks_msec() - t < 200000:
			OS.delay_msec(200)
		var hung := OS.is_process_running(pid)
		if hung:
			OS.kill(pid)
		var code := -1 if hung else OS.get_process_exit_code(pid)
		if code != 0:
			fails += 1
		print("%s quit %d with towns in growth: %s" % ["ok  " if code == 0 else "FAIL", i + 1, "stood still" if hung else "exit code %d" % code])
	_over = true
	_watch.wait_to_finish()
	print("REGION CLOSE: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails > 0 else 0)
