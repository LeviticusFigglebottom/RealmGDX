extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U: a rumour of the open country, followed (lead 2026-12-24; docs/cloud/u/RUMOURS.md "In the open country"). New Journey with the
## country open; he asks Marta day by day, by keys, until she speaks of a place out in the country.
##   KR1  she tells of a place beyond Belorgard's own land, in miles, by its road or the town it lies by; it is a mark on his map
##   KR2  he goes there: something of that name is there, he finds it, the rumour is settled and the mark says how true it was
##   KR3  it stands on his map: the world's pins have it at its place
##   KR4  planted: with a teller's old reach nobody in town knows of any place past the last houses
## Run: godot --headless --path game --script res://tests/rumours/test_country_rumours.gd

const MARTA := "marta_quillfeather"
const FAR_M := 330.0


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "country_rumours")
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_gate("KR0", up, "New Journey boots the valley with the country open", String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 10:
		await physics_frame
	var vr := ValleyLife.of(v).provider("rumours") as ValleyRumours
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var book := RumourBook.of(v.session)
	var mk := MapKnowledge.of(v.session)
	var slot := v.local_slot
	var far := {}
	var heard: Array = []
	for _d in 14:
		while pl.hour(v) < 9.0 or pl.hour(v) > 17.0:
			ValleyOrientation.pass_minutes(v, 60)
			await process_frame
		if await _ask(vr):
			for r: Dictionary in book.open_rumours(slot):
				if not heard.has(r["text"]):
					heard.append(r["text"])
				if Vector2(float(r["pos"][0]), float(r["pos"][1])).length() > FAR_M and String(r["subject"]).begins_with("place:"):
					far = r
		if not far.is_empty():
			break
		ValleyOrientation.pass_minutes(v, 1440)
		await physics_frame
	print("  heard: %s" % str(heard))
	if far.is_empty():
		_gate("KR1", false, "she tells of a place out in the country", "%d heard" % heard.size())
		await _end(j)
		return
	var rid := String(far["rid"])
	var way := String(far["way"])
	var p := pl.place_by_id(String(far["subject"]).trim_prefix("place:"))
	_gate("KR1", not p.is_empty() and (way.contains("mile") or way.contains("good walk")) and String(mk.mark_of(slot, rid).get("state", "")) == "rumoured", "Marta tells of a place out in the country, and it is a mark on his map",
		"%s | %s | mark %s" % [String(far["text"]), way, str(mk.mark_of(slot, rid))])
	var at := Vector2(float(far["pos"][0]), float(far["pos"][1]))
	for s: float in [30.0, 18.0, 9.0, 3.0]:                 # the last steps to it, in its sight
		await _stand(at + Vector2(0.0, s), at)
		await create_timer(0.7).timeout
		for _i in 20:
			await physics_frame
	var r2: Dictionary = book.rumour(slot, rid)
	_gate("KR2", String(r2.get("state", "")) != "open" and String(mk.mark_of(slot, rid).get("state", "")) != "rumoured" and String(vr.last_resolved.get("rid", "")) == rid, "there it is, and the rumour is settled",
		"%s; mark %s" % [str(vr.last_resolved), String(mk.mark_of(slot, rid).get("words", ""))])
	var found := str(pl.store(v).slot(slot)).contains(String(p["id"]))
	var words := String(mk.mark_of(slot, rid).get("words", ""))
	var pins: Array = v._map_world_pins().filter(func(q: Dictionary) -> bool: return String(q["label"]) == words)
	_gate("KR3", found and pins.size() == 1, "he has found it, and it stands on his map", "found %s; %s" % [str(found), str(pins)])
	vr.mill.fault = "short_reach"
	var none := true
	for d in 30:
		var c := vr.mill.compose(int(v.session.world_seed), {"kind": "innkeeper", "id": MARTA, "pos": Vector3.ZERO, "country": true}, vr.subjects(v), {}, d, 0)
		none = none and (c.is_empty() or Vector2((c["subject"]["pos"] as Vector3).x, (c["subject"]["pos"] as Vector3).z).length() <= FAR_M)
	vr.mill.fault = ""
	_gate("KR4", none, "planted: with the old reach nobody knows of a place past the last houses")
	await _end(j)


## Up to Marta, the key, and "Rumours?" as often as she has something new today.
func _ask(vr: ValleyRumours) -> bool:
	var a: ValleyResidents.Agent = v.ai_director.residents.agent(MARTA)
	if a == null:
		return false
	for _try in 6:
		await LJ.walk_to(self, v, a.pos, 1.1)
		var me := v.player_actor.global_position
		if Vector2(a.pos.x - me.x, a.pos.z - me.z).length() < 1.8:
			break
	LJ.face(v, a.pos)
	await physics_frame
	await LJ.press(self, v, &"interact")
	for _i in 4:
		await process_frame
	var talk := ValleyTalk.of(v)
	if not talk.is_open() or talk.talking_key != MARTA:
		print("  no talk with her: '%s'" % LJ.prompt(v))
		return false
	for _n in vr.mill.per_day("innkeeper"):
		if talk.panel != null:
			for b: Button in talk.panel.choice_buttons():
				if String(b.get_meta(&"choice_id", "")) == "topic:rumours" and not b.disabled:
					b.pressed.emit()
					break
		for _i in 4:
			await process_frame
	for _k in 4:
		if not v._is_any_modal_open():
			break
		await LJ.press(self, v, &"ui_cancel")
		await process_frame
	return true
