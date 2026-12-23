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


var _free := false


func _shot(nm: String) -> void:
	print("WARDEN SHOT %s: locked %s, pitch %.2f" % [nm, str(pc != null and pc.is_locked()), pc.cam_pitch if pc != null else 0.0])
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
	hz._on_card_choice("ask")
	await _frames(8)
	await _shot("00_card_asked")
	hz._on_card_choice("live")
	await _frames(24)
	await _shot("01_steps_down")
	var order: Array = ((wf.card.def as Dictionary).phases[0] as Dictionary).strokes
	var n := 2
	var short := "short" in OS.get_cmdline_user_args()      # only what a new lens or a new hit is judged by
	for v: StringName in [&"tp", &"fp"]:
		pc.set_view(v)
		for id: String in (["overhead", "left_cut", "right_cut", "thrust", "great_sweep"] if not short else ["overhead", "thrust", "great_sweep"] if v == &"tp" else ["right_cut", "great_sweep"]):
			await _stroke(order.find(id), "%02d_%s_%s" % [n, v, id])
			if v == &"tp" and id in ["overhead", "great_sweep"]:           # the same without the lock
				_free = true
				await _stroke(order.find(id), "%02d_%s_%s_free" % [n, v, id])
				_free = false
			n += 1
	pc.set_view(&"tp")
	if short:
		print("WARDEN frames: the short round")
		quit()
		return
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
	# the second phase, near and from across the hall: can it be told from the first?
	var second: Array = ((wf.card.def as Dictionary).phases[1] as Dictionary).strokes
	for id: String in ["overhead", "thrust", "great_sweep"]:
		await _stroke(second.find(id), "%02d_second_%s" % [n, id], 1)
	wf.fight._earnest = {"overhead": true}
	await _stroke(second.find("overhead"), "%02d_second_false_overhead" % n, 1)
	for v: StringName in [&"tp", &"fp"]:
		pc.set_view(v)
		var here := vf.bestiary.cell_to_world(rec.cell)
		var off := vf.stand_near(here + (hero.global_position - here).normalized() * (8.0 if v == &"tp" else 5.0), here, 7.0 if v == &"tp" else 4.0)
		if off.x >= 0:
			hero.global_position = vf.bestiary.cell_to_world(Vector3(off))
		_face(here)
		await _frames(70)                              # (the lens has caught up)
		await _shot("%02d_second_across_%s" % [n, v])
	pc.set_view(&"tp")
	wf.fight.phase = 1
	ai.hp = 4.0
	for i in 14:
		hero.vitals.hp = 100.0
		hero.hp = 100.0
		if not wf.active:
			break
		await _swing()
	await create_timer(1.4).timeout
	await _shot("%02d_kneels" % (n + 1))
	pc.set_view(&"fp")                    # (over his shoulder the hero stands before the seal; his own eyes see it)
	var knee: Vector3 = wf._body.point("seal")
	knee.y -= 2.0                         # (_face looks two metres over what it is given)
	_face(knee)
	await _frames(8)
	await _shot("%02d_kneels_fp" % (n + 1))
	pc.set_view(&"tp")
	_face(knee)
	await create_timer(4.0).timeout
	await _shot("%02d_what_he_gives" % (n + 2))
	Input.action_press(&"interact")
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(6)
	Input.action_release(&"interact")
	await create_timer(0.6).timeout
	await _shot("%02d_what_he_gives_taken" % (n + 2))
	print("WARDEN: the seal was taken by the button: %s" % str(not wf._offers))
	var seal := bool(hz.get_slot_profile(0).get("iron_seal_awarded", false))
	# another visit: struck down, he wakes in the way in; and with the four fires lit
	(hz._slot_profiles[0] as Dictionary)["iron_seal_awarded"] = false
	wf._remember()
	await create_timer(9.0).timeout
	hero.revive(hz.get_warden_position() + Vector3(1.9, 0.05, 1.9), 0.0)
	_face(hz.get_warden_position())
	wf.begin(0)
	await create_timer(1.5).timeout
	hero.die()
	await create_timer(1.2).timeout
	await _shot("%02d_struck_down" % (n + 3))
	await create_timer(3.0).timeout
	await _shot("%02d_wakes" % (n + 4))
	for b: String in DungeonHazardsWarden.BRAZIER_ORDER:
		dung.call(&"action_ignite_brazier", b, 0)
	hero.global_position = hz.get_warden_position() + Vector3(1.9, 0.05, 1.9)
	_face(hz.get_warden_position())
	await _frames(60)
	hz.open_warden_duel_panel(0)
	await _frames(12)
	await _shot("%02d_card_fires_lit" % (n + 5))
	hz._on_card_choice("relieve")
	await create_timer(1.6).timeout
	await _shot("%02d_relieved" % (n + 6))
	print("WARDEN: seal after the fight %s, relieved %s" % [seal, wf.done])
	print("WARDEN frames: phase %d, active %s, seal %s, lens %.2f m" % [wf.fight.phase, wf.active, hz.get_slot_profile(0).get("iron_seal_awarded", false), pc.cam.global_position.distance_to(hero.global_position + Vector3.UP * 1.4)])
	quit()


func _face(p: Vector3) -> void:
	var to := p - hero.global_position
	hero.face_yaw = atan2(to.x, to.z)
	hero.rotation.y = hero.face_yaw
	if pc.view == &"fp" or not pc.is_locked():
		pc.cam_yaw = wrapf(hero.face_yaw + PI, -PI, PI)
	if pc.view == &"fp":                       # a player looks him in the face
		var eye := hero.global_position + Vector3.UP * 1.6
		pc.cam_pitch = atan2(p.y + 2.0 - eye.y, Vector2(to.x, to.z).length())
	elif wf != null and wf.active and not _free:          # locked on him, as most fight a boss
		if not pc.is_locked():
			pc.cam_pitch = PlayerController.TP_INITIAL_PITCH
			pc.press_lock_on()
	else:
		pc.lock.clear()
		pc.cam_pitch = PlayerController.TP_INITIAL_PITCH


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
func _stroke(k: int, nm: String, phase := 0) -> void:
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp
	hero.hp = 100.0
	hero.vitals.hp = 100.0
	rec.hold_t = 0.0
	wf._told.clear()                        # each blow with its own words on the picture
	wf.fight.phase = phase
	wf.swing_n = k
	var t0 := Time.get_ticks_msec()
	while wf.swing_n == k and Time.get_ticks_msec() - t0 < 15000:
		_face(vf.bestiary.cell_to_world(rec.cell))
		await process_frame
	while float(rec.hold_t) > 0.30:
		await process_frame
	await _shot(nm + "_a_raised")
	var strip := wf.hz.get_slot_caption_strip(0)
	print("WARDEN SAYS %s: %s" % [nm, String(strip._active_captions[0].raw_text) if strip != null and not strip._active_captions.is_empty() else "(nothing)"])
	var turned := wf.turned_n
	while float(rec.hold_t) > 0.0:
		await process_frame
	if wf.turned_n > turned:
		print("WARDEN: %s turned while it was up" % nm)
	await _frames(2)
	await _shot(nm + "_b_lands")
	await create_timer(0.8).timeout
