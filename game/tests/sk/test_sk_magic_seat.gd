extends SceneTree
## Cloud SK magic: a second player slot casting, live from New Journey. The walked valley seats ONE player: the launcher
## has one slot (scenes/launcher.gd `slot`, its own `--slot N`), LivingValley boots its session with
## `player_slots = [local_slot]`, stands one hero in it (`player_actor`) and answers `fight_actor(_slot)` with him whatever
## slot is asked for. So nobody can cast beside another there. What can be played, and is played here, is the whole of it
## from the second seat: the launcher started with `--slot=1`, New Journey by its buttons, that seat's own keys. Two
## heroes of two slots in one SpellField are test_sk_magic_bodies_keys BK17.
## Seeded, said here: Elements and Mysteries at 12, the purse at 300, Rot and the Fan known; his Will filled before a cast.
##   MS0  the valley is the second seat's: slot 1 is in the session with his hero, his keys and his purse; slot 0 is nobody
##   MS1  a spell written by the cards is in his book and paid from his purse; slot 0's book and stain stay empty
##   MS2  Flame and the Fan at the yard's posts are cast by slot 1: his Will pays, the field says slot 1, the posts burn
##   MS3  Rot stains his hand and Sanctity's refusal is his; slot 0's hand is clean
##   MS4  Flame seen in the street: slot 1 is warned, then charged; slot 0 has no warning and no bounty
##   MS5  quick save and quick load bring back his book, his warning and his charge to him alone
## Planted fault (put into a copy of the code): ValleyMagicLife.left_hand telling rot's stain, the law and the field slot 0
## instead of the caster's fails MS2, MS3, MS4 and MS5.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_seat.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

const STREET := Vector3(13.8, 0.0, 2.3)      # where there is always somebody by

var checks := 0
var fails := 0
var v: LivingValley
var field: SpellField


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(800.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 800 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_magic_seat: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)


func craft() -> SpellCraft:
	return ValleyMagicLife.craft(v)


func here() -> Vector3:
	return v.player_actor.global_position


func eyes_now() -> int:
	var dl: ValleyDeeds = v.session.deeds
	dl.ensure()
	dl.sync()
	var dp := v._deeds_presenter()
	var at := here() + Vector3(0.0, 1.3, 0.0)
	return CrimeWitness.witnesses(dl.store, dl.join_slot(v.local_slot), 0, at, MagicLaw.eyes(dp.observers(), at, 25.0), dp._los).size()


func _under_roof(p: Vector3) -> bool:
	return not v.player_actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.9, p + Vector3.UP * 14.0, 1, [v.player_actor.get_rid()])).is_empty()


## Where he looks for a cast that goes off into the sky and is no touch (as test_sk_magic_law does); INF where there is no such way.
func _sky() -> Vector3:
	for a in 8:
		var to := here() + Vector3(sin(TAU * a / 8.0) * 14.0, 12.0, cos(TAU * a / 8.0) * 14.0)
		await J.look(self, v, to)
		if not v.spell_touch_wanted():
			return to
	return Vector3.INF


