extends SceneTree
## Cloud W (Z's REACH.md, 1 January): who stands in another town of the open country is not set down in the home town.
##   RT1  the council's chamber: in by a far town's hall, out again where he went in, on ground that is there; planted: at the home town's door
##   RT2  loaded in the chamber (nobody knows where he went in): the road outside the town he is in
##   RT3  falling in with the host: at the edge of the town he stands in; planted: at the home town's
##   RT5  what stands in the home town alone is told with its town to who reads it elsewhere, and as before to who is at home: the way to the
##        realm's hall, and to the recruiting serjeant; planted: without it
##   RT4  from the home town's own door and field everything is as it was
##   HARNESS: he is set down in the far town; the chamber's step is the call its card's row makes (test_town_council_hall presses it).
##   godot --headless --path game --script res://tests/w_travel/test_w_right_town.gd   (exit = failures)
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted
var v: LivingValley
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(400)])


func _at() -> Vector3:
	return v.player_actor.global_position


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _stands() -> void:
	for _i in 3600:
		if not v.world.is_held(v.player_actor):
			break
		await process_frame
	await D.frames(20)


func _round(from: Vector3, forget := false) -> Vector3:
	v.world.teleport_player(v.player_actor, from)
	await _stands()
	TownCouncilHall.step(v, true)
	await _stands()
	if not TownCouncilHall.is_inside(v):
		return Vector3.INF
	if forget:
		v.remove_meta(TownCouncilHall.CAME_FROM)
	TownCouncilHall.step(v, false)
	await _stands()
	return _at()


func _run() -> void:
	D = TD.new(self, "w_right_town")
	var j: Dictionary = await D.boot("", 1)
	v = D.v
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("RT0", false, "New Journey lays the open country", j)
		quit(1)
		return
	v.world.arrival_timeout_s = 300.0
	var idx := -1
	for i in v.session.valley_map.hamlets.size():
		if i != v.world.built_hamlet_idx and v.world.hamlet_in_country(i) and idx < 0:
			idx = i
	var far := v.world.hamlet_arrival(idx)
	var home := v.world.hamlet_arrival(v.world.built_hamlet_idx)
	var hv := ValleyLife.of(v).provider("home_visits") as HomeVisits
	var door: Vector3 = (hv.homes(v).get(String(TownCouncilHall.cfg().get("door", "")), {}) as Dictionary).get("door", Vector3.INF)
	var out := await _round(far)
	_ok("RT1", _flat(out, far) < 3.0 and absf(out.y - v.world.ground_y_at(out.x, out.z)) < 1.5, "out of the chamber where he went in", [v.session.valley_map.hamlets[idx]["name"], far, out])
	TownCouncilHall.planted_one_door = true
	out = await _round(far)
	_ok("RT1", _flat(out, door) < 6.0 and _flat(out, far) > 100.0, "PLANTED: the home town's door, as before", [door, out])
	TownCouncilHall.planted_one_door = false
	v.session.slot_locations[v.local_slot] = int(v.session.valley_map.hamlets[idx]["settlement_id"])
	v.world.teleport_player(v.player_actor, far)
	await _stands()
	TownCouncilHall.step(v, true)
	await _stands()
	v.remove_meta(TownCouncilHall.CAME_FROM)
	v.session.slot_locations[v.local_slot] = int(v.session.valley_map.hamlets[idx]["settlement_id"])
	TownCouncilHall.step(v, false)
	await _stands()
	_ok("RT2", _flat(_at(), far) < 6.0, "loaded in the chamber: outside the town he is in", _at())
	var mf := ValleyMusterField.of(v)
	var field := mf.field_pos()
	var edge := ValleyWarCampaign.town_edge(v, far, field)
	ValleyWarCampaign.planted_home_edge = true
	var was := ValleyWarCampaign.town_edge(v, far, field)
	ValleyWarCampaign.planted_home_edge = false
	_ok("RT3", _flat(edge, far) < 1.0 and _flat(was, field) < 0.1 and _flat(was, far) > 100.0, "the levy falls in at the edge of the town he stands in; PLANTED: at the home town's", [edge, was])
	var s := v.session
	var owner := 0
	var foe := 0
	for t: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(t["id"]) == s.active_settlement_id:
			owner = int(t["owner"])
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r["id"]) != owner and foe == 0 and bool(s.chronicle.call(&"debug_declare_war", owner, int(r["id"]))):
			foe = int(r["id"])
	s.chronicle.call(&"advance_days", 1)
	var host := 0                            # a realm with a host under arms: he may march with any (ValleyService)
	for _d in 40:
		for r2: Dictionary in s.chronicle.call(&"get_realms"):
			if int(r2.get("army", 0)) != 0 and not (r2["enemies"] as PackedInt64Array).is_empty() and host == 0:
				host = int(r2["id"])
		if host != 0:
			break
		s.chronicle.call(&"advance_days", 1)
	v.world.teleport_player(v.player_actor, far)
	await _stands()
	var res := ValleyWarCampaign.of(v).begin_march(v.local_slot, host)
	await D.frames(1)
	_ok("RT3", bool(res.get("ok", false)) and _flat(_at(), far) < 8.0, "and there he stands when he falls in", [res, _at(), far])
	ValleyWarCampaign.of(v).leave_march(v.local_slot)
	var home_sid := int(s.valley_map.hamlets[v.world.built_hamlet_idx]["settlement_id"])
	var in_home := " in " + s.settlement_name(home_sid)
	var told: Array = []
	for where: int in [int(s.valley_map.hamlets[idx]["settlement_id"]), home_sid, 0]:
		AwayTown.planted_unsaid = where == 0
		if where != 0:
			s.slot_locations[v.local_slot] = where
			s.active_settlement_id = where
		else:
			s.slot_locations[v.local_slot] = int(s.valley_map.hamlets[idx]["settlement_id"])
			s.active_settlement_id = int(s.valley_map.hamlets[idx]["settlement_id"])
		var rv := ValleyRankVerbs.of(s)
		told.append([rv.hall_word(v.local_slot, rv.home_faction(v.local_slot))["text"], load("res://people/any_sword.gd").word("objective", load("res://people/any_sword.gd")._args(s, {"realm_name": "R", "enemy_name": "E"}))])
	AwayTown.planted_unsaid = false
	_ok("RT5", told[0].all(func(t: String) -> bool: return t.contains(in_home)), "read in another town, the way names the home town", told[0])
	_ok("RT5", told[1].all(func(t: String) -> bool: return not t.contains(in_home) and not t.contains("{")), "at home as before", told[1])
	_ok("RT5", not told[2].any(func(t: String) -> bool: return t.contains(in_home)), "PLANTED: elsewhere, and nobody says where", told[2])
	s.active_settlement_id = home_sid
	s.slot_locations[v.local_slot] = int(s.valley_map.hamlets[v.world.built_hamlet_idx]["settlement_id"])
	out = await _round(home)
	_ok("RT4", _flat(out, door) < 6.0 and _flat(ValleyWarCampaign.town_edge(v, home, field), field) < 0.1, "at home: the hall's door, and the muster field", [out, door])
	await D.finish()
	print("W_RIGHT_TOWN: %d failed" % fails)
	quit(fails)
