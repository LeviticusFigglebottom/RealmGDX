extends SceneTree
## Cloud SK, 30 December: what flies and burns does to the people of the town what it does to foes, and what follows is what follows a
## blade (TownFighters.struck_from_afar, SpellField._on_town). From New Journey with a sword and a staff, by the attack and cast keys.
## Seeded, said here: a bow and javelins given, Elements at 12, the fan known, Will filled before each cast, the hour is ten.
##   PH0  New Journey; ten in the morning; somebody grown is out of doors
##   PH1  PLANTED (planted_afar): as it was, an arrow and a bolt of Flame aimed at a man go through him; nobody is hurt
##   PH2  an arrow, a javelin, Flame and Storm off the staff, Flame by touch, a written fan: each wounds one who goes about their day;
##        it is an Assault in the book; Flame sets them alight and they cry that they burn; MagicLaw leaves the cast to the wound
##        and no charge for the cast comes after it: a fan strikes at once, and was judged a second time (30 December)
##   PH16 who stands in a little habit as he comes near (ValleyHabits, 7 s) is met too: the first shot of the day went through them.
##        PLANTED (planted_habit_shields)
##   PH17 a javelin held back a moment and let go within half a second, the crosshair laid on him again meanwhile (the lens slides over his
##        shoulder as he draws), meets who stands still at 3, 6, 12 and 20 m. PLANTED (LivingValley.planted_first_look): it goes past
##   PH3  who burns loses blood by it and dies of no burn: struck down they lie there
##   PH4  one who lies there and is shot at again dies of it: one Kill in the book, the body stays; the same by Flame
##   PH5  Marta and a youth under Flame, standing and lying: whoever a quest needs and whoever is young is struck down and not killed. (In
##        the open world nothing needs Marta; the first evening, which does, is test_magic_on_the_fallen's.) PLANTED (planted_unneeded): the youth dies
##   PH6  a child is met by no shot
##   PH7  water on one who burns puts it out and is no blow
##   PH8  with a foe at him a shot goes past the townsman, unless he has locked on him
##   PH10 one cast, one charge: a Flame the law has charged that then meets somebody who steps into its way is an Assault and nothing beside it.
##        PLANTED (planted_twice): both stand on the sheet
##   PH9  in the training yard the first is a warning
## Run: godot --headless --path game --script res://tests/sk/test_sk_people_harm.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const E := preload("res://people/people_enums.gd")

var fails := 0
var checks := 0
var v: LivingValley = null
var tf: TownFighters = null
var res: ValleyResidents = null
var used := {}
var fan_name := ""
var _spot := Vector3.ZERO           # where the one a row is about stands


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1500 s")
		quit(2))
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _log(kind: String) -> int:
	return (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == kind).size()


func _lives(key: String) -> bool:
	var pid := int(v.session.deeds.person_by_key(key))
	return pid != 0 and (int(v.session.deeds.store.persons[pid].flags) & E.P_ALIVE) != 0


## Somebody grown who goes about their day and was not struck in this test yet, not the watch.
func _somebody() -> ValleyResidents.Agent:
	for key: String in ["harl_tenpenny", "dain_copper", "vela_loom", "tessa_road", "maelis_coin", "wendel_marsh", "orin_forge", "baker", "edyth_barrow", "odile_vane"]:
		var a := res.agent(key)
		if a != null and not used.has(key) and a.age in ["adult", "elder"] and _lives(key) and a.phase != ValleyResidents.PH_AWAY and not a.summoned and not tf.rows.has(a.eid) and tf.dead.needed_by(key) == "":
			used[key] = true
			return a
	if used.size() > 0:                  # everybody has served: whole again, once more round
		used.clear()
		for e: int in tf.rows.keys():
			tf._step_out(tf.rows[e], false)
		tf._hurt.clear()
		tf._warned.clear()
		return _somebody()
	return null


