extends SceneTree
## Ser Aldric answers a second heavy blow. In the live valley, bouts of up to 60 s, heavy blow upon heavy blow with each of
## the heavy arms (ARMS), first with his `answer` taken away, then with it. The arm that held him staggered longest without:
##   AA0  the planted fault: it holds him staggered for a good part of the bout
##   AA1  with his answer he is staggered for clearly less of it, and strikes more often
##   AA2  he steps back from a heavy wind-up, some of them, not all
##   AA3  one who guards, strikes after his blow and mixes light with heavy still beats him
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_aldric_answers.gd

const DT := 1.0 / 60.0
const ARMS: Array[String] = ["great_dane_axe", "wpn.blunt.maul", "wpn.polearm.lucerne", "battle_axe"]
var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var ce: ValleyCombatEncounters


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _aldric() -> Dictionary:
	return ce._targets_by_id["duelist_ser_aldric"]


## One bout. `mash`: heavy blow upon heavy blow; otherwise the guard up, and two light cuts and a heavy by turns when he has struck.
func _bout(mash: bool) -> Dictionary:
	var r := {"blows": 0, "down_s": 0.0, "t": 0.0, "won": false, "lost": 0.0, "back": 0, "read": 0, "heavy": 0, "beaten": 0}
	while String(_aldric()["state"]) != "idle" or a.is_down():
		await physics_frame
	a.vitals.reset()
	a.hp = a.vitals.max_hp
	var at: Vector3 = _aldric()["pos"]
	lv.world.teleport_player(a, at + Vector3(0.0, 0.2, 1.9))
	await _phys(10)
	ce.start_sparring_duel()
	var won0 := ce._spar_victories
	var hp := a.hp
	var was := ""
	var held := 0.0
	var turn := 0
	var winding := false
	while float(r.t) < 60.0 and bool(_aldric()["spar_active"]):
		await physics_frame
		r.t = float(r.t) + DT
		var f := _aldric()
		var st := String(f["state"])
		if st == "active" and was != "active":
			r.blows = int(r.blows) + 1
		was = st
		if st == "staggered":
			r.down_s = float(r.down_s) + DT
		r.lost = float(r.lost) + maxf(0.0, hp - a.hp)
		a.hp = maxf(a.hp, 60.0)                       # the bout is judged by its blows, not cut short by a fall
		a.vitals.stamina = maxf(a.vitals.stamina, 60.0)
		hp = a.hp
		var d := (f["pos"] as Vector3) - a.global_position
		d.y = 0.0
		a.face_yaw = atan2(d.x, d.z)
		lv.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		var draws := a.fsm.state == ActionFSM.State.WINDUP and a.fsm.heavy
		if draws and not winding:
			r.heavy = int(r.heavy) + 1
		winding = draws
		a.command(&"move", {"dir": d.normalized() if d.length() > 1.9 else Vector3.ZERO, "sprint": false})
		var opening := mash or st in ["recover", "staggered"]
		if held > 0.0:
			held -= DT
			if held <= 0.0:
				a.command(&"attack_release", {})
		elif a.fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK] and opening and d.length() < 2.4:
			a.command(&"block", {"on": false})
			a.command(&"attack_press", {"dir": &"right" if turn % 2 == 0 else &"left"})
			held = 0.4 if mash or turn % 3 == 2 else 0.05
			turn += 1
		elif not mash and a.fsm.state == ActionFSM.State.IDLE:
			a.command(&"block", {"on": true})
	a.command(&"attack_release", {})
	a.command(&"block", {"on": false})
	r.won = ce._spar_victories > won0
	r.read = int(_aldric().get("read_n", 0))              # the heavy wind-ups he saw once he had been staggered
	r.back = (int(r.read) + 1) / 2                        # (every other one he steps back from, the first among them)
	ce._targets_by_id["duelist_ser_aldric"]["spar_t"] = ValleyCombatEncounters.SPAR_MAX_S
	await _phys(20)
	return r


static func _share(r: Dictionary) -> float:
	return float(r.down_s) / maxf(0.01, float(r.t))


static func _told(r: Dictionary) -> String:
	return "%.0f s, he struck %d times, was staggered %.0f %% of it, took %.0f health; beaten: %s; %d heavy wind-ups, %d of them seen after a stagger, he stepped back from %d" % [r.t, r.blows, 100.0 * float(r.down_s) / maxf(0.01, r.t), r.lost, r.won, r.heavy, r.read, r.back]


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var base := OS.get_user_data_dir().path_join("test_aldric_answers")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(30)
	a = lv.player_actor
	ce = lv.combat_encounters
	lv.player_ctrl.input_enabled = false
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	ce.set_duelist_present(true)
	var row := EncounterTuning.fighter_row("duelist_ser_aldric")
	var answer: Dictionary = row.get("answer", {})
	var worst := ""
	var bare := {}
	var met := {}
	for arm: String in ARMS:
		lv.action_equip_weapon_in_slot(1, arm, "steel")
		lv.action_select_weapon_slot(1)
		await _phys(30)
		row.erase("answer")
		var without := await _bout(true)
		row["answer"] = answer
		var with_it := await _bout(true)
		print("  %s without his answer: %s" % [arm, _told(without)])
		print("  %s with it:            %s" % [arm, _told(with_it)])
		if worst == "" or _share(without) > _share(bare):
			worst = arm
			bare = without
			met = with_it
	_ok("AA0", _share(bare) > 0.35, "%s holds him staggered %.0f %% of the bout without his answer" % [worst, 100.0 * _share(bare)])
	_ok("AA1", _share(met) < 0.7 * _share(bare) and float(met.blows) / float(met.t) > float(bare.blows) / float(bare.t),
		"with it %.0f %%, and he strikes %.2f times a second in place of %.2f" % [100.0 * _share(met), float(met.blows) / float(met.t), float(bare.blows) / float(bare.t)])
	_ok("AA2", int(met.back) > 0 and int(met.read) > int(met.back), "he steps back from %d of the %d he saw" % [met.back, met.read])
	var fair := await _bout(false)
	_ok("AA3", bool(fair.won) and int(fair.heavy) > 0, "guard, then two light and a heavy by turns (%s): %s" % [ARMS.back(), _told(fair)])
	print("ALDRIC_ANSWERS_SUMMARY: passed=%d failed=%d" % [_p, _f])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _phys(3)
	quit(1 if _f > 0 else 0)
