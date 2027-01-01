extends SceneTree
## Belorgard's people can be struck (TownFighters; lane people, 29 December). From New Journey, with the attack key.
##   SP1  a first light blow, not locked: no harm. They start back from it, turn to him and say so; nothing is recorded. The body is
##        that same person's (name, face, clothes, place), and there is one of them, not two. PLANTED: the rule off, and it wounds
##   SP2  the second within ten seconds lands: an Assault, one for the quarrel; the timid run home, the bold strike back
##   SP2b struck again as they run, the timid give up: they stand, strike nobody, and once he lets them be they run on home
##   SP3  locked on, the first blow lands
##   SP4  a child is never a target and never on the lock's list
##   SP9  fifty blows at a foe with four of the town about him: the foe is hit, they are not, and there is no crime
##   SP5  a foe at him: five blows with a townsman before him harm nobody of the town
##   SP6  at no health they go down, alive; they get up, and the figure goes on with its day
##   SP7  those who saw it: a bold friend helps (two at most), one runs for the watch when no guard was in earshot and the guard has
##        the warrant only when he is reached, a child gets away; every step on the way is one legs can do, and all go back after it
##   SP8  the guard comes on foot and fights while blows fall; hands down and standing, he stops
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


## `n` steps of the game, and the frame they are in to its end: on a slow box several steps fall into one frame, and to count
## frames was to wait five times as long there.
func _physics(n: int) -> void:
	var till := Engine.get_physics_frames() + n
	while true:
		await physics_frame
		await process_frame
		if Engine.get_physics_frames() >= till:
			return


func _assaults() -> int:
	return (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "Assault").size()


## A grown resident out of doors nobody has touched yet, nearest first; `bold`: one who strikes back (1), who does not (0), either (-1).
func _somebody(bold := -1) -> ValleyResidents.Agent:
	var at := v.player_actor.global_position
	var best: ValleyResidents.Agent = null
	var straw := v.combat_encounters.get_lock_on_candidates(0, false).filter(func(t: Dictionary) -> bool: return String(t["id"]).begins_with("dummy"))
	for a: ValleyResidents.Agent in res.agents:
		if straw.any(func(t: Dictionary) -> bool: return (t["point"] as Vector3).distance_to(a.pos) < 4.0):
			continue                     # a straw man at their side would take the blow
		if bool(v.world.landscape.call(&"in_tavern", a.pos)):
			continue                     # in the Flagon's own hall one is not out of doors, and Marta's first word would open her talk in the middle of it
		if a.age == "child" or a.key in used or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or a.hidden_as_duelist or res.external_hold.has(a.eid):
			continue
		if range(8).filter(func(k: int) -> bool: return _free_side(a, _side(a, k, 1.25))).size() < 3:
			continue                     # behind a stall or in a throng there is no place to strike them from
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


## Can he stand on this side of somebody and strike them? No wall, stall or straw man between the two, and nobody else where he would stand.
func _free_side(a: ValleyResidents.Agent, from: Vector3) -> bool:
	if v.player_actor.is_inside_tree() and HitSweeper.world_blocks(v.player_actor.get_world_3d().direct_space_state, from + Vector3.UP * 1.1, a.pos + Vector3.UP * 1.1, v.fight_shot_exclude(0)):
		return false
	return not res.agents.any(func(x: ValleyResidents.Agent) -> bool:
		return x != a and x.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and Vector2(x.pos.x - from.x, x.pos.z - from.z).length() < 0.9)


func _side(a: ValleyResidents.Agent, k: int, m: float) -> Vector3:
	return a.pos + Vector3(sin(a.yaw + k * TAU / 8.0), 0.0, cos(a.yaw + k * TAU / 8.0)) * m