## Everybody else a good way off, so that a row is about one person; the law answered, nobody after him.
func _alone(a: ValleyResidents.Agent) -> void:
	ValleyLaw.of(v.session).answer_all(0)
	if v._deeds_presenter().is_card_open():
		v._deeds_presenter().close_card()
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina
	for e: int in tf.rows.keys():
		if e != a.eid:
			tf._step_out(tf.rows[e], false)
	for e: int in tf.runs.keys():
		var x: ValleyResidents.Agent = tf.runs[e]["a"]
		tf.runs.erase(e)
		res.back_to_day(x)
	for x: ValleyResidents.Agent in res.agents:
		if x != a and x.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
			x.phase = ValleyResidents.PH_INDOORS


var _held_by := {"matters": true}

func _hold(a: ValleyResidents.Agent, at: Vector3) -> void:
	_kept = null
	tf._hurt.erase(a.key)
	_spot = at
	a.phase = ValleyResidents.PH_AT
	a.hidden_as_duelist = false
	a.seated = false
	a.pos = at
	a.put = at
	a.path = PackedVector2Array()
	res.external_hold[a.eid] = _held_by      # they stand there (as who argues in the street does), and may be struck


## Free ground: level and open for eight metres to the north of it, where he stands, and three behind.
func _green(from: Vector3) -> Vector3:
	var space := v.player_actor.get_world_3d().direct_space_state
	for k in 400:
		var p := LJ.ground(v, Vector3(from.x, 0.0, from.z) + Vector3(cos(k * 2.4), 0.0, sin(k * 2.4)) * sqrt(k) * 3.0)
		if MagicLaw.in_yard(v, p) or not MagicLaw.in_town(v, p):
			continue
		var free := true
		for off: Vector3 in [Vector3(0, 0, 8), Vector3(1.2, 0, 8), Vector3(-1.2, 0, 8), Vector3(0, 0, -3), Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 4)]:
			var to := p + off
			to.y = LJ.ground(v, to).y
			free = free and absf(to.y - p.y) < 0.6 and space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, to + Vector3.UP, 1)).is_empty()
		if free:
			return p
	return from


func _give(what: String) -> void:
	if what == "javelin":
		var g: PlayerGear = v.valley_gear.gear
		var it := GearMaker.make(g.ledger.data, "wpn.thrown.javelin", GearMaker.context(v.session, 0, "middling", 900 + randi() % 5000))
		g.take_new(it, false)
		g.equip(it.item_id)
	else:
		v.action_equip_weapon_in_slot(1, what)
		v.action_select_weapon_slot(1)
	await _physics(8)


func _middle(a: ValleyResidents.Agent) -> Vector3:
	var r := tf.row_of(a.key)
	if not r.is_empty() and String(r["f"]["state"]) == "floored":
		return TownDead.middle(r["f"]) + Vector3.UP * 0.2
	return (r["f"]["pos"] if not r.is_empty() else a.pos) + Vector3.UP * 1.05


## He stays there while a bow is drawn and a mark looked for: held each frame until he has a fighter's body.
var _kept: ValleyResidents.Agent = null

func _keep() -> void:
	if _kept != null and tf != null and tf.row_of(_kept.key).is_empty() and _kept.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
		_kept.phase = ValleyResidents.PH_AT
		_kept.pos = _spot
		_kept.put = _spot


## Whoever a row is about stands on his spot as the next shot comes: the town's own matters take them back to their day between two
## shots, and one who was struck runs home. Who lies there lies where he fell.
func _pin(a: ValleyResidents.Agent) -> void:
	var r := tf.row_of(a.key)
	if r.is_empty():
		if _lives(a.key):
			var hp: Variant = tf._hurt.get(a.key)
			_hold(a, _spot)
			_kept = a
			if hp != null:
				tf._hurt[a.key] = hp
		return
	var f: Dictionary = r["f"]
	if String(f["state"]) == "floored" or String(f["state"]) == "defeated":
		return
	f["state"] = "idle"
	f["aggro"] = false
	f["way"] = PackedVector2Array()
	f["pos"] = _spot
	(f["actor"] as EncounterActor).place(_spot, float(f["yaw"]))
	r["going"] = ""
	r["begs"] = false
	r["last_at"] = tf._t


