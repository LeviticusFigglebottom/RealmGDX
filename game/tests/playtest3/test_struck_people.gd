extends SceneTree
## Belorgard's people can be struck (TownFighters; lane people, 29 December). From New Journey, with the attack key.
##   SP1  a first light blow, not locked: no harm. They start back from it, turn to him and say so; nothing is recorded. The body is
##        that same person's (name, face, clothes, place), and there is one of them, not two. PLANTED: the rule off, and it wounds
##   SP2  the second within ten seconds lands: an Assault, one for the quarrel; the timid run home, the bold strike back
##   SP3  locked on, the first blow lands
##   SP4  a child is never a target and never on the lock's list
##   SP5  a foe at him: five blows with a townsman before him harm nobody of the town
##   SP6  at no health they go down, alive; they get up, and the figure goes on with its day
##   godot --headless --path game --script res://tests/playtest3/test_struck_people.gd

const LJ := preload("res://tests/life/life_journey.gd")

var fails := 0
var v: LivingValley = null
var tf: TownFighters = null
var res: ValleyResidents = null
var used: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	if not good:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _assaults() -> int:
	return (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "Assault").size()


## A grown resident out of doors nobody has touched yet, nearest first; `bold`: one who strikes back (1), who does not (0), either (-1).
func _somebody(bold := -1) -> ValleyResidents.Agent:
	var at := v.player_actor.global_position
	var best: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in res.agents:
		if a.age == "child" or a.key in used or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or a.hidden_as_duelist or res.external_hold.has(a.eid):
			continue
		if bold >= 0:
			var tr: Array = v.session.deeds.store.persons[tf._pid(a)].traits if tf._pid(a) != 0 else [0, 0, 0, 0, 0, 0, 0, 0]
			var is_bold := tf._is_guard(a) or int(tr[0]) >= 30 or int(tr[7]) >= 50
			if is_bold != (bold == 1):
				continue
		if best == null or a.pos.distance_to(at) < best.pos.distance_to(at):
			best = a
	if best != null:
		used.append(best.key)
	return best


func _before(a: ValleyResidents.Agent, m := 1.25) -> void:
	for k in 8:
		var way := Vector3(sin(a.yaw + k * TAU / 8.0), 0.0, cos(a.yaw + k * TAU / 8.0))
		LJ.stand(v, a.pos + way * m, a.pos)
		await _physics(3)
		var p := v.player_actor.global_position
		if Vector2(p.x - a.pos.x, p.z - a.pos.z).length() < m + 0.4 and String(v._pick_melee_target(3.0, -1.0).get("id", TownFighters._id(a.eid))) == TownFighters._id(a.eid):
			break
	LJ.face(v, a.pos)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI          # the lens behind him: he faces where he looks
		v.player_ctrl.cam_pitch = 0.0
	await _physics(2)


func _blow() -> void:
	v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina
	Input.action_press(&"attack")
	await _physics(3)
	Input.action_release(&"attack")
	for _i in 120:
		await _physics(1)
		if v.player_actor.fsm.state == ActionFSM.State.IDLE:
			break


