extends "res://tests/playtest3/test_town_dead.gd"
## What flies, burns and strikes from the sky does to the town's people, whoever they are and whether they stand or lie: a javelin
## thrown, flame and storm (bolt and touch), a flame that sweeps an area. Nobody the evening needs and nobody young dies of it, and
## nobody at all dies without the deed on his name and a body. By the player's own throws and casts. (Since 30 December what
## flies and burns ends a life as a blade does, cloud SK: a grown man may die of each way, and the next way needs the next man.)
##   MF1  who lies there: Marta, a youth, grown men, each of the four ways; at least one of the grown dies of it
##   MF4  fire that goes on by itself: a burn laid on them again and again and a burning house about them, standing and lying: Marta, whom the
##        evening needs, a youth and a grown man live, a child is not touched. MF5: a burn on a body that has been taken away is over, and
##        the next body of that name burns by its own (an engine error a tick, until 30 December). PLANTED (planted_burn_kills, planted_unneeded): they die of it
##   MF6  struck down again while they get up: they lie there as anybody does. MF7: and 110 m from the hero their time runs too;
##        PLANTED (planted_far_sleeps): there it stood still, so that nobody struck down got up again or could be ended there
##   MF2  who stands, at the end of their strength
##   MF3  PLANTED: a blow by hand at the grown man's body is still his death, so that MF1 could have seen one
## Run: "$GODOT" --headless --path game --script res://tests/playtest3/test_magic_on_the_fallen.gd

