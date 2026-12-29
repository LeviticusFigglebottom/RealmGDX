extends SceneTree
## A spear set against a charge (Brace, data/combat/brace.json).
##   BR1  a wolf's spring onto a set point: stopped, hurt, thrown down, the hero whole; from the side, too late, walking, with a
##        sword or with no guard: none of it
##   BR2  the boar of the wilds: it paws, runs straight, and the same five answers; a step aside is one too
##   BR3  a goblin's lunge
##   BR4  a ridden horse at a braced man on foot
##   BR5  a spearman of the wilds, and one of the valley, against a mounted player: seen in time she is stopped and he is struck hard
##        enough to be thrown; past him, too late or at a walk nothing
##   BR6  it costs wind, more with a charge on its way; the player is told once, and not when he knew
##   PF   planted: with Brace off every one of these goes through
## Run: godot --headless --path game --script res://combat/tests/test_brace.gd

const DT := 1.0 / 60.0
const Stage := preload("res://mounts/tests/saddle_stage.gd")
const HOW: Array[String] = ["set", "side", "late", "walk", "sword", "none"]

var _p := 0
var _f := 0
var _md: MonsterData = null
var _mat := StandardMaterial3D.new()
var _caught := 0
var _told := 0


class Ground extends Node3D:
	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0
	func is_walkable(_at: Vector3) -> bool:
		return true


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _hero(at: Vector3, weapon := "ash_spear") -> RigActor:
	var a := RigWorld.spawn_actor(root, at, 0.0, _mat, _mat, GearLayers.hero_desc(&"soldier"), &"blade")
	a.slot = 0
	a.standalone = false
	a.weapon = GearHolds.make(weapon)
	a.rig.hold(&"weapon_r", a.weapon)
	a.set_weapon_stance(&"polearm" if weapon == "ash_spear" else &"blade_1h")
	_caught = 0
	_told = 0
	a.anim_event.connect(func(kind: StringName, info: Dictionary) -> void: _caught += int(kind == &"block_impact" and info.get("result", &"") == &"braced"))
	a.brace_wanted.connect(func() -> void: _told += 1)
	return a


func _face(a: RigActor, to: Vector3, off := 0.0) -> void:
	a.face_yaw = atan2(to.x - a.global_position.x, to.z - a.global_position.z) + off
	a.rotation.y = a.face_yaw


## The hero's tick for one way of meeting a charge. `runs`: it is all but on him (a man too late puts up his guard now).
func _meet(a: RigActor, at: Vector3, how: String, foe: Vector3, runs: bool) -> void:
	var guard := how != "none" and (how != "late" or runs)
	if guard != (a.fsm.state == ActionFSM.State.BLOCK):
		a._set_block(guard, &"")
	a.move_dir = a.global_basis.x if how == "walk" else Vector3.ZERO
	a.tick(DT)
	a.global_position = at
	_face(a, foe, PI * 0.5 if how == "side" else 0.0)


## One wolf springs at him.
func _wolf(how: String) -> Dictionary:
	var enc := ValleyCombatEncounters.new()
	root.add_child(enc)
	enc.build_encounters(null, 7, false)
	var w: Dictionary = {}
	for o: Dictionary in enc._wolves.duplicate():
		enc._brain_init(o)
		if String(o["role"]) == "runner":
			w = o
		else:
			enc._wolves.erase(o)                   # (dead ones would send the last one home)
	var at := (w["pos"] as Vector3) + Vector3(0, 0, 6.0)
	var a := _hero(at, "arming_sword" if how == "sword" else "ash_spear")
	var had := float(w["hp"])
	var t := 0.0
	var sprang := false
	var down := false
	var wind := a.vitals.stamina
	while t < 30.0:
		var st := String(w["state"])
		if sprang and not st in ["windup", "active"]:
			break
		sprang = sprang or st == "active"
		_meet(a, at, how, w["pos"], st == "active")
		wind = a.vitals.stamina
		enc.set_player_targets([{"slot": 0, "actor": a}])
		enc.tick_encounters(DT, at, false, false, false)
		t += DT
	down = String(w["state"]) in ["staggered", "defeated"] or not bool(w["alive"])
	var out := {"sprang": sprang, "caught": _caught, "hurt": had - float(w["hp"]), "down": down, "hero": a.vitals.max_hp - a.vitals.hp, "cost": wind - a.vitals.stamina, "told": _told}
	enc.prepare_for_teardown()
	root.remove_child(enc)
	enc.free()
	a.free()
	return out


