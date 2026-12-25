extends SceneTree
## Esc takes the topmost open thing; the pause menu opens only when nothing is open (QA AUDIT_PLAYTEST_2 rows 1 and 2:
## after a load the pause menu stood last in the tree and came up over a talk; in the Vault it always did). Real Esc
## key events; what is opened is opened by its key where it has one. Each thing: Esc shuts it within 2 presses (a talk
## first says farewell) and the pause menu never shows meanwhile; then, with nothing open, Esc opens the menu and Esc
## shuts it.
##   ET1  a fresh journey        ET2  after quick save (F5) and quick load (F9)
##   ET3  after the title and Continue        ET4  the Sunken Vault, after "Depart for Vault": each of its panels
##   ET5  PLANTED FAULT: with the menu deaf to what is open, the talk check fails
##   godot --headless --path game --script res://tests/ui/test_esc_takes_the_top.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const KEYS := {"I": KEY_I, "J": KEY_J, "K": KEY_K, "L": KEY_L, "M": KEY_M}


## The menu as it was: it asks nobody. It takes the key itself: the real menu has more than one place where it asks (the
## talk by `is_dialogue_open`, all else by `_back_is_taken`), and a plant that shut only one of them no longer bit.
class DeafMenu extends "res://scenes/valley/valley_pause_menu.gd":
	func _unhandled_input(event: InputEvent) -> void:
		if not event.is_action_pressed(&"pause"):
			return
		if visible:
			close(true)
		else:
			open()
		get_viewport().set_input_as_handled()


var _passed := 0
var _failed := 0
var la: RealmLauncher
var v: LivingValley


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


func _open_now() -> bool:
	return v._is_any_modal_open() or ValleyTalk.of(v).is_open() or la.realm_travel_signpost.is_overlay_open()


## Esc until it is shut: "" when right, else what went wrong.
func _shut() -> String:
	for i in 2:
		await _key(KEY_ESCAPE)
		if v.pause_menu.visible:
			await _key(KEY_ESCAPE)
			return "Esc %d opened the pause menu over it" % (i + 1)
		if not _open_now():
			return ""
	return "still open after 2 Esc"


func _talk() -> bool:
	var ai: Variant = v.ai_director
	for k: String in ai.residents.by_key:
		var npc: int = v.session.deeds.person_by_key(k)
		if npc != 0 and not ValleyTalk.of(v).talk_to(npc).is_empty() and ValleyTalk.of(v).is_open():
			await _frames()
			return true
	return false


func _clear() -> void:
	for _i in 4:
		if v.pause_menu.visible:
			v.pause_menu.close()
		if ValleyTalk.of(v).is_open():
			ValleyTalk.of(v).close()
		la.realm_travel_signpost.close_overlay(false)
		v.hud_orchestrator.close_screens()
		await _frames(2)


func _valley(gid: String) -> void:
	await _frames(30)
	_ok(gid, not _open_now(), "nothing is open to begin with")
	if _ok(gid, await _talk(), "a townsperson talks"):
		var w := await _shut()
		_ok(gid, w == "", "a talk", w)
		await _clear()
	for k: String in KEYS:
		await _key(KEYS[k])
		if not _ok(gid, _open_now(), "key %s opens its page" % k):
			continue
		var w := await _shut()
		_ok(gid, w == "", "the page of key %s" % k, w)
		await _clear()
	var opens := {
		"the notice board's card": func() -> void: v.deeds_presenter.open_board(),
		"the granary's card": func() -> void: v.deeds_presenter.open_granary(),
		"the Flagon's room card": func() -> void: ValleyRest.of(v).ask_inn(),
		"the realm ledger": func() -> void: v.action_toggle_realm_ledger(),
		"the Chronicle's book": func() -> void: v.action_toggle_book(),
		"the codex": func() -> void: v.action_open_codex(),
		"an activity's card": func() -> void: v.action_open_activity_station("sparring_ring"),
		"the waypost's journal": func() -> void: la.realm_travel_signpost.open_overlay(v.local_slot),
	}
	for what: String in opens:
		(opens[what] as Callable).call()
		await _frames()
		if not _ok(gid, _open_now(), "%s opens" % what):
			continue
		var w := await _shut()
		_ok(gid, w == "", what, w)
		await _clear()
	await _key(KEY_ESCAPE)
	var up: bool = v.pause_menu.visible
	await _key(KEY_ESCAPE)
	_ok(gid, up and not v.pause_menu.visible, "with nothing open Esc opens the pause menu, and Esc shuts it", "opened %s, shut %s" % [str(up), str(not v.pause_menu.visible)])


