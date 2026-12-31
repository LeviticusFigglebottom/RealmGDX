extends SceneTree
## Two New Journeys on the same seed are two journeys: the second one's saves must not write over the first one's.
## (QA, 2026-12-23: the journey's folder was named by its seed alone, and New Journey offers seed 1 to everybody.)
## Title, New Journey, Begin Journey and F5 as a player does them, twice in one saves folder; the second saves twice, so
## that the first is not even left as the .bak.
##   TJ1  the first journey's quick save is written and holds where he stood
##   TJ2  (control) a second F5 in the same journey writes over that journey's own save and makes no other one
##   TJ3  after the second journey's two saves, the first journey's file is still there, byte for byte
##   TJ4  the title's Load page has both journeys, each once
##   TJ5  the first one, loaded, stands where it was saved, and the second where that one was
## godot --headless --path game --script res://tests/qa/pt2/test_two_journeys.gd
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const FIRST := Vector3(12.0, 0.0, 30.0)
const SECOND := Vector3(-6.0, 0.0, 30.0)

var _p := 0
var _f := 0
var tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _f5() -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_F5
		ev.physical_keycode = KEY_F5
		ev.pressed = pressed
		Input.parse_input_event(ev)
		for _i in 3:
			await process_frame
	await create_timer(1.0).timeout


func _saves() -> Dictionary:             # path -> sum, the .bak files too
	var out := {}
	var todo := [tmp.path_join("two_saves")]
	while not todo.is_empty():
		var d := String(todo.pop_back())
		for s: String in DirAccess.get_directories_at(d):
			todo.append(d.path_join(s))
		for f: String in DirAccess.get_files_at(d):
			out[d.path_join(f)] = FileAccess.get_sha256(d.path_join(f))
	return out


func _begin(at: Vector3, saves: int) -> RealmLauncher:
	var la: RealmLauncher = FD.make_launcher(self, tmp, "two")
	for _i in 6:
		await process_frame
	(la.menu_node.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 4:
		await process_frame
	(la.menu_node.find_child("SeedSpin", true, false) as SpinBox).value = 1
	await process_frame
	(la.menu_node.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	await _ready_valley(la)
	var v := la.active_world as LivingValley
	v.world.teleport_player(v.player_actor, Vector3(at.x, float(v.world.landscape.ground_y_at(at.x, at.z)) + 0.1, at.z))
	await create_timer(0.6).timeout
	for _i in saves:
		await _f5()
	return la


func _ready_valley(la: RealmLauncher) -> void:
	for _i in 3000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	for _i in 20:
		await physics_frame


func _end(la: RealmLauncher) -> void:
	la.queue_free()
	for _i in 6:
		await process_frame


func _where(path: String) -> Vector3:      # the save, taken up by the title's own Load
	var la: RealmLauncher = FD.make_launcher(self, tmp, "two")
	for _i in 6:
		await process_frame
	la.menu_node.load_world.emit(path, {})
	await _ready_valley(la)
	var v := la.active_world as LivingValley
	var at := v.player_actor.global_position if v != null else Vector3.INF
	await _end(la)
	return at


func _run() -> void:
	tmp = OS.get_user_data_dir().path_join("two_journeys_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(tmp)
	var a := await _begin(FIRST, 1)
	var after_a := _saves()
	_ok("TJ1", after_a.size() == 1, "one save after the first journey's F5: %s" % str(after_a.keys().map(func(x: String) -> String: return x.trim_prefix(tmp))))
	await _f5()
	var twice := _saves()
	var fresh := twice.keys().filter(func(x: String) -> bool: return not after_a.has(x) and not x.ends_with(".bak"))
	_ok("TJ2", fresh.is_empty(), "his second F5 makes no other save (%s)" % str(fresh))
	var first_path := String(after_a.keys()[0]) if not after_a.is_empty() else ""
	var first_sum := String(twice.get(first_path, "none"))
	await _end(a)
	var b := await _begin(SECOND, 2)
	var both := _saves()
	_ok("TJ3", both.values().has(first_sum), "after the second journey's two saves the first one's is there: %s" % str(both.keys().map(func(x: String) -> String: return x.trim_prefix(tmp))))
	await _end(b)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "two")
	for _i in 10:
		await process_frame
	(la.menu_node.find_child("LoadGameButton", true, false) as Button).pressed.emit()
	for _i in 30:
		await process_frame
	var good: Array = (la.menu_node.discovered_saves as Array).filter(func(e: Dictionary) -> bool: return bool(e.ok) and not bool(e.recovered))
	_ok("TJ4", good.size() == 2, "the Load page has %d journeys" % good.size())
	await _end(la)
	var near := 0
	for e: Dictionary in good:
		var at := await _where(String(e.path))
		print("    loaded %s: at %s" % [String(e.path).trim_prefix(tmp), str(at.snappedf(0.1))])
		near += int(Vector2(at.x - FIRST.x, at.z - FIRST.z).length() < 1.5) + 10 * int(Vector2(at.x - SECOND.x, at.z - SECOND.z).length() < 1.5)
	_ok("TJ5", near == 11, "each loads at its own place")
	print("SUMMARY test_two_journeys: %d passed, %d failed" % [_p, _f])
	quit(1 if _f > 0 else 0)
