extends SceneTree
## The friendly bout ends when it is over, and a shield is worth holding (QA playtest 2). In the live valley, against Ser
## Aldric's own blows:
##   GD1  a whole bout's ten blows on a heater held to them cost at most 15 health, and stamina; the same on each shield
##   GD2  the sword alone lets more through than any shield; no guard takes them all
##   GD3  a guard with no stamina left breaks; a shield slung on the back stops nothing
## godot --headless --path game --script res://scenes/valley/tests/test_bout_and_guard.gd

const BLOWS := 10
const BLOW := 21.0               # Ser Aldric's heavier cuts, unarmoured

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


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var base := OS.get_user_data_dir().path_join("test_bout_and_guard")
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
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	ce.set_duelist_present(true)
	await _guards()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	for i in 5:
		await process_frame
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _stand() -> void:
	var at: Vector3 = _aldric()["pos"]
	lv.world.teleport_player(a, at + Vector3(0.0, 0.2, 1.7))
	a.face_yaw = PI
	await _phys(5)


## BLOWS of BLOW on the raised guard, one at a time with the wind back: {lost, stamina, results}.
func _take(shield_id: String, guard := true, stamina := -1.0) -> Dictionary:
	a.rig.hold(&"weapon_l", WeaponMeshFactory.build_shield_item(shield_id, WeaponMeshFactory.map_shield_id_to_kind(shield_id)) if shield_id != "" else null)
	a.vitals.reset()
	var lost := 0.0
	var spent := 0.0
	var how := {}
	for i in BLOWS:
		a.fsm.revive()
		a.vitals.hp = a.vitals.max_hp
		a.vitals.stamina = a.vitals.max_stamina if stamina < 0.0 else stamina
		a.fsm.set_block(guard)
		a._block_t = 99.0
		var st0 := a.vitals.stamina
		var dir := -(a.global_basis.z)
		var r := a.receive_hit({attacker = null, attacker_id = 99, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = a.global_position,
			from = a.global_position - dir, dir = dir, push = dir, swing = &"right", heavy = false, family = &"blade", kind = &"swing", style = &"simple",
			stance = &"guard", from_back = false, damage = BLOW, dtype = "cut", knock = 0.0, poise = 5.0})
		how[r] = int(how.get(r, 0)) + 1
		lost += a.vitals.max_hp - a.vitals.hp
		spent += st0 - a.vitals.stamina
	a.vitals.reset()
	a.fsm.revive()
	return {"lost": lost, "stamina": spent, "how": how}


func _guards() -> void:
	await _stand()
	a.input_style = &"simple"
	var worst := 0.0
	for id: String in ["shd.heater", "shd.round", "shd.tower", "shd.buckler"]:
		var r := _take(id)
		worst = maxf(worst, r.lost)
		_ok("GD1", float(r.lost) <= 15.0 and int((r.how as Dictionary).get(&"blocked", 0)) == BLOWS and float(r.stamina) > 60.0, "%s: ten blows of %.0f cost %.1f health and %.0f stamina" % [id, BLOW, r.lost, r.stamina])
	var sword := _take("")
	_ok("GD2", float(sword.lost) > worst * 2.0, "the sword alone lets %.1f through" % sword.lost)
	var bare := _take("shd.heater", false)
	_ok("GD2", float(bare.lost) > 200.0, "planted: no guard, %.1f" % bare.lost)
	var tired := _take("shd.heater", true, 5.0)
	_ok("GD3", int((tired.how as Dictionary).get(&"guard_break", 0)) == BLOWS, "without stamina the guard breaks: %s" % tired.how)
	a.rig.hold(&"weapon_l", WeaponMeshFactory.build_shield_item("shd.heater", "heater_shield"))
	var on_arm := a.arm_shield()
	a.rig.sling(&"bow_draw")
	_ok("GD3", not on_arm.is_empty() and a.arm_shield().is_empty(), "slung on the back it is no guard")
	a.rig.sling(&"")
	lv.action_select_weapon_slot(1)
