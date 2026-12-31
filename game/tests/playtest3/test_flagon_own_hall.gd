extends SceneTree
## The Flagon of the town itself (FlagonDoor.own_hall; lane people, 29 December).
##   FH1  a journey begun with the switch on is marked, and keeps the mark through a save; one begun with it off is not
##   FH2  he walks through the open door and stands in the hall, in the same valley: no other scene, no card, no "Enter"
##   FH3  a bed is asked for at the bar, not at the door; on the first visit by day the bed is not offered before Marta's word
##   FH6  dice and songs are in the hall, with room to stand at them; in a journey from before they stand before the door
##   FH7  the pot, the cask and the guest book of the old room are in the hall and do what they did, and the book keeps
##   FH8  the watch does not go out after one of the four for the old matter of the loaded dice (it was out for good, and answered nobody)
##   FH4  PLANTED: without the mark (a journey from before) the door leads into the old room as it did
##   FH5  the four who lived only in the old room are people of the town there, once each, and in the hall in the evening
##   FH9  two places at the tables stay free for the player at every hour, nobody sits, stands or is bound there; PLANTED: without the mark they fill
##   FH10 upstairs each room has one thing to read or use, in reach of where one stands at it; the dice fall; PLANTED: a loft of before has none
##   FH11 the lantern before the front door hangs outside: nothing of it is in the room behind; PLANTED: its arm of before is told
##   godot --headless --path game --script res://tests/playtest3/test_flagon_own_hall.gd

const E := preload("res://people/people_enums.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	if not good:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])


## Of eight places round `at` (1.2 m, inside the 1.6 m of the key), how many hold a man on his feet.
func _room_at(v: LivingValley, at: Vector3) -> int:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var n := 0
	for k in 8:
		var way := Vector3(sin(k * TAU / 8.0), 0.0, cos(k * TAU / 8.0)) * 1.2
		q.transform = Transform3D(Basis.IDENTITY, at + way + Vector3(0.0, 0.95, 0.0))
		if bool(v.world.landscape.call(&"in_tavern", at + way)) and v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			n += 1
	return n


## The hall at `hour`: the kept places, who is on, by or bound for one, and who stands in another.
func _kept(v: LivingValley, hour: float) -> Dictionary:
	ValleyOrientation.pass_minutes(v, int(fposmod(hour - float(v.atmosphere_rig.get_hour()), 24.0) * 60.0))
	for _i in 360:
		await process_frame
	var res := v.ai_director.residents
	var keep: Array = res.places.seats.values().filter(func(s: Dictionary) -> bool: return bool(s.get("keep", false)))
	var there := res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == ValleyResidents.PH_AT and bool(v.world.landscape.call(&"in_tavern", a.pos)))
	var on: Array = []
	for s: Dictionary in keep:
		if String(s["holder"]) != "":
			on.append(s["holder"])
		for a: ValleyResidents.Agent in there:
			if Vector2(a.pos.x, a.pos.z).distance_to(s["pos"]) < 0.7:
				on.append(a.key)
	var into: Array = []
	for i in there.size():
		for k in i:
			if (there[i].pos as Vector3).distance_to(there[k].pos) < 0.35:
				into.append([there[i].key, there[k].key])
	return {"places": keep.size(), "on": on, "there": there.size(), "sit": there.filter(func(a: ValleyResidents.Agent) -> bool: return a.seated).size(), "in each other": into}