## One go at `a` by the keys. way: arrow | javelin | flame | storm | tide | touch | fan. What it did: {hurt, burning, state, landed}.
func _shoot(way: String, a: ValleyResidents.Agent, off := 6.0) -> Dictionary:
	var near := 1.6 if way == "touch" else 2.6 if way == "fan" else off
	await _give({"arrow": "recurve_bow", "javelin": "javelin"}.get(way, "spell_staff"))
	_pin(a)
	var at := _middle(a)
	LJ.stand(v, Vector3(at.x, 0.0, at.z) + Vector3(0.0, 0.0, near), at)
	await _physics(6)
	var heard: Array = []
	var ear := func(h: Dictionary) -> void:
		if String(h.get("target_id", "")) == TownFighters._id(a.eid):
			heard.append([h.get("source"), h.get("damage"), h.get("finished", false)])
	v.combat_encounters.combat_hit.connect(ear)
	if way in ["flame", "storm", "tide", "touch", "fan"]:
		await J.ready(self, v, {"storm": "Storm", "tide": "Tide", "fan": fan_name}.get(way, "Flame"))
	J.fill(v)
	ValleyMagicLife.of(v).last_law = {}
	_pin(a)
	await J.look(self, v, _middle(a))
	v.last_projectile_fired = {}
	match way:
		"arrow", "javelin":
			Input.action_press(&"attack")
			await _physics(30 if way == "arrow" else 12)
			await J.look(self, v, _middle(a))        # (the lens goes out over his shoulder as he draws)
			await _physics(20 if way == "arrow" else 12)
			await J.look(self, v, _middle(a))        # (and is still settling: past his shoulder it would go for what is behind him)
			await _physics(2)
			Input.action_release(&"attack")
		"touch":
			v.action_cast_spell_touch()          # (the key gives a body the bolt; the touch is a written spell's shape too)
		_:
			await J.cast(self, v, 4000)
	await _physics(45)
	if way in ["arrow", "javelin"]:
		var pr: Variant = v.last_projectile_fired.get("projectile")
		print("INFO %s: in hand %s, let go %s, met %s, he is %.1f m off" % [way, v.fight_archetype(0), v.last_projectile_fired.get("variant", "nothing"),
			str((pr as RangedArrowProjectile).last_hit_info.get("target_id", "?")) + " at " + str((pr as RangedArrowProjectile).last_hit_info.get("position")) if is_instance_valid(pr) else "?", v.player_actor.global_position.distance_to(a.pos)])
	v.combat_encounters.combat_hit.disconnect(ear)
	if heard.is_empty():
		print("INFO %s did nothing to %s: he holds %s, down %s, card %s, law '%s', spell %s; they are %s at %s" % [way, a.key, v.fight_archetype(0), v.player_actor.is_down(), v._deeds_presenter().is_card_open(),
			ValleyMagicLife.of(v).last_law.get("what", ""), SpellField.of(v).last, a.phase, a.pos])
	var r := tf.row_of(a.key)
	return {"heard": heard, "burning": SpellField.of(v).has_status(TownFighters._id(a.eid), "burning"), "law": ValleyMagicLife.of(v).last_law.get("what", ""),
		"state": r["f"]["state"] if not r.is_empty() else ("dead" if not _lives(a.key) else "his day"), "said": tf.said.duplicate(), "hp": r["f"]["hp"] if not r.is_empty() else -1.0}


func _hurt(d: Dictionary) -> bool:
	return not (d.heard as Array).is_empty()


## Level ground with `long` metres free to the north of it: in the town if there is such a place, else outside.
func _lane(long: float) -> Vector3:
	var space := v.player_actor.get_world_3d().direct_space_state
	for k in 1600:
		var p := LJ.ground(v, Vector3(cos(k * 2.4), 0.0, sin(k * 2.4)) * sqrt(k) * 3.0)
		if MagicLaw.in_yard(v, p):
			continue
		var free := true
		for x: float in [-0.8, 0.0, 0.8]:
			for i in 8:
				var q := LJ.ground(v, p + Vector3(x, 0.0, long * (i + 1) / 8.0))
				free = free and absf(q.y - p.y) < 0.5
			for up: float in [0.8, 1.5, 2.4]:
				free = free and space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(x, up, -1.0), p + Vector3(x, up, long + 4.0), 1)).is_empty()
		if free:
			return p
	print("INFO no lane of %.0f m" % long)
	return _spot


