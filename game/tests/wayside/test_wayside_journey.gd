extends SceneTree
## Cloud U parts 2 and 3 (WJ): life beside the road and animals crossing it, end to end from New Journey with player
## commands only (walk, face, press interact, press a card's button). Walk every road out of Belorgard and count the
## scenes within reach (the named mean holds on the real roads); walk up to people at a camp or a milestone, read the
## prompt, press interact, ask them, rest (an hour passes on the sky, hurts mend; a second rest the same day is
## refused); a hanging at the crossroads (the Chronicle's condemned) is announced, watched, told to the "rumours"
## provider and goes into the rumour list; war empties the road (people gone, burned camps and abandoned fields there
## to look at); animals cross the road ahead of the player, are watched ("[@interact] Watch the deer") and flee from him; the
## slot's wayside log survives a save and a load. World facts (war, a condemned outlaw, the season) are pinned through
## the valley's `wayside_facts` meta, as the dev overlay does; everything else is the live world.
## Planted faults: a forged target id and a choice the card does not hold are refused; a corrupt saved section is refused.
##
## Run: godot --headless --path game --script res://tests/wayside/test_wayside_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const STEP_M := 6.0


class FakeRumours extends RefCounted:
	var heard: Array = []
	var told: Array = []

	func tell(_lv: Node, teller: Dictionary) -> Dictionary:
		told.append(teller)
		return {"rumour_id": "r%d" % told.size(), "text": "They say the mill is haunted.", "line": "They say the mill is haunted, friend."}

	func hear_event(_lv: Node, ev: Dictionary) -> void:
		heard.append(ev)