func _run() -> void:
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	var j: Dictionary = await LJ.begin(self, "own_hall")
	var v: LivingValley = j.get("v")
	if not bool(j.ok):
		ok("FH1", false, "the journey opens", j.get("error"))
		quit(1)
		return
	for _i in 20:
		await physics_frame
	var door := FlagonDoor.of(v)
	ok("FH1", door.own_hall() and v.session.rooms_rev == RoomsSwitch.NEW_JOURNEYS, "a new journey has the hall", v.session.rooms_rev)
	var path := String(j["tmp"]).path_join("own_hall.rlmsav")
	var saved := v.session.save_valley(path, {}, {})
	v.session.rooms_rev = RoomsSwitch.OLD
	var back := v.session.load_valley(path)
	ok("FH1", bool(saved.get("ok", false)) and bool(back.get("ok", false)) and door.own_hall(), "the mark comes back with the save", [saved.get("error", ""), back.get("error", "")])
	var store: Object = v.session.deeds.ensure()
	var four: Array = ["brannoc", "pip", "mags", "tobble"]
	var there := four.filter(func(k: String) -> bool: return v.ai_director.residents.agent(k) != null and int(store.person_by_key(StringName(k))) != 0)
	var twice := ValleyPeople.add_house(store, AiData.load_doc("flagon_house"))
	ok("FH5", there.size() == 4 and twice == 0, "the four of the old room are people of the town, each once", [there, twice])
	var table: ResidentScheduleTable = v.ai_director.table
	var sit := table.people.filter(func(p: Dictionary) -> bool: return String(table.at_person(p, 20 * 60).get("zone", "")) == "inn_tables")
	print("INFO FH5 at eight in the evening %d want a seat in the hall: %s" % [sit.size(), sit.map(func(p: Dictionary) -> String: return String(p["key"]))])
	ok("FH5", four.all(func(k: String) -> bool: return sit.any(func(p: Dictionary) -> bool: return String(p["key"]) == k)), "and all four are in the hall at eight", sit.size())
	var e := door.entry()
	var d: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var world_before := v.get_instance_id()
	LJ.stand(v, d + od * 2.5, d)
	await physics_frame
	ok("FH2", not door.on_step(v.player_actor.global_position) and not door.on_step(d) and FlagonDoor.prompt_for(v, d) == "", "no 'Enter' at the door", FlagonDoor.prompt_for(v, d))
	var to: Vector3 = d - od * 2.0
	for _i in 200:                       # his own feet: the way in is walked, against the hall's own walls and floor
		var p := v.player_actor.global_position
		var way := Vector3(to.x - p.x, 0.0, to.z - p.z)
		if way.length() < 0.3:
			break
		v.player_actor.velocity = way.normalized() * 2.4 + Vector3.DOWN
		v.player_actor.move_and_slide()
		await physics_frame
	for _i in 10:
		await process_frame
	var here := v.player_actor.global_position
	var launcher: RealmLauncher = j["launcher"]
	ok("FH2", bool(v.world.landscape.call(&"in_tavern", here)) and is_instance_valid(v) and launcher.active_world == v and v.get_instance_id() == world_before and door.last_enter.is_empty(),
		"he stands in the hall, in the same valley", [here - (e["room_center"] as Vector3), door.last_enter])
	ok("FH2", TownKin._busy(v), "nobody calls him across the street while he is in here", "")
	var bar := door.rest_point(Vector3.ZERO)
	ok("FH3", bool(v.world.landscape.call(&"in_tavern", bar)) and bar.distance_to(d) > 3.0, "the bed is asked for inside, at the bar", bar - (e["room_center"] as Vector3))
	FlagonDoor.one_verb = true
	var line := ValleyOrientation.of(v).line()
	if door.first_visit():
		ok("FH3", String(v.legacy_use(bar).get("act", "")) != "rest", "on the first visit by day Marta has the first word", v.legacy_use(bar))
	else:
		print("OPEN FH3 not a first visit here", line.status(0) if line != null else "no line")
	FlagonDoor.one_verb = false
	ok("FH3", String(v.legacy_use(bar).get("act", "")) == "rest" and String(v.legacy_use(d + od * 1.0).get("act", "")) != "rest", "afterwards the bed is there, and not on the door's step", [v.legacy_use(bar), v.legacy_use(d + od)])
	var fam := ValleyFamily.of(v)
	for g: Array in [["dice", fam.table_pos], ["songs", fam.stage_pos]]:
		ok("FH6", bool(v.world.landscape.call(&"in_tavern", g[1])), "in the hall: " + String(g[0]), (g[1] as Vector3) - (e["room_center"] as Vector3))
		ok("FH6", _room_at(v, g[1]) >= 2, "a man can stand at them within reach, clear of walls and benches: " + String(g[0]), _room_at(v, g[1]))
	var hall := FlagonHall.of(v)
	for id: String in ["bed", "kettle", "cask", "book"]:
		var p := hall.at(id)
		var c := hall.interact_candidates(p + (e["room_center"] as Vector3 - p).normalized())
		ok("FH7", c.any(func(x: Dictionary) -> bool: return String(x["ref"]) == id) and hall.prompt_for({"ref": id}) != "", "in the hall and in the key's reach: " + id, [p - (e["room_center"] as Vector3), c.size()])
	var hero := v.player_actor
	hero.vitals.hp = hero.vitals.max_hp * 0.5
	var purse := v.session.surfaces.coin_of(0)
	v.session.surfaces.credit_coin(0, 100 - purse)
	v.session.purse.reconcile(0)
	var hp := hero.vitals.hp
	var stew := hall.choose("stew")
	ok("FH7", bool(stew["ok"]) and hero.vitals.hp > hp and v.session.surfaces.coin_of(0) == 100 - ValleyNeeds.MEAL_PRICE, "a bowl of stew: paid once, and it mends him", [stew, hp, hero.vitals.hp, v.session.surfaces.coin_of(0)])
	var ale := hall.choose("ale")
	ok("FH7", bool(ale["ok"]) and v.session.surfaces.coin_of(0) == 97 - ValleyNeeds.MEAL_PRICE, "a mug of ale", [ale, v.session.surfaces.coin_of(0)])
	hero.rig.wetness = 1.0
	var t0 := ValleyOrientation.visible_minute(v)      # what the sky shows him: a save read by itself, as above, leaves the Chronicle behind it
	ok("FH7", bool(hall.choose("warm")["ok"]) and hero.rig.wetness == 0.0 and ValleyOrientation.visible_minute(v) == t0 + 30, "warm and dry after half an hour", [hero.rig.wetness, t0, ValleyOrientation.visible_minute(v)])
	var res := v.ai_director.residents
	var guest: ValleyResidents.Agent = res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return int(store.person_by_key(StringName(a.key))) != 0)[0]
	var me := int(v.session.deeds.person_of(0))
	guest.pos = e["room_center"]
	guest.phase = ValleyResidents.PH_AT
	var pid := int(store.person_by_key(StringName(guest.key)))
	var liked := int((store.rels.get(pid, {}).get(me, {}) as Dictionary).get("opinion", 0))
	var mem: DialogueMemory = v.session.deeds.dialogue.memory(me)
	mem.last_talk.erase(pid)
	mem.first_talk.erase(pid)
	var met := {}
	for plant: String in ["stranger", ""]:
		FlagonHall.planted = plant
		hall._own_state().erase("round_day")
		hall.choose("round")
		v.session.deeds.dialogue.sessions.clear()
		var words := str((v.session.deeds.dialogue._open(me, pid) as Dictionary).get("lines", []))
		met[plant] = [v.session.deeds.dialogue.is_first_meeting(me, pid), words.left(200)]
		mem.last_talk.erase(pid)
		mem.first_talk.erase(pid)
	hall._own_state().erase("round_day")
	ok("FH7", met["stranger"][0] and not met[""][0], "whoever drank on him tonight does not take him for a new face; planted: does", met)
	liked = int((store.rels[pid][me] as Dictionary)["opinion"])
	var stood := hall.choose("round")
	var again := hall.choose("round")
	ok("FH7", bool(stood["ok"]) and int((store.rels[pid][me] as Dictionary)["opinion"]) > liked and not bool(again["ok"]), "a round for the house: they like him the better, once a day", [stood, again])
	var wrote := hall.choose("sign")
	var twice_signed := hall.choose("sign")
	v.session.save_valley(path, {}, {})
	store.lives.erase("hall")
	v.session.load_valley(path)
	var signed: Array = hall.state().get("signed", [])
	ok("FH7", bool(wrote["ok"]) and not bool(twice_signed["ok"]) and signed.size() == 1 and String(signed[0][1]) != "" and String(hall.card_spec("book")["body"]).contains(String(signed[0][1])), "his name stands in the book, once, after a save and a load", signed)
	const UP := preload("res://world/grammar/flagon_upper.gd")
	var stand := {"seat_book": "window_seat", "dice": "drovers_stool", "chart": "marta_desk", "accounts": "merchant_table", "letter": "guest_table"}
	var hall_at := Transform3D.IDENTITY
	for st: Dictionary in v.world.landscape.site_plan.sites:
		if String(st["type"]) == "tavern_hall":
			hall_at = Transform3D(Basis(Vector3.UP, float(int(st["rot"])) * PI * 0.5), Vector3((st["pos"] as Vector2).x, (e["room_center"] as Vector3).y, (st["pos"] as Vector2).y))
	for id: String in stand:
		var u: Vector2i = UP.USES[stand[id]]
		var from := hall_at * (Vector3(u.x, 0.0, u.y) / 16.0)
		from.y = FlagonRooms.at(hall, id).y - 0.7
		var c := hall.interact_candidates(from).filter(func(x: Dictionary) -> bool: return String(x["ref"]) == id)
		var spec := hall.card_spec(id)
		ok("FH10", c.size() == 1 and (c[0]["pos"] as Vector3).distance_to(from) <= float(c[0]["reach"]) and not hall.prompt_for({"ref": id}).contains("valley.hall") and String(spec["body"]).length() > 40 and not String(spec["body"]).contains("valley.hall"),
			"to read or use upstairs, in reach: " + id, [c.size(), hall.prompt_for({"ref": id})])
	ok("FH10", bool(hall.choose(FlagonRooms.THROW)["ok"]), "the drovers' dice fall", FlagonRooms.throw_dice(hall))
	var lantern := door.get_node("FlagonLamp/LanternBody") as MeshInstance3D
	var seen := lantern.global_transform * lantern.get_aabb()
	var room := hall_at * AABB(Vector3(-92.5, 0.0, -68.5) / 16.0, Vector3(184.0, 200.0, 142.0) / 16.0)
	ok("FH11", not seen.intersects(room), "the lantern before the door stays out of the room behind it", [seen, room])
	var longer := seen.expand(seen.position - (e["out_dir"] as Vector3).normalized() * (FlagonDoor.LAMP_OUT_M - FlagonDoor.LAMP_ARM_M))
	ok("FH11", longer.intersects(room), "PLANTED: with the arm it had it came through the wall", longer)
	var rev := v.session.rooms_rev
	v.session.rooms_rev = RoomsSwitch.FIRST_PASS
	ok("FH10", not FlagonRooms.at(hall, "chart").is_finite(), "PLANTED: a loft of before has none", "")
	v.session.rooms_rev = rev
	hall.open_card("cask")
	ok("FH7", hall.card_open() and v._is_any_modal_open(), "the card opens and has the screen", "")
	hall._on_choice("leave")
	for h: float in [12.5, 18.5, 19.5, 22.0]:
		var k := await _kept(v, h)
		ok("FH9", int(k["places"]) == 2 and (k["on"] as Array).is_empty(), "two places at the tables free at %.1f" % h, k)
	BelorgardPlaces.planted_no_keep = true
	var full := await _kept(v, 20.0)
	BelorgardPlaces.planted_no_keep = false
	ok("FH9", not (full["on"] as Array).is_empty(), "PLANTED: without the mark somebody has them at eight", full)
	var cheat := int(store.person_by_key(&"brannoc"))
	var after_him := func() -> int:
		return store.goals.values().filter(func(g: Dictionary) -> bool: return String(g.get("goal", "")) == "arrest" and int(g.get("target", 0)) == cheat).size()
	store.advance_to(int(store.tick) + 2 * 1440)
	ok("FH8", int(after_him.call()) == 0, "two nights on no guard is out after Brannoc for the old loaded dice", after_him.call())
	var matter: Array = store.events.keys().filter(func(id: int) -> bool: return (store.events[id].actors as Array).any(func(x: Array) -> bool: return int(x[0]) == cheat and int(x[1]) == 0) and String(E.DEED_KINDS[int(store.events[id].deed_kind)]) == "Theft")
	for id: int in matter:
		store.events[id].payload[1] = 0
	store.advance_to(int(store.tick) + 2 * 1440)
	ok("FH8", int(after_him.call()) > 0, "PLANTED: a matter the watch does not hold for settled sends them out", [after_him.call(), matter])
	v.session.rooms_rev = RoomsSwitch.OLD
	ok("FH7", hall.interact_candidates(e["room_center"]).is_empty(), "none of it in a journey from before", "")
	fam.build(v.world, false)
	ok("FH6", not bool(v.world.landscape.call(&"in_tavern", fam.table_pos)) and not bool(v.world.landscape.call(&"in_tavern", fam.stage_pos)), "a journey from before has both before the door", "")
	ok("FH4", door.on_step(d) and door.rest_point(Vector3.ZERO).distance_to(d) < 0.1, "PLANTED: a journey from before has its door as it was", door.on_step(d))
	await LJ.finish(self, j)
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