func _before(a: ValleyResidents.Agent, m := 1.25) -> void:
	for k in 8:
		if not _free_side(a, _side(a, k, m)):
			continue                     # (the pick of the swing leaves them out behind a wall and says nothing: the blow would meet nobody)
		LJ.stand(v, _side(a, k, m), a.pos)
		await _physics(3)
		var p := v.player_actor.global_position
		LJ.face(v, a.pos)
		if Vector2(p.x - a.pos.x, p.z - a.pos.z).length() < m + 0.4 and tf._before(v.player_actor, "") == a and _free_side(a, p) \
				and String(v._pick_melee_target(3.0, -1.0).get("id", TownFighters._id(a.eid))) == TownFighters._id(a.eid):
			break                        # nobody else stands nearer in the way of this blow
	LJ.face(v, a.pos)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI          # the lens behind him: he faces where he looks
		v.player_ctrl.cam_pitch = 0.0
	await _physics(2)


## Before one who runs: where they will be when the blade comes down, not where they were when he lifted it.
func _in_their_way(a: ValleyResidents.Agent) -> void:
	var was := a.pos
	await _physics(6)
	var went := Vector3(a.pos.x - was.x, 0.0, a.pos.z - was.z)
	if went.length() < 0.1:
		await _before(a)
		return
	LJ.stand(v, a.pos + went.normalized() * (went.length() * 3.0 + 1.0), a.pos)
	LJ.face(v, a.pos)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
		v.player_ctrl.cam_pitch = 0.0
	await _physics(1)


func _blow(each := Callable()) -> void:
	v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina
	Input.action_press(&"attack")
	await _physics(3)
	Input.action_release(&"attack")
	for _i in 120:
		if each.is_valid():
			each.call()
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
	await _those_who_saw()
	await _the_watch()
	await _a_fight_among_them()
	await _beg()
	await LJ.finish(self, j)
	print("INFO the last change of bodies took %.1f ms" % tf.last_build_ms)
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
	print("INFO the change of bodies took %.1f ms" % tf.last_build_ms)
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
	ok("SP2", not ValleyTalk.of(v)._candidates().any(func(c: Dictionary) -> bool: return String(c["key"]) == a.key), "nobody asks them for a talk now")
	f["hp"] = f["max_hp"]
	var from: Vector3 = f["pos"]
	await _physics(60)
	ok("SP2", tf.row_of(a.key).is_empty() or from.distance_to(f["pos"]) > 1.5, "and they get away on their own feet", from.distance_to(f["pos"]))
	var b := _somebody(1)
	if b == null:
		print("OPEN SP2 nobody bold is out of doors")
	else:
		var n1 := _assaults()
		await _before(b)
		await _blow()
		await _before(b)
		await _blow()
		var rb := tf.row_of(b.key)
		ok("SP2", not rb.is_empty() and bool(rb["f"]["aggro"]) and _assaults() == n1 + 1, "the bold strike back; one Assault a quarrel",
			[b.speaker, _assaults() - n1, rb.get("f", {}).get("state", "no body"), rb.get("f", {}).get("aggro"), rb.get("told"), tf._warrant_key() == b.key, v.last_melee_swing.get("target_id", "nobody"), LJ.card_ids(v)])
		if not rb.is_empty():
			rb["f"]["aggro"] = false
			tf._step_out(rb, false)
	var c := _somebody()
	if c != null:
		TownFighters.planted_all_meant = true
		await _before(c)
		await _blow()
		TownFighters.planted_all_meant = false
		ok("SP1", _hp(c) < 1.0, "PLANTED: with the rule off the first blow wounds", [c.key, _hp(c), tf.row_of(c.key).get("f", {}).get("state", "no body"), c.pos.distance_to(v.player_actor.global_position), v.last_melee_swing])
	_clear()


func _clear() -> void:
	for e: int in tf.rows.keys():
		tf._step_out(tf.rows[e], false)
	tf._warned.clear()
	tf._foe_seen = -1000.0
	tf._blow_at = -1000.0            # (the watch of the part before comes to no blow of this one)