func _lair(species: String, at: Vector3, many := 1) -> WildBestiary:
	var ground := Ground.new()
	root.add_child(ground)
	var b := WildBestiary.new()
	root.add_child(b)
	var bodies: Array = []
	for i in many:
		bodies.append({"species": species, "pos": at, "yaw": PI, "leads": false})
	b.setup_wild(ground, "t", bodies, at, 7, false, _md)
	b.set_meta(&"ground", ground)
	return b


func _raze(b: WildBestiary) -> void:
	(b.get_meta(&"ground") as Node).free()
	b.free()


## A body of the wilds comes at him: the boar's run, the goblin's leap. `how` "aside": he steps out of its way as it runs.
func _beast(species: String, off_m: float, how: String) -> Dictionary:
	var at := Vector3(500, 0, 500)
	var b := _lair(species, at + Vector3(0, 0, off_m))
	var rec: Dictionary = b.occupants[0]
	rec.awake = true
	var a := _hero(at, "arming_sword" if how == "sword" else "ash_spear")
	var ai: MonsterAI = rec.ai
	var had := ai.hp
	var t := 0.0
	var ran := false
	var warned := 0.0
	var out := {}
	var got: Array = []
	b.enemy_attack_resolved.connect(func(ev: Dictionary) -> void: got.append(ev))
	while t < 25.0:
		var charging := rec.has("charge") or bool(rec.get("lunging", false))
		var run_s := float(rec.charge.run_s) if rec.has("charge") else OccupantBody.STRIKE_S
		var runs := charging and float(rec.hold_t) <= run_s + DT
		if charging and not runs:
			warned += DT
		if runs and how == "aside" and not ran:
			at += Vector3(2.6, 0, 0)
		ran = ran or runs
		if ran and not charging and float(rec.hold_t) <= 0.0:
			break
		_meet(a, at, "none" if how == "aside" else how, b.cell_to_world(rec.cell), charging and float(rec.hold_t) <= 0.3)
		b.tick_combat(DT, [{"slot": 0, "actor": a}])
		t += DT
	out = {"ran": ran, "caught": _caught, "hurt": had - ai.hp, "reel": String(rec.reel_kind), "reel_s": float(rec.reel_t), "hero": a.vitals.max_hp - a.vitals.hp,
		"warned": warned, "last": String(got[-1].result) if not got.is_empty() else "", "off": b.cell_to_world(rec.cell).distance_to(at)}
	a.free()
	_raze(b)
	return out


func _five(id: String, what: String, run: Callable) -> void:
	var r := {}
	for how: String in HOW:
		r[how] = run.call(how)
		print("      %s, %s: %s" % [what, how, r[how]])
	_ok(id, int(r.set.caught) == 1 and float(r.set.hurt) > 15.0 and float(r.set.hero) <= 0.0, "%s runs onto the set point: it loses %.0f, he nothing" % [what, r.set.hurt])
	var clean := true
	for how: String in HOW:
		clean = clean and (how == "set" or (int(r[how].caught) == 0 and float(r[how].hurt) <= 0.0 and bool(r[how].get("ran", r[how].get("sprang", false)))))
	_ok(id, clean, "%s from the side, too late, walking, with a sword or no guard: it is not" % what)
	_ok(id, float(r.none.hero) > 0.0, "%s hurts the man with no guard (%.0f)" % [what, r.none.hero])
	Brace.on = false
	var off: Dictionary = run.call("set")
	Brace.on = true
	_ok("PF", int(off.caught) == 0 and float(off.hurt) <= 0.0, "planted, no brace: %s is not stopped" % what)


