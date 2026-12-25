extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U: the places war makes, met in the open country (docs/cloud/u/WAR_PLACES.md). New Journey with the country open; a town of it that is
## not his home is besieged by the Chronicle's own hosts (SETUP, labelled: war is declared and the hosts made strong, no seed promises it).
##   CW1  the lines lie before that town, their front away from its walls, and nothing of the kind lay there before
##   CW2  he comes up to them: their words, the card with the Chronicle's own men and realm; he digs, is paid, and the ditch is longer
##   CW3  the body stands on the ground, his spot is free, and its watchman is there
##   CW4  somebody may be told of it: it is among what people in town talk about
##   CW5  the siege come to its own end, the next day the lines are gone, body and all
## Run: godot --headless --path game --script res://tests/war/test_country_war.gd

const WW := preload("res://tests/war/war_worlds.gd")
const MEN := 1500
const PRESET := "shattered_provinces"

var pl: ValleyPlaces = null
var town := 0


func _run() -> void:
	var sd := WW.country_besieged(PRESET, MEN)
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "country_war", PRESET, sd)
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_gate("CW0", up, "New Journey boots the valley with the country open", String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 10:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	print("  before: %s" % str(_war_rows().map(func(r: Dictionary) -> String: return "%s %s" % [r["id"], r["site"]["story"]])))
	var before := _of("siege_lines").size()
	var ch: Object = v.session.chronicle
	var days := -1
	for sid: int in WW.towns_near(ch, int(v.session.active_settlement_id)):
		if not (rl.net()["sids"] as Dictionary).has(sid):
			print("  %s is no town of this country" % v.session.settlement_name(sid))
			continue
		town = sid
		days = WW.besiege(ch, sid, MEN, 30)
		if days >= 0:
			break
	v.session.sync_all()
	await _anew()
	var lines := _of("siege_lines")
	for st: Dictionary in ch.call(&"get_settlements"):
		if (rl.net()["sids"] as Dictionary).has(int(st["id"])):
			print("  %s: besieged %s" % [String(st["name"]), str(st["besieged"])])
	if lines.is_empty():
		_why()
	_gate("CW1", days >= 0 and before == 0 and lines.size() >= 1, "SETUP: a town of the country is besieged, and the lines lie before it", "%s after %d days: %s" % [v.session.settlement_name(town), days, str(lines)])
	if lines.is_empty():
		await _end(j)
		return
	var r: Dictionary = lines[0]                    # a war besieges where it will: the lines that are there
	town = int(r["site"]["town"])
	var at := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
	var tp: Vector2 = Vector2.ZERO
	for h: Dictionary in RoadLife.plan_of(v)["hamlets"]:
		if int(h["settlement_id"]) == town:
			tp = h["pos"]
	_gate("CW1", (r["face"] as Vector2).dot((at - tp).normalized()) > 0.95 and at.distance_to(tp) < 220.0, "their front away from its walls", "%.0f m from its middle" % at.distance_to(tp))
	var heard := (ValleyLife.of(v).provider("rumours") as ValleyRumours).subjects(v).filter(func(s: Dictionary) -> bool: return String(s["id"]) == "place:" + String(r["id"]))
	_gate("CW4", heard.size() == 1 and String(heard[0]["topic"]) == "host" and int(heard[0]["level"]) == (3 if int(r["site"]["men"]) >= 800 else (2 if int(r["site"]["men"]) >= 200 else 1)), "people in town can speak of it, by as many as really lie there", str(heard))

	await _go(r, at)
	var id := String(r["id"])
	var row := WW.row_of(ch, town)
	var men := 0
	for p: Dictionary in ch.call(&"get_parties"):
		if int(p["id"]) == int(row["besieger"]):
			men = int(p["troops"])
	var words := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	var ids := Array(LJ.card_ids(v))
	LJ.press_card(v, "ask")
	for _i in 4:
		await process_frame
	var told := str(_all_words(v.hud_orchestrator.interaction_card)) + " " + str(pl.last_outcome)
	_gate("CW2", words.contains("siege lines") and ids.has("help") and ids.has("ask") and told.contains("before " + v.session.settlement_name(town)) and told.contains("%d men" % men),
		"the words and the card say whose men, how many and before which town", "%s | %s | %s" % [words, str(ids), told.left(500)])
	var up_b := pl.bodies != null and pl.bodies.is_up(id)
	_gate("CW3", up_b and absf(v.player_actor.global_position.y - v.world.ground_y_at(at.x, at.y)) < 1.0, "the lines stand, and he stands on the ground before them", "up %s, he at %s" % [str(up_b), str(v.player_actor.global_position)])
	var sig0 := String(pl.bodies.made_of(id).get("sdigest", "")) if up_b else ""
	var acts := pl.bodies.hooks_of(id, "act:help") if up_b else []
	if not acts.is_empty():
		var hp: Vector3 = acts[0]["pos"]
		await _stand(Vector2(hp.x, hp.z), Vector2(hp.x, hp.z) + (tp - at).normalized())
	while pl.hour(v) < 9.0 or pl.hour(v) > 16.0:
		ValleyOrientation.pass_minutes(v, 60)
		await process_frame
	var c0 := int(v.session.surfaces.coin_of(v.local_slot))
	await LJ.press(self, v, &"interact")
	if LJ.card_ids(v).has("help"):
		LJ.press_card(v, "help")
	for _i in 240:
		await physics_frame
	var c1 := int(v.session.surfaces.coin_of(v.local_slot))
	var sig1 := String(pl.bodies.made_of(id).get("sdigest", "")) if pl.bodies.is_up(id) else ""
	_gate("CW2", c1 == c0 + 8 and sig1 != "" and sig1 != sig0, "a day's digging is paid, and seen in the bank", "purse %d -> %d, outcome %s" % [c0, c1, str(pl.last_outcome).left(300)])

	await _walked_siege()
	# SETUP: fresh men reach the besiegers. A small host before a stout wall lies there for months, and this row asks what is left when it ends.
	print("  SETUP: the besiegers at %s are 3000 now: %s" % [v.session.settlement_name(town), str(ch.call(&"debug_set_host_troops", int(WW.row_of(ch, town).get("besieger", 0)), 3000))])
	var gone := 0
	while gone < 60 and bool(WW.row_of(ch, town).get("besieged", false)):      # to its own end: the town falls, or they go home
		await _day()
		gone += 1
	await _day()
	_gate("CW5", _of("siege_lines").filter(func(q: Dictionary) -> bool: return int(q["site"]["town"]) == town).is_empty() and not pl.bodies.is_up(id), "the siege lifted, the lines are gone, body and all",
		"%d days on, besieged %s; %s" % [gone, str(WW.row_of(ch, town).get("besieged")), str(_war_rows().map(func(q: Dictionary) -> String: return String(q["id"])))])
	_far()
	await _end(j)


## The walked siege is where its town is: camp, lines and works of a town of the country stand round that town (they stood in Belorgard).
func _walked_siege() -> void:
	var mid := Vector2.ZERO
	var rad := 0.0
	for h: Dictionary in v.world.hamlet_places:
		if int(h["settlement_id"]) == town:
			mid = h["pos"]
			rad = float(h["radius_m"])
	await _stand(mid + Vector2(3.0, 0.0), mid)
	for _k in 240:
		await physics_frame
		if int(v.session.active_settlement_id) == town and ValleySiege.of(v).is_besieged() and ValleySiege.of(v).props != null:
			break
	var vs := ValleySiege.of(v)
	_gate("CW7", int(v.session.active_settlement_id) == town and vs.is_besieged() and vs.props != null, "in the besieged town the walked siege begins", "at %s, besieged %s, the Chronicle's row %s; the state %s" % [v.session.settlement_name(int(v.session.active_settlement_id)), vs.is_besieged(),
		str(WW.row_of(v.session.chronicle, town).get("besieged")), str(vs.state().siege).left(200)])
	if vs.props == null:
		return
	var at := {}
	for k: String in ["camp_pos", "lines_pos", "wall_pos"]:
		var q: Vector3 = vs.call(StringName(k))
		at[k] = Vector2(q.x, q.z).distance_to(mid)
	var tents: Array = vs.props.get_children().filter(func(c: Node) -> bool: return String(c.name).begins_with("Tent"))
	var far := 0.0
	for c: Node3D in tents:
		far = maxf(far, Vector2(c.global_position.x, c.global_position.z).distance_to(mid))
	_gate("CW7", float(at["lines_pos"]) > rad and float(at["camp_pos"]) > float(at["lines_pos"]) and float(at["wall_pos"]) < rad + 1.0 and not tents.is_empty() and far < rad + 90.0,
		"its camp and lines lie before that town, the works at its edge", "town radius %.0f: %s, %d tents, the furthest %.0f m from its middle" % [rad, str(at), tents.size(), far])
	_gate("CW7p", Vector2(ValleySiege.TOWN_ANCHOR.x, ValleySiege.TOWN_ANCHOR.z).distance_to(mid) > rad + 90.0, "planted: laid out from Belorgard's board it would not")
	var lp := vs.lines_pos()
	await _stand(Vector2(lp.x, lp.z) + Vector2(vs.dir().x, vs.dir().z) * 0.8, Vector2(lp.x, lp.z))
	for _k in 30:
		await physics_frame
	_gate("CW7", vs.near_lines(), "at its lines the siege has its card", "%s | %s" % [vs.last_prompt, v.interact_prompt()])


## A siege beyond the country's last road post is told, not offered: a card with a ride to it promised a road there is none of (lane T).
func _far() -> void:
	var wc := ValleyWarCampaign.of(v)
	var here: Dictionary = rl.net()["sids"]
	var far := 0
	for st: Dictionary in v.session.chronicle.call(&"get_settlements"):
		if far == 0 and not here.has(int(st["id"])) and int(st["id"]) != int(v.session.active_settlement_id) and bool((v.session.call(&"plan_settlement_travel", v.local_slot, int(st["id"]), "trot") as Dictionary).get("ok", false)):
			far = int(st["id"])
	var war := {"key": "test", "upkeep_day": 1}
	var n0 := wc.log_lines.size()
	for _i in 2:
		wc._offer_ride(v.local_slot, war, far, v.session.settlement_name(far), true)
	var said: Array = wc.log_lines.slice(n0)
	_gate("CW6", far != 0 and not wc.pending().has("siege") and said.size() == 1 and String(said[0]["text"]).contains("beyond the last road post"), "a siege no road leads to is told once, with no ride on offer", str(said))
	var r := wc.ride(v.local_slot, far)
	_gate("CW6", not bool(r["gone"]) and int(v.session.active_settlement_id) != far, "and nobody is set down there", str(r))
	# (The ride itself also wants an open pass: in this world the snow has shut them all by now.)
	var near: Array = here.keys().filter(func(sid: int) -> bool: return wc.in_reach(sid))
	_gate("CW6p", near.size() == here.size() and near.size() > 1, "planted: every town of this country is in reach", "%d of %d" % [near.size(), here.size()])


func _war_rows() -> Array:
	return pl.plan_list.filter(func(r: Dictionary) -> bool: return String(r.get("source", "")) == WarPlaces.SOURCE)


func _of(poi: String) -> Array:
	return _war_rows().filter(func(r: Dictionary) -> bool: return r["poi"] == poi)


## The day's plan made again now (it is made once a day; the siege was laid by hand within one).
func _anew() -> void:
	ValleyOrientation.pass_minutes(v, 5)
	pl._plan_key = ""
	rl._facts_t = -INF
	for _i in 4:
		await physics_frame
	pl.ensure_plan(v)


func _day() -> void:
	ValleyOrientation.pass_minutes(v, 1440)
	for _i in 4:
		await physics_frame
	pl.ensure_plan(v)


## Set down in front of it, then the last steps to its spot.
func _go(r: Dictionary, at: Vector2) -> void:
	var f: Vector2 = r["face"]
	await _stand(at + f * 6.0, at)
	for _i in 400:                                 # its body grows on a worker
		await physics_frame
		if pl.bodies != null and pl.bodies.is_up(String(r["id"])):
			break
	for s: float in [4.0, 2.0, 0.0]:
		await _stand(at + f * s, at - f)
		for _k in 6:
			await physics_frame


static func _all_words(n: Node) -> String:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return ""
	var out := ""
	if n is Label or n is Button:
		out = String(n.get(&"text")) + " / "
	elif n is RichTextLabel:
		out = (n as RichTextLabel).get_parsed_text() + " / "
	for c: Node in n.get_children():
		out += _all_words(c)
	return out


## Why no lines stand: for each town besieged, what is wrong with each spot they could have (counted).
func _why() -> void:
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var region: Object = v.world.region
	var t := WildCountry.RegionTerrain.new(region.get(&"design"), v.world.hamlet_places)
	var net := rl.net()
	var w := WarPlaces.read(v.session.chronicle, net, RoadLife.plan_of(v), ValleyPlaces.BASIN)
	var roads := rl.roads(v)
	print("  sieges %s; all rows now %s" % [str(w["sieges"]), str(_war_rows().map(func(q: Dictionary) -> String: return String(q["id"])))])
	for r: Dictionary in WarPlaces._sieges(w, net, roads):
		var tally := {}
		for at: Vector2 in [r["pos"]] + (r["beside"] as Array):
			var q := r.duplicate()
			q["pos"] = at
			q["face"] = WarPlaces._face(r, w, roads, at)
			var lie := WarPlaces.lie_of(q, at, t)
			var why := "fits" if WarPlaces.fits(q, t, []) else ("steep %d m" % roundi(float(lie.get("fall", 0.0))) if float(lie.get("fall", 0.0)) > WarPlaces.FALL_MAX_M else (
				"road" if t.road_edge(at.x, at.y) < 0.5 else ("water" if t.river_edge(at.x, at.y) < 6.0 else ("built" if not t.building_clear(at.x, at.y) else "its body's road, water or walls"))))
			tally[why] = int(tally.get(why, 0)) + 1
		print("  %s: %s" % [str(r["id"]), str(tally)])