func _locked() -> void:
	var a := _somebody()
	if a == null:
		ok("SP3", false, "somebody is out of doors")
		return
	await _before(a)
	v.player_ctrl.lock.target_id = TownFighters._id(a.eid)
	await _blow()
	ok("SP3", _hp(a) < 1.0, "locked on, the first blow lands", [_hp(a), v.player_ctrl.lock.target_id, tf.row_of(a.key).get("f", {}).get("state", "no body"), tf.row_of(a.key).get("f", {}).get("meant"), a.pos.distance_to(v.player_actor.global_position), v.last_melee_swing])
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


## The way from `want` on round him where no wall, stall or post stands within a blade's reach: by one, fifty blows met wood.
func _open_side(hero: Vector3, want: Vector3) -> Vector3:
	var space := v.player_actor.get_world_3d().direct_space_state
	for i in 16:
		var to := want.rotated(Vector3.UP, TAU / 16.0 * float((i + 1) >> 1) * (1.0 if i % 2 == 0 else -1.0))
		var free := true
		for up: float in [0.5, 1.0, 1.5]:
			for aside: float in [-0.7, 0.0, 0.7]:
				var from := hero + Vector3.UP * up
				free = free and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + to * 2.6 + to.cross(Vector3.UP) * aside, 1)).is_empty()
		if free:
			return to
	print("INFO nowhere round him is it open")
	return want


## The thing itself: a foe before him with three of the town at the foe's sides and one behind him, and fifty blows.
func _a_fight_among_them() -> void:
	_clear()
	used.clear()
	var near: Array[ValleyResidents.Agent] = []
	for _i in 4:
		var x := _somebody()
		if x != null:
			near.append(x)
	if near.size() < 4:
		ok("SP9", false, "four are out of doors", near.size())
		return
	# On the open square, not where the first of them happens to stand: by (-16.2, -19.5) the row put the foe into a house's wall (its
	# collision 1.1 m before the hero's breast), and the wall stopped 20 of 25 blows, with the town about them or not (traced 30 December).
	LJ.stand(v, Vector3(0.0, 3.3, 4.0), Vector3(0.0, 3.3, 2.0))
	_place(near[0], Vector3(0.0, 3.3, 2.75))
	await _physics(4)
	var hero := v.player_actor.global_position
	var to: Vector3 = (near[0].pos - hero)
	to.y = 0.0
	to = _open_side(hero, to.normalized())
	var side := to.cross(Vector3.UP)
	var foe := v.combat_encounters.spawn_battle_fighter({"id": "sp9_foe", "brain_id": "bandit_skirmisher", "kind": "bandit", "display_name": "Raider",
		"faction": "bandits", "side": "b", "archetype": "falchion", "hp": 90000.0, "pos": hero + to * 1.5})
	foe["aggro"] = true
	var crimes := _assaults()
	var h0 := {}
	for x: ValleyResidents.Agent in res.agents:
		h0[x.key] = _hp(x)
	print("INFO SP9 stands at %s, before him %s" % [hero.snappedf(0.1), near.map(func(x: ValleyResidents.Agent) -> String: return x.key)])
	var hit := 0
	var missed := {}
	for k in 50:
		var hp0 := float(foe["hp"])
		foe["pos"] = hero + to * 1.5
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		_place(near[0], hero + to * 1.7 + side * 0.9)
		_place(near[1], hero + to * 1.7 - side * 0.9)
		_place(near[2], hero + to * 2.4)
		_place(near[3], hero - to * 1.0)
		LJ.stand(v, hero, hero + to)
		await _blow(func() -> void: foe["pos"] = hero + to * 1.5)        # (he stands to it: a foe who steps back out of the blow says nothing about whom it is for)
		hit += int(float(foe["hp"]) < hp0)
		if float(foe["hp"]) >= hp0:
			var why := "he %s, foe %s, met %s" % [ActionFSM.State.keys()[v.player_actor.fsm.state], foe["state"], v.last_melee_swing.get("target_id", "nobody")]
			missed[why] = int(missed.get(why, 0)) + 1
		if k == 3 and hit == 0:              # for whoever reads a red row: why does nothing land?
			print("INFO SP9: he at %s (meant %s), input %s, keys %s, cards %s, yielded %s, state %s, swing %s, the last %s, foe %s %s" % [v.player_actor.global_position, hero, v.player_ctrl.input_enabled,
				KeysOwner.of(v.player_ctrl).names(), LJ.card_ids(v), v.player_actor.yielded, v.player_actor.fsm.state, v.player_actor.fsm.swing_id, v.last_melee_swing, foe["pos"], foe["state"]])
	print("INFO SP9 not on the foe: %s" % missed)
	var hurt := res.agents.filter(func(x: ValleyResidents.Agent) -> bool: return _hp(x) < float(h0[x.key]))
	ok("SP9", hit >= 25 and hurt.is_empty() and _assaults() == crimes, "fifty blows at a foe among four of the town: the foe is hit, nobody else, no crime",
		[hit, hurt.map(func(x: ValleyResidents.Agent) -> String: return x.key), _assaults() - crimes])
	v.combat_encounters.remove_battle_fighter("sp9_foe")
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
	var pid := tf._pid(a)          # 0: a townsman the book of persons does not know; he has no life there to lose
	var alive := not actor.dead and (pid == 0 or (int(v.session.deeds.store.persons[pid].flags) & PeopleEnums.P_ALIVE) != 0)
	ok("SP6", String(r["f"]["state"]) == "floored" and actor.is_down() and alive, "at no health they lie on the ground, alive", [r["f"]["state"], r["f"]["hp"]])
	r["f"]["state_t"] = TownFighters.DOWN_S
	await _physics(4)
	ok("SP6", not actor.is_down() and String(r["going"]) == "home", "they come to and go home", [r["f"]["state"], r["going"]])
	r["f"]["pos"] = res.places.ground(res.places.home(String(a.person.get("home", "")))["door"] as Vector2)
	r["f"]["way_i"] = 999
	await _physics(4)
	ok("SP6", tf.row_of(a.key).is_empty() and a.phase == ValleyResidents.PH_INDOORS and not res.external_hold.has(a.eid) and not is_instance_valid(actor), "behind the door the figure goes on with its day", [a.phase])