func _vault() -> void:
	# A hero stands in the vault only in a player's session; asked for on the node as it enters (as test_vault_fight).
	node_added.connect(func(n: Node) -> void:
		if n.scene_file_path.ends_with("dungeon.tscn") or (n.get_script() is Script and (n.get_script() as Script).resource_path == "res://scenes/dungeon/dungeon.gd"):
			n.set(&"player_session_override", 1))
	la.travel_to_realm(RealmLauncher.SCENE_DUNGEON, {})
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and (la.active_world == null or la.active_world.get(&"vault_hero") == null):
		await process_frame
	var d: Node = la.active_world
	if not _ok("ET4", d != null and d.get(&"vault_pause") != null and d.get(&"vault_hero") != null, "the Vault stands with its hero and its menu"):
		return
	await _frames(60)
	var panels := {
		"the altar": [func() -> void: d.action_open_reliquary(), func() -> bool: return d.is_reliquary_open()],
		"a trap": [func() -> void: d.action_open_trap_disarm("trap_0"), func() -> bool: return d.is_hazards_panel_open()],
		"the Warden": [func() -> void: d.action_open_warden_duel(), func() -> bool: return d.is_hazards_panel_open()],
		"the alcove": [func() -> void: d.action_open_alchemy_alcove(), func() -> bool: return d.is_alchemy_alcove_open()],
		"the waypost's journal": [func() -> void: la.realm_travel_signpost.open_overlay(0), func() -> bool: return la.realm_travel_signpost.is_overlay_open()],
	}
	for what: String in panels:
		(panels[what][0] as Callable).call()
		await _frames(10)
		if not _ok("ET4", bool((panels[what][1] as Callable).call()), "%s: its panel opens" % what):
			continue
		await _key(KEY_ESCAPE)
		var menu: bool = d.vault_pause.visible
		_ok("ET4", not menu and not bool((panels[what][1] as Callable).call()), "%s: one Esc shuts the panel, the pause menu stays away" % what, "menu %s" % str(menu))
		if menu:
			d.vault_pause.close()
			await _frames()
		for f: String in ["action_close_reliquary", "action_close_hazards_panel", "action_close_alchemy_alcove"]:
			d.call(f)
		la.realm_travel_signpost.close_overlay(false)
		await _frames()
	await _key(KEY_ESCAPE)
	var up: bool = d.vault_pause.visible
	await _key(KEY_ESCAPE)
	_ok("ET4", up and not d.vault_pause.visible, "with nothing open Esc opens the Vault's pause menu, and Esc shuts it")


func _run() -> void:
	print("=== test_esc_takes_the_top ===")
	var tmp := OS.get_user_data_dir().path_join("esc_top_tmp")
	FD._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, "esc")
	await _frames()
	var j: Dictionary = FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(10)
	v = la.active_world as LivingValley
	if not _ok("ET1", bool(j.get("ok", false)) and v != null, "New Journey boots the valley", String(j.get("error", ""))):
		quit(1)
		return
	var or_v: Variant = ValleyOrientation.of(v)
	if ValleyOrientation.is_asking(v):
		await _key(KEY_ESCAPE)                 # the road's question: Esc is "later", never the menu
		_ok("ET1", not v.pause_menu.visible, "Esc on the road's question does not open the menu")
	await _valley("ET1")

	# ET5 planted: the menu as it was, last in the tree.
	var right := v.pause_menu
	var deaf := DeafMenu.new()
	deaf.scene = v
	v.add_child(deaf)
	v.pause_menu = deaf
	await _frames()
	var caught := ""
	if _ok("ET5", await _talk(), "a townsperson talks before the deaf menu"):
		caught = await _shut()
	v.pause_menu = right
	get_root().get_tree().paused = false
	deaf.queue_free()
	await _clear()
	_ok("ET5", caught != "", "planted: a menu that asks nobody comes up over the talk", caught)

	await _key(KEY_F5)
	await _key(KEY_F9)
	await _frames(30)
	v = la.active_world as LivingValley
	await _valley("ET2")

	v.action_quick_save()
	la.return_to_menu()
	await _frames(30)
	var cont := la.menu_node.find_child("ContinueButton", true, false) as Button
	if _ok("ET3", cont != null and not cont.disabled, "the title offers Continue"):
		cont.pressed.emit()
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 90000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
			await process_frame
		v = la.active_world as LivingValley
		await _valley("ET3")
	await _vault()
	la.queue_free()
	await _frames(4)
	FD._rm_tree(tmp)
	print("=== test_esc_takes_the_top: %d passed, %d failed ===" % [_passed, _failed])
	quit(_failed)