var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	# It walks every road there is: the home valley's. (The open country's, kilometres of them, are test_region_ride's and test_roadside_clear's.)
	OS.set_environment("REALM_REGION", "0")
	var j: Dictionary = await LJ.begin(self, "wayside_journey")
	var v: LivingValley = j.get("v")
	_gate("WJ0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var s := v.session
	var vl := ValleyLife.of(v)
	var ws: WaysideLife = vl.provider("wayside") as WaysideLife
	_gate("WJ1", ws != null, "the 'wayside' provider is registered on the valley's life hook")
	if ws == null:
		await _end(j)
		return
	var rum := FakeRumours.new()
	vl.add_provider("rumours", rum)
	# Encounters of cloud Y would stand in the way of the count; they keep their own pace (rate 0 for this walk).
	(s.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
	(s.game_session.config_overrides as Dictionary)["travel.wildlife"] = 0.0
	var f := ws.world_facts(v)
	print("INFO day %d hour %.2f season %s war %.2f fair %s deaths %d condemned %d traces %d" % [int(f["day"]), float(f["hour"]), String(f["season"]),
		float(f["war"]), str(f["fair"]), (f["deaths"] as Array).size(), (f["condemned"] as Array).size(), (f["traces"] as Array).size()])
	# Day, summer, peace: the scenes' clock follows the sky.
	v.set_meta(&"wayside_facts", {"season": "summer", "war": 0.0, "fair": false, "condemned": []})
	await _walk_all(v, ws, "WJ2", "peace")
	await _talk_and_rest(v, ws, rum)
	await _hanging(v, ws, rum)
	v.set_meta(&"wayside_facts", {"season": "summer", "war": 1.0, "fair": false, "condemned": []})
	await _walk_all(v, ws, "WJ12", "war")
	await _animals(v, ws)
	_save(v, ws, j)
	await _bodies(v, ws)
	await _end(j)


## Walks every road from the town's edge to its end; counts the scenes seen within reach (30 m) and the people at them.
func _walk_all(v: LivingValley, ws: WaysideLife, gid: String, tag: String) -> Dictionary:
	var roads := ws.roads(v)
	var seen: Dictionary = {}
	var people := 0
	var traces := 0
	var walked := 0.0
	var ids: Array = roads.keys()
	ids.sort()
	for rid: String in ids:
		var r: Dictionary = roads[rid]
		var s := float(r["s0"])
		var started := false
		while s <= float(r["s1"]):
			var xz := WaysideModel.road_xz(r, s)
			if xz.length() >= 85.0:
				var p := LJ.ground(v, Vector3(xz.x, 0, xz.y))
				if not started:
					LJ.stand(v, p)
					await physics_frame
					started = true
				else:
					await LJ.walk_to(self, v, p, 0.0)
					walked += STEP_M
				for ft: Dictionary in ws.features_near(v, p, 30.0):
					if not seen.has(ft["id"]):
						seen[ft["id"]] = ft
						people += int(ft["people"])
						if String(ft["kind"]) == "trace":
							traces += 1
			s += STEP_M
	var n := seen.size()
	var gap := walked / float(maxi(1, n))
	var bodies := ws.body_count()
	print("INFO %s: %d scenes over %.0f m walked (one every %.0f m), %d people, %d traces, %d rig bodies" % [tag, n, walked, gap, people, traces, bodies])
	if tag == "peace":
		_gate(gid, n >= 4 and gap >= 40.0 and gap <= 130.0 and people >= n,
			"walking every road out of town: something to see about every 60-120 m, people at it", "%d scenes, one every %.0f m, %d people" % [n, gap, people])
	else:
		_gate(gid, n >= 4 and traces >= 1 and people < int(get_meta(&"peace_people", 1 << 30)),
			"war empties the road: fewer people, the marks of it left to see", "%d scenes, %d people, %d traces" % [n, people, traces])
	if tag == "peace":
		set_meta(&"peace_people", people)
	return {"n": n, "people": people, "walked": walked}


func _scene_of_kind(v: LivingValley, ws: WaysideLife, kinds: Array) -> Dictionary:
	var pp := v.player_actor.global_position
	var best: Dictionary = {}
	var bd := INF
	for sc: Dictionary in ws.scenes_now(v):
		if String(sc["kind"]) in kinds:
			var d := (sc["pos"] as Vector2).distance_to(Vector2(pp.x, pp.z))
			if d < bd:
				bd = d
				best = sc
	return best


func _talk_and_rest(v: LivingValley, ws: WaysideLife, rum: FakeRumours) -> void:
	var sc := _scene_of_kind(v, ws, ["camp", "traveller_rest", "woodcutters", "charcoal", "shepherd", "field_work"])
	_gate("WJ3", not sc.is_empty(), "people beside the road somewhere in the valley", String(sc.get("id", "")))
	if sc.is_empty():
		return
	var kinds := ["camp", "traveller_rest", "woodcutters", "charcoal", "shepherd", "field_work"]
	# The scenes follow the sky clock in two-hour spells; a slow frame can carry the walk over a spell's edge, so the
	# scene picked may have changed hands on arrival (WAYSIDE.md limits). Then the nearest one now is walked to (once).
	for attempt in 2:
		var at := LJ.ground(v, Vector3((sc["pos"] as Vector2).x, 0, (sc["pos"] as Vector2).y))
		await LJ.walk_to(self, v, at, 1.8)
		await physics_frame
		if not ws.scene_by_id(v, String(sc["id"])).is_empty():
			break
		print("INFO the scene's spell ended on the way (hour %.2f); walking to the nearest one now" % float(ws.world_facts(v)["hour"]))
		sc = _scene_of_kind(v, ws, kinds)
		if sc.is_empty():
			return
	for _f in 6:                                      # a tenth of a second: who walks past is not asked at every step any more, who stands is (RoadQuiet, lane Y, G137)
		await process_frame
	var spec: Dictionary = (WaysideModel.doc()["kinds"] as Dictionary)[String(sc["kind"])]
	_gate("WJ4", LJ.prompt(v) == String(spec["prompt"]), "the HUD prompt names them", "%s / %s" % [LJ.prompt(v), String(spec["prompt"])])
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	_gate("WJ5", Array(ids) == Array(spec["choices"]), "interact opens the card with its choices", str(ids))
	_gate("WJ5p", not LJ.press_card(v, "no_such_choice") and LJ.card_ids(v).size() > 0, "planted fault: a choice the card does not hold is refused")
	var talk := "talk" if "talk" in Array(ids) else "ask"
	var told0 := rum.told.size()
	LJ.press_card(v, talk)
	for _i in 3:
		await process_frame
	_gate("WJ6", rum.told.size() == told0 + 1 and String(ws.last_outcome.get("line", "")).contains("mill") and String((rum.told[-1] as Dictionary).get("kind", "")) != "",
		"asking them: the rumours provider is asked to tell (as a %s)" % String((rum.told[-1] as Dictionary).get("kind", "")) if rum.told.size() > told0 else "asking them", String(ws.last_outcome.get("line", "")))
	# Rest at a camp (the nearest one), hurt first. Camps are lit at night: if none is out now, look at a later hour.
	var pinned: Dictionary = (v.get_meta(&"wayside_facts", {}) as Dictionary).duplicate()
	pinned["sky_asks"] = ""                             # a dry evening: in the rain they pack up and go (WE, WeatherActs.shelter)
	v.set_meta(&"wayside_facts", pinned)
	var camp := _scene_of_kind(v, ws, ["camp"])
	for h: float in [21.5, 23.5, 1.5, 3.5]:
		if not camp.is_empty():
			break
		v.set_meta(&"wayside_facts", {"season": "summer", "war": 0.0, "fair": false, "condemned": [], "hour": h, "sky_asks": ""})
		camp = _scene_of_kind(v, ws, ["camp"])
	if camp.is_empty():
		_gate("WJ7", false, "a camp to rest at")
		return
	for _try in 3:                                      # the scenes of the road change every two hours: one whose spell ended on his way is gone
		await LJ.walk_to(self, v, LJ.ground(v, Vector3((camp["pos"] as Vector2).x, 0, (camp["pos"] as Vector2).y)), 1.8)
		await physics_frame
		if not ws.scene_by_id(v, String(camp["id"])).is_empty():
			break
		print("INFO the camp's spell ended on the way (hour %.2f); walking to the nearest one now" % float(ws.world_facts(v)["hour"]))
		var next := _scene_of_kind(v, ws, ["camp"])
		if next.is_empty():                             # none is out in this spell: the evening's, as above
			v.set_meta(&"wayside_facts", {"season": "summer", "war": 0.0, "fair": false, "condemned": [], "hour": 21.5, "sky_asks": ""})
			next = _scene_of_kind(v, ws, ["camp"])
		if not next.is_empty():
			camp = next
	for _f in 6:                                      # as at WJ4: who stands is asked, who walks past is not
		await process_frame
	var me := v.player_actor.global_position
	print("INFO at the camp: '%s', %.1f m from it, it is there %s, hour %.2f, sky asks '%s', mounted %s" % [LJ.prompt(v), Vector2(me.x, me.z).distance_to(camp["pos"]), not ws.scene_by_id(v, String(camp["id"])).is_empty(),
		float(ws.world_facts(v)["hour"]), str(ws.world_facts(v).get("sky_asks", "")), ValleyMounts.of(v) != null and ValleyMounts.of(v).is_mounted(v.local_slot)])
	var vt := v.player_actor.vitals
	vt.hp = vt.max_hp * 0.4
	var hour0 := v.atmosphere_rig.get_hour() if v.atmosphere_rig != null else -1.0
	var tick0 := int(v.session.chronicle.get_tick())
	await LJ.press(self, v, &"interact")
	var ok := LJ.press_card(v, "rest")
	for _i in 3:
		await process_frame
	var out := ws.last_outcome
	var hour1 := v.atmosphere_rig.get_hour() if v.atmosphere_rig != null else -1.0
	_gate("WJ7", ok and int(out.get("minutes", 0)) == 60 and vt.hp > vt.max_hp * 0.55 and int(v.session.chronicle.get_tick()) >= tick0 + 60
		and absf(fposmod(hour1 - hour0, 24.0) - 1.0) < 0.1, "resting at the camp: an hour passes (the sky with it) and hurts mend",
		"%d min, hp %.0f/%.0f, sky %.2f -> %.2f" % [int(out.get("minutes", 0)), vt.hp, vt.max_hp, hour0, hour1])
	await LJ.press(self, v, &"interact")
	var camp2 := ws.scene_by_id(v, String(camp["id"]))
	if not camp2.is_empty() and "rest" in Array(LJ.card_ids(v)):
		LJ.press_card(v, "rest")
		for _i in 3:
			await process_frame
		_gate("WJ8", not bool(ws.last_outcome.get("ok", true)), "a second rest at the same camp the same day is refused (bounded)", String(ws.last_outcome.get("text", "")))
	else:
		_gate("WJ8", true, "the camp has broken up after the hour (the scene moved on)", LJ.prompt(v))
		if ws.is_card_open():
			LJ.press_card(v, "leave")
	_gate("WJ8p", not ws.use_interact_target(v, {"id": "wayside:o:nowhere:0:camp"}), "planted fault: a forged target id is refused")


func _hanging(v: LivingValley, ws: WaysideLife, rum: FakeRumours) -> void:
	v.set_meta(&"wayside_facts", {"season": "summer", "war": 0.0, "fair": false, "hour": 11.0,
		"condemned": [{"name": "Wat Longknife", "crime": "taken on the roads for robbing travellers"}]})
	var sc := _scene_of_kind(v, ws, ["hanging"])
	_gate("WJ9", not sc.is_empty() and int(sc["people"]) >= 4, "a condemned outlaw: a hanging at the crossroads, a crowd round it", "%s at %s" % [String(sc.get("id", "")), str(sc.get("pos", ""))])
	if sc.is_empty():
		return
	var at := LJ.ground(v, Vector3((sc["pos"] as Vector2).x, 0, (sc["pos"] as Vector2).y))
	var rum0 := (v.session.quest_log.get_rumors(v.local_slot) as Array).size()
	var heard0 := rum.heard.size()
	await LJ.walk_to(self, v, at, 6.0)
	for _i in 40:
		await process_frame
	var pp := v.player_actor.global_position
	for cd: Dictionary in ws.interact_candidates(v, pp, Vector3.FORWARD):
		if String(cd["id"]) == String(sc["id"]):
			print("INFO hanging candidate at %s, player at %s, %.1f m" % [str(cd["pos"]), str(pp), Vector2(pp.x - (cd["pos"] as Vector3).x, pp.z - (cd["pos"] as Vector3).z).length()])
	var toast := ""
	for t: String in ws.toast_log:
		if t.contains("Wat Longknife"):
			toast = t
	_gate("WJ10", toast != "" and LJ.prompt(v) == "[@interact] Watch the hanging", "coming near: it is announced, and the prompt is there", "%s | %s" % [toast, LJ.prompt(v)])
	await LJ.press(self, v, &"interact")
	LJ.press_card(v, "watch")
	for _i in 3:
		await process_frame
	var rum1 := (v.session.quest_log.get_rumors(v.local_slot) as Array).size()
	var ev: Dictionary = rum.heard[-1] if rum.heard.size() > heard0 else {}
	_gate("WJ11", String(ws.last_outcome.get("text", "")).contains("Wat Longknife") and rum1 == rum0 + 1 and String(ev.get("kind", "")) == "hanging" and (ev.get("pos") is Vector3),
		"watching it: the rumour goes round, and the rumours provider hears of it at its place", "%s | heard %d" % [String(ws.last_outcome.get("text", "")), rum.heard.size()])


func _animals(v: LivingValley, ws: WaysideLife) -> void:
	v.set_meta(&"wayside_facts", {"season": "autumn", "war": 0.0, "fair": false, "hour": 6.5})
	(v.session.game_session.config_overrides as Dictionary)["travel.wildlife"] = 3.0
	var roads := ws.roads(v)
	var best := ""
	var best_len := 0.0
	for id: String in roads.keys():
		var span := float((roads[id] as Dictionary)["s1"]) - 95.0
		if span > best_len:
			best_len = span
			best = id
	var r: Dictionary = roads[best]
	var sc := 95.0
	var dir := 1.0
	var live: Array = []
	var walked := 0.0
	LJ.stand(v, LJ.ground(v, _v3(WaysideModel.road_xz(r, sc))))
	await physics_frame
	while live.is_empty() and walked < 1400.0:
		sc += dir * STEP_M
		if sc >= float(r["s1"]) - 4.0 or sc <= 95.0:
			dir = -dir
		await LJ.walk_to(self, v, LJ.ground(v, _v3(WaysideModel.road_xz(r, sc))), 0.0)
		walked += STEP_M
		live = ws.crossings_of(v.local_slot)
	_gate("WJ13", not live.is_empty(), "walking %s at dawn in autumn: animals cross the road ahead" % best, "after %.0f m: %s" % [walked, str(live[0]["draw"]["species"]) if not live.is_empty() else "none"])
	if live.is_empty():
		return
	var c: Dictionary = live[0]
	var herd := int(c["herd"])
	var wl := WaysideLife._wildlife(v)
	var m0: Array = wl.herd_members(herd)
	var p0: Vector3 = (m0[0] as Dictionary)["pos"]
	for _i in 120:
		await physics_frame
	var m1: Array = wl.herd_members(herd)
	var p1: Vector3 = (m1[0] as Dictionary)["pos"] if not m1.is_empty() else p0
	var pp := v.player_actor.global_position
	var d_road0 := WaysideModel.nearest_road({best: r}, Vector2(p0.x, p0.z))
	var d_road1 := WaysideModel.nearest_road({best: r}, Vector2(p1.x, p1.z))
	_gate("WJ14", p0.distance_to(p1) > 3.0 and Vector2(p0.x - pp.x, p0.z - pp.z).length() > 12.0,
		"they walk across the road, ahead of the player, not on top of him", "%.1f m moved, %.1f m -> %.1f m from the road, %.0f m ahead" % [
			p0.distance_to(p1), float(d_road0["dist"]), float(d_road1["dist"]), Vector2(p0.x - pp.x, p0.z - pp.z).length()])
	var ctr := ws._herd_centre(v, herd)
	LJ.face(v, ctr)
	await physics_frame
	var want := WaysideModel.fill(WaysideModel.doc(), String(WaysideAnimals.adoc(WaysideModel.doc())["words"]["prompt"]), {"name": String(c["draw"]["name"])})
	var pr := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	_gate("WJ15", pr == want and String(ws.last_outcome.get("kind", "")) == "animals" and String(ws.last_outcome.get("text", "")) != "",
		"facing them: '%s'; watching them tells the season's sight" % want, "%s | %s" % [pr, String(ws.last_outcome.get("text", ""))])
	var near := ws.animals_near(v, ctr, 40.0)
	var found := false
	for h: Dictionary in near:
		if String(h["id"]) == "herd:%d" % herd and bool(h["crossing"]):
			found = true
	_gate("WJ16", found, "animals_near (the contract) lists the crossing herd", str(near.size()))
	# Walk at them (where they are now): they flee.
	var fled := 0
	for _try in 4:
		var at := ws._herd_centre(v, herd)
		if at == Vector3.INF:
			break
		ctr = at
		await LJ.walk_to(self, v, at, 0.5)
		for _i in 12:
			await physics_frame
		fled = 0
		for m: Dictionary in wl.herd_members(herd):
			if int(m["state"]) == WildlifeHerds.FLEE:
				fled += 1
		if fled > 0:
			break
	var gone := 0.0
	var mm: Array = wl.herd_members(herd)
	if not mm.is_empty():
		gone = Vector2(((mm[0] as Dictionary)["pos"] as Vector3).x - ctr.x, ((mm[0] as Dictionary)["pos"] as Vector3).z - ctr.z).length()
	_gate("WJ17", fled >= 1 or gone > 6.0, "walking up to them, they flee", "%d fleeing, %.1f m off" % [fled, gone])
	var sightings: Array = WaysideLog.of(v.session).slot(v.local_slot)["sightings"]
	_gate("WJ18", not sightings.is_empty(), "the sighting is in the slot's wayside log", str(sightings[-1]) if not sightings.is_empty() else "")


func _save(v: LivingValley, _ws: WaysideLife, j: Dictionary) -> void:
	var s := v.session
	var path := String(j["tmp"]).path_join("wayside.rlmsav")
	var sv := s.save_valley(path)
	_gate("WJ19", bool(sv.get("ok", false)), "the journey saves", String(sv.get("error", "")))
	var before := WaysideLog.of(s).to_dict(v.local_slot)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var after := WaysideLog.of(s2).to_dict(v.local_slot)
	var same := RealmRng.canonical_json(after) == RealmRng.canonical_json(before)
	_gate("WJ20", bool(ld.get("ok", false)) and same and not (after.get("log", []) as Array).is_empty(),
		"a load keeps the wayside log (rests, sightings, what was heard)", "%d log rows%s" % [(after.get("log", []) as Array).size(),
		"" if same else "\n  before %s\n  after  %s" % [str(before), str(after)]])
	var bad := WaysideLog.new().from_dict(v.local_slot, {"schema_version": 99, "log": "x"})
	_gate("WJ20p", not bool(bad.get("ok", true)), "planted fault: a corrupt saved section is refused", String(bad.get("error", "")))
	s2.release()


## The people are real crowd rigs when the valley draws: remount the AI stack with its bodies (as the AI soak tests do),
## stand by a scene with people and let the rig factory build and pose them.
func _bodies(v: LivingValley, ws: WaysideLife) -> void:
	v._mount_ai_stack(true)
	v.set_meta(&"wayside_facts", {"season": "summer", "war": 0.0, "fair": true, "hour": 11.0, "condemned": []})
	var sc := _scene_of_kind(v, ws, ["fair"])
	if sc.is_empty():
		sc = _scene_of_kind(v, ws, ["field_work", "camp", "woodcutters", "charcoal", "traveller_rest"])
	if sc.is_empty():
		_gate("WJ21", false, "a scene with people to stand by")
		return
	LJ.stand(v, LJ.ground(v, _v3((sc["pos"] as Vector2) + Vector2(8, 0))), LJ.ground(v, _v3(sc["pos"])))
	for _i in 240:
		await process_frame
		if ws.body_count() >= mini(3, int(sc["people"])):
			break
	for _i in 10:
		await process_frame
	_gate("WJ21", ws.body_count() >= mini(3, int(sc["people"])), "with the valley drawing, the people at %s are crowd rigs, posed" % String(sc["kind"]),
		"%d rigs for %d people" % [ws.body_count(), int(sc["people"])])


static func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("WAYSIDE JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