func _place(a: ValleyResidents.Agent, at: Vector3) -> void:
	a.pos = res.places.ground(Vector2(at.x, at.z))
	a.phase = ValleyResidents.PH_AT
	res.external_hold.erase(a.eid)


func _those_who_saw() -> void:
	_clear()
	tf.runs.clear()
	var store: Object = v.session.deeds.store
	var grown := res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.age != "child" and not tf._is_guard(a) and tf._pid(a) != 0 and not a.hidden_as_duelist and not res.external_hold.has(a.eid))
	var kids := res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.age == "child")
	var guards := res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return tf._is_guard(a) and not res.external_hold.has(a.eid))
	if grown.size() < 5 or guards.is_empty():
		ok("SP7", false, "people enough for it", [grown.size(), guards.size()])
		return
	var hero := v.player_actor.global_position
	var victim: ValleyResidents.Agent = grown[0]
	_place(victim, hero + Vector3(1.2, 0.0, 0.0))
	var ids: Array = []
	for i in range(1, 5):
		var a: ValleyResidents.Agent = grown[i]
		_place(a, hero + Vector3(3.0 + i, 0.0, 2.0 * i))
		var id := tf._pid(a)
		ids.append(id)
		var friend := i <= 3             # three bold friends (one more than may help), and one who is none
		store.persons[id].traits[0] = 60 if friend else -60
		store.nudge_rel(id, tf._pid(victim), 500 if friend else -500, 10)
	var g: ValleyResidents.Agent = guards[0]
	for o: ValleyResidents.Agent in guards:
		if o != g:
			o.phase = ValleyResidents.PH_INDOORS
	_place(g, hero + Vector3(30.0, 0.0, 0.0))
	if not kids.is_empty():
		_place(kids[0], hero + Vector3(-4.0, 0.0, 0.0))
	var real: int = v.session.deeds.store.events.keys().back()
	tf._alarm({"event": real, "witnesses": ids}, victim)
	var helps := tf.rows.values().filter(func(x: Dictionary) -> bool: return bool(x.get("helps", false)) and bool(x["f"]["aggro"]))
	ok("SP7", helps.size() == 2, "of three bold friends two help", helps.size())
	var runners := tf.runs.values().filter(func(x: Dictionary) -> bool: return String(x["what"]) == "watch")
	ok("SP7", runners.size() == 1, "one runs for the watch", runners.size())
	ok("SP7", kids.is_empty() or tf.runs.has(kids[0].eid), "the child gets away", kids.size())
	if runners.is_empty():
		_clear()
		return
	var law := ValleyLaw.of(v.session)
	var run: Dictionary = runners[0]
	var man: ValleyResidents.Agent = run["a"]
	var too_far := 0.0
	var told_from := INF
	for _i in 1500:
		var was := man.pos
		var hue: int = (law._hue.get(0, []) as Array).size()
		await physics_frame
		await process_frame
		too_far = maxf(too_far, Vector2(was.x - man.pos.x, was.z - man.pos.z).length())
		if String(run["what"]) != "watch" or hue > 0:
			told_from = man.pos.distance_to((run["guard"] as ValleyResidents.Agent).pos)
			break
	ok("SP7", told_from < 3.5, "the guard hears it when he is reached, not before", told_from)
	ok("SP7", too_far < 0.6, "and nobody jumps on the way", too_far)
	_clear()
	tf._blow_at = -1000.0
	for x: Dictionary in tf.runs.values():
		x["left"] = 0.0
		x["way"] = PackedVector2Array()
		if String(x["what"]) == "watch":
			x["what"] = "away"
	await _physics(3)
	var held := res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return is_same(res.external_hold.get(a.eid), TownFighters.HOLD))
	ok("SP7", tf.runs.is_empty() and held.is_empty(), "afterwards all have their day again", [tf.runs.size(), held.size()])


