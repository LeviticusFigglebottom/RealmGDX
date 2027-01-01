extends SceneTree
## Cloud CT, spec row V45: rooms behind Belorgard's trade houses, the keeper at work in them. From a default New Journey:
##   VR0  the six trades besides the Flagon have a room, each with a keeper's place
##   per house, in its open hours:
##   VR1  the door names the business; the card names its staff and lets him in
##   VR2  inside: on the floor, the keeper at his place, not in the wall and not in the doorway
##   VR3  the key at the keeper opens the business's own card, and one job is done there
##   VR4  two pieces or more tell of the trade; none has words without standing there
##   VR5  the key at the doorway sets him outside
##   then:
##   VR6  shut: the door says so and offers no way in, and no keeper stands inside (planted: the same house, its hours past)
##   VR7  the Flagon's door still leads into the Flagon's own room
##   godot --headless --path game --script res://tests/townlife/test_town_trade_rooms.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var D: RefCounted
var v: LivingValley
var hv: HomeVisits
var tl: TownLife


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS      # what a New Journey of today gets
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _to_door(h: Dictionary) -> void:
	await D.run_to((h["door"] as Vector3) + (h["out"] as Vector3) * 1.3, h["door"])
	await D.frames(3)


func _until(site: String, state: String) -> bool:
	for _i in 50:             # a rest day in between: shut from one evening to the morning after the next
		if hv.home_state(v, site) == state:
			return true
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(20)
	return false


func _visit(site: String, h: Dictionary) -> void:
	var open := await _until(site, "trade")
	await _to_door(h)
	var b := hv.business_of(v, site)
	var pr: String = D.prompt()
	await D.press(&"interact")
	_gate("VR1 " + site, open and pr.contains(String(b["name"])) and hv.card_open() and str(hv.last_card["facts"]).contains(String(b["keeper"])) and hv.last_card["choices"].size() == 2 and not str(hv.last_card["facts"]).contains("_"),
		"'%s'; %s" % [pr, str((hv.last_card["facts"] as Array)[0]["v"])], str(hv.last_card.get("subtitle", "")))
	hv._card.choice_selected.emit("go_in")
	await D.frames(60)
	var at := v.player_actor.global_position
	var spot := HomeVisits._keeper_spot(h)
	var kp: Vector3 = spot.get("pos", Vector3.INF)
	_gate("VR2 " + site, hv.inside_of(v, at) == site and absf(at.y - (h["door"] as Vector3).y) < 0.6 and hv._at_work.has(site) and hv._keepers.has_person(site) and kp.distance_to(h["door"]) > 1.0,
		"inside; %s at work %.1f m from the door" % [b["keeper"], kp.distance_to(h["door"])])
	# He steps up to the keeper and does one thing there.
	var toward := (at - kp)
	toward.y = 0.0
	v.world.teleport_player(v.player_actor, kp + toward.normalized() * 1.3 + Vector3(0, 0.1, 0))
	LJ.face(v, kp)
	await D.frames(6)
	var kpr: String = D.prompt()
	await D.press(&"interact")
	await D.frames(2)
	var card := tl.card_open() and String(tl.last_card.get("title", "")).contains(String(b["name"]))
	var did := ""
	for id: String in D.card_ids():
		if id.begins_with("act:") and await D.click(id):
			if String(tl.last_outcome.get("text", "")) != "":
				did = id
				break
	if tl.card_open():
		await D.click("leave")
	_gate("VR3 " + site, card and did != "", "the keeper's own card, and one job done: %s" % did, "'%s' %s" % [kpr, str(tl.last_outcome.get("text", "")).left(90)])
	var told: Array = []
	var stands: Array = []
	for lk: Dictionary in h["looks"]:
		var kind := HomeVisits.plain_kind(String(lk["kind"]))
		stands.append(kind)
		if kind == "keeper" or told.has(kind) or HomeVisits.look_text(site, kind) == "":
			continue
		v.world.teleport_player(v.player_actor, (lk["pos"] as Vector3) + Vector3(0, 0.1, 0))
		await D.frames(6)
		hv.last_text = ""
		await D.press(&"interact")
		await D.frames(2)
		if hv.last_text == HomeVisits.look_text(site, kind):
			told.append(kind)
		if tl.card_open():
			await D.click("leave")
	var dead: Array = (HomeVisits.entry(site)["looks"] as Dictionary).keys().filter(func(k: String) -> bool: return not stands.has(k))
	_gate("VR4 " + site, told.size() >= 2 and dead.is_empty(), "%d pieces tell of the trade" % told.size(), "%s; words for what is not there %s" % [str(told), str(dead)])
	v.world.teleport_player(v.player_actor, (h["door"] as Vector3) - (h["out"] as Vector3) * 0.6 + Vector3(0, 0.1, 0))
	LJ.face(v, (h["door"] as Vector3) + (h["out"] as Vector3) * 3.0)
	await D.frames(6)
	await D.press(&"interact")
	await D.frames(20)
	_gate("VR5 " + site, hv.inside_of(v, v.player_actor.global_position) == "", "the key at the doorway sets him outside")


func _run() -> void:
	D = TD.new(self, "town_trade_rooms")
	var j: Dictionary = await D.boot()
	v = D.v
	if not bool(j.get("ok", false)):
		_gate("VR0", false, "New Journey boots", str(j))
		quit(1)
		return
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")   # the guided road's offer, set aside by its button
	hv = ValleyLife.of(v).provider("home_visits") as HomeVisits
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	v.session.surfaces.credit_coin(v.local_slot, 60)   # scaffolding: a purse for six counters
	var rooms: Dictionary = {}
	var lacking: Array = []
	for site: String in (HomeVisits.doc()["trades"] as Dictionary).keys():
		if hv.homes(v).has(site) and not HomeVisits._keeper_spot(hv.homes(v)[site]).is_empty():
			rooms[site] = hv.homes(v)[site]
		else:
			lacking.append(site)
	_gate("VR0", rooms.size() == 6 and lacking.is_empty(), "%d trades have a room and a keeper's place" % rooms.size(), str(lacking))
	for site: String in rooms.keys():
		await _visit(site, rooms[site])
	if not rooms.is_empty():
		var s0: String = rooms.keys()[0]
		var shut := await _until(s0, "shut")
		await _to_door(rooms[s0])
		await D.frames(60)
		var pr: String = D.prompt()
		await D.press(&"interact")
		_gate("VR6", shut and pr.contains("shut") and (hv.last_card["choices"] as Array).size() == 1 and not hv._at_work.has(s0) and not hv._keepers.has_person(s0),
			"planted: at %.1f h the same door is shut and nobody stands inside" % TownLife.hour_of(v), pr)
		hv._card.choice_selected.emit("leave")
		await D.frames(4)
	var e := FlagonDoor.of(v).entry()
	await D.run_to((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2, e["door"])
	await D.frames(3)
	_gate("VR7", FlagonDoor.of(v).at_door(v.player_actor.global_position) or FlagonDoor.of(v).on_step(v.player_actor.global_position), "the Flagon's door leads into the Flagon", D.prompt())
	print("TOWN TRADE ROOMS: %d/%d passed" % [checks - fails, checks])
	await D.finish()
	quit(1 if fails > 0 else 0)
