extends SceneTree
## Esc takes the topmost open thing in the hamlet and in the inn too, which have pause menus of their own (the PC lead,
## INBOX_T 22 December 16:35 ET; the valley and the Vault are in test_esc_takes_the_top). Real Esc key events. Each open
## thing shuts within 2 presses (a talk first says farewell) and the pause menu never shows meanwhile; then, with nothing
## open, Esc opens the menu and Esc shuts it.
##   EH1  the hamlet, as travelled to      EH2  the inn, as travelled to
##   EH3  PLANTED FAULT: a hamlet menu that asks nobody comes up over an open thing
##   EH4  the hamlet again with its menu moved to the end of the tree. EH1 and EH2 also pass without the menu's question
##        (22 December: the order of the nodes happened to be right in both scenes); EH4 does not.
##   godot --headless --path game --script res://tests/ui/test_esc_hamlet_inn.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const KEYS := {"I": KEY_I, "J": KEY_J, "K": KEY_K, "L": KEY_L, "M": KEY_M}


## The hamlet's menu as it was.
class DeafMenu extends "res://scenes/hamlet/hamlet_pause_menu.gd":
	func _back_is_taken() -> bool:
		return false


var _passed := 0
var _failed := 0
var la: RealmLauncher
var menu: CanvasLayer               # the pause menu of the place
var is_open := Callable()           # () -> bool: something other than the menu is open


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail := "") -> bool:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gid, what, "" if detail == "" else " -- " + detail])
	return cond


func _frames(n := 6) -> void:
	for _i in n:
		await process_frame


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(6)


## Esc until it is shut: "" when right, else what went wrong.
func _shut() -> String:
	for i in 2:
		await _key(KEY_ESCAPE)
		if menu.visible:
			await _key(KEY_ESCAPE)
			return "Esc %d opened the pause menu over it" % (i + 1)
		if not bool(is_open.call()):
			return ""
	return "still open after 2 Esc"


func _walk(gid: String, opens: Dictionary, clear: Callable) -> void:
	_ok(gid, not bool(is_open.call()), "nothing is open to begin with")
	for what: String in opens:
		if opens[what] is int:
			await _key(opens[what])
		else:
			(opens[what] as Callable).call()
		await _frames()
		if not _ok(gid, bool(is_open.call()), "%s opens" % what):
			continue
		var w := await _shut()
		_ok(gid, w == "", what, w)
		if w != "":
			clear.call()
			await _frames()
	await _key(KEY_ESCAPE)
	var up := menu.visible
	await _key(KEY_ESCAPE)
	_ok(gid, up and not menu.visible, "with nothing open Esc opens the pause menu, and Esc shuts it", "opened %s, shut %s" % [str(up), str(not menu.visible)])


func _keys_into(opens: Dictionary) -> Dictionary:
	for k: String in KEYS:
		opens["the page of key %s" % k] = KEYS[k]
	opens["the waypost's journal"] = func() -> void: la.realm_travel_signpost.open_overlay(0)
	return opens


## The world of `scene` once it stands (`ready` says so), or null.
func _go(scene: String, ready: Callable) -> Node:
	la.travel_to_realm(scene, {})
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 120000 and not (la.active_scene_id == scene and la.active_world != null and bool(ready.call(la.active_world))):
		await process_frame
	await _frames(60)
	return la.active_world if la.active_scene_id == scene else null


func _hamlet() -> void:
	var h := await _go(RealmLauncher.SCENE_HAMLET, func(n: Node) -> bool: return bool(n.get(&"_ready_done")) and n.get(&"player_actor") != null)
	if not _ok("EH1", h != null and h.get(&"pause_menu") != null, "the hamlet stands with its menu"):
		return
	menu = h.pause_menu
	is_open = func() -> bool:
		return h.world_hud.is_any_modal_open() or h.hamlet_stations.is_modal_open() or h.hamlet_events.is_modal_open() or la.realm_travel_signpost.is_overlay_open()
	var talk := HamletTalk.of(h)
	var opens := {
		"a villager's talk": func() -> void:
			for c: Dictionary in talk.call(&"_candidates"):
				if talk.talk_to_key(String(c.get("key", ""))):
					return,
		"a station's card": func() -> void: h.hamlet_stations.open_station(String((h.hamlet_stations.list_stations() as Array)[0]["id"]), 0),
		"an event's card": func() -> void: h.hamlet_events.open_event(String((h.hamlet_events.list_events() as Array)[0]["id"]), 0),
	}
	var clear := func() -> void:
		menu.close(true)
		h.hamlet_stations.close_modal(true)
		h.hamlet_events.close_modal(true)
		h.world_hud.close_screens()
		la.realm_travel_signpost.close_overlay(false)
	await _walk("EH1", _keys_into(opens), clear)
	h.move_child(menu, -1)          # last in the tree, so it hears the key first, as a load left the valley's
	await _walk("EH4", _keys_into(opens), clear)

	var right := menu
	var deaf := DeafMenu.new()
	deaf.demo = h
	h.add_child(deaf)
	menu = deaf
	await _frames()
	(opens["a station's card"] as Callable).call()
	await _frames()
	var caught := await _shut()
	menu = right
	deaf.queue_free()
	paused = false
	clear.call()
	await _frames()
	_ok("EH3", caught != "", "planted: a menu that asks nobody comes up over a station's card", caught)


func _inn() -> void:
	var inn := await _go(RealmLauncher.SCENE_INN, func(n: Node) -> bool: return n.get(&"pc") != null and n.get(&"menu") != null and n.get(&"world_hud") != null)
	if not _ok("EH2", inn != null and inn.get(&"menu") != null, "the inn stands with its menu"):
		return
	menu = inn.menu
	is_open = func() -> bool:
		return inn.panel.visible or inn.world_hud.is_any_modal_open() or inn.is_inn_activity_open() or inn.is_inn_tales_gear_open() or la.realm_travel_signpost.is_overlay_open()
	var opens := {
		"a patron's talk": func() -> void:
			for id: int in inn.bubble.npcs.keys():
				inn.send(&"dialogue_choice", {"npc": id, "choice": "open"})
				if inn.panel.visible:
					return,
		"the hearth's card": func() -> void: inn.action_open_inn_activity("taproom_hearth", 0),
		"a tale's card": func() -> void: inn.action_open_inn_tales_gear("inn_peddler_pack", 0),
	}
	var clear := func() -> void:
		inn.menu.close()
		inn.panel.close()
		inn.action_close_inn_activity()
		inn.action_close_inn_tales_gear()
		inn.world_hud.close_screens()
		la.realm_travel_signpost.close_overlay(false)
	await _walk("EH2", _keys_into(opens), clear)


func _run() -> void:
	print("=== test_esc_hamlet_inn ===")
	var tmp := OS.get_user_data_dir().path_join("esc_hamlet_inn_tmp")
	FD._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, "eschi")
	await _frames()
	var j: Dictionary = FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(10)
	if _ok("EH1", bool(j.get("ok", false)) and la.active_world is LivingValley, "New Journey boots the valley", String(j.get("error", ""))):
		await _hamlet()
		await _inn()
	la.queue_free()
	await _frames(4)
	FD._rm_tree(tmp)
	print("=== test_esc_hamlet_inn: %d passed, %d failed ===" % [_passed, _failed])
	quit(_failed)