func _hp(a: ValleyResidents.Agent) -> float:
	var r := tf.row_of(a.key)
	return float(r["f"]["hp"]) / float(r["f"]["max_hp"]) if not r.is_empty() else 1.0


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "struck_people")
	v = j.get("v")
	if not bool(j.ok):
		ok("SP0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	tf = v.town_fighters()
	res = v.ai_director.residents
	await _warned()
	await _locked()
	_children()
	await _with_a_foe()
	await _down_and_up()
	await LJ.finish(self, j)
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _warned() -> void:
	var a := _somebody(0)
	if a == null:
		ok("SP1", false, "somebody is out of doors")
		return
	await _before(a)
	var was := a.pos
	var n0 := _assaults()
	await _blow()
	var r := tf.row_of(a.key)
	ok("SP1", not r.is_empty() and tf.warnings == 1, "the lifted blade is seen by %s" % a.speaker, [v.player_actor.global_position.distance_to(a.pos), tf.warnings, v.player_actor.fsm.state])
	if r.is_empty():
		return
	var f: Dictionary = r["f"]
	var actor := f["actor"] as EncounterActor
	var hero := v.player_actor.global_position
	var to := atan2(hero.x - a.pos.x, hero.z - a.pos.z)
	ok("SP1", is_equal_approx(_hp(a), 1.0) and _assaults() == n0, "the first light blow does no harm and is no crime", [_hp(a), _assaults() - n0])
	ok("SP1", was.distance_to(a.pos) > 0.5 and absf(angle_difference(a.yaw, to)) < 0.35 and tf.last_said != "", "they start back, turn to him and speak", [was.distance_to(a.pos), rad_to_deg(angle_difference(a.yaw, to)), tf.last_said])
	var look := actor.rig.desc.get("look") as NpcLook
	var again := res.look_again(a)
	var same := look != null and str([look.seed, look.body, look.face, look.slots]) == str([again.seed, again.body, again.face, again.slots])
	ok("SP1", same and String(f["display_name"]) == a.speaker and actor.visible and (a.rig == null or not a.rig.visible), "the same person, and once only", [f["display_name"], a.rig != null and a.rig.visible])
	await _before(a)
	await _blow()
	ok("SP2", _hp(a) < 1.0 and _assaults() == n0 + 1, "the second blow lands and is an Assault", [_hp(a), _assaults() - n0])
	ok("SP2", String(r["going"]) == "home" and not bool(f["aggro"]), "the timid run home", [r["going"], f["state"]])
	f["hp"] = f["max_hp"]
	var from: Vector3 = f["pos"]
	await _physics(60)
	ok("SP2", tf.row_of(a.key).is_empty() or from.distance_to(f["pos"]) > 1.5, "and they get away on their own feet", from.distance_to(f["pos"]))
	var b := _somebody(1)
	if b == null:
		print("OPEN SP2 nobody bold is out of doors")
	else:
		await _before(b)
		await _blow()
		await _before(b)
		await _blow()
		var rb := tf.row_of(b.key)
		ok("SP2", not rb.is_empty() and bool(rb["f"]["aggro"]) and _assaults() == n0 + 2, "the bold strike back; one Assault a quarrel", [b.speaker, _assaults() - n0])
		if not rb.is_empty():
			rb["f"]["aggro"] = false
			tf._step_out(rb, false)
	var c := _somebody()
	if c != null:
		TownFighters.planted_all_meant = true
		await _before(c)
		await _blow()
		TownFighters.planted_all_meant = false
		ok("SP1", _hp(c) < 1.0, "PLANTED: with the rule off the first blow wounds", _hp(c))
	_clear()


func _clear() -> void:
	for e: int in tf.rows.keys():
		tf._step_out(tf.rows[e], false)
	tf._warned.clear()


func _locked() -> void:
	var a := _somebody()
	if a == null:
		ok("SP3", false, "somebody is out of doors")
		return
	await _before(a)
	v.player_ctrl.lock.target_id = TownFighters._id(a.eid)
	await _blow()
	ok("SP3", _hp(a) < 1.0, "locked on, the first blow lands", [_hp(a), v.player_ctrl.lock.target_id])
	v.player_ctrl.lock.clear()
	_clear()


func _children() -> void:
	var kids := res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.age == "child")
	var took: Array = []
	var ids: Array = []
	for a: ValleyResidents.Agent in kids:
		var phase := a.phase
		a.phase = ValleyResidents.PH_AT
		LJ.stand(v, a.pos + Vector3(0.0, 0.0, 1.0), a.pos)
		if tf._before(v.player_actor, TownFighters._id(a.eid)) == a:
			took.append(a.key)
		for r: Dictionary in v._lock_on_candidates(0):
			if String(r["id"]) == TownFighters._id(a.eid):
				ids.append(a.key)
		a.phase = phase
	ok("SP4", not kids.is_empty() and took.is_empty() and ids.is_empty(), "no child of %d is a target or on the lock's list" % kids.size(), [took, ids])


func _with_a_foe() -> void:
	var a := _somebody()
	if a == null:
		ok("SP5", false, "somebody is out of doors")
		return
	await _before(a)
	var hero := v.player_actor.global_position
	var enc := v.combat_encounters
	var foe := enc.spawn_battle_fighter({"id": "sp5_foe", "brain_id": "bandit_skirmisher", "kind": "bandit", "display_name": "Raider", "faction": "bandits",
		"side": "b", "archetype": "falchion", "hp": 900.0, "pos": hero + (hero - a.pos).normalized() * 4.0})
	foe["aggro"] = true
	var h0 := {}
	for x: ValleyResidents.Agent in res.agents:
		h0[x.key] = _hp(x)
	for _i in 5:
		foe["pos"] = hero + (hero - a.pos).normalized() * 4.0
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		await _before(a)
		await _blow()
	var hurt := res.agents.filter(func(x: ValleyResidents.Agent) -> bool: return _hp(x) < float(h0[x.key]))
	ok("SP5", hurt.is_empty() and tf.row_of(a.key).is_empty(), "five blows before a townsman, a foe at his back: nobody of the town harmed", hurt.map(func(x: ValleyResidents.Agent) -> String: return x.key))
	enc.remove_battle_fighter("sp5_foe")
	_clear()


func _down_and_up() -> void:
	var a := _somebody(0)
	if a == null:
		print("OPEN SP6 nobody left out of doors")
		return
	await _before(a)
	await _blow()
	var r := tf.row_of(a.key)
	if r.is_empty():
		ok("SP6", false, "a body for %s" % a.speaker)
		return
	r["f"]["hp"] = 1.0
	await _before(a)
	await _blow()
	var actor := r["f"]["actor"] as EncounterActor
	var alive := (int(v.session.deeds.store.persons[tf._pid(a)].flags) & PeopleEnums.P_ALIVE) != 0
	ok("SP6", String(r["f"]["state"]) == "floored" and actor.is_down() and alive, "at no health they lie on the ground, alive", [r["f"]["state"], r["f"]["hp"]])
	r["f"]["state_t"] = TownFighters.DOWN_S
	await _physics(4)
	ok("SP6", not actor.is_down() and String(r["going"]) == "home", "they come to and go home", [r["f"]["state"], r["going"]])
	r["f"]["pos"] = res.places.ground(res.places.home(String(a.person.get("home", "")))["door"] as Vector2)
	r["f"]["way_i"] = 999
	await _physics(4)
	ok("SP6", tf.row_of(a.key).is_empty() and a.phase == ValleyResidents.PH_INDOORS and not res.external_hold.has(a.eid) and not is_instance_valid(actor), "behind the door the figure goes on with its day", [a.phase])