## A rider gallops along +z at a man on foot at `z` = 45, `aside` metres off her line. `man`: "wild" | "valley" | a way of _meet.
func _ride(man: String, aside := 0.0, sees_m := 99.0, sprint := true) -> Dictionary:
	var st := Stage.new()
	st.build(root, "ash_spear")
	var at := Vector3(aside, 0, 45.0)
	var b: WildBestiary = null
	var rec := {}
	var enc: ValleyCombatEncounters = null
	var f := {}
	var a: RigActor = null
	if man == "wild":
		b = _lair("bandit", at, 40)                 # the poacher among them carries the spear
		for o: Dictionary in b.occupants:
			o.alive = false
			if rec.is_empty() and _weapon_of(o) == "ash_spear":
				rec = o
		if rec.is_empty():
			_ok("BR5", false, "no man with a spear among forty")
			rec = b.occupants[0]
		rec.alive = true
	elif man == "valley":
		enc = ValleyCombatEncounters.new()
		root.add_child(enc)
		enc.build_encounters(null, 7, false)
		for o: Dictionary in enc._fighters:
			o["present"] = false
		f = enc.spawn_battle_fighter({"id": "pike", "display_name": "Pikeman", "kind": "soldier", "faction": "test", "role": &"guard", "gear_kit": &"outlaw", "archetype": "ash_spear",
			"material_tier": "iron", "shield_kind": "", "armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh", "hp": 85.0, "poise": 40.0, "attack_damage": 13.0,
			"attack_poise": 14.0, "move_speed": 3.0, "hostile": true, "pos": at, "patrol_points": [at], "person_seed": 9, "with_trail": false, "side": "b", "brain_id": "bandit_skirmisher"})
		f["yaw"] = PI
	else:
		a = _hero(at, "ash_spear")
	var top := 0.0
	var stopped := false
	var stood := false
	var hp := st.rider.hp
	var blow := {}
	var seat := MountGear.fall_check({}, 0.0, true)
	st.rider.hit_taken.connect(func(info: Dictionary) -> void: blow.merge(info, true))
	st.go(Vector3(0, 0, 1), sprint)
	st.rider.want_crouch = not sprint          # (held in to a walk: her plain trot is 6.4 m/s by now, and a charge)
	var t := 0.0
	while t < (14.0 if sprint else 44.0) and st.hb.global_position.z < 50.0:
		var was := st.hb.speed
		st.step()
		var near := st.hb.global_position.distance_to(at) < sees_m
		if b != null:
			rec.awake = near
			if near:
				b.tick_combat(DT, [{"slot": 0, "actor": st.rider}])
			stood = stood or float(rec.get("brace_t", 0.0)) > 0.0
		elif enc != null:
			if near:
				f["aggro"] = true
				f["state"] = "chase" if String(f["state"]) == "idle" else f["state"]
				enc.set_player_targets([{"slot": 0, "actor": st.rider}])
				enc.tick_encounters(DT, st.rider.global_position, false, false, false)
			stood = stood or (float(f.get("brace_t", 0.0)) > 0.0 and (f["actor"] as EncounterActor).fsm.state == ActionFSM.State.BLOCK)
		else:
			_meet(a, at, man, st.hb.global_position, st.hb.global_position.z > 41.5)
			Brace.stop_horse(st.hb, a)
		top = maxf(top, st.hb.speed)
		t += DT
		if was > 3.0 and st.hb.speed < 0.2:
			stopped = true
			break
	var stands := b.cell_to_world(rec.cell) if b != null else (f["pos"] as Vector3 if enc != null else at)
	var out := {"stopped": stopped, "at_m": stands.z - st.hb.global_position.z, "top": top, "lost": hp - st.rider.hp, "stood": stood, "blow": float(blow.get("damage", 0.0)),
		"thrown": not blow.is_empty() and bool(MountGear.fall_check({}, float(blow.damage), bool(blow.heavy)).thrown), "seat": seat.seat}
	if b != null:
		_raze(b)
	if enc != null:
		enc.prepare_for_teardown()
		root.remove_child(enc)
		enc.free()
	if a != null:
		a.free()
	st.free_all()
	return out


func _weapon_of(rec: Dictionary) -> String:
	return String(((PersonFoe.rows()[String(rec.species)] as Dictionary).get(DungeonBestiary._look_name(rec), {}) as Dictionary).get("weapon", ""))


