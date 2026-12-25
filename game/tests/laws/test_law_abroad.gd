extends "res://tests/laws/test_laws_journey.gd"
## Cloud U (T, 25 December): the curfew and the border know every town of the realm that has a watch, not Belorgard alone. Seed 1, the near
## country: Evebrook is a town with a watch of its own.
##   ABROAD  after the bell in that town: the bell is told, one of its watch stops him by the law's name; he pays, and the night is clear
##   OTHER   planted: the same town in another realm's hands, and this realm's law does not stand there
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
	var home := RealmLawLife.realm_of(v, int(v.session.active_settlement_id))
	var theirs := RealmLawLife.realm_of(v, sid)
	print("     %s is of '%s', home of '%s'" % [tw.rec["name"], theirs, home])
	await _into(tw)
	await _hour_to(22.5)
	await _into(tw)
	var cf: Dictionary = _b().slot_state(v.local_slot).curfew
	if theirs == home:
		_ok("ABROAD", "the bell is told", int(cf.get("bell", 0)) == 1, "own bell %s" % str(tw.day.get("curfew_from", -1)))
		if _ok("ABROAD", "one of its watch stops him", await _by_the_watch(tw, "curfew", 60.0), str(_life().stops)):
			_ok("ABROAD", "by the law's name", String(_spec().body).contains(_name("curfew")), String(_spec().body))
			await p.click_choice(["pay"])
			_ok("ABROAD", "he pays, and is let go", _have() < 40 and int(cf.get("clear", 0)) == 1, _life().last_line)
	else:
		_ok("OTHER", "no bell rings for him and nobody stops him", int(cf.get("bell", 0)) == 0 and not await _by_the_watch(tw, "curfew", 15.0))
	var other := 0                          # planted: the same town in the hands of a realm that is not his
	for t: Dictionary in v.session.chronicle.call(&"get_settlements"):
		if other == 0 and RealmLawLife.realm_of(v, int(t["id"])) not in ["", home]:
			other = int(t["id"])
	tw.rec["settlement_id"] = other
	var abroad := _life()._same_law(v)
	tw.rec["settlement_id"] = sid
	_ok("OTHER", "in another realm's town this realm's law does not stand", other != 0 and not abroad and _life()._same_law(v) == (theirs == home and int(tw.day.get("curfew_from", -1)) < 0), theirs)
	await _banished(tw, theirs)
	print("law_abroad: %d/%d checks pass" % [_checks - _fails, _checks])
	p.launcher.queue_free()
	await _frames(4)
	quit(1 if _fails > 0 else 0)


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
		await _frames(20)
	return false


func _banished(tw: SettlementCrowd.Town, theirs: String) -> void:
	var pl := PlotLife.of(v)
	print("[SETUP] he is banished by %s" % theirs)
	await _hour_to(11.0)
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
	if not _ok("BANISHED", "the watch of that town has him by the collar", got):
		return
	pl._put_out(v)
	await _frames(20)
	var me := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	_ok("BANISHED", "he is put out beyond its last houses", me.distance_to(tw.rec["pos"]) > float(tw.rec.get("reach_m", 0.0)) + 15.0 and me.length() > 150.0, "%d m from its middle, reach %d" % [int(me.distance_to(tw.rec["pos"])), int(tw.rec.get("reach_m", 0))])
