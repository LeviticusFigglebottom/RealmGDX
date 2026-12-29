extends "res://tests/laws/test_laws_journey.gd"
## Cloud U (T, 25 December): the curfew and the border know every town of the realm that has a watch, not Belorgard alone. Seed 1, the near
## country: Evebrook is a town with a watch of its own.
##   ABROAD  after the bell in that town: the bell is told, one of its watch stops him by the law's name; he pays, and the night is clear
##   ROAD    planted: no town round him, and no law of a town stands
##   BANISHED a banished man in it: the watch has him by the collar, and puts him out beyond its last houses
## Set up by hand, and printed so: the law (`_need`), the sentence, the hours.
## Run: godot --headless --path game --script res://tests/laws/test_law_abroad.gd


func _run() -> void:
	print("== the law in the country's towns ==")
	p = QP.new(self, "u_law_abroad")
	var b: Dictionary = await p.boot("sandbox", 1)
	v = p.v
	if not _ok("BOOT", "New Journey with its country", bool(b.get("ok", false)) and v != null and SettlementTalk.crowd_of(v) != null):
		quit(1)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	await _frames(20)
	_need("curfew")
	_purse_to(40)
	var tw: SettlementCrowd.Town = null
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(v).towns:
		if CityDay.has_day(t.rec) and int(t.rec.get("settlement_id", 0)) != 0:
			tw = t
	if not _ok("BOOT", "a town of this country has a watch", tw != null):
		quit(1)
		return
	var sid := int(tw.rec["settlement_id"])
	var home := RealmLawLife.realm_of(v, int(v.session.active_settlement_id))        # Belorgard's, before he goes
	var theirs := RealmLawLife.realm_of(v, sid)
	print("     %s is of '%s', home of '%s'" % [tw.rec["name"], theirs, home])
	await _into(tw)
	await _hour_to(22.5)
	await _into(tw)
	var cf: Dictionary = _b().slot_state(v.local_slot).curfew
	_need("curfew")
	print("     the law read here is %s's; its own bell from %s" % [theirs, str(tw.day.get("curfew_from", -1))])
	_ok("ABROAD", "the bell is told", int(cf.get("bell", 0)) == 1)
	if _ok("ABROAD", "one of its watch stops him", await _by_the_watch(tw, "curfew", 60.0), "%s %s; home by %s now %d" % [str(seen), _watch(tw), str(cf), int(TownLife.now_min(v))]):
		_ok("ABROAD", "by the law's name", String(_spec().body).contains(_name("curfew")), String(_spec().body))
		await p.click_choice(["pay"])
		_ok("ABROAD", "he pays, and is let go", _have() < 40 and int(cf.get("clear", 0)) == 1, _life().last_line)
	var at := tw.rec["pos"] as Vector2       # planted: the same hour on the open road
	tw.rec["pos"] = at + Vector2(5000.0, 0.0)
	_ok("ROAD", "out on the road no town's law stands", not _life()._keeps_the_hour(v) and not _life()._abroad(v))
	tw.rec["pos"] = at
	await _banished(tw, theirs)
	print("law_abroad: %d/%d checks pass" % [_checks - _fails, _checks])
	p.launcher.queue_free()
	await _frames(4)
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _into(tw: SettlementCrowd.Town) -> void:
	LJ.stand(v, Vector3(tw.rec["pos"].x + 3.0, 0.0, tw.rec["pos"].y), Vector3(tw.rec["pos"].x, 0.0, tw.rec["pos"].y))
	for _i in 900:
		await physics_frame
		if tw.live and not v.world.is_held(v.player_actor):
			break
	for _i in 120:
		await physics_frame


## Walks up to the nearest of its watch until `kind`'s card opens.
func _by_the_watch(tw: SettlementCrowd.Town, kind: String, sec: float) -> bool:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	var plots := PlotLife.of(v)
	while Time.get_ticks_msec() < end:
		if _life().card_kind() == kind or (plots != null and plots.card_kind() == kind):
			return true
		var best: SettlementCrowd.Agent = null
		var me := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
		for a: SettlementCrowd.Agent in tw.agents:
			if a.r.has("watch") and a.phase != SettlementCrowd.PH_INDOORS and (best == null or a.pos2.distance_to(me) < best.pos2.distance_to(me)):
				best = a
		if best != null and best.pos2.distance_to(me) > 4.0:
			var at := best.pos2 + (me - best.pos2).normalized() * 2.5
			LJ.stand(v, Vector3(at.x, 0.0, at.y), Vector3(best.pos2.x, 0.0, best.pos2.y))
		for _i in 20:
			await _frames(1)
			seen.frames += 1
			seen.near += int(not _life()._guard_near(v).is_empty())
			seen.abroad += int(_life()._abroad(v))
			seen.busy += int(_life()._busy(v, v.local_slot))
			seen.out = maxf(seen.out, _life()._out_s)
	return false


var seen := {"frames": 0, "near": 0, "abroad": 0, "busy": 0, "out": 0.0}


func _banished(tw: SettlementCrowd.Town, theirs: String) -> void:
	var pl := PlotLife.of(v)
	print("[SETUP] he is banished by %s" % theirs)
	await _hour_to(23.0)                              # by night its watch is in the streets
	await _into(tw)
	pl._st = pl._st.merged({"sentence": "exile", "sentence_realm_name": "nobody's realm", "sentence_ruler_name": "the ruler", "sentence_due": int(v.session.chronicle.call(&"get_tick")) + 14400, "pardon_cp": 900}, true)
	_ok("BANISHED", "another realm's sentence is nothing here", not pl._in_their_town(v, v.player_actor.global_position))
	pl._st["sentence_realm_name"] = theirs
	pl._tick = pl._now(v)
	var got := false
	for _k in 40:
		pl._st["sentence"] = "exile"                    # the hour's look would read the Chronicle's own word, which knows of no sentence
		pl._tick = pl._now(v)
		if await _by_the_watch(tw, "border", 1.0):
			got = true
			break
	if not _ok("BANISHED", "the watch of that town has him by the collar", got, "%s; in their town %s, told %s, card '%s', busy %s, guard %s" % [_watch(tw), pl._in_their_town(v, v.player_actor.global_position), pl._border_told, pl.card_kind(), _life()._busy_but_for_warrant(v, v.local_slot), str(_life()._guard_near(v))]):
		return
	pl._put_out(v)
	await _frames(20)
	var me := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	_ok("BANISHED", "he is put out beyond its last houses", me.distance_to(tw.rec["pos"]) > float(tw.rec.get("radius", 0.0)) + 15.0 and me.length() > 150.0, "%d m from its middle, radius %d" % [int(me.distance_to(tw.rec["pos"])), int(tw.rec.get("radius", 0.0))])


func _watch(tw: SettlementCrowd.Town) -> String:
	var me := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	return str(tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.r.has("watch")).map(func(a: SettlementCrowd.Agent) -> String: return "%s %s %d m" % [a.name, a.phase, int(a.pos2.distance_to(me))])).left(300)