func _run() -> void:
	await process_frame
	_md = MonsterData.new()
	_md.load_all()
	_ok("BR0", not Brace.arms("ash_spear").is_empty() and not Brace.arms("halberd").is_empty() and Brace.arms("falchion").is_empty() and Brace.arms("", "wpn.polearm.glaive").is_empty(),
		"a spear and a halberd can be set, a falchion and a glaive cannot")
	_five("BR1", "a wolf", _wolf)
	_ok("BR1", bool(_wolf("set").down), "and it is thrown down")
	_five("BR2", "the boar", func(how: String) -> Dictionary: return _beast("dire_boar", 13.0, how))
	var boar := _beast("dire_boar", 13.0, "set")
	_ok("BR2", boar.reel == "staggered" and float(boar.reel_s) > 1.0 and float(boar.warned) >= 0.9, "it reels for %.1f s; it had pawed the ground for %.2f s first" % [boar.reel_s, boar.warned])
	var aside := _beast("dire_boar", 13.0, "aside")
	_ok("BR2", bool(aside.ran) and float(aside.hero) <= 0.0 and float(aside.reel_s) > 0.8, "a step aside and it runs by (%s), and stands %.1f s" % [aside.last, aside.reel_s])
	_five("BR3", "a goblin", func(how: String) -> Dictionary: return _beast("goblin_tribe", 5.0, how))
	var horse := {}
	for how: String in ["set", "side", "walk", "none"]:
		horse[how] = _ride(how)
		print("      a horse, %s: %s" % [how, horse[how]])
	_ok("BR4", bool(horse.set.stopped) and float(horse.set.at_m) > 2.0 and bool(horse.set.thrown), "a horse at %.1f m/s stops %.1f m before him, her rider struck for %.0f" % [horse.set.top, horse.set.at_m, horse.set.blow])
	_ok("BR4", not horse.side.stopped and not horse.walk.stopped and not horse.none.stopped, "from the side, walking or with no guard she does not")
	for who: String in ["wild", "valley"]:
		var r := _ride(who)
		var by := _ride(who, 3.5)
		var late := _ride(who, 0.0, 5.0)
		var slow := _ride(who, 0.0, 99.0, false)
		print("      %s spearman: straight %s\n        past %s\n        late %s\n        slow %s" % [who, r, by, late, slow])
		_ok("BR5", bool(r.stood) and bool(r.stopped) and bool(r.thrown) and float(r.at_m) > 2.0 and float(r.at_m) < 4.5, "a %s spearman sets his point: she stops %.1f m off, the blow of %.0f throws him from a common saddle" % [who, r.at_m, r.blow])
		_ok("BR5", not by.stopped and not late.stopped and not slow.stopped, "%s: past him, seen too late or at %.1f m/s she is not stopped" % [who, slow.top])
		Brace.on = false
		var off := _ride(who)
		Brace.on = true
		_ok("PF", not off.stopped and not off.stood, "planted, no brace: the %s spearman does not stop her" % who)
	_cost()
	for i in 3:
		await process_frame
	print("BRACE_SUMMARY: passed=%d failed=%d" % [_p, _f])
	quit(1 if _f > 0 else 0)


func _cost() -> void:
	var at := Vector3(50, 0, 50)
	var spent := []
	for charge: bool in [false, true]:
		var a := _hero(at)
		a.vitals.stamina = 60.0
		var had := 0.0
		for i in 120:
			if i == 30:
				had = a.vitals.stamina
			if charge:
				Brace.coming(a)
			_meet(a, at, "set", at + Vector3(0, 0, 5), false)
		spent.append(had - a.vitals.stamina)
		if charge:
			_ok("BR6", _told == 1 and Brace.word("hint") != "", "caught unready he is told once what the spear is for: %s" % Brace.word("hint"))
			_told = 0
			a.brace_told = false
			Brace.coming(a)
			_ok("BR6", _told == 0, "with the point set already he is told nothing")
			var before := a.vitals.stamina
			Brace.caught(a, Vector3.FORWARD)
			_ok("BR6", before - a.vitals.stamina >= 13.9 and not Brace.firm(a), "a charge caught costs %.0f, and the point must be set again" % (before - a.vitals.stamina))
		a.free()
	_ok("BR6", float(spent[1]) > float(spent[0]) + 4.0, "1.5 s with a charge on its way cost %.1f of his wind, without one %.1f" % [spent[1], spent[0]])
