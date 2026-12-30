extends SceneTree
## Cloud U, a killing counts everywhere: one of the dead one's house, once, later, on a road (LandKin). New Journey, Belorgard's own road.
##   LN1  owed once for a place, however many died there; not before its day. PLANTED: nobody ever comes
##   LN2  on its day, out on the road, somebody stands before him, with the dead one's name and the place; F5 and F9 keep who is owed
##   LN3  the word: a row answers it, and nobody comes a second time
##   LN4  the blade: "Draw" makes a fight of it, with a foe who bears the name of that house
##   LN5  the offer: the purse is lighter by the sum
##   LN6  who has answered for it is met otherwise than who has not (by the weights, over many dead)
## HARNESS: the killing is written into the book by hand, the way is given for LN3 to LN5, he is set down on the road.
##   godot --headless --path game --script res://world/killing/tests/test_land_kin.gd

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var lf: LandFighters = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _wild() -> WildEncounters:
	return ValleyLife.of(c.v).provider("wild") as WildEncounters


func _today() -> int:
	return TownMemory.tick_of(c.v.session) / 1440


func _live() -> Dictionary:
	return _wild()._live.get(c.v.local_slot, {})


## A place on a road outside every town.
func _on_a_road() -> bool:
	var we := _wild()
	we._ensure_roads(c.v)
	for id: String in we._roads:
		var pts: PackedVector2Array = we._roads[id]["pts"]
		for i in range(1, pts.size() - 1):
			var at: Vector3 = c.LJ.ground(c.v, Vector3(pts[i].x, 0.0, pts[i].y))
			var pl := we.place_info(c.v, at)
			if bool(pl["on_road"]) and not bool(pl["in_town"]) and c.v.player_actor.global_position.distance_to(at) < 600.0:
				c.LJ.stand(c.v, at, at + Vector3(pl["dir"].x, 0.0, pl["dir"].y))
				await c.seconds(1.5)
				return true
	return false


## The meeting of way `w`, set before him now; its live row.
func _meet(w: String) -> Dictionary:
	_wild()._live.erase(c.v.local_slot)
	LandKin.planted_way = w
	var k := {"dead": "Ned Shepherd", "place": "Caelunmund", "sid": "77", "culture": "hearthfolk", "met": false, "day": _today()}
	var came := lf.kin.meet(c.v, k)
	LandKin.planted_way = ""
	return _live() if came else {}


func _choose(id: String) -> bool:
	var e := _live()
	await c.D.run_to(e["pos"], e["pos"], 1.6)
	await c.D.press(&"interact")
	await c.D.frames(4)
	var ok: bool = await c.D.click(id)
	await c.D.frames(6)
	return ok


func _run() -> void:
	c = LC.new()
	await c.boot(self, "land_kin")
	if c.v == null:
		quit(1)
		return
	c.v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	lf = c.v.land_fighters()
	await c.pass_to_hour(10.0)
	var road := await _on_a_road()
	c.gate("LN0", road, "he stands on a road outside every town")
	var d := {"name": "Ned Shepherd", "place": "Caelunmund", "sid": "77", "culture": "hearthfolk", "day": _today()}
	lf.kin.owed(d)
	lf.kin.owed(d.merged({"name": "Hildwyn Shepherd"}, true))
	var book := lf.book()
	c.gate("LN1", book.kin.size() == 1 and int(book.kin[0]["day"]) >= _today() + 5, "one is owed, some days from now", str(book.kin))
	await c.seconds(4.0)
	var early := _live().is_empty()
	book.kin[0]["day"] = _today()
	LandKin.planted_nobody = true
	await c.seconds(5.0)
	c.gate("LN1", early and _live().is_empty(), "not before its day; planted: nobody ever comes")
	await c.save_load()
	lf = c.v.land_fighters()
	book = lf.book()
	c.gate("LN2", book.kin.size() == 1 and String(book.kin[0]["dead"]) == "Ned Shepherd" and not bool(book.kin[0]["met"]), "F5 and F9 keep who is owed")
	LandKin.planted_nobody = false
	await _on_a_road()
	await c.seconds(5.0)
	var e := _live()
	c.gate("LN2", not e.is_empty() and String(e["kind"]).begins_with("kin_") and String(e["vars"]["dead"]) == "Ned Shepherd" and String(e["vars"]["kin"]).ends_with("Shepherd") and bool(book.kin[0]["met"]),
		"on its day one of the house stands on the road", "%s, %s" % [e.get("kind", "nobody"), (e.get("vars", {}) as Dictionary).get("kin", "")])
	e = _meet("kin_word")
	var said := await _choose("sorry") if not e.is_empty() else false
	_wild()._live.erase(c.v.local_slot)
	await c.seconds(5.0)
	c.gate("LN3", said and _live().is_empty(), "the word is answered, and nobody comes a second time", _live().get("kind", ""))
	e = _meet("kin_offer")
	var purse: int = c.purse()
	var stone := int((e.get("vars", {}) as Dictionary).get("stone", 0))
	var gave := await _choose("give") if not e.is_empty() else false
	c.gate("LN5", gave and stone > 0 and c.purse() == purse - stone, "the offer: he gives the sum", "%d, %d, then %d" % [stone, purse, c.purse()])
	e = _meet("kin_blade")
	var drew := await _choose("fight") if not e.is_empty() else false
	await c.seconds(1.0)
	var foe: Array = c.v.combat_encounters._fighters.filter(func(f: Dictionary) -> bool: return String(f["display_name"]).ends_with("Shepherd"))
	c.gate("LN4", drew and foe.size() == 1, "the blade: one foe, of that house", str(foe.map(func(f: Dictionary) -> String: return f["display_name"])))
	var n := {"open": 0, "answered": 0}
	for how: String in n:
		for i in 200:
			n[how] += int(LandKin.pick(how, "Somebody %d" % i) == "kin_blade")
	c.gate("LN6", int(n["open"]) > int(n["answered"]) + 25 and int(n["answered"]) > 5, "who has not answered for it meets the blade more often", str(n))
	quit(await c.end("LAND KIN"))