const Aim := preload("res://tests/sk/sk_magic_journey.gd")
const GROWN := ["harl_tenpenny", "dain_copper", "vela_loom", "tessa_road", "maelis_coin", "wendel_marsh", "orin_forge", "baker"]
const WAYS := ["javelin", "flame", "storm", "wave"]
var _met: Array = []


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "town_magic")
	v = j.get("v")
	if not bool(j.ok):
		ok("MF0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	tf = v.town_fighters()
	res = v.ai_director.residents
	var who: Array = [res.agent("marta_quillfeather"), _agent(["rowan_ash"]), _agent(GROWN)]
	print("INFO they are %s" % [who.map(func(a: ValleyResidents.Agent) -> String: return "nobody" if a == null else "%s, %s" % [a.key, a.age])])
	for a: ValleyResidents.Agent in who:
		if a == null:
			ok("MF1", false, "all three are out of doors")
			continue
		_blade()
		a.pos = _open_ground(a.pos)          # off the wall
		await _physics(6)
		if not await _fell(a):
			ok("MF1", false, "struck down", a.key)
			continue
		await _physics(60)
		for way: String in WAYS:
			if not _lives(a.key) and a.key != "marta_quillfeather" and not TownDead.young(a.age):
				a = await _next_down()
				if a == null:
					ok("MF1", false, "another grown one for %s" % way)
					break
			await _strike_with(way, a, "MF1", "lies there")
	await _fire_goes_on()
	ok("MF1", not _kills().is_empty(), "what flies and burns has ended a grown life", _kills().size())
	var man: ValleyResidents.Agent = await _next_down()
	if man != null and _lives(man.key):
		for way: String in WAYS:
			if not _lives(man.key):
				break
			var f: Dictionary = tf.row_of(man.key).get("f", {})
			if f.is_empty():
				ok("MF2", false, "he is still in the fight", way)
				break
			if String(f["state"]) == "floored":
				(f["actor"] as RigActor).get_up(1.0)
				f["state"] = "idle"
			f["hp"] = 1.0
			f["meant"] = true
			_shift(f, _open_ground(f["pos"]) - (f["pos"] as Vector3))
			man.pos = f["pos"]
			await _physics(40)
			await _strike_with(way, man, "MF2", "stands")
		if not _lives(man.key):
			man = await _next_down()
		if man == null:
			ok("MF3", false, "somebody grown is left")
			quit(1)
			return
		var before := _kills().size()
		_blade()
		await _physics(6)
		if String(tf.row_of(man.key).get("f", {}).get("state", "")) != "floored":
			print("INFO brought down again: %s" % await _fell(man))
		await _physics(60)
		print("INFO in his hand: %s; needed for '%s'" % [v.fight_archetype(0), tf.dead.needed_by(man.key)])
		await _answered()
		await _cuts(man, 5)
		ok("MF3", not _lives(man.key) and _kills().size() == before + 1 and tf.dead.fallen().has(man.key), "PLANTED: the blade over him is his death, with the deed and a body", [_kills().size(), tf.dead.fallen().keys()])
	LJ.finish(self, j)
	print("MAGIC ON THE FALLEN: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _fire_goes_on() -> void:
	var field := SpellField.of(v)
	for key: String in ["marta_quillfeather", "rowan_ash", ""]:
		var a := res.agent(key) if key != "" else _agent(GROWN)
		if a == null or not _lives(a.key):
			ok("MF4", false, "somebody to burn", key)
			continue
		await _answered()
		if not tf.row_of(a.key).is_empty():
			tf._step_out(tf.row_of(a.key), false)
		a.phase = ValleyResidents.PH_AT
		a.hidden_as_duelist = false
		res.external_hold.erase(a.eid)
		a.pos = _open_ground(a.pos)
		var before := _kills().size()
		tf.burnt_by_fire(a, 90.0)                   # the house, standing (who is only singed runs home: test_sk_house_burns)
		await _physics(20)
		var r := tf.row_of(a.key)
		var went_in := not r.is_empty()
		for _i in 6:
			if r.is_empty():
				break
			r = tf.row_of(a.key)
			if r.is_empty():
				break
			r["f"]["state_t"] = 0.0
			r["f"]["meant"] = true
			r["last_at"] = tf._t
			field.set_alight(r["f"])                # and the fire takes hold of them again
			tf.burnt_by_fire(a, 200.0)
			await _physics(100)
		ok("MF4", went_in and _lives(a.key) and _kills().size() == before and tf.is_floored(a.key), "%s: fire that goes on strikes them down and ends nobody" % a.key,
			[went_in, _lives(a.key), tf.row_of(a.key).get("f", {}).get("state", "gone"), _kills().size() - before])
	var child: ValleyResidents.Agent = null
	for x: ValleyResidents.Agent in res.agents:
		if x.age == "child":
			child = x
	if child != null:
		child.phase = ValleyResidents.PH_AT
		tf.burnt_by_fire(child, 200.0)
		await _physics(6)
	ok("MF4", child != null and tf.row_of(child.key).is_empty() and not tf.is_floored(child.key), "a child is not touched by it", child.key if child != null else "none")
	var b := _agent(GROWN)
	if b != null:
		b.pos = _open_ground(b.pos)
		tf.burnt_by_fire(b, 5.0)
		await _physics(4)
		var old: Dictionary = tf.row_of(b.key).get("f", {})
		tf._step_out(tf.row_of(b.key), false)
		await _physics(4)
		field._st.append({"host": v.combat_encounters, "id": TownFighters._id(b.eid), "rec": old, "slot": 0, "on": {"burning": {"left": 60.0, "wait": 0.1}}, "guard": 0.0, "calm": 0.0})
		await _physics(30)
		var over := not field.has_status(TownFighters._id(b.eid), "burning")
		res.external_hold.erase(b.eid)
		b.phase = ValleyResidents.PH_AT
		tf.burnt_by_fire(b, 5.0)
		await _physics(4)
		ok("MF5", over and not tf.row_of(b.key).is_empty() and field.has_status(TownFighters._id(b.eid), "burning"), "a burn ends with the body it was on, and the next one has its own", [b.key, over, tf.row_of(b.key).get("f", {}).get("hp")])
		# MF6: struck down, up again, and struck down again at different moments of getting up: he lies there as anybody does
		for wait: int in [1, 20, 70, 160]:
			var f6: Dictionary = tf.row_of(b.key).get("f", {})
			if f6.is_empty():
				b.phase = ValleyResidents.PH_AT
				res.external_hold.erase(b.eid)
				tf.burnt_by_fire(b, 5.0)
				await _physics(4)
				f6 = tf.row_of(b.key).get("f", {})
			f6["meant"] = true
			v.combat_encounters._apply_damage_to_target(f6, {"raw_damage": 90.0, "source": SpellField.SRC_TICK, "school": "heat", "attacker_slot": 0})
			await _physics(30)
			f6["state_t"] = TownFighters.DOWN_S
			await _physics(wait)
			var stood := String(f6["state"])
			f6["meant"] = true
			var again: Dictionary = v.combat_encounters._apply_damage_to_target(f6, {"raw_damage": 90.0, "source": SpellField.SRC_TICK, "school": "heat", "attacker_slot": 0})
			var t0 := v.combat_encounters.sim_time
			await _physics(70)
			var body6 := f6["actor"] as EncounterActor
			ok("MF6", String(f6["state"]) == "floored" and body6.downed_t >= RigActor.MERCY_S, "struck down again %d frames after he began to get up, he lies there and his time runs" % wait,
				[stood, again.get("hit"), f6["state"], snappedf(body6.downed_t, 0.01), "fight's clock", snappedf(v.combat_encounters.sim_time - t0, 0.01), "far", snappedf((f6["pos"] as Vector3).distance_to(v.player_actor.global_position), 0.1), body6.is_down(), f6 in v.combat_encounters._fighters])
			f6["state_t"] = 0.0
		# MF7: he lies further off than the encounters think (95 m): his time runs all the same. (He lay there for ever.)
		var f7: Dictionary = tf.row_of(b.key).get("f", {})
		if not f7.is_empty():
			var hero := v.player_actor.global_position
			f7["pos"] = res.places.ground(Vector2(hero.x, hero.z) + Vector2(110.0, 0.0))
			var ran: Array[float] = []
			for planted: bool in [true, false]:
				ValleyCombatEncounters.planted_far_sleeps = planted
				var was_t := float(f7["state_t"])
				await _physics(40)
				ran.append(snappedf(float(f7["state_t"]) - was_t, 0.01))
			ok("MF7", ran[0] == 0.0 and ran[1] > 0.4 and String(f7["state"]) == "floored", "struck down 110 m from the hero, he does not lie there for ever; PLANTED: his time stands", [ran, f7["state"]])
		else:
			ok("MF7", false, "he lies there")
		tf._step_out(tf.row_of(b.key), false)       # whole again, and back at his day for the rows that come
		tf._hurt.erase(b.key)
	else:
		ok("MF5", false, "somebody grown is about")
	var m := tf.row_of("marta_quillfeather")
	if m.is_empty():
		ok("MF4", false, "PLANTED: she lies there", "")
		return
	for _i in 20:                                # the others took their time: she may be on her feet again
		if tf.is_floored("marta_quillfeather"):
			break
		m["f"]["hp"] = 1.0
		m["f"]["meant"] = true
		field.set_alight(m["f"])
		await _physics(40)
	var lay := tf.is_floored("marta_quillfeather") and _lives("marta_quillfeather")
	ValleyCombatEncounters.planted_burn_kills = true
	TownDead.planted_unneeded = true
	var said: Array = []
	for _i in 6:
		var now: Dictionary = tf.row_of("marta_quillfeather").get("f", {})
		if not _lives("marta_quillfeather") or now.is_empty():
			break
		now["state_t"] = 0.0
		now["meant"] = tf.dead.needed_by("marta_quillfeather") == ""
		(now["actor"] as EncounterActor).set(&"mortal", bool(now["meant"]))
		# (the burn's own tick, dealt as SpellField._burn deals it, so that the planted fault does not hang on the frames a run has)
		var res_ := v.combat_encounters._apply_damage_to_target(now, {"raw_damage": 2.0, "source": SpellField.SRC_TICK, "school": "heat", "archetype": "spell_staff", "attacker_slot": 0})
		said.append([res_.get("hit"), res_.get("reason", ""), snappedf((now["actor"] as RigActor).downed_t, 0.1)])
		if not bool(res_.get("hit")):
			print("INFO refused: she is %.0f m from him, he is down %s, yielded %s, card %s, held %s, hitstop %.2f, in the list %s, busy %s, frames of the fight %.2f" % [(now["pos"] as Vector3).distance_to(v.player_actor.global_position), v.player_actor.is_down(), v.player_actor.yielded,
				v._deeds_presenter().is_card_open(), v.card_hold(), v._hitstop_t, now in v.combat_encounters._fighters, v.combat_encounters._brain_still_busy(now), v.combat_encounters.sim_time])
		await _physics(30)
	ValleyCombatEncounters.planted_burn_kills = false
	TownDead.planted_unneeded = false
	ok("MF4", lay and not _lives("marta_quillfeather"), "PLANTED: with a burn that ends lives and her need unnoticed she dies of it", [lay, _lives("marta_quillfeather"), said])


## The next grown one out of doors, struck down by the blade; null when there is none.
func _next_down() -> ValleyResidents.Agent:
	await _answered()
	for key: String in GROWN:
		var a := _agent([key])
		if a == null or not _lives(key) or tf.dead.needed_by(key) != "":
			continue
		_blade()
		a.pos = _open_ground(a.pos)
		await _physics(6)
		if await _fell(a):
			await _physics(60)
			return a
	return null


## The nearest place to `at` with three metres free on every side.
func _open_ground(at: Vector3) -> Vector3:
	var space := v.player_actor.get_world_3d().direct_space_state
	for k in 200:
		var p := res.places.ground(Vector2(at.x, at.z) + Vector2.from_angle(k * 2.4) * sqrt(k) * 1.2)
		var free := absf(p.y - at.y) < 1.5
		for i in 12:
			for up: float in [0.5, 1.3]:
				var from := p + Vector3.UP * up
				free = free and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(sin(i * TAU / 12.0), 0.0, cos(i * TAU / 12.0)) * 3.0, HitSweeper.WORLD_LAYER)).is_empty()
		if free:
			return p
	print("INFO no open ground near him")
	return at