func _where_is(key: String) -> Vector3:
	var a := res.agent(key)
	return a.pos if a != null else Vector3.ZERO


func _the_watch() -> void:
	var guards := res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return tf._is_guard(a) and not a.hidden_as_duelist)
	if guards.is_empty():
		ok("SP8", false, "a guard")
		return
	var g: ValleyResidents.Agent = guards[0]
	_place(g, v.player_actor.global_position + Vector3(4.0, 0.0, 0.0))
	var pid := tf._pid(g)
	PeopleSim._apply_goal(v.session.deeds.store, {"issuer": pid, "target": v.session.deeds.person_of(0), "event": v.session.deeds.store.events.keys().back()})
	ok("SP8", tf._warrant_key() == g.key, "he has the warrant", tf._warrant_key())
	tf._blow_at = tf._t
	tf._still_s = 0.0
	tf._the_watch_comes(v.player_actor)
	var r := tf.row_of(g.key)
	ok("SP8", not r.is_empty() and bool(r["f"]["aggro"]), "come up while blows fall, he fights", not r.is_empty())
	if r.is_empty():
		return
	tf._still_s = TownFighters.STILL_S + 1.0
	tf._go_on(r, res, v.player_actor)
	ok("SP8", not bool(r["f"]["aggro"]), "hands down and standing, he stops", r["f"]["state"])
	var hero := v.player_actor
	_place(g, hero.global_position + Vector3(4.0, 0.0, 0.0))
	r["f"]["pos"] = g.pos
	tf._turn_on_him(r)
	tf._still_s = 0.0
	hero.yielded = true
	tf._go_on(r, res, hero)
	ok("SP8", not bool(r["f"]["aggro"]) and hero.yielded, "on his knees: the guard takes it at once", r["f"]["state"])
	r["f"]["pos"] = hero.global_position + Vector3(1.8, 0.0, 0.0)
	tf._go_on(r, res, hero)
	ok("SP8", not hero.yielded, "and has him stand up when he is beside him", r["going"])
	_clear()
	# Nobody fights any more: he has his word with him, and that page holds the keys. (Left standing by chance, it held them through SP9.)
	var law := v._deeds_presenter()
	for _i in 60:
		if law.is_card_open():
			break
		_place(g, hero.global_position + Vector3(1.8, 0.0, 0.0))
		await _physics(6)
	await _physics(3)
	ok("SP8", law.is_card_open() and not v.player_ctrl.input_enabled, "and has his word with him: the page of his arrest", [law.is_card_open(), KeysOwner.of(v.player_ctrl).names()])
	# He settles it as a player does: he pays on the page. It goes, the keys are his, and with the guard still beside him no second page comes.
	v.session.surfaces.credit_coin(0, 5000)
	v.session.deeds.reconcile_purse(0)
	law.close_card()
	law.open_arrest()
	await _physics(3)
	var sheet := ValleyLaw.of(v.session).open_charges(0).size()
	ok("SP8", LJ.press_card(v, "arrest:pay"), "the page takes his coin", LJ.card_ids(v))
	await _physics(4)
	ok("SP8", not law.is_card_open() and v.player_ctrl.input_enabled, "paid, the page goes and he has his keys", [sheet, KeysOwner.of(v.player_ctrl).names()])
	# (Struck down below a third of his health he would hear the captain's word about that first: QUESTS' wilkin_hurt_torwald opens by itself, and
	# its page held his keys through SP9.)
	if "hurt" not in OS.get_cmdline_user_args():
		hero.vitals.hp = hero.vitals.max_hp
	var again: Array = []
	for _i in 30:
		_place(g, hero.global_position + Vector3(1.8, 0.0, 0.0))
		await _physics(6)
		if ValleyTalk.of(v).is_open():
			print("INFO SP8 a talk has opened by itself: %s, %.1f m from him, in the hall %s: %s" % [ValleyTalk.of(v).talking_key, ValleyTalk.of(v)._here().distance_to(_where_is(ValleyTalk.of(v).talking_key)),
				bool(v.world.landscape.call(&"in_tavern", _where_is(ValleyTalk.of(v).talking_key))), str(ValleyTalk.of(v).last_response.get("lines", [])).left(200)])
			ValleyTalk.of(v).close()
		if law.is_card_open():
			again = [LJ.card_ids(v), v.session.deeds.arrest_goal(0), ValleyLaw.of(v.session).open_charges(0)]
			break
	ok("SP8", again.is_empty() and v.player_ctrl.input_enabled, "and in three seconds beside the guard no second page comes", again)


