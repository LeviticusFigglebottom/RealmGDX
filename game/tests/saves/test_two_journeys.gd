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
## And a journey that cannot be opened is not replaced by a new one (it was, without a word, and F5 then saved over it):
##   TJ6  (control) a save with a part from a newer build passes the title's look at it, so Continue offers it
##   TJ7  Continue comes back to the title, which says so; no world stands, and no node is left behind
##   TJ8  not one file in the saves folder has changed
##   TJ9  the other journey still opens after that, and the title's word is gone when he comes back
## godot --headless --path game --script res://tests/saves/test_two_journeys.gd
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


## The save at `path` with its dungeons' part marked as a newer build's: sound outside, unreadable inside.
func _from_newer_build(path: String) -> int:
	var env: Dictionary = SaveGame.read_envelope(FileAccess.get_file_as_bytes(path)).get("envelope", {})
	var marked := 0
	for c: Dictionary in env.get("chunks", []):
		if String(c.tag) != "DUNG":
			continue
		var b := c.payload as PackedByteArray
		var key := "\"schema_version\":".to_utf8_buffer()
		for i in b.size() - key.size():
			if b[i] == key[0] and b.slice(i, i + key.size()) == key:
				b[i + key.size()] = 57           # "9"
				marked += 1
		c["payload"] = b
	var built := SaveGame.build_envelope(env.get("header", {}), env.get("chunks", []))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(built.bytes)
	f.close()
	return marked if bool(built.ok) else 0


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


func _unreadable(good: Array) -> void:
	if good.size() != 2:
		_ok("TJ6", false, "two journeys are needed for this")
		return
	var bad := String(good[0].path)
	var marked := _from_newer_build(bad)
	var before := _saves()
	var la: RealmLauncher = FD.make_launcher(self, tmp, "two")
	for _i in 10:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var listed := (la.menu_node.discovered_saves as Array).filter(func(e: Dictionary) -> bool: return String(e.path) == bad and bool(e.ok))
	_ok("TJ6", marked > 0 and listed.size() == 1, "marked in %d places, and the title still offers it" % marked)
	var res := la.load_world_from_save(bad)
	for _i in 30:
		await process_frame
	var word := (la.menu_node.get("_continue_sub_lbl") as Label).text
	var left := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans
	_ok("TJ7", not bool(res.ok) and la.active_world == null and la.active_scene_id == RealmLauncher.SCENE_MENU and la.menu_node.visible
			and word.contains(UiPanelModel.shared_strings().tr_key(RealmLauncher.SAVE_NOT_OPENED)) and left <= 0, "back at the title, which says '%s'; %d nodes left behind" % [word.replace("\n", " / "), left])
	_ok("TJ8", _saves() == before, "no save was written, changed or lost")
	la.load_world_from_save(String(good[1].path))
	await _ready_valley(la)
	var opened := la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done
	la.return_to_menu()
	for _i in 10:
		await process_frame
	word = (la.menu_node.get("_continue_sub_lbl") as Label).text
	_ok("TJ9", opened and not word.contains(UiPanelModel.shared_strings().tr_key(RealmLauncher.SAVE_NOT_OPENED)), "the other journey opens (%s), and the title says '%s'" % [opened, word.replace("\n", " / ")])
	await _end(la)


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
	await _unreadable(good)
	print("SUMMARY test_two_journeys: %d passed, %d failed" % [_p, _f])
	quit(1 if _f > 0 else 0)