## A javelin from `far` metres: the button down, the lens slides over his shoulder, the crosshair is laid on again, let go. [met, held s, metres, where the crosshair lay, way]
func _throw_again(a: ValleyResidents.Agent, far: float) -> Array:
	await _give("javelin")
	_pin(a)
	var at := _middle(a)
	LJ.stand(v, Vector3(at.x, 0.0, at.z) + Vector3(0.0, 0.0, far), at)
	for _i in 60:                                   # the last throw's lens goes back behind him first: over his shoulder already it does not slide
		await _physics(10)
		if absf((v._player_aim_ray()["origin"] as Vector3).x - v.player_actor.global_position.x) < 0.05:
			break
	await _physics(20)
	await J.look(self, v, at)
	await _physics(20)
	await J.look(self, v, at)
	v.last_projectile_fired = {}
	Input.action_press(&"attack")
	await _physics(12)
	for _i in 8:                                    # by the hand, as he sees it slip
		var ray := v._player_aim_ray()
		var f := (ray["forward"] as Vector3).normalized()
		var d := (at - (ray["origin"] as Vector3)).normalized()
		v.player_ctrl.cam_yaw += angle_difference(atan2(f.x, f.z), atan2(d.x, d.z))
		v.player_ctrl.cam_pitch += asin(clampf(d.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))
		await physics_frame
		await process_frame                        # (the lens is moved as a picture is drawn)
	var held := v._press_t
	var last := v._player_aim_ray()
	var on := tf.swept(last["origin"], (last["origin"] as Vector3) + (last["forward"] as Vector3).normalized() * (far + 6.0), null)
	Input.action_release(&"attack")
	await _physics(100)
	var met := not tf.row_of(a.key).is_empty()
	return [met, snappedf(held, 0.01), far, "on him" if String(on.get("target_id", "")) == TownFighters._id(a.eid) else "beside him", v.last_projectile_fired.get("velocity")]


## The same, let go before `most` seconds were over: on a busy machine several steps fall into one picture and the button is held
## longer than meant. Such a throw is not the one asked about, whether it met or not: he throws again.
func _throw_quick(a: ValleyResidents.Agent, lane: Vector3, far: float, most: float) -> Array:
	var t: Array = []
	for _i in 8:
		_alone(a)
		_give_back(a)
		_hold(a, lane)
		t = await _throw_again(a, far)
		if float(t[1]) < most:
			break
	return t


## Whole again and about their day, for the next row.
func _give_back(a: ValleyResidents.Agent) -> void:
	if not tf.row_of(a.key).is_empty():
		tf._step_out(tf.row_of(a.key), false)
	tf._hurt.erase(a.key)


## Whoever lies there does not come to in the middle of a row.
func _lie_on(key: String) -> void:
	var r := tf.row_of(key)
	if not r.is_empty() and String(r["f"]["state"]) == "floored":
		r["f"]["state_t"] = 0.0


