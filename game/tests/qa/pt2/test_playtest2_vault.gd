extends SceneTree
## The Sunken Vault's one of the five repairs the playtest needs (AUDIT_PLAYTEST_2.md): Esc shuts the panel that says
## "CLOSE [ESC]". Fails on trial-s4b b0ed02156.
##   PV1  E at the altar opens its panel; one Esc shuts it, and the pause arch does not come up
##   PV2  the next Esc is the arch's: it comes up, and another puts it away
##   PV3  the same again: E, Esc
## godot --headless --path game --script res://tests/qa/pt2/test_playtest2_vault.gd      (about 1 min)

const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const VAULT := preload("res://scenes/dungeon/dungeon.gd")
var _p := 0
var _f := 0
var d: Node


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _esc(p: PT) -> void:
	await p.key("ESC")
	await create_timer(0.5, true).timeout


func _run() -> void:
	node_added.connect(func(n: Node) -> void:            # the vault mounts its hero only in a player's session
		if n.get_script() == VAULT and int(n.get(&"player_session_override")) < 0:
			n.set(&"player_session_override", 1))
	var la: RealmLauncher = PT.FD.make_launcher(self, OS.get_user_data_dir().path_join("pv"), "pv")
	for _i in 4:
		await process_frame
	la.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON, "theme_id": "fantasy", "slot": 0})
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 120000 and (la.active_world == null or la.active_world.get(&"vault_hero") == null):
		await process_frame
	d = la.active_world
	if d == null or d.get(&"vault_hero") == null:
		_ok("BOOT", false, "the vault opens with its hero")
		quit(1)
		return
	var p := PT.new(self, "pv")
	await create_timer(1.0).timeout
	d.vault_hero.global_position = d.get_reliquary_altar_position() + Vector3(1.2, 0.1, 0.9)
	await create_timer(1.0).timeout
	for id: String in ["PV1", "PV3"]:
		await p.key("E")
		await create_timer(0.6).timeout
		var opened: bool = d.is_reliquary_open()
		await _esc(p)
		var shut: bool = not d.is_reliquary_open()
		var arch: bool = d.vault_pause.visible
		_ok(id, opened and shut and not arch, "E opened the altar's panel %s; one Esc shut it %s; the pause arch came up %s" % [str(opened), str(shut), str(arch)])
		if d.vault_pause.visible:
			await _esc(p)
		if d.is_reliquary_open():
			d.action_close_reliquary()
		await create_timer(1.0).timeout
		if id == "PV1":
			await _esc(p)
			var up: bool = d.vault_pause.visible
			await _esc(p)
			_ok("PV2", up and not d.vault_pause.visible, "with no panel open Esc brings the arch %s and puts it away %s" % [str(up), str(not d.vault_pause.visible)])
			await create_timer(0.6).timeout
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)
