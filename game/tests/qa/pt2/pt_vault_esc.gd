extends SceneTree
## QA playtest 2, repro: in the Sunken Vault, E at the altar opens its panel; what does Esc do, by key and by click?
## Run: ... --script res://tests/qa/pt2/pt_vault_esc.gd -- --player-session
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func fr(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var la: RealmLauncher = PT.FD.make_launcher(self, OS.get_user_data_dir().path_join("esc"), "esc")
	await fr(4)
	var r := la.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON, "theme_id": "fantasy", "slot": 0})
	print("start ", r.get("ok"))
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and (la.active_world == null or la.active_world.get(&"vault_hero") == null):
		await process_frame
	var d: Node = la.active_world
	await fr(60)
	var p := PT.new(self, "esc")
	d.vault_hero.global_position = d.get_reliquary_altar_position() + Vector3(1.2, 0.1, 0.9)
	await create_timer(0.8).timeout
	for round_i in 3:
		await p.key("E")
		await fr(20)
		print("round %d: E -> altar open %s, HUD '%s'" % [round_i, str(d.is_reliquary_open()), d.vault_player_hud.prompt_text()])
		for k in 3:
			await p.key("ESC")
			await fr(20)
			print("   Esc %d -> altar open %s | pause arch %s | tree paused %s | focus %s" % [k + 1, str(d.is_reliquary_open()), str(d.vault_pause != null and d.vault_pause.visible), str(paused), str(root.gui_get_focus_owner())])
			if not d.is_reliquary_open() and not d.vault_pause.visible:
				break
		if d.is_reliquary_open():
			var b := (d.reliquary_bridge as Node).find_child("CloseReliquaryButton", true, false) as Button
			b.pressed.emit()
			await fr(10)
			print("   the panel's own Close -> open %s" % str(d.is_reliquary_open()))
	quit(0)
