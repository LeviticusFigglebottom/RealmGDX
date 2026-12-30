extends SceneTree
## The Vault Warden's duel as a player who knows him fights it: the hero walks to him, asks, draws, and answers every blow
## (aside from the overhead and the thrust, a guard against the cuts, back from the great sweep), striking in between, till he
## kneels and gives his seal. Six pictures a second; what is said and shown is printed. The hero cannot be downed here (a film).
## godot --path game --script res://tools/visual_audit/warden_film.gd -- out=C:/dir [view=tp|fp] --player-session   (needs a window)

const ANSWER := {"overhead": "side", "thrust": "side", "left_cut": "guard", "right_cut": "guard", "great_sweep": "back"}

var _args := {"view": "tp"}
var _out := ""
var _shot := 0
var _t := 0.0


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		_args[s.get_slice("=", 0)] = s.get_slice("=", 1)
	_run.call_deferred()


func _save() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/warden_%s_%04d.jpg" % [_out, _args.view, _shot], 0.93)
	_shot += 1


func _run() -> void:
	_out = String(_args.get("out", OS.get_user_data_dir()))
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1920, 1080)
	AudioServer.set_bus_mute(0, true)
	var launcher: RealmLauncher = (load("res://scenes/launcher.gd") as GDScript).new()
	launcher.prefs_dir = "user://warden_film_tmp/prefs"
	launcher.saves_root = "user://warden_film_tmp/saves"
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	node_added.connect(func(n: Node) -> void:
		if n.get_script() == load("res://scenes/dungeon/dungeon.gd") and int(n.get(&"player_session_override")) < 0:
			n.set(&"player_session_override", 1))
	root.add_child(launcher)
	for i in 3:
		await process_frame
	launcher.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON, "theme_id": "fantasy", "slot": 0, "use_disk_cache": false})
	var dung: Node3D = null
	for i in 20000:
		var w: Node = launcher.active_world
		if w != null and is_instance_valid(w) and w.get("vault_hero") != null and w.get("vault_fight") != null and (w.get("vault_fight") as VaultFight).warden != null:
			dung = w as Node3D
			break
		await process_frame
	if dung == null:
		print("FAIL no vault")
		OS.kill(OS.get_process_id())
		return
	var vf: VaultFight = dung.get("vault_fight")
	var wf := vf.warden
	var hz: DungeonHazardsWarden = dung.get("hazards_warden")
	var a: RigActor = dung.get("vault_hero")
	var pc: PlayerController = dung.get("vault_hero_pc")
	var home := hz.get_warden_position()
	a.global_position = home + Vector3(1.6, 0.05, 1.6)
	dung.call("notify_body_teleported", a, a.global_position)
	pc.set_view(StringName(String(_args.view)))
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", dung, root)      # (what a new player gets)
	await _film(dung, vf, wf, hz, a, pc)
	OS.kill(OS.get_process_id())


func _film(dung: Node3D, vf: VaultFight, wf: VaultWardenFight, hz: DungeonHazardsWarden, a: RigActor, pc: PlayerController) -> void:
	var home := hz.get_warden_position()
	for i in 240:                              # the hall's light, the loading card's going
		_look(a, pc, home)
		await physics_frame
	var said := 0
	var last := ""
	var began := false
	var over := 0
	for i in 60 * 150:
		_t = i / 60.0
		var rec := wf.boss_rec() if wf.active else {}
		if i == 90:
			hz.open_warden_duel_panel(0)
		if i == 210:
			hz._on_card_choice("live")
			began = true
		a.vitals.hp = maxf(a.vitals.hp, 40.0)
		a.hp = maxf(a.hp, 40.0)
		if began and not rec.is_empty():
			_fight(a, pc, vf, wf, rec)
			var now := "%s phase %d hp %.0f" % [String(wf.moment(rec, false)[0]), wf.fight.phase, (rec.ai as MonsterAI).hp]
			if now != last:
				last = now
				print("%.1f %s" % [_t, now])
		elif began:
			over += 1
			_look(a, pc, hz._warden_body_pivot.global_position)
			a.command(&"block", {"on": false, "dir": &""})
			a.command(&"move", {"dir": Vector3.ZERO})
			if over == 60 * 5:
				print("%.1f PROMPT %s" % [_t, dung.call("_vault_prompt_words")])
				wf.take_seal(0)
			if over > 60 * 9:
				break
		while said < wf.lines.size():
			print("%.1f SAID %s" % [_t, wf.lines[said]])
			said += 1
		await physics_frame
		if i % 10 == 0:
			await _save()
	print("film done, %d pictures, done=%s" % [_shot, wf.done])


func _look(a: RigActor, pc: PlayerController, at: Vector3) -> void:
	var d := at - a.global_position
	pc.cam_yaw = lerp_angle(pc.cam_yaw, wrapf(atan2(d.x, d.z) + PI, -PI, PI), 0.2)
	pc.cam_pitch = lerpf(pc.cam_pitch, -0.08, 0.2)
	a.face_yaw = wrapf(pc.cam_yaw - PI, -PI, PI)


func _fight(a: RigActor, pc: PlayerController, vf: VaultFight, wf: VaultWardenFight, rec: Dictionary) -> void:
	var at := vf.bestiary.cell_to_world(rec.cell)
	_look(a, pc, at)
	var to := (at - a.global_position) * Vector3(1, 0, 1)
	var fwd := to.normalized()
	var hold := float(rec.hold_t)
	var how := String(ANSWER.get(wf._last, "")) if hold > 0.0 else ""
	a.command(&"block", {"on": how == "guard", "dir": &""})
	var open := to.length() < 2.1 and not wf.covers(rec, a.global_position) and (hold <= 0.0 or hold > 0.8)
	if open and how != "guard" and a.fsm.state == ActionFSM.State.IDLE and a.vitals.stamina > 25.0:
		a.command(&"attack_press", {"dir": &"right" if int(_t) % 2 == 0 else &"left"})
		a.command(&"attack_release", {})
	if how == "side" and hold < 0.45:
		a.command(&"move", {"dir": fwd.rotated(Vector3.UP, PI / 2.0)})
	elif how == "back":
		a.command(&"move", {"dir": -fwd})
	elif how == "":
		a.command(&"move", {"dir": fwd if to.length() > 1.7 else Vector3.ZERO})
	else:
		a.command(&"move", {"dir": Vector3.ZERO})
