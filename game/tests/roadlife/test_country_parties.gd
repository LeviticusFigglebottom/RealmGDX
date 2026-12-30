extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U, the country's roads (ledger V26, P29): the Chronicle's own caravans and hosts travel this country from one town to
## another, and a rider meets them there. New Journey with the country open; then the world's clock runs.
##   CP1  over some days caravans of the Chronicle are under way here, each from its true origin to its true goal; most of them
##        between two towns neither of which is home, or in and out of the country
##   CP2  he rides up to one: the words, the card with whence, whither and its true load; a host tells its true number
##   CP3  he goes along with one over a crossroads: the same party, never out of sight, on the next road
##   CP4  never a crowd: the Chronicle's parties a kilometre of this country's roads stay under CROWD_KM at every reading
##   CP5  planted: without the net of roads (as before) nobody travels between the towns
## Run: godot --headless --path game --script res://tests/roadlife/test_country_parties.gd   -- days=10

const CROWD_KM := 2.0


func _run() -> void:
	var days := 10
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("days="):
			days = int(a.get_slice("=", 1))
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "country_parties")
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_gate("CP0", up, "New Journey boots the valley with the country open", String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 10:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	var km := 0.0
	for id: String in rl.roads(v):
		km += float((rl.roads(v)[id] as Dictionary)["len"]) / 1000.0
	print("  %.1f km of road, %d towns on them, %d gates" % [km, (rl._net.sids as Dictionary).size(), (rl._net.gates as Array).size()])

	var seen := {}
	var wrong: Array = []
	var crowd := 0.0
	var both := 0
	var best := {}                   # a party with a crossroads before it, for CP3
	for h in days * 24 / 2:
		await _pass(120)
		var uw := rl.under_way()
		var n := 0
		for cid: int in uw:
			var recs: Array = uw[cid]
			var r: Dictionary = recs[0]
			var cp := _chron_party(cid)
			n += 1
			if not seen.has(cid):
				seen[cid] = "%s %s -> %s%s" % [r.kind, r.from, r.to, (", " + String(r.load)) if String(r.get("load", "")) != "" else ""]
				if (rl._net.sids as Dictionary).has(_from(cp)) and (rl._net.sids as Dictionary).has(_to(cp)):
					both += 1
			if rl.party("c%d" % cid).is_empty() and String(r.from) != _town(_from(cp)) or rl.party("c%d" % cid).is_empty() and String(r.to) != _town(_to(cp)):
				wrong.append([cid, r.from, r.to, _town(_from(cp)), _town(_to(cp))])
			if best.is_empty() and seen.size() >= 3 and rl.party("c%d" % cid).is_empty() and String(r.to) == _town(_to(cp)) and recs.size() >= 2 and _minute() > 400 and _minute() < 1080 and _before_crossing(recs) != {}:
				best = {"id": cid}
				break
		crowd = maxf(crowd, float(n) / km)
		_census(h)
		if not best.is_empty():
			break
	print("  seen: %s" % str(seen))
	_gate("CP1", seen.size() >= 3 and wrong.is_empty(), "the Chronicle's own parties travel this country, whence and whither as it says", "%d, %d of them between two of its towns; wrong %s" % [seen.size(), both, str(wrong)])
	_gate("CP4", crowd <= CROWD_KM, "never a crowd of them", "at most %.2f a km" % crowd)
	if best.is_empty():
		_gate("CP2", false, "a party with a crossroads before it by day", "none in %d days" % days)
	else:
		await _meet(int(best.id))
	rl._net = {}
	rl._near = []
	rl._read_chronicle(v, rl.now_min(v))
	var left := 0
	for id: String in rl._chron:
		if bool((rl.roads(v)[id] as Dictionary).get("region", false)) and not bool((rl.roads(v)[id] as Dictionary).get("from_hub", false)):
			left += (rl._chron[id] as Array).size()
	_gate("CP5", left == 0, "planted: without the net of roads nobody travels between the towns")
	await _end(j)


## Where the realm's parties go: on this country's roads, taken for a cart of the valley, or elsewhere.
func _census(h: int) -> void:
	if h % 6 != 0:
		return
	var bound := rl._bound_caravans(v)
	var c := {"caravans": 0, "both": 0, "one": 0, "none": 0, "carts_took": 0, "took_ours": 0, "hosts": 0, "hosts_here": 0}
	for cp: Dictionary in v.session.chronicle.call(&"view").call(&"get_active_caravans"):
		c.caravans += 1
		var k := int((rl._net.sids as Dictionary).has(_from(cp))) + int((rl._net.sids as Dictionary).has(_to(cp)))
		c[["none", "one", "both"][k]] += 1
		if bound.has(int(cp.id)):
			c.carts_took += 1
			c.took_ours += 1 if k > 0 else 0
	for cp: Dictionary in v.session.chronicle.call(&"get_parties"):
		if String(cp.kind) == "army":
			c.hosts += 1
			c.hosts_here += 1 if rl.under_way().has(int(cp.id)) else 0
	print("  day %d: %s, under way here %d" % [h / 12, str(c), rl.under_way().size()])


func _pass(minutes: int) -> void:
	ValleyOrientation.pass_minutes(v, minutes)
	(v.living_clock as LivingClock).flush_jobs()
	rl._facts_t = -INF
	rl._t_acc = 1.0
	# Until the roads have been read anew. Frames of physics are no count of that: after the long frame these hours take the engine runs up to
	# four of them in one go, before any node has had its turn, and the parties would be yesterday's beside today's Chronicle.
	for _i in 600:
		if rl._facts_t > -INF:
			break
		await process_frame


func _minute() -> int:
	return int(fposmod(rl.now_min(v), 1440.0))


func _town(sid: int) -> String:
	return String(v.session.settlement_name(sid))


func _chron_party(cid: int) -> Dictionary:
	for c: Dictionary in v.session.chronicle.call(&"view").call(&"get_active_caravans"):
		if int(c.id) == cid:
			return c
	for c: Dictionary in v.session.chronicle.call(&"get_parties"):
		if int(c.id) == cid:
			return c
	return {}


static func _from(cp: Dictionary) -> int:
	return int(cp.get("origin", cp.get("home", 0)))


static func _to(cp: Dictionary) -> int:
	return int(cp.get("destination", cp.get("goal", 0)))


## Where the party is now: {road, s, i, left} on its way, when a crossroads lies 30 to 400 m before it; {} else.
func _before_crossing(recs: Array) -> Dictionary:
	for i in recs.size() - 1:
		var r: Dictionary = recs[i]
		var L := float((rl.roads(v)[r.road] as Dictionary)["len"])
		var s := float(r.s_at) + float(r.heading) * RoadLifeMix.m_per_game_min(float(r.speed_mps)) * RoadParties.moving_min(RoadLifeMix.doc(), float(r.t_at), rl.now_min(v), true, false, [], 0.0)
		if s < 0.0 or s > L:
			continue
		var left := L - s if float(r.heading) > 0.0 else s
		if left >= 30.0 and left <= 600.0:
			return {"road": r.road, "left": left, "i": i}
	return {}


func _meet(cid: int) -> void:
	var recs: Array = rl.under_way()[cid]
	var r: Dictionary = recs[int(_before_crossing(recs).i)]
	var here := _before_crossing(recs)
	var L := float((rl.roads(v)[r.road] as Dictionary)["len"])
	var at: Vector2 = rl.road_point(rl.roads(v)[r.road], L - float(here.left) if float(r.heading) > 0.0 else float(here.left)).p
	await _stand(at + Vector2(12.0, 0.0), at)
	rl._t_acc = 1.0
	for _i in 6:
		await physics_frame
	var sid := "c%d" % cid
	var p := rl.party(sid)
	if p.is_empty():
		_gate("CP2", false, "the party stands on the road where the Chronicle has it", "%s not near; near: %s" % [sid, str(rl.near().map(func(q: Dictionary) -> String: return String(q.sid)))])
		return
	var tk := await _talk(p)
	var card := rl.last_card
	var facts := {}
	for f: Dictionary in card.get("facts", []):
		facts[f.k] = f.v
	var cp := _chron_party(cid)
	var load_ok := String(p.kind) != "caravan" or String(facts.get("Their load", "")) == RoadLife.load_words(cp.get("cargo_manifest", {}))
	_gate("CP2", String(tk.prompt).contains(_town(_to(cp))) and String(tk.way).contains(_town(_to(cp))) and str(facts).contains(_town(_from(cp))) and load_ok,
		"met on the road: the words, the card and its load are the Chronicle's", "%s; %s" % [str(tk), str(facts)])
	# Along with it, a pace behind, over the crossroads. The world's minutes pass as he walks.
	var roads_seen: Array = [String(p.road)]
	var lost := 0
	var far := 0.0
	var from_s := float(p.s)
	var states := {}
	for _k in 1600:                       # up to two days: a night in camp may lie between
		p = rl.party(sid)
		if p.is_empty():
			lost += 1
			if lost > 3:
				break
		else:
			if roads_seen[-1] != String(p.road):
				roads_seen.append(String(p.road))
			states[String(p.state)] = int(states.get(String(p.state), 0)) + 1
			if _k % 160 == 0:
				print("    T %.1f, tick %d, s %.1f of %s, set down at T %.1f s %.1f, held %.2f" % [rl.now_min(v), int(v.session.chronicle.call(&"get_tick")), float(p.s), p.road, float(p.t_at), float(p.s_at), float(rl._halts.get(sid, 0.0))])
			var pp: Vector3 = p.pos
			var me := v.player_actor.global_position
			far = maxf(far, Vector2(pp.x - me.x, pp.z - me.z).length())
			await _stand(Vector2(pp.x, pp.z) + Vector2(6.0, 0.0), Vector2(pp.x, pp.z))
			if roads_seen.size() > 1 and float(p.s) > 12.0 and float(p.s) < float((rl.roads(v)[p.road] as Dictionary)["len"]) - 12.0:
				break
		ValleyOrientation.pass_minutes(v, 2)
		rl._t_acc = 1.0
		await physics_frame
	_gate("CP3", roads_seen.size() >= 2 and lost == 0, "along with it over the crossroads: the same party, never out of sight", "roads %s, lost %d times, at most %.0f m off; from %.0f to %.0f m, %s, at minute %d" % [str(roads_seen), lost, far, from_s, float(p.get("s", -1.0)), str(states), _minute()])
