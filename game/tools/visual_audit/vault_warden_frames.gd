extends SceneTree
## Frames of the Vault Warden's fight, windowed: the card, him stepping down, each named stroke at the top of its tell and
## as it lands (through the hero's own lens, tp and fp), the shield's fall, the kneel. Real time, real input for the hero's
## own blows. godot --path game --script res://tools/visual_audit/vault_warden_frames.gd -- --player-session out=<dir>

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")
const DUNGEON_SCRIPT := preload("res://scenes/dungeon/dungeon.gd")

var _out := "user://warden"
var vf: VaultFight
var wf: VaultWardenFight
var hero: RigActor
var pc: PlayerController


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(_out)
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1920, 1080)
	_run.call_deferred()


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, nm], 0.9)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.prefs_dir = _out + "/prefs"
	launcher.saves_root = _out + "/saves"
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	root.get_tree().node_added.connect(func(n: Node) -> void:
		if n.get_script() == DUNGEON_SCRIPT and int(n.get(&"player_session_override")) < 0:
			n.set(&"player_session_override", 1))
	root.add_child(launcher)
	await _frames(3)
	launcher.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON, "theme_id": "fantasy", "slot": 0, "use_disk_cache": false})
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and (launcher.active_world == null or launcher.active_world.get("vault_hero") == null):
		await process_frame
	var dung := launcher.active_world as Node3D
	dung.call("mount_vault_fight", true)
	vf = dung.get("vault_fight")
	hero = dung.get("vault_hero")
	pc = dung.get("vault_hero_pc")
	for i in 300:
		if vf.warden != null:
			break
		await process_frame
	wf = vf.warden
	var hz: DungeonHazardsWarden = dung.get("hazards_warden")
	hero.global_position = hz.get_warden_position() + Vector3(1.9, 0.05, 1.9)
	_face(hz.get_warden_position())
	await _frames(40)
	hz.open_warden_duel_panel(0)
	await _frames(20)
	await _shot("00_card")
	hz._on_card_choice("live")
	await _frames(24)
	await _shot("01_steps_down")
	var order: Array = ((wf.card.def as Dictionary).phases[0] as Dictionary).strokes
	var n := 2
	for v: StringName in [&"tp", &"fp"]:
		pc.set_view(v)
		for id: String in ["overhead", "left_cut", "right_cut", "thrust", "great_sweep"]:
			await _stroke(order.find(id), "%02d_%s_%s" % [n, v, id])
			n += 1
	pc.set_view(&"tp")
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp * 0.5 + 4.0
	for i in 12:                               # his own blows, by the button, until the shield falls
		hero.vitals.hp = 100.0
		hero.hp = 100.0
		if wf.fight.phase > 0:
			break
		await _swing()
	await _frames(30)
	await _shot("%02d_shield_down" % n)
	ai.hp = 4.0
	for i in 14:
		hero.vitals.hp = 100.0
		hero.hp = 100.0
		if not wf.active:
			break
		await _swing()
	await create_timer(1.4).timeout
	await _shot("%02d_kneels" % (n + 1))
	print("WARDEN frames: phase %d, active %s, seal %s, lens %.2f m" % [wf.fight.phase, wf.active, hz.get_slot_profile(0).get("iron_seal_awarded", false), pc.cam.global_position.distance_to(hero.global_position + Vector3.UP * 1.4)])
	quit()


func _face(p: Vector3) -> void:
	var to := p - hero.global_position
	hero.face_yaw = atan2(to.x, to.z)
	hero.rotation.y = hero.face_yaw
	pc.cam_yaw = wrapf(hero.face_yaw + PI, -PI, PI)


func _swing() -> void:
	var at := vf.bestiary.cell_to_world(wf.boss_rec().cell) if not wf.boss_rec().is_empty() else hero.global_position + Vector3.FORWARD
	if at.distance_to(hero.global_position) > 1.6:
		hero.global_position = at + (hero.global_position - at).normalized() * 1.4
	_face(at)
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	await create_timer(0.7).timeout


## He is made to begin the `k`th stroke of his round on a hero before him; taken at the top of the tell and as it lands.
func _stroke(k: int, nm: String) -> void:
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp
	hero.hp = 100.0
	hero.vitals.hp = 100.0
	rec.hold_t = 0.0
	wf.swing_n = k
	var t0 := Time.get_ticks_msec()
	while wf.swing_n == k and Time.get_ticks_msec() - t0 < 15000:
		_face(vf.bestiary.cell_to_world(rec.cell))
		await process_frame
	while float(rec.hold_t) > 0.30:
		await process_frame
	await _shot(nm + "_a_raised")
	while float(rec.hold_t) > 0.0:
		await process_frame
	await _frames(2)
	await _shot(nm + "_b_lands")
	await create_timer(0.8).timeout
