extends SceneTree
## The Vault Warden fought with the sword (VaultWardenFight on cloud DB's boss layer), in the vault with its hero.
##   VW1  the card holds his words and two answers, no numbers; taking him on brings the statue off its plinth
##   VW2  each of his five strokes hurts a hero who stands still, and none hurts one who gives its answer: a guard for the
##        cuts, a step off the line for the overhead and the thrust, a step back from the great sweep
##   VW3  planted: the wrong answer does not serve (a guard against the great sweep, a step back from the thrust)
##   VW4  every tell is long enough to read, and longer by the lit braziers
##   VW5  the five raised poses are told apart by where the halberd's point is
##   VW6  half his health: the shield falls; no health: he kneels, the seal is given and saved, the shield goes back up
##   VW8  in the fight no prompt offers E and the plates in the floor sleep; after it both are as before
##   VW7  walking off yields, falling loses: no seal, he is home, and he can be taken on again; a save in mid-fight
##        gives no seal and leaves him to be fought
## godot --headless --path game --script res://scenes/dungeon/tests/test_vault_warden.gd -- --player-session

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")
const DUNGEON_SCRIPT := preload("res://scenes/dungeon/dungeon.gd")
const DT := 1.0 / 60.0

var seen := {}                           # moments his body was shown in
var _passed := 0
var _failed := 0
var vf: VaultFight
var wf: VaultWardenFight
var hz: DungeonHazardsWarden
var hero: RigActor


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print(("  [PASS] " if cond else "  [FAIL] ") + msg)