## Struck by `way` again and again until they lie there; how many it took (-1: never).
func _down(way: String, a: ValleyResidents.Agent, most := 9) -> int:
	for i in most:
		if tf.is_floored(a.key):
			return i
		var r := tf.row_of(a.key)
		if not r.is_empty():
			r["f"]["hp"] = minf(float(r["f"]["hp"]), 20.0)
		_alone(a)
		await _shoot(way, a, 4.0)
	return most if tf.is_floored(a.key) else -1


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_people_harm")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		ok("PH0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	tf = v.town_fighters()
	physics_frame.connect(_keep)
	res = v.ai_director.residents
	v.ai_director.set_hour(10.0)
	LJ.dry_sky(v)
	J.grant(v, 12, 100, ["heat"], ["cone"])
	var fan: Dictionary = ValleyMagicLife.craft(v).write(v.local_slot, "heat", "cone")
	fan_name = ValleyMagicLife.spell_name(fan.get("recipe", {})) if bool(fan.get("ok", false)) else ""
	await _physics(60)
	var green := _green(Vector3.ZERO)
	var a := _somebody()
	ok("PH0", a != null and bool(fan.get("ok", false)), "the journey is open, it is ten, there is somebody", [a.key if a != null else "nobody", green, fan.get("ok"), str(fan).left(120)])
	if a == null:
		quit(1)
		return

	TownFighters.planted_afar = true
	_hold(a, green)
	var was: Array = [await _shoot("arrow", a), await _shoot("flame", a)]
	ok("PH1", not _hurt(was[0]) and not _hurt(was[1]) and _log("Assault") == 0, "PLANTED: as it was, arrow and Flame go through them", was)
	TownFighters.planted_afar = false

	for way: String in ["arrow", "javelin", "flame", "storm", "touch", "fan"]:
		if a == null:
			ok("PH2", false, "nobody left for %s" % way)
			continue
		_alone(a)
		_hold(a, green)
		tf.said.clear()
		var n := _log("Assault")
		var d := await _shoot(way, a)
		var hot := way in ["flame", "touch", "fan"]
		ok("PH2", _hurt(d) and _log("Assault") == n + 1, "%s wounds them, and it is an Assault" % way, d)
		if way == "fan":
			await _physics(140)
			ok("PH2", String(ValleyMagicLife.of(v).last_law.get("what", "")) == "harm", "... and it is not judged once more a moment later", ValleyMagicLife.of(v).last_law.get("what"))
		if hot:
			ok("PH2", bool(d.burning) and String(d.law) == "harm", "... Flame has set them alight, and the wound is the deed, not the cast", [d.burning, d.law, d.said])
		a = _somebody()

	# a throw held back a moment, the crosshair laid on him again, and let go before half a second is over
	if a != null:
		var lane := _lane(21.0)
		var thrown: Array = []
		for far: float in [3.0, 6.0, 12.0, 20.0]:
			thrown.append(await _throw_quick(a, lane, far, 0.5))
		LivingValley.planted_first_look = true
		var went := await _throw_quick(a, lane, 6.0, 0.4)        # near half a second the old rule was right already
		LivingValley.planted_first_look = false
		ok("PH17", thrown.all(func(t: Array) -> bool: return bool(t[0]) and float(t[1]) < 0.5) and not bool(went[0]),
			"a javelin let go within half a second meets him at 3, 6, 12 and 20 m; PLANTED: by the look at the press it goes past", [lane, thrown, went])
		_give_back(a)

	# as he comes near they stand in a little habit of theirs for seven seconds
	if a != null:
		_held_by = ValleyHabits.HOLD
		var by_habit: Array = []
		for planted: bool in [true, false]:
			tf.planted_habit_shields = planted
			_alone(a)
			_hold(a, green)
			by_habit.append(_hurt(await _shoot("flame", a)))
		_held_by = {"matters": true}
		ok("PH16", by_habit == [false, true], "who stands in a habit of theirs is met like anybody; PLANTED: the shot goes through them", by_habit)
		_give_back(a)

	# who burns
	if a != null:
		_alone(a)
		_hold(a, green)
		await _shoot("flame", a)
		var r := tf.row_of(a.key)
		var hp0 := float(r["f"]["hp"]) if not r.is_empty() else -1.0
		SpellField.of(v)._put(SpellField._row(v.combat_encounters, r["f"]), 0, "burning", 1.0)
		await _physics(100)
		var hp1 := float(r["f"]["hp"]) if not r.is_empty() else -1.0
		_pin(a)
		r["f"]["hp"] = 1.0
		r["f"]["meant"] = true
		SpellField.of(v)._put(SpellField._row(v.combat_encounters, r["f"]), 0, "burning", 1.0)
		await _physics(330)
		ok("PH3", hp1 < hp0 and tf.is_floored(a.key) and _lives(a.key), "a burn eats at them and strikes them down, and nobody dies of it", [hp0, hp1, r["f"]["state"], _lives(a.key)])
		var kills := _log("Kill")
		var i := 0
		while _lives(a.key) and i < 4:
			_alone(a)
			r["f"]["state_t"] = 0.0
			await _shoot("flame", a, 4.0)
			i += 1
		ok("PH4", not _lives(a.key) and _log("Kill") == kills + 1 and tf.dead.fallen().has(a.key), "Flame on one who lies there is his death: a Kill, and a body", [i, _log("Kill"), tf.dead.fallen().keys()])
	a = _somebody()
	if a != null:
		_alone(a)
		_hold(a, green + Vector3(1.5, 0.0, 0.0))
		var took := await _down("arrow", a)
		var kills := _log("Kill")
		var i := 0
		while _lives(a.key) and i < 4:
			_alone(a)
			_lie_on(a.key)
			await _shoot("arrow", a, 4.0)
			i += 1
		ok("PH4", took >= 0 and not _lives(a.key) and _log("Kill") == kills + 1 and tf.dead.fallen().has(a.key), "an arrow does the same", [took, i, _log("Kill")])
	else:
		ok("PH4", false, "nobody left for the arrow")

	# who must live
	for key: String in ["marta_quillfeather", "rowan_ash"]:
		var b := res.agent(key)
		b.phase = ValleyResidents.PH_AT
		_alone(b)
		_hold(b, green)
		var was_age := b.age
		if key == "rowan_ash":
			b.age = "youth"
		var took := await _down("flame", b)
		for _i in 3:
			_alone(b)
			if tf.row_of(key).is_empty():
				break
			_lie_on(key)
			await _shoot("flame", b, 4.0)
		var must := tf.dead.needed_by(key) != "" or TownDead.young(b.age)
		ok("PH5", took >= 0 and _lives(key) == must, "%s lies there and %s" % [key, "lives" if must else "dies of it: nothing needs her in this journey"], [took, tf.row_of(key).get("f", {}).get("state", "?")])
		if key == "rowan_ash":
			TownDead.planted_unneeded = true
			for _i in 4:
				_alone(b)
				if not _lives(key) or tf.row_of(key).is_empty():
					break
				_lie_on(key)
				await _shoot("flame", b, 4.0)
			TownDead.planted_unneeded = false
			ok("PH5", not _lives(key), "PLANTED: with their youth unnoticed they die of the same", _lives(key))
		b.age = was_age

	var child: ValleyResidents.Agent = null
	for x: ValleyResidents.Agent in res.agents:
		if x.age == "child":
			child = x
	if child != null:
		child.phase = ValleyResidents.PH_AT
		_hold(child, green)
		var from := green + Vector3(0.0, 0.6, 5.0)
		var met := tf.swept(from, green + Vector3(0.0, 0.6, -5.0), null)
		child.age = "adult"
		var grown := tf.swept(from, green + Vector3(0.0, 0.6, -5.0), null)
		child.age = "child"
		ok("PH6", String(met.get("target_id", "")) != TownFighters._id(child.eid) and String(grown.get("target_id", "")) == TownFighters._id(child.eid),
			"no shot meets a child (PLANTED: grown, they would be met)", [met.get("target_id"), grown.get("target_id")])
		res.back_to_day(child)
	else:
		ok("PH6", false, "a child is in the town")

	a = _somebody()
	if a != null:
		_alone(a)
		_hold(a, green)
		await _shoot("flame", a)
		var r := tf.row_of(a.key)
		if r.is_empty():                            # (the Flame went past: a red row, and the test goes on)
			ok("PH7", false, "Flame meets them first", [a.key, a.pos, a.phase])
			r = tf._step_in(a)
		r["f"]["hp"] = 40.0
		r["f"]["state"] = "idle"                    # they stand still for the water
		r["f"]["way"] = PackedVector2Array()
		r["going"] = ""
		r["last_at"] = tf._t + 6.0
		SpellField.of(v)._put(SpellField._row(v.combat_encounters, r["f"]), 0, "burning", 4.0)
		var n := _log("Assault")
		var d := await _shoot("tide", a, 3.0)
		ok("PH7", not bool(d.burning) and _log("Assault") == n, "water puts out who burns, and it is no blow", d)

		_alone(a)
		tf._step_out(tf.row_of(a.key), false)
		_hold(a, green)
		tf._foe_seen = tf._t + 1000.0            # a foe is at him
		var past := await _shoot("arrow", a)
		tf._foe_seen = -1000.0
		var then := await _shoot("arrow", a)
		ok("PH8", not _hurt(past) and _hurt(then), "with a foe at him the arrow goes past them; without one it does not", [past, then])
		_alone(a)
		if not tf.row_of(a.key).is_empty():
			tf._step_out(tf.row_of(a.key), false)
		tf._warned.erase(a.eid)
		var yard: Vector3 = (v.world.get_combat_anchors()["village_training_yard"] as Dictionary)["center"]
		_hold(a, LJ.ground(v, yard + Vector3(0.0, 0.0, 1.0)))
		LJ.stand(v, a.pos + Vector3(0.0, 0.0, 6.0), a.pos)      # before the line, as a pupil stands
		tf.said.clear()
		var first := tf.struck_from_afar(a, "shot", "", false, a.pos)
		var second := tf.struck_from_afar(a, "shot", "", false, a.pos)
		ok("PH9", first.is_empty() and not second.is_empty() and not tf.said.is_empty(), "in the yard the first is a warning, the next is not", tf.said)
	else:
		ok("PH7", false, "nobody left")
	for planted: bool in [true, false]:
		TownFighters.planted_twice = planted
		var b := _somebody()
		_alone(b)
		if not tf.row_of(b.key).is_empty():
			tf._step_out(tf.row_of(b.key), false)
		var sees := _somebody()                       # somebody who sees the cast, beside him
		await _give("spell_staff")
		await J.ready(self, v, "Flame")
		_hold(b, green + Vector3(9.0, 0.0, 0.0))
		LJ.stand(v, green + Vector3(0.0, 0.0, 6.0), green)
		_hold(sees, green + Vector3(2.0, 0.0, 6.0))
		sees.yaw = -PI * 0.5
		J.fill(v)
		ValleyMagicLife.craft(v)._st(v.local_slot)["warned"] = true
		tf._charged_casts.clear()
		var far := green + Vector3(0.0, 1.3, -14.0)
		await J.look(self, v, far)
		var got: Array = []
		var hear := func(_ps: int, r: Dictionary) -> void: got.append(r)
		v._valley_spells().cast_submitted.connect(hear)
		Input.parse_input_event(LJ.action_event(&"cast_bolt", true))
		for _i in 200:
			await physics_frame
			if not got.is_empty():
				break
		Input.parse_input_event(LJ.action_event(&"cast_bolt", false))
		v._valley_spells().cast_submitted.disconnect(hear)
		_hold(b, LJ.ground(v, green + Vector3(0.0, 0.0, -4.0)))      # he steps into its way as it flies
		_kept = b                                      # (and stays in it: one went his way before it came)
		await _physics(60)
		print("INFO PH10 %s steps into it, %s sees it; they are at %s and %s, open to it %s, the spell met %s" % [b.key, sees.key, b.pos, sees.pos, tf._open_to_blows(b, ""), SpellField.of(v).last])
		var law := ValleyLaw.of(v.session)
		var kinds: Array = law.open_charges(v.local_slot).map(func(c: Dictionary) -> String: return String(c.kind))
		var judged := String(ValleyMagicLife.of(v).last_law.get("what", ""))
		kinds.sort()
		ok("PH10", judged == "charged" and kinds == (["Assault", "IllegalCasting"] if planted else ["Assault"]), "PLANTED: the one cast is charged twice" if planted else "one cast, one charge: the wound's",
			[judged, kinds, tf.row_of(b.key).get("f", {}).get("hp"), ValleyMagicLife.of(v).last_law.get("witnesses")])
	TownFighters.planted_twice = false
	await LJ.finish(self, j)
	print("sk_people_harm: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 26 else 0)
