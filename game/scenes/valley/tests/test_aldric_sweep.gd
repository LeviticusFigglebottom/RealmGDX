extends SceneTree
## The yard teaches the blow no guard holds before any boss strikes one: once he has met four of his blows, each
## third of a bout with Ser Aldric is a wide, slow sweep, shown as unguardable, and he says so the first time.
##   SW1 the sixth blow of a bout is the first one, and nobody who meets none of his blows sees it; it is shown for longer and in the unguardable colour
##   SW2 a raised guard is broken by it, a guard raised at the last moment (a parry) does not turn it either
##   SW3 a roll and a step back both leave it in the air
##   SW4 he says it once a bout, before it lands
##   SF  planted: with `every` taken away no blow of the bout is one
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_aldric_sweep.gd

const DT := 1.0 / 60.0
var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var ce: ValleyCombatEncounters
var said: Array[String] = []
var landed: Array[String] = []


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


## A bout of `n` blows; the sweep met by `how`: guard, parry, dodge, back. Each blow {id, windup, heavy, result, said}.
func _bout(n: int, how: String) -> Array:
	while String(_aldric()["state"]) != "idle" or a.is_down():
		await physics_frame
	a.vitals.reset()
	lv.world.teleport_player(a, (_aldric()["pos"] as Vector3) + Vector3(0.0, 0.2, 1.9))
	await _phys(10)
	said.clear()
	ce.start_sparring_duel()
	var out: Array = []
	var was := ""
	var t := 0.0
	var wound := 0.0
	while t < 60.0 and bool(_aldric()["spar_active"]) and (out.size() < n or was in ["windup", "active"]):
		await physics_frame
		t += DT
		a.vitals.hp = a.vitals.max_hp
		a.vitals.stamina = a.vitals.max_stamina
		var f := _aldric()
		var st := String(f["state"])
		var d := (f["pos"] as Vector3) - a.global_position
		d.y = 0.0
		a.face_yaw = atan2(d.x, d.z)
		lv.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		if st == "windup" and was != "windup":
			wound = 0.0
			landed.clear()
			var row := {}
			for c: Dictionary in ce.get_lock_on_candidates(0):
				if String(c.get("id", "")) == "duelist_ser_aldric":
					row = c
			out.append({id = String(f["attack_id"]), windup = float(f["windup_sec"]), heavy = bool(row.get("heavy", false)), result = "missed", said = said.size()})
		wound += DT
		var now: Dictionary = out.back() if not out.is_empty() else {}
		var sweep := String(now.get("id", "")) == "sweep"
		var left := float(now.get("windup", 9.0)) - wound
		var move := Vector3.ZERO
		if sweep and st in ["windup", "active"] and how != "guard":
			if how == "back":
				move = -d.normalized() if wound > 0.25 else Vector3.ZERO
			elif left <= (0.12 if how == "parry" else 0.2) and not bool(now.get("done", false)):
				now["done"] = true
				if how == "parry":
					a.command(&"block", {"on": true})
				else:
					a.command(&"block", {"on": false})
					a.dodge(-d.normalized())
			elif not bool(now.get("done", false)):
				a.command(&"block", {"on": false})
		else:
			if a.fsm.state == ActionFSM.State.IDLE and how != "stand":
				a.command(&"block", {"on": true})
			move = d.normalized() if d.length() > 1.9 else Vector3.ZERO
		a.command(&"move", {"dir": move, "sprint": false})
		if not landed.is_empty() and not out.is_empty():
			now["result"] = landed.back()
		was = st
	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	a.command(&"block", {"on": false})
	_aldric()["spar_t"] = ValleyCombatEncounters.SPAR_MAX_S
	await _phys(20)
	return out


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var base := OS.get_user_data_dir().path_join("test_aldric_sweep")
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
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	lv.action_select_weapon_slot(1)
	await _phys(30)
	ce.duelist_said.connect(func(t: String, _w: bool) -> void: said.append(t))
	ce.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		if String(ev.get("attacker_id", "")) == "duelist_ser_aldric":
			landed.append(String(ev.get("result", ""))))
	var g := await _bout(6, "guard")
	var ids := g.map(func(q: Dictionary) -> String: return String(q.id))
	print("  the blows of a bout: %s" % str(g))
	_ok("SW1", ids == ["strike", "strike", "strike", "strike", "strike", "sweep"] and bool(g[5].heavy) and not bool(g[0].heavy) and float(g[5].windup) > float(g[0].windup) + 0.2, str(ids))
	_ok("SW4", said.filter(func(w: String) -> bool: return w.contains("wide one")).size() == 1 and g.size() > 5 and int(g[5].said) >= 1 and int(g[0].said) == 0, str(said))
	var s := await _bout(6, "stand")
	_ok("SW1", s.size() == 6 and s.all(func(q: Dictionary) -> bool: return String(q.id) == "strike"), "who only stands there is not shown it: %s" % str(s.map(func(q: Dictionary) -> String: return String(q.id))))
	var p := await _bout(6, "parry")
	var r := await _bout(6, "dodge")
	var b := await _bout(6, "back")
	var whole := g.size() == 6 and p.size() == 6 and r.size() == 6 and b.size() == 6
	_ok("SW2", whole and String(g[5].result) == "guard_broken" and String(g[0].result) in ["blocked", "parry"] and String(p[5].id) == "sweep" and String(p[5].result) == "guard_broken",
		"guard, parry: %s" % str([g, p].map(func(q: Array) -> Variant: return q.slice(-1))))
	_ok("SW3", whole and String(r[5].id) == "sweep" and String(r[5].result) in ["dodged", "missed"] and String(b[5].id) == "sweep" and String(b[5].result) in ["dodged", "missed"],
		"a roll, a step back: %s" % str([r, b].map(func(q: Array) -> Variant: return q.slice(-1))))
	var row := ce._brain.enemy("duelist_ser_aldric")
	var every: Variant = row.get("every")
	row.erase("every")
	var bare := await _bout(6, "guard")
	row["every"] = every
	_ok("SF", bare.size() >= 6 and bare.all(func(q: Dictionary) -> bool: return String(q.id) == "strike"), "planted, without it: %s" % str(bare.map(func(q: Dictionary) -> String: return String(q.id))))
	print("ALDRIC_SWEEP_SUMMARY: passed=%d failed=%d" % [_p, _f])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _phys(3)
	quit(1 if _f > 0 else 0)
