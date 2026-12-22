extends SceneTree
## combat.style = directional, end to end on real bodies: the setting reaches a live fighter, the mouse picks the side of a
## blow and of a guard, a guard stops only what comes at its side, a foe reads or guesses, and the raised guard is seen on
## the side it meets, in third and first person, with sound wrists.
## Run: godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_directional_live.gd   (exit = failed)

const DT := 1.0 / 60.0
const Fit := preload("res://rig/tests/test_weapon_fit.gd")
const SIDES: Array[StringName] = [&"left", &"right", &"overhead", &"thrust"]

var _n := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_bad += 1
	print("  %s %s" % ["ok    " if ok else "FAILED", what])


func _run() -> void:
	_input()
	var stage := Node3D.new()
	root.add_child(stage)
	await _setting(stage)
	_guard_rule(stage)
	_foes()
	_poses(stage)
	_view(stage)
	stage.queue_free()
	await process_frame
	print("DIRECTIONAL LIVE: %d checks, %d failed" % [_n, _bad])
	quit(_bad)


func _input() -> void:
	var ci := CombatInput.new(&"directional")
	ci.mouse(Vector2(-20, 0))
	var o := ci.poll(DT, false, true)
	_check(o.size() == 1 and o[0][1].dir == &"left", "mouse left and block: the left is guarded (%s)" % str(o))
	for i in 12:
		ci.poll(DT, false, true)
	ci.mouse(Vector2(7, 0))
	o = ci.poll(DT, false, true)
	_check(o.is_empty(), "a small drift does not turn a guard that is up (%s)" % str(o))
	ci.mouse(Vector2(0, -20))
	o = ci.poll(DT, false, true)
	_check(o.size() == 1 and o[0][1].dir == &"overhead", "a flick up turns it (%s)" % str(o))
	var ca := CombatInput.new(&"directional")
	ca.mouse(Vector2(20, 0))
	o = ca.poll(DT, true, false)
	for i in 10:
		ca.poll(DT, true, false)
	ca.mouse(Vector2(-30, 0))
	var o2 := ca.poll(DT, true, false)
	_check(o[0][1].dir == &"right" and o2.size() == 1 and o2[0][0] == &"attack_retarget" and o2[0][1].dir == &"left", "a held blow turns from right to left (%s, %s)" % [str(o), str(o2)])
	for i in 20:
		ca.poll(DT, true, false)
	ca.mouse(Vector2(0, -30))
	_check(ca.poll(DT, true, false).is_empty(), "once it is a heavy one it does not")
	_check(CombatRules.guard_side(&"right") == &"left" and CombatRules.guard_side(&"left") == &"right" and CombatRules.guard_side(&"thrust") == &"thrust",
		"a cut from his right comes at your left")


func _setting(stage: Node3D) -> void:
	var store := ClientPrefsStore.new(true)
	var a := RigWorld.spawn_actor(stage, Vector3(20, 0, 0), 0.0, StandardMaterial3D.new(), null, RigParts.villager(), &"blade")
	a.slot = 0
	var pc := PlayerController.new()
	stage.add_child(pc)
	pc.attach(a, null, 0, {"prefs_store": store})
	_check(a.input_style == &"simple", "a new player fights in the simple style")
	store.set_pref(0, "gameplay.combat_style", "directional")
	pc.apply_client_prefs()
	await process_frame
	_check(pc.combat.style == &"directional" and a.input_style == &"directional", "the setting changed in play reaches his hands and his body (%s, %s)" % [pc.combat.style, a.input_style])
	store.set_pref(0, "gameplay.directional_assist", 1.0)
	pc.apply_client_prefs()
	_check(is_equal_approx(a.guard_assist, 1.0), "so does how often his guard turns by itself (%.2f)" % a.guard_assist)
	store.set_pref(0, "gameplay.combat_style", "simple")
	pc.apply_client_prefs()
	_check(a.input_style == &"simple", "and back")
	pc.queue_free()
	a.queue_free()
	await process_frame


