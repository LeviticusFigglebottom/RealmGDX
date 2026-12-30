extends SceneTree
## The Vault Warden's table of answers: the same measure as every other boss's (test_db_boss_answers), taken in his own
## hall with the vault's own hero. For each of his blows in each phase: standing, guarding, parrying, dodging, walking back.
##   BA1 to BA7  as there (the great sweep may refuse guard and parry: it is shown so, and the dodge answers it)
##   BP  the table and the drawing agree: the false overhead is seen as the great sweep once it has turned
##   BF  planted: a Warden no guard holds, and one who shows nothing, are named
## godot --headless --path game --script res://scenes/dungeon/tests/test_vault_warden_answers.gd -- --player-session

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")
const DUNGEON_SCRIPT := preload("res://scenes/dungeon/dungeon.gd")
const Answers := preload("res://world/dungeons/db/tests/test_db_boss_answers.gd")


## What the measure asks of a player: the vault's hero, moved by hand on the vault's own floor.
class Hand extends RefCounted:
	var hero: RigActor = null
	var pace := {"walk_mps": 2.6}
	var vf: VaultFight = null
	var wf: VaultWardenFight = null

	func _tick(dt: float) -> void:
		vf.bestiary.tick_combat(dt, vf.rows())
		wf._run(dt)
		var keep := hero.global_position
		var yaw := hero.face_yaw
		hero.tick(dt)
		hero.global_position = keep
		hero.velocity = Vector3.ZERO
		hero.knock = Vector3.ZERO
		hero.face_yaw = yaw
		hero.rotation.y = yaw

	func _step_straight(f: Vector3, by: float) -> bool:
		var to := Vector3(f.x - hero.global_position.x, 0.0, f.z - hero.global_position.z)
		if to.length() < 0.05:
			return false
		var st := vf.bestiary._stand_at(vf.bestiary.world_to_cell(hero.global_position + to.normalized() * minf(by, to.length())))
		if st.x < 0:
			return false
		hero.global_position += to.normalized() * minf(by, to.length())
		return true


var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print(("  [PASS] " if cond else "  [FAIL] ") + msg + ("" if cond or detail == "" else "  " + detail))


func _run() -> void:
	print("== test_vault_warden_answers ==")
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.prefs_dir = "user://vault_warden_answers_tmp/prefs"
	launcher.saves_root = "user://vault_warden_answers_tmp/saves"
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
		_ok(false, "BA0 the vault opens with its hero")
		quit(1)
		return
	dung.call("mount_vault_fight", false)
	var vf: VaultFight = dung.get("vault_fight")
	var hz: DungeonHazardsWarden = dung.get("hazards_warden")
	var hero: RigActor = dung.get("vault_hero")
	for i in 200:
		if vf.warden != null:
			break
		await process_frame
	var wf := vf.warden
	if wf == null:
		_ok(false, "BA0 the Warden is there to be fought")
		quit(1)
		return
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	var began := wf.begin(0)
	_ok(bool(began.ok), "BA0 he is taken on", str(began))
	vf.set_process(false)
	wf.set_process(false)
	hero.set_physics_process(false)
	var hand := Hand.new()
	hand.hero = hero
	hand.vf = vf
	hand.wf = wf
	for i in 90:
		hand._tick(1.0 / 60.0)
	# he stands at his own reach before him, on the hall's floor
	var rec := wf.boss_rec()
	var home := Vector3(rec.cell)
	var foe := vf.bestiary.cell_to_world(home)
	var want := float(rec.reach_m) * 0.6 + vf.bestiary._girth(rec, foe + Vector3.BACK) + DungeonBestiary.PLAYER_RADIUS_M
	var spot := Vector3.INF
	for k in 16:
		var c := vf.bestiary._stand_at(vf.bestiary.world_to_cell(foe + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * want))
		if c.x >= 0:
			spot = vf.bestiary.cell_to_world(Vector3(c))
			break
	_ok(spot.is_finite(), "BA0 there is floor before him")
	hero.global_position = spot
	print("| boss | phase | blow | shown s | stands | guards | parry, s before | dodge, s before | walks back | broken guard: free / next blow s | time s |\n|---|---|---|---|---|---|---|---|---|---|---|")
	var rows: Array = Answers.rows_of(hand, wf)
	for r: Dictionary in rows:
		print(Answers.line_of("vault_warden", r))
	var bad: Dictionary = Answers.judge("vault_warden", rows)
	var due := 0                              # every different blow of either half, and the false one
	for ph: Dictionary in (wf.card.def as Dictionary).phases:
		var kinds := {}
		for id: String in ph.strokes:
			kinds[id] = true
		due += kinds.size() + int(ph.has("feint"))
	var says := {BA1 = "every blow hurts one who stands", BA2 = "every blow can be dodged", BA3 = "what is not shown as unguardable can be held and parried",
		BA4 = "in every phase a parry, a dodge and a guard each answer something", BA5 = "a broken guard is up again before the next blow lands",
		BA6 = "every blow is seen in time to answer it", BA7 = "no blow is shown for less than %.2f s" % Answers.TELL_S}
	for k: String in says:
		_ok((bad[k] as Array).is_empty() and rows.size() >= due and due >= 7, "%s %s (%d blows)" % [k, says[k], rows.size()], str(bad[k]))

	# the drawing follows the blow that is coming, not the one it began as
	var names := rows.map(func(r: Dictionary) -> String: return String(r.name))
	var turned := false
	hero.global_position = spot
	hero.vitals.reset()
	rec.cell = home
	rec.hold_t = 0.0
	rec.reel_t = 0.0
	wf.fight.phase = 1
	wf.fight._earnest = {"overhead": true}
	for n in 12:                               # the next blow of his that would be the overhead
		if String(wf.fight.stroke(n + 1).get("id", "")) == "overhead":
			wf.swing_n = n
			break
	var n0 := wf.turned_n
	var seen: Array[String] = []
	for i in 600:
		hand._tick(1.0 / 60.0)
		hero.vitals.reset()
		if float(rec.hold_t) > 0.0:
			var m := String(wf.moment(rec, false)[0])
			if seen.is_empty() or seen[-1] != m:
				seen.append(m)
		if wf.turned_n > n0 and float(rec.hold_t) <= 0.0:
			turned = true
			break
	_ok(turned and seen.has("feint") and seen[-1] == "great_sweep" and names.has("overhead, turns to great_sweep"), "BP the false overhead is drawn as the great sweep once it has turned", str(seen))

	hero.global_position = spot
	rec.cell = home
	var p1: Dictionary = Answers.judge("vault_warden", Answers.rows_of(hand, wf, "unguardable"))
	hero.global_position = spot
	rec.cell = home
	var p2: Dictionary = Answers.judge("vault_warden", Answers.rows_of(hand, wf, "unshown"))
	_ok(not (p1.BA3 as Array).is_empty() and not (p1.BA4 as Array).is_empty(), "BF1 planted: a Warden no guard and no parry holds is named", str(p1.BA4))
	_ok(not (p2.BA6 as Array).is_empty() and not (p2.BA7 as Array).is_empty(), "BF2 planted: a Warden who shows nothing is named", str(p2.BA6))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