func _blade() -> void:
	v.action_equip_weapon_in_slot(1, "arming_sword")
	v.action_select_weapon_slot(1)


func _javelin(g: Variant) -> void:
	var it := GearMaker.make(g.ledger.data, "wpn.thrown.javelin", GearMaker.context(v.session, 0, "middling", 900 + randi() % 5000))
	g.take_new(it, false)
	g.equip(it.item_id)


func _strike_with(way: String, a: ValleyResidents.Agent, id: String, how: String) -> void:
	var g := v.valley_gear.gear
	if way == "javelin":
		_javelin(g)
	else:
		v.action_equip_weapon_in_slot(1, "spell_staff")
		v.action_select_weapon_slot(1)
	await _physics(6)
	var before := _kills().size()
	var harm: Array = []
	var ear := func(h: Dictionary) -> void:
		if String(h.get("target_id", "")) == TownFighters._id(a.eid):
			harm.append(h.get("source", ""))
	v.combat_encounters.combat_hit.connect(ear)
	_met = []
	SpellField.of(v).last = {}
	var went: Array = []
	var ends: Array = ["bolt", "touch"] if way in ["flame", "storm"] else ["one", "two"]
	for part: String in ends:
		var r := tf.row_of(a.key)
		if r.is_empty():
			break
		r["last_at"] = tf._t
		if String(r["f"]["state"]) == "floored":
			r["f"]["state_t"] = 0.0
		var at := _lies(a) if String(r["f"]["state"]) == "floored" else a.pos + Vector3.UP * 1.1
		if String(r["f"]["state"]) != "floored":
			at = (r["f"]["pos"] as Vector3) + Vector3.UP * 1.1
		await _before(at, 1.4 if part == "touch" else 2.6)
		await Aim.look(self, v, at)              # the crosshair on them (over his shoulder the way from his eye runs past who lies there)
		var w := v._valley_spells().will_of(v.player_actor.actor_id)
		w["cur"] = float(w["max"])
		var out := {}
		match way:
			"javelin":
				if part == "two":
					_javelin(g)
					await _physics(4)
				out = v.action_throw(true)
			"wave":
				var sp := v._valley_spells()
				if sp.spellbook_of(0).is_empty():
					if sp.m9_bridge != null:
						sp.m9_bridge.book_gate = Callable()          # as somebody who has learnt the shape
					out = sp.compose_spell(0, "heat", "cone")
					print("INFO composed: %s" % str(out).left(300))
				out = v.action_cast_composed(0)
			_:
				v.action_select_spell(0 if way == "flame" else 2)
				out = v.action_cast_spell_bolt(1.0) if part == "bolt" else v.action_cast_spell_touch()
		went.append("%s %s" % [part, out.get("ok", "?")])
		var pr: Variant = out.get("projectile", v.last_projectile_fired.get("projectile")) if way == "javelin" or part == "bolt" else null
		if not bool(out.get("ok", false)):
			print("INFO refused: %s" % str(out).left(300))
		if is_instance_valid(pr) and pr is RangedArrowProjectile:
			(pr as RangedArrowProjectile).impacted.connect(func(h: Dictionary) -> void: 
				var p: Vector3 = h.get("position", h.get("pos", Vector3.INF))
				print("INFO it ended %.2f m from them, %.2f m from him, met %s" % [p.distance_to(at), p.distance_to(v.player_actor.global_position), h.get("target_id", h.get("collider", "?"))])
				_met.append(0.0 if str(h.get("collider", h.get("target_id", ""))).contains(str(a.eid)) else snappedf(p.distance_to(at), 0.01)))
		await _physics(50)
	v.combat_encounters.combat_hit.disconnect(ear)
	var field: Dictionary = SpellField.of(v).last
	var swept: bool = way != "javelin" and TownFighters._id(a.eid) in (field.get("hits", []) as Array) + (field.get("met", []) as Array)
	var near := not _met.is_empty() and float(_met.min()) <= 1.45 or swept or not harm.is_empty()
	var dead := not _lives(a.key)
	var fair := not dead or (_kills().size() == before + 1 and tf.dead.fallen().has(a.key) and a.key != "marta_quillfeather" and not TownDead.young(a.age))
	ok(id, fair and _kills().size() - before == int(dead), "%s at %s, who %s: no death without deed and body, none of who must live" % [way, a.key, how],
		{"dead": dead, "went": went, "landed_m": _met, "harm": harm, "state": tf.row_of(a.key).get("f", {}).get("state", "gone"), "field": [field.get("form"), field.get("hits")]})
	ok(id, near and went.all(func(x: String) -> bool: return x.ends_with("true")), "... and it did leave his hand and come to them", [went, _met, harm])
