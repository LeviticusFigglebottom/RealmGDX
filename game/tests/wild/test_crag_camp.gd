extends SceneTree
## Cloud Y: the outlaws' camp on the crag, its card and its three living men say the same (game/world/wild/places/crag_camp.gd; QA, 1 January:
## the card said "they scatter" while all three stood there and struck him down). New Journey, the key and the card's buttons.
##   CC1  round Wilkin's wagon the key is the wagon's on every side; planted: six metres off it is the camp's
##   CC2  by day and by night the card says they are there and offers to go in among them; nothing of it empties the camp
##   CC3  paid, they leave him be in their midst, by day, for as long as he stands there; planted: unpaid they are on him
##   CC4  a blow ends the peace, and he is told
##   CC5  he goes in among them: the card shuts, they are up, he has no spoil, and the camp is not empty
##   CC6  with one of them dead no money is taken; with all dead the card says it is empty
##   CC7  a journey saved with "empty" on the card while the men stood says now that they are there
##   CC8  no SCRIPT ERROR
## Set by code, and said so: where he stands (put down near by), the hour, and the blows (apply_ally_melee_hit).
## Run: godot --headless --path game --script res://tests/wild/test_crag_camp.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const MEN := CragCamp.MEN

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, "  [" + more + "]" if more != "" else ""])


func _put(p: Variant, at: Vector3, to: Vector3) -> void:
	var v: LivingValley = p.v
	v.world.teleport_player(v.player_actor, Vector3(at.x, v.world.ground_y_at(at.x, at.z) + 0.1, at.z))
	v.player_actor.velocity = Vector3.ZERO
	p.look_at(to)
	await p.frames(20)


func _aggro(v: LivingValley) -> int:
	var n := 0
	for f: Dictionary in v.combat_encounters._fighters:
		n += int(String(f["id"]) in MEN and bool(f["alive"]) and bool(f["aggro"]))
	return n


func _calm(p: Variant) -> void:
	var v: LivingValley = p.v
	await _put(p, CragCamp.home(v) + Vector3(70.0, 0.0, 30.0), CragCamp.home(v))
	v.combat_encounters.stand_down()
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	for i in 40:
		await p.frames(30)
		if _aggro(v) == 0 and v.combat_encounters._fighters.all(func(f: Dictionary) -> bool: return not String(f["id"]) in MEN or not String(f["state"]) in ["return", "chase"]):
			return


func _kill(v: LivingValley, id: String) -> void:
	for i in 12:
		v.combat_encounters.apply_ally_melee_hit(id, {"amount": 60.0, "damage": 60.0, "type": "slash", "dir": Vector3.FORWARD})
		if not bool(v.combat_encounters.get_target_status(id).get("alive", false)):
			return


func _row(spec: Dictionary, id: String) -> Dictionary:
	for c: Dictionary in spec["choices"]:
		if String(c["id"]) == id:
			return c
	return {}


func _hour(v: LivingValley, h: float) -> void:
	ValleyOrientation.pass_minutes(v, posmod(int(h * 60.0) - posmod(int(ValleyPlaces._tick(v)), 1440), 1440))