func _beg() -> void:
	var d := _somebody(0)
	if d == null:
		print("OPEN SP2b nobody timid is out of doors")
	else:
		for _i in 8:                     # they run faster than he turns: a cut at their back may miss
			if bool(tf.row_of(d.key).get("begs", false)):
				break
			await _in_their_way(d)
			await _blow()
			var hit: Dictionary = tf.row_of(d.key)
			if not hit.is_empty():
				hit["f"]["hp"] = hit["f"]["max_hp"]
		var rd := tf.row_of(d.key)
		await _physics(45)
		var stood: Vector3 = rd["f"]["pos"] if not rd.is_empty() else Vector3.ZERO
		await _physics(60)
		ok("SP2b", not rd.is_empty() and String(rd["f"]["state"]) == "begs" and not bool(rd["f"]["aggro"]) and stood.distance_to(rd["f"]["pos"]) < 0.1,
			"caught up with and struck again, they give up", [d.speaker, rd.get("begs"), rd.get("f", {}).get("state"), tf.last_said])
		if not bool(rd.get("begs", false)):
			_clear()
			return
		await _physics(int(60 * TownFighters.BEG_S))
		ok("SP2b", tf.row_of(d.key).is_empty() or not bool(rd["begs"]) and String(rd["going"]) == "home" and stood.distance_to(rd["f"]["pos"]) > 0.5,
			"let be, they run on home", [rd.get("going"), rd.get("f", {}).get("state")])
		_clear()
