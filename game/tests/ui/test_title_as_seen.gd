extends SceneTree
## The title as a player has it: the living village stands behind it, and a journey is begun over it by its own buttons. (No suite had it: the
## shared start leaves it out, and without a window the painted still is shown. On 30 December the game closed on Windows while it was built.)
##   TS1  the village stands behind the title
##   TS2  New Journey by its buttons over it; behind the journey it is let go
##   TS3  back at the title it stands again, and a second journey begins over it
##   TS4  planted: without it the first row is red
##   godot --headless --path game --script res://tests/ui/test_title_as_seen.gd

const QP := preload("res://tests/gauges/fun_qa_lib.gd")
const Backdrop := preload("res://scenes/menu/title_backdrop.gd")

var _n := 0
var _fails := 0
var p: Object


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(500)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _process(dt: float) -> bool:
	if p != null:
		p.sim_s += dt
	return false


func _village() -> Control:
	var l := root.find_child("TitleBackdrop", true, false)
	return l as Control


func _stands() -> bool:
	return _village() != null and _village().is_visible_in_tree() and bool(_village().get(&"live")) and _village().find_child("TitleBackdropCamera", true, false) != null


func _until(what: Callable, seconds: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not bool(what.call()) and Time.get_ticks_msec() - t0 < seconds * 1000.0:
		await process_frame
	return bool(what.call())


func _begin(tag: String) -> bool:
	p = QP.new(self, tag)
	return await p.boot_clicks("guided", 1)


func _go() -> void:
	QP.FD.living_title = true
	var bare := QP.FD.make_launcher(self, OS.get_user_data_dir().path_join("title_bare"), "bare")
	await _frames(4)
	_ok("TS4", not _stands(), "planted: started without a window as ever, no village stands there", _village().get(&"status") if _village() != null else "none")
	bare.queue_free()
	await _frames(4)
	Backdrop.live_without_window = true
	var seen := [false]
	process_frame.connect(func() -> void: seen[0] = seen[0] or _stands())
	var on := await _begin("title_seen")
	_ok("TS1", seen[0], "the village stood behind the title")
	_ok("TS2", on, "a journey is begun over it by the title's own buttons", p.boot_info)
	if not on:
		_end()
		return
	_ok("TS2", await _until(func() -> bool: return _village() == null or not bool(_village().get(&"live")), 20.0), "behind the journey it is let go", _village().get(&"status") if _village() != null else "gone")
	var la: RealmLauncher = p.j["launcher"]
	la.return_to_menu()
	_ok("TS3", await _until(_stands, 60.0), "back at the title it stands again", _village().get(&"status") if _village() != null else "none")
	await _frames(60)
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await _frames(4)
	var go := menu.find_child("WizardQuickBeginButton", true, false) as Button
	if go != null:
		go.pressed.emit()
	_ok("TS3", await _until(func() -> bool: return la.active_world is LivingValley and (la.active_world as LivingValley).session != null, 120.0), "and a second journey begins over it")
	await _frames(120)
	_end()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _end() -> void:
	print("TITLE AS SEEN: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