func _guard_rule(stage: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	var hero := RigWorld.spawn_actor(stage, Vector3(40, 0, 0), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	hero.slot = 0
	hero.input_style = &"directional"
	hero.config = hero.config.duplicate()
	hero.config["combat.directional_assist"] = 0.0
	var foe := RigWorld.spawn_actor(stage, Vector3(40, 0, 2), PI, mat, mat, GearLayers.hero_desc(&"knight"), &"blade")
	var push := Vector3(0, 0, -1)
	for swing: StringName in [&"right", &"left", &"overhead", &"thrust"]:
		for side: StringName in SIDES:
			hero.vitals.hp = 500.0
			hero.vitals.stamina = 500.0
			hero.fsm.state = ActionFSM.State.IDLE
			hero._set_block(true, side)
			hero._block_t = 9.0
			var res := hero.receive_hit({attacker = foe, attacker_id = foe.actor_id, target = hero, target_id = hero.actor_id, zone = &"torso", push = push, dir = push,
				kind = &"swing", swing = swing, style = &"simple", family = &"blade", heavy = false, damage = 10.0, knock = 0.0, poise = 0.0, point = hero.global_position + Vector3.UP, dtype = "cut"})
			var want := &"blocked" if CombatRules.guard_side(swing) == side else &"hit"
			_check(res == want, "his %s cut on a guard at the %s: %s" % [swing, side, res])
	hero.vitals.hp = 500.0
	hero.vitals.stamina = 500.0
	hero.fsm.state = ActionFSM.State.IDLE
	hero._set_block(true, &"overhead")
	hero._block_t = 9.0
	var bite := hero.receive_hit({attacker = null, attacker_id = 0, target = hero, target_id = hero.actor_id, zone = &"torso", push = push, dir = push, kind = &"swing",
		swing = &"thrust", style = &"simple", family = &"fist", heavy = false, damage = 6.0, knock = 0.0, poise = 0.0, point = hero.global_position + Vector3.UP, dtype = "pierce"})
	_check(bite == &"blocked", "a beast's leap has no side: any raised guard meets it (%s)" % bite)
	# The barrow's bones have no actor of their own; their cuts have a side all the same (DungeonBestiary._blow).
	for side: StringName in [&"left", &"right", &"overhead"]:
		hero.fsm.state = ActionFSM.State.IDLE
		hero._set_block(true, CombatRules.guard_side(side))
		hero._block_t = 9.0
		var bones := {attacker = null, attacker_id = 0, target = hero, target_id = hero.actor_id, zone = &"torso", push = push, dir = push, kind = &"swing",
			foe_id = "bones", swing = side, sided = true, style = &"simple", family = &"fist", heavy = false, damage = 6.0, knock = 0.0, poise = 0.0, point = hero.global_position + Vector3.UP, dtype = "cut"}
		hero._rival_clock = -INF
		var met := hero.receive_hit(bones.duplicate())
		hero.fsm.state = ActionFSM.State.IDLE
		hero._set_block(true, &"thrust")
		hero._block_t = 9.0
		var past := hero.receive_hit(bones.duplicate())
		_check(met == &"blocked" and past == &"hit", "the bones' %s cut is stopped on its side (%s) and nowhere else (%s)" % [side, met, past])
	# Two at once: the side belongs to the one he is fighting; the other's blow meets any raised guard.
	for locked: bool in [false, true]:
		hero._rival_seen = ""
		hero._rival_clock = -INF
		hero.rival_at = Vector3(40, 0, 2) if locked else Vector3.INF
		var by := func(id: String, x: float, side: StringName) -> StringName:
			hero.vitals.hp = 500.0
			hero.vitals.stamina = 500.0
			hero.fsm.state = ActionFSM.State.IDLE
			hero._set_block(true, side)
			hero._block_t = 9.0
			return hero.receive_hit({attacker = null, attacker_id = 0, foe_id = id, from = Vector3(x, 0, 2), target = hero, target_id = hero.actor_id, zone = &"torso", push = push, dir = push, kind = &"swing",
				swing = &"left", sided = true, style = &"simple", family = &"fist", heavy = false, damage = 6.0, knock = 0.0, poise = 0.0, point = hero.global_position + Vector3.UP, dtype = "cut"})
		var got := [by.call("a", 40.0, &"overhead"), by.call("b", 41.5, &"overhead"), by.call("a", 40.0, &"overhead"), by.call("a", 40.0, &"right")]
		_check(got == [&"hit", &"blocked", &"hit", &"blocked"], "against two, %s: the side counts against his man alone (%s)" % ["locked" if locked else "unlocked", str(got)])
	hero.rival_at = Vector3.INF
	var sides := {}
	for i in 60:
		sides[OccupantBody.side_of({"species": "skeleton", "id": "sk_%d" % (i % 4)}, i)] = true
	_check(sides.size() == 3 and OccupantBody.side_of({"species": "giant_spider", "id": "sp"}, 1) == &"", "bones cut from three sides, a spider from none (%s)" % str(sides.keys()))
	hero.queue_free()
	foe.queue_free()


func _foes() -> void:
	var slow := 0
	var fast := 0
	for i in 400:
		slow += 1 if CombatRules.npc_guards(&"left", 0.6, 0.5, &"", i) else 0
		fast += 1 if CombatRules.npc_guards(&"left", 0.15, 0.5, &"", i) else 0
	_check(slow == 400, "a slow wind-up is read every time")
	_check(fast > 60 and fast < 150, "a quick one is guessed: %d of 400 stopped" % fast)
	_check(CombatData.direction_bias(&"heavy", &"thrust") < 0.6 and CombatData.direction_bias(&"blade", &"overhead") > 1.0, "the side of a blow changes what it does")


## Every kit's four guards: the weapon (or board) is on its side, wrists sound, arms out of the chest, nothing through the board.
func _poses(stage: Node3D) -> void:
	var fit := Fit.new()
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	for kit: Array in [["arming_sword", ""], ["rondel_dagger", ""], ["flanged_mace", ""], ["bastard_longsword", ""], ["great_dane_axe", ""], ["lucerne_warhammer", ""], ["halberd", ""],
			["ash_spear", ""], ["arming_sword", "heater_shield"], ["arming_sword", "kite_shield"], ["arming_sword", "buckler"]]:
		var held: Array = fit._arm(actor, kit[0], kit[1])
		var item: Node3D = held[0]
		var sh: Node3D = held[1]
		actor.fsm.set_block(true)
		var at := {}
		var name: String = kit[0] if kit[1] == "" else kit[1]
		for side: StringName in SIDES:
			actor.anim.guard_side = side
			var worst := 0.0
			for i in 40:
				actor.fsm.tick(DT)
				actor._pose(actor.anim.evaluate(DT))
				for s: String in ["r", "l"]:
					worst = maxf(worst, rad_to_deg((actor.rig.bones[StringName("lower_arm_" + s)] as Node3D).global_basis.y.angle_to((actor.rig.bones[StringName("hand_" + s)] as Node3D).global_basis.y)))
			var tip := (item.get_node("Tip") as Node3D).global_position
			var base := (item.get_node("Base") as Node3D).global_position
			at[side] = (sh.get_node("ShieldCenter") as Node3D).global_position if sh != null else (tip + base) * 0.5
			_check(worst <= 80.0, "%s guard %s: wrists %.0f deg at most (80)" % [name, side, worst])
			if sh != null:
				_check(not fit._crosses(item, sh), "%s guard %s: the sword is clear of the board" % [name, side])
		_check(at[&"left"].x - at[&"right"].x > 0.15, "%s: left and right guards stand %.2f m apart" % [name, at[&"left"].x - at[&"right"].x])
		_check(at[&"overhead"].y - at[&"thrust"].y > 0.15, "%s: the high guard is %.2f m over the low one" % [name, at[&"overhead"].y - at[&"thrust"].y])
		actor.fsm.set_block(false)
		actor.anim.guard_side = &""
		for i in 40:
			actor.fsm.tick(DT)
			actor._pose(actor.anim.evaluate(DT))
		_check(actor.anim._side_w.is_empty(), "%s: nothing of the side guard is left when it is lowered" % name)
	fit.free()
	actor.queue_free()


## Through his own eyes: the four holds differ and stay out of the middle of the view.
func _view(_stage: Node3D) -> void:
	for kit: StringName in [&"one_hand", &"two_hand"]:
		for side: StringName in SIDES:
			var h := ViewStances.hold(kit, &"arming_sword" if kit == &"one_hand" else &"bastard_longsword", &"block", 0.85, side)
			var near := INF
			for i in 21:
				var p: Vector3 = h.grip + h.blade * 0.85 * float(i) / 20.0
				if p.z < -0.05:
					near = minf(near, Vector2(p.x / -p.z, p.y / -p.z).length() / (2.0 * ViewStances.TY))
			_check(near > 0.06, "%s guard %s: the blade passes %.2f of the height from the aim point" % [kit, side, near])