func _cast(spell: String, at: Vector3) -> Dictionary:
	await J.staff(self, v)
	if not await J.ready(self, v, spell):
		return {"why": "not in his hand: " + spell}
	J.fill(v)
	await J.look(self, v, at)
	ValleyMagicLife.of(v).last_law = {}
	return await J.cast(self, v, 5000)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_seat", "hybrid", 11, 1)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MS0", false, "New Journey from the second seat boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	J.plant()
	field = SpellField.of(v)
	var slots := v.session.game_session.slots
	var law := ValleyLaw.of(v.session)
	_gate("MS0", v.local_slot == 1 and slots.is_active(1) and not slots.is_active(0) and v.player_actor.slot == 1 and v.session.surfaces.has_player(1) and v.player_ctrl.slot == 1,
		"the valley is the second seat's, and nobody sits in the first", "local slot %d, active %s %s, hero of slot %d" % [v.local_slot, slots.is_active(0), slots.is_active(1), v.player_actor.slot])
	J.grant(v, 12, 300, ["rot", "sanctity"], ["cone"])
	var c := craft()
	var coin0 := c.coin(1)
	await J.write(self, v, [["heat", "cone"], ["rot", "bolt"], ["sanctity", "touch"]])
	var mine: Array = c.bridge().spellbook_of(1).map(func(r: Dictionary) -> String: return ValleyMagicLife.spell_name(r))
	_gate("MS1", mine == ["Flame Fan", "Rot Dart", "Sanctity Palm"] and c.coin(1) < coin0 and c.bridge().spellbook_of(0).is_empty() and not c.knows(0, "schools", "rot"),
		"three spells in his own book, out of his own purse", "%s, %d -> %d coppers; slot 0 %s" % [mine, coin0, c.coin(1), c.bridge().spellbook_of(0)])

	# ---- the yard
	var posts := ["dummy_timber", "dummy_mail", "dummy_plate"]
	var ce := v.combat_encounters
	var mid: Vector3 = (ce._targets_by_id["dummy_mail"] as Dictionary).pos
	await LJ.walk_to(self, v, mid + Vector3(0.0, 0.0, 3.8), 0.0)
	var will := v._valley_spells().will_of(v.player_actor.actor_id)
	var fan := await _cast("Flame Fan", mid + Vector3(0.0, 1.0, 0.0))
	var struck := (field.last.get("hits", []) as Array).size()
	var by := int(field.last.get("slot", -1))
	var paid := float(will.max) - float(will.cur)
	var lit := posts.filter(func(id: String) -> bool: return field.has_status(id, "burning")).size()
	var owners: Array = field._st.map(func(e: Dictionary) -> int: return int(e.slot))
	await LJ.walk_to(self, v, mid + Vector3(0.0, 0.0, 9.0), 0.0)
	await J.frames(self, 400)                       # burnt out
	var hits0 := int((ce._targets_by_id["dummy_mail"] as Dictionary).hits_taken)
	await _cast("Flame", mid + Vector3(0.0, 1.0, 0.0))
	await J.frames(self, 60)
	var bolt := int((ce._targets_by_id["dummy_mail"] as Dictionary).hits_taken) - hits0
	_gate("MS2", bool(fan.get("ok", false)) and struck == 3 and by == 1 and lit == 3 and owners == [1, 1, 1] and paid > 3.0 and bolt > 0 and int(field.last.slot) == 1,
		"his Fan and his Flame are slot 1's: his Will, his fire on the posts", "struck %d by slot %d, alight %d (owners %s), Will paid %.0f; the bolt %d" % [struck, by, lit, owners, paid, bolt])

	# ---- rot, and the hand that used it
	await LJ.walk_to(self, v, mid + Vector3(0.0, 0.0, 3.0), 0.0)
	v._valley_spells()
	var far := Vector3.ZERO                          # where nobody of the town sees it: rot is a crime anywhere before eyes
	for i in 24:
		var q := Vector3(cos(TAU * i / 24.0), 0.0, sin(TAU * i / 24.0)) * 70.0
		if far == Vector3.ZERO or q.distance_to(here()) < far.distance_to(here()):
			far = q
	await LJ.walk_to(self, v, far, 0.0)
	var rot := await _cast("Rot Dart", here() + Vector3(0.0, 8.0, 12.0))
	var holy := await _cast("Sanctity Palm", here() + Vector3(0.0, 1.0, 3.0))
	_gate("MS3", bool(rot.get("ok", false)) and c.rot_today(1) and not c.rot_today(0) and String(holy.get("why", "")) == "rot_today" and law.bounty(1) == 0,
		"rot stains his own hand and no other", "rot %s, stained 1 %s 0 %s, sanctity '%s'" % [rot.get("ok", rot.get("why")), c.rot_today(1), c.rot_today(0), holy.get("why", "-")])

	# ---- the street
	var said: Array = []
	var t0 := Time.get_ticks_msec()
	while said.size() < 2 and Time.get_ticks_msec() - t0 < 240000:
		if eyes_now() == 0 or not MagicLaw.in_town(v, here()) or MagicLaw.in_yard(v, here()) or _under_roof(here()):          # (in the hall the staff goes up against the beams: a touch, which the law lets pass)
			var best := Vector3.INF
			var most := 0
			var obs: Array = v._deeds_presenter().observers()
			for o: Dictionary in obs:
				var at: Vector3 = (o["pos"] as Vector3) + (o["facing"] as Vector3) * 5.0
				var n := obs.filter(func(q: Dictionary) -> bool: return (q["pos"] as Vector3).distance_to(at) < 12.0).size()
				if n > most and Vector2(at.x, at.z).length() < 55.0 and not MagicLaw.in_yard(v, at) and not _under_roof(at):
					most = n
					best = at
			await LJ.walk_to(self, v, best if best != Vector3.INF else STREET, 0.0)
			await J.frames(self, 20)
			continue
		await J.staff(self, v)
		var sky := await _sky()
		if sky == Vector3.INF:
			await LJ.walk_to(self, v, STREET, 0.0)
			continue
		await _cast("Flame", sky)
		var what := String(ValleyMagicLife.of(v).last_law.get("what", ""))
		print("  Flame at %s: %s, %d eyes" % [here(), ValleyMagicLife.of(v).last_law, eyes_now()])
		if what in ["warned", "charged"]:
			said.append(what)
	_gate("MS4", said == ["warned", "charged"] and c.warned(1) and not c.warned(0) and law.bounty(1) > 0 and law.bounty(0) == 0,
		"the town warns and charges slot 1, not slot 0", "%s; bounty 1: %d, 0: %d" % [said, law.bounty(1), law.bounty(0)])

	# ---- saved and loaded
	for _i in 4:
		if v._is_any_modal_open():
			await J.press(self, &"dialogue_close")
			await J.press(self, &"ui_cancel")
	var owed := law.bounty(1)
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	c.from_dict(1, {})
	c.bridge().forget_composed(1, 0)
	var bare := not c.warned(1) and c.bridge().spellbook_of(1).size() == 2
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	c = craft()
	law = ValleyLaw.of(v.session)
	var after: Array = c.bridge().spellbook_of(1).map(func(r: Dictionary) -> String: return ValleyMagicLife.spell_name(r))
	_gate("MS5", bare and after == mine and c.warned(1) and c.rot_today(1) and law.bounty(1) == owed and c.bridge().spellbook_of(0).is_empty() and not c.warned(0) and v.local_slot == 1,
		"his book, his warning and his charge come back to him alone", "%s, warned %s, bounty %d of %d; slot 0 %s" % [after, c.warned(1), law.bounty(1), owed, c.bridge().spellbook_of(0)])
	await _end(j)