func _run() -> void:
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.prefs_dir = "user://vault_warden_tmp/prefs"
	launcher.saves_root = "user://vault_warden_tmp/saves"
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	root.get_tree().node_added.connect(func(n: Node) -> void:
		if n.get_script() == DUNGEON_SCRIPT and int(n.get(&"player_session_override")) < 0:
			n.set(&"player_session_override", 1))
	root.add_child(launcher)
	for i in 3:
		await process_frame
	launcher.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON, "theme_id": "fantasy", "slot": 0, "use_disk_cache": false})
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 120000:
		var w0: Node = launcher.active_world
		if w0 != null and is_instance_valid(w0) and w0.get("vault_hero") != null:
			break
		await process_frame
	var dung := launcher.active_world as Node3D
	if dung == null or dung.get("vault_hero") == null:
		_ok(false, "the vault opens with its hero")
		quit(1)
		return
	dung.call("mount_vault_fight", false)
	vf = dung.get("vault_fight")
	hz = dung.get("hazards_warden")
	hero = dung.get("vault_hero")
	for i in 200:
		if vf.warden != null:
			break
		await process_frame
	wf = vf.warden
	_ok(wf != null and hz.live_duel.is_valid(), "VW1 with a hero in the vault the duel is his to fight")
	if wf == null:
		quit(1)
		return

	# ---------------------------------------------------------------- VW1
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	hz.open_warden_duel_panel(0)
	hz._on_card_choice("live")
	_ok(not hz.is_panel_open and wf.active and hz.get_warden_duel_state(0).status == "active", "VW1 \"Draw, and face him\" closes the card and he is on")
	vf.set_process(false)
	wf.set_process(false)
	wf.show_headless = true
	hero.set_physics_process(false)
	_tick(90)
	var piv: Node3D = hz._warden_body_pivot
	_ok(Vector2(piv.position.x, piv.position.z).length() > 0.7, "VW1 the statue stands off its plinth (%.1f m)" % Vector2(piv.position.x, piv.position.z).length())

	var plate := hz.get_trap_position("trap_0")
	var on_plate := hz.check_step_hazards(plate, 0)
	_ok(dung.foe_on_him() and String(on_plate.get("reason", "")) == "asleep", "VW8 while he fights nothing offers E, and a plate underfoot is still")
	# ---------------------------------------------------------------- VW2, VW3, VW4
	var order: Array = ((wf.card.def as Dictionary).phases[0] as Dictionary).strokes
	var answers := {"overhead": "side", "left_cut": "guard", "thrust": "side", "right_cut": "guard", "great_sweep": "back"}
	var tells := {}
	var tips := {}
	for id: String in answers:
		var still := _stroke(order.find(id), "")
		var met := _stroke(order.find(id), String(answers[id]))
		tells[id] = still.tell
		tips[id] = still.tip
		_ok(still.stroke == id and float(still.lost) > 0.5 and float(met.lost) < float(still.lost) * 0.45 and (answers[id] == "guard" or float(met.lost) <= 0.0),
			"VW2 %s: %.1f to one who stands still, %.1f to one who %s (tell %.2f s)" % [id, still.lost, met.lost, {"side": "steps aside", "guard": "guards", "back": "steps back"}[answers[id]], still.tell])
	var guard_sweep := _stroke(order.find("great_sweep"), "guard")
	var back_thrust := _stroke(order.find("thrust"), "back_little")
	_ok(String(guard_sweep.result) == "guard_break" and float(back_thrust.lost) > 0.5, "VW3 planted: a guard against the sweep: %s (staggered, open to the next); half a step back from the thrust costs %.1f" % [guard_sweep.result, back_thrust.lost])
	var shortest := 9.0
	for id: String in tells:
		shortest = minf(shortest, tells[id])
	for b: String in DungeonHazardsWarden.BRAZIER_ORDER:
		if not hz.is_brazier_lit(b):
			hz._braziers[b]["lit"] = true
	var lit := _stroke(order.find("great_sweep"), "back")
	_ok(shortest >= 0.6 and float(lit.tell) > float(tells.great_sweep) + 0.1, "VW4 the shortest tell is %.2f s; the sweep's %.2f s is %.2f with every brazier lit" % [shortest, tells.great_sweep, lit.tell])

	# ---------------------------------------------------------------- VW5
	var nearest := 9.0
	var pair := ""
	for a: String in tips:
		for b: String in tips:
			if a < b:
				var d := (tips[a] as Vector3).distance_to(tips[b])
				if d < nearest:
					nearest = d
					pair = "%s and %s" % [a, b]
	_ok(nearest > 0.7, "VW5 raised, the halberd's point is somewhere else for every stroke (nearest: %s, %.1f m apart) %s" % [pair, nearest, str(tips)])

	# ---------------------------------------------------------------- VW6
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	_hit_to(0.45)
	_tick(5)
	var down := wf._shield_parent != null and wf.fight.phase == 1
	var sh := hz._warden_shield
	var drawn := sh.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).visible and (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).mesh.get_surface_count() > 0)
	down = down and not drawn.is_empty() and absf(sh.global_position.y - hz.get_warden_position().y) < 0.2 and absf(sh.global_basis.y.normalized().y) < 0.1
	_ok(down, "VW6 at half his health the shield is on the floor and the second phase is on")
	var mid := hz.export_state_dict()
	var victories := int(hz.get_slot_profile(0).get("warden_victories", 0))
	_ok(not bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 a save in mid-fight holds no seal")
	_hit_to(0.0)
	_tick(4)
	_ok(not wf.active and bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)) and int(hz.get_slot_profile(0).warden_victories) == victories + 1, "VW6 he kneels and the seal is given")
	var after := hz.export_state_dict()
	_tick(60 * 14)
	_ok(Vector2(piv.position.x, piv.position.z).length() < 0.1 and wf._shield_parent == null and absf(piv.scale.y - 1.0) < 0.02, "VW6 he walks home and takes his shield up again")
	_ok(bool(hz.import_state_dict_checked(mid).get("ok", false)) and not bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 loading the save from mid-fight: no seal, he waits")
	_ok(bool(hz.import_state_dict_checked(after).get("ok", false)) and bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 loading the save after it: the seal is kept")

	hero.global_position = plate + Vector3(0.0, 0.05, 0.0)
	var bites := hz.check_step_hazards(plate, 0)
	_ok(not dung.foe_on_him() and bool(bites.get("triggered", false)), "VW8 planted: when it is over the prompts are back and the same plate bites")
	# ---------------------------------------------------------------- VW7
	hz.import_state_dict_checked(mid)
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	var again: Dictionary = wf.begin(0)
	_tick(60)
	hero.global_position = hz.get_warden_position() + Vector3(VaultWardenFight.YIELD_M + 1.0, 0.0, 0.0)
	_tick(3)
	_ok(bool(again.ok) and not wf.active and hz.get_warden_duel_state(0).status == "retreated" and vf.bestiary.find(VaultWardenFight.BODY_ID).is_empty(), "VW7 walking away yields: he is home, no body left behind")
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	var third: Dictionary = wf.begin(0)
	_tick(30)
	hero.hp = 0.0
	hero.vitals.hp = 0.0
	hero.receive_hit({attacker = null, attacker_id = 0, target = hero, target_id = hero.actor_id, zone = &"torso", bone = &"", point = hero.global_position + Vector3.UP,
		local_point = Vector3.UP, zone_gap = 0.0, from = hero.global_position + Vector3.BACK, dir = Vector3.FORWARD, push = Vector3.FORWARD, swing = &"thrust", heavy = false,
		family = &"fist", kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 500.0, dtype = "cut", knock = 0.1, guard_break = true, poise = 1.0,
		riposte = false, clip_t = 0.0, counter = false, attack_id = "t", attacker_name = "t"})
	_tick(5)
	_ok(bool(third.ok) and hero.is_down() and not wf.active and hz.get_warden_duel_state(0).status == "defeat" and not bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 a hero who falls has lost, and no seal")
	# ---------------------------------------------------------------- VW9
	var missing := ["step_down", "stand", "shield_falls", "kneel", "plinth", "overhead", "left_cut", "right_cut", "thrust", "great_sweep"].filter(func(k: String) -> bool: return not seen.has(k))
	_ok(wf._body != null and not piv.visible and missing.is_empty(), "VW9 he is seen as the stone knight and the plates are hidden; every moment of the fight was shown (missing: %s)" % str(missing))
	_ok(wf.visor_light(["thrust", 0.5]) > 2.0 * wf.visor_light(["stand", 0.0]) and wf.visor_light(["kneel", 1.0]) <= 0.0, "VW9 the light behind the visor gathers before a blow and is out when he has knelt")
	print("test_vault_warden: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _tick(n: int) -> void:
	for i in n:
		vf.bestiary.tick_combat(DT, vf.rows())
		wf._run(DT) if wf.active else null
		wf._draw(DT)
		wf._show(DT)
		if wf._body != null:
			seen[String(wf.moment(wf.boss_rec() if wf.active else {}, false)[0])] = true


## Brings him to `frac` of his health by one blow.
func _hit_to(frac: float) -> void:
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp * maxf(frac, 0.0) + 1.0
	vf.bestiary._damage_occupant(rec, 60.0 if frac <= 0.0 else 1.0, "cut", 0, Vector3.FORWARD, 0, "melee", 0.0)


## He begins the `k`th stroke of his first round on a hero 1.5 m before him, who answers with `how` once he has committed.
func _stroke(k: int, how: String) -> Dictionary:
	var best := vf.bestiary
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp
	wf.fight.phase = 0
	hero.revive(best.cell_to_world(rec.cell) + Vector3(1.3, 0.02, 0.0), 0.0) if hero.is_down() else null
	hero.hp = 100.0
	hero.vitals.hp = 100.0
	hero.vitals.stamina = hero.vitals.max_stamina
	hero.fsm.state = ActionFSM.State.IDLE
	rec.reel_t = 0.0
	rec.hold_t = 0.0
	rec.special = ""
	wf.swing_n = k
	var from := wf.swing_n
	var guard := 0
	while wf.swing_n == from and guard < 1200:
		var at := best.cell_to_world(rec.cell)
		var side := Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
		hero.global_position = at + side * 1.5
		hero.face_yaw = float(rec.yaw) + PI
		hero.rotation.y = hero.face_yaw
		_tick(1)
		guard += 1
	var out := {"stroke": String(rec.get("stroke", "")), "tell": float(rec.windup_s), "lost": 0.0, "tip": Vector3.ZERO}
	var told := {"r": ""}
	var hear := func(b: Dictionary) -> void: told.r = String(b.get("result", ""))
	best.enemy_attack_resolved.connect(hear)
	var hp0 := hero.hp
	var acted := false
	while float(rec.hold_t) > 0.0 and guard < 2400:
		if float(rec.hold_t) < 0.30 and out.tip == Vector3.ZERO:
			var hal := hz._warden_weapon_arm.get_node("CryptHalberd") as Node3D
			out.tip = hz._warden_body_pivot.to_local(hal.to_global(Vector3(0.0, 1.6, 0.0)))
		if not acted and float(rec.hold_t) < float(wf._cur.commit_s) - 0.04:
			acted = true
			var f := Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
			match how:
				"side": hero.global_position += f.rotated(Vector3.UP, PI / 2.0) * 1.3
				"back": hero.global_position += f * 1.7
				"back_little": hero.global_position += f * 0.5
				"guard": hero.fsm.state = ActionFSM.State.BLOCK
		_tick(1)
		guard += 1
	_tick(3)
	best.enemy_attack_resolved.disconnect(hear)
	out["result"] = told.r
	out.lost = maxf(0.0, hp0 - hero.hp)
	hero.fsm.state = ActionFSM.State.IDLE
	return out