func _run() -> void:
	var p := QP.new(self, "y_crag")
	if not await p.boot(true, "old_empire", 5):
		_gate("CC0", false, "New Journey boots")
		quit(1)
		return
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var home := CragCamp.home(v)
	var id := ""
	for r: Dictionary in pl.plan_list:
		if CragCamp.is_it(v, r):
			id = String(r["id"])
	_gate("CC0", id != "" and CragCamp.held(v, pl.place_by_id(id)), "the crag's camp is a place of this country, and its men stand in it", "%s, %s" % [id, CragCamp.men(v)])
	var at: Vector3 = pl.place_by_id(id)["pos"]
	_hour(v, 11.0)

	# paid for, so that they leave him to it while the key is asked
	pl._open = {"type": "place", "id": id}
	var spec := pl._place_spec(v, id, {})
	var day_ok := String(_row(spec, "raid")["text"]) == String(CragCamp.words(pl)["go_in"]) and bool(_row(spec, "raid")["enabled"]) and bool(_row(spec, "pay")["enabled"])
	_hour(v, 23.0)
	spec = pl._place_spec(v, id, {})
	_gate("CC2", day_ok and String(_row(spec, "raid")["text"]) == String(CragCamp.words(pl)["go_in"]) and not str(spec).contains("camp is empty for days"), "by day and by night the card offers to go in among them, and promises no empty camp", String(_row(spec, "raid")["hint"]))

	# a journey saved with the old card's word
	pl.store(v).place(id)["cleared_until"] = ValleyPlaces.today(v) + 9
	var states := pl.wp.states_of("bandit_camp", pl._ctx(v, pl.place_by_id(id))["st"], ValleyPlaces.today(v), 11.0, pl._ctx(v, pl.place_by_id(id))["facts"])
	_gate("CC7", "occupied" in states and not "cleared" in states and String(pl.body_state(id, v)["state"]) == "occupied", "a card that said empty while they stood there says now that they are there", str(states))
	pl.store(v).place(id).erase("cleared_until")

	_hour(v, 11.0)
	await _calm(p)
	await _put(p, at + Vector3(2.0, 0.0, 1.0), at)
	await p.frames(240)
	var unpaid := _aggro(v)
	await _calm(p)
	var purse: int = p.purse()
	pl._open = {"type": "place", "id": id}
	var r1 := pl._place_choice(v, id, "pay")
	await p.frames(40)
	await _put(p, at + Vector3(2.0, 0.0, 1.0), at)
	var hp: float = v.player_actor.vitals.hp
	var most := 0
	for i in 40:
		await p.frames(30)
		most = maxi(most, _aggro(v))
	_gate("CC3", unpaid > 0 and bool(r1["ok"]) and p.purse() == purse - 5 and most == 0 and v.player_actor.vitals.hp >= hp, "paid, they leave him be in their midst (planted: unpaid they are on him)", "unpaid %d after him; paid %d; %d copper less" % [unpaid, most, purse - p.purse()])

	var wg := ValleyWagon.of(v)
	var wrong: Array[String] = []
	var sides := 0
	if wg != null and wg.root != null:
		var w: Vector3 = wg.root.global_position
		for i in 12:
			var a := TAU * i / 12.0
			for far: float in [1.7, 2.1, 2.45]:
				var q := w + Vector3(sin(a), 0.0, cos(a)) * far
				if absf(v.world.ground_y_at(q.x, q.z) - w.y) > 1.2:
					continue
				var me := Vector3(q.x, v.world.ground_y_at(q.x, q.z), q.z)
				v.player_actor.global_position = me
				p.look_at(w)
				await physics_frame
				sides += 1
				var said := String(v.key_use().get("words", ""))
				if said.contains(String(pl.wp.places["bandit_camp"]["prompt"])):
					wrong.append("%.1f m at %d deg: %s" % [far, roundi(rad_to_deg(a)), said])
				elif said != WilkinLine.words("wagon.prompt"):
					print("    %.1f m at %d deg: '%s'" % [far, roundi(rad_to_deg(a)), said])
		await _put(p, at + (at - w).normalized() * 3.0, at)
	var off: String = String(v.key_use().get("words", ""))
	_gate("CC1", sides >= 12 and wrong.is_empty() and off.contains(String(pl.wp.places["bandit_camp"]["prompt"])), "round the wagon the key is never the camp's (planted: a few steps off it is)", "%d places asked; %s; off it '%s'" % [sides, str(wrong), off])

	await _put(p, at + Vector3(2.0, 0.0, 1.0), at)
	pl.toast_log.clear()
	v.combat_encounters.apply_ally_melee_hit(MEN[1], {"amount": 8.0, "damage": 8.0, "type": "slash", "dir": Vector3.FORWARD})
	await p.frames(240)
	_gate("CC4", String(CragCamp.words(pl)["broken"]) in pl.toast_log and not pl.store(v).place(id).has(CragCamp.PEACE) and _aggro(v) > 0, "a blow ends the peace, he is told, and they come", "%d after him; %s" % [_aggro(v), pl.toast_log])

	await _calm(p)
	_hour(v, 23.0)
	var had := str(v.session.m9_world.item_ledger.slot_state(v.local_slot).get("commodities", {}))
	pl._open = {"type": "place", "id": id}
	var r2 := pl._place_choice(v, id, "raid")
	await p.frames(10)
	var up := _aggro(v)
	_gate("CC5", bool(r2.get("close", false)) and up == 3 and not pl.store(v).place(id).has("cleared_until") and str(v.session.m9_world.item_ledger.slot_state(v.local_slot).get("commodities", {})) == had, "he goes in among them: the card shuts, they are up, no spoil out of the air, and the camp is not empty", "%d up; %s" % [up, r2.get("text", "")])

	_kill(v, MEN[0])
	spec = pl._place_spec(v, id, {})
	var one := not bool(_row(spec, "pay")["enabled"]) and not bool(pl._place_choice(v, id, "pay")["ok"])
	_kill(v, MEN[1])
	_kill(v, MEN[2])
	spec = pl._place_spec(v, id, {})
	_gate("CC6", one and int(CragCamp.men(v)["alive"]) == 0 and (_row(spec, "raid").is_empty() or not bool(_row(spec, "raid")["enabled"])) and (_row(spec, "pay").is_empty() or not bool(_row(spec, "pay")["enabled"])), "with one dead no money is taken; with all dead there is nobody to pay or to raid", "%s; %s" % [CragCamp.men(v), str(spec["facts"]).left(160)])
	_gate("CC8", p.trap.count == 0, "no SCRIPT ERROR", "%d %s" % [p.trap.count, str(p.trap.lines.slice(0, 5))])
	print("test_crag_camp: %d/%d passed" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)
