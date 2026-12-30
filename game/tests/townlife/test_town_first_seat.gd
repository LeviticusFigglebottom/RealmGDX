extends SceneTree
## Cloud CT (the lead, 30 December, 11:55 UTC): a village that is a realm's capital must feel like the seat of a small realm the first time he walks in.
## New Journey by the menu's buttons; then by keys into a walked village or town that is a capital (TownHearing.seats):
##   FS0  such a place is there
##   FS1  who tells him: nothing before he is on its ground; there one notice, once: whose seat, who rules, when they hear people
##   FS2  what he sees: a banner of that realm by a road in, where RealmArms may set it: up to 80 m outside its ground (GATE_M: past the last field and shed; it was 50 here,
##        and Moraedor, a town, has its own at 33 m from the way in, beyond that)
##   FS3  before noon the ruler stands before the hall, the realm's banner beside them, the two who quarrel and some who listen with them; at nine nobody did
##   FS4  the key: the ruler asks him; he answers; it is remembered, his name is worth more, and the question is gone
##   FS5  from the same card on to the court's page
##   FS6  F5 and F9: not told again, not asked again; the next day a keeper who is asked about the place speaks of it
##   planted: a journey in which nobody tells him and nobody comes (deaf, alone) fails FS1 and FS3
##   godot --headless --path game --script res://tests/townlife/test_town_first_seat.gd [-- preset=frontier_colonies] [seed=3] [say=neither] [nth=0]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var tl: TownLife = null
var lines: Array = []                  # every line the HUD showed


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _me() -> TownHearing:
	return tl.handlers[TownHearing.PART]


func _leave() -> void:
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await c.D.click(id)
	if tl.card_open():
		await c.D.press(&"ui_cancel")


func _told(sid: String) -> bool:
	return (TownLifeLog.of(c.v.session).part(c.v.local_slot, TownHearing.PART).get("told", {}) as Dictionary).has(sid)


func _run() -> void:
	var seed_v := 3
	var knobs := {"preset": "frontier_colonies"}
	var say := "neither"
	var nth := 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
		elif a.begins_with("say="):
			say = a.get_slice("=", 1)
		elif a.begins_with("nth="):
			nth = int(a.get_slice("=", 1))
	c = LC.new()
	var up: bool = await c.boot_seed(self, "first_seat_%d" % seed_v, seed_v, knobs)
	tl = c.tl() if up else null
	await c.seconds(14.0 if up else 0.0)               # the Chronicle is asked every twelve seconds who has a capital here
	var seats: Dictionary = _me().seats(tl, c.v) if up else {}
	if up:
		var caps := {}
		for r: Dictionary in c.v.session.chronicle.call(&"get_realms"):
			if bool(r["alive"]):
				caps[int(r["capital"])] = r["name"]
		for rec: Dictionary in TownCourt._records(c.v):
			var id := int(rec.get("settlement_id", 0))
			print("  PLACE %s, %s of the %s, %s, keeps %s" % [rec["name"], rec.get("tier", ""), rec["culture"], "seat of " + String(caps[id]) if caps.has(id) else "no seat",
				str(tl.businesses(c.v).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == "s%d" % id).map(func(b: Dictionary) -> String: return String(b["kind"])))])
	c.gate("FS0", seats.size() > nth, "%s seed %d: small seats within a walk" % [knobs["preset"], seed_v], str(seats.keys().map(func(k: String) -> String: return "%s, a %s of the %s, seat of %s under %s" % [
		_me().facts(tl, c.v, k)["town"], seats[k]["rec"]["tier"], seats[k]["rec"]["culture"], _me().facts(tl, c.v, k)["realm"], _me().facts(tl, c.v, k)["ruler"]])))
	if seats.size() > nth:
		await _first_walk(String(seats.keys()[nth]), say)
	quit(await c.end("TOWN FIRST SEAT"))


func _first_walk(sid: String, say: String) -> void:
	var me := _me()
	var rec: Dictionary = me._seats[sid]["rec"]
	var f := me.facts(tl, c.v, sid)
	var mid: Vector2 = rec["pos"]
	var r := float(rec["radius"])
	var come: Vector2 = rec.get("arrival", mid + Vector2(0, r))
	var out := (come - mid).normalized()
	# ---- who tells him
	await c.pass_to_hour(8.6)
	var hook: Callable = c.v.hud.shown_hook
	c.v.hud.shown_hook = func(t: String) -> void:
		lines.append(t)
		hook.call(t)
	var before := _told(sid)
	await c.D.run_to(LC.LJ.ground(c.v, Vector3((mid + out * (r + 45.0)).x, 0.0, (mid + out * (r + 45.0)).y)))
	await c.seconds(3.0)
	var outside := _told(sid)
	TownHearing.planted = "deaf"
	await c.D.run_to(LC.LJ.ground(c.v, Vector3(come.x, 0.0, come.y)))
	await c.seconds(4.0)
	var deaf := _told(sid)
	TownHearing.planted = ""
	for _i in 80:                                  # it waits its turn among the notices
		if _told(sid):
			break
		await c.seconds(0.5)
	var text := String(me.last.get("text", ""))
	c.v.hud.shown_hook = hook
	print("  TOLD %s\n  READ %s" % [text, str(lines)])
	c.gate("FS1", not before and not outside and _told(sid) and lines.count(text) == 1 and text.contains(String(f["realm"])) and text.contains(String(f["town"])) and (String(f["ruler"]) == "" or text.contains(String(f["ruler"]))) and not text.contains("{"),
		"told once, on its ground: whose seat it is", "before %s, outside %s, told %s; notices since he came %d" % [before, outside, _told(sid), (c.v.get_node(ValleyFirstHour.NODE_NAME) as ValleyFirstHour).shown_since_arrival])
	c.gate("planted", not deaf, "nobody told him while the part was deaf")
	# ---- what he sees
	var arms := ValleyLife.of(c.v).provider("realm_arms") as RealmArms
	arms.stand(c.v)
	var near: Array = arms.rows.filter(func(x: Dictionary) -> bool: return (x["at"] as Vector2).distance_to(mid) < r + RealmArms.GATE_M[-1] and (int(x.get("town", 0)) == int(sid.trim_prefix("s")) or int(x.get("realm", 0)) == int(me._seats[sid]["realm"]["id"])))
	c.gate("FS2", not near.is_empty(), "%d of the realm's banners by the roads into it, no further outside its ground than such a banner may stand" % near.size(), str(near.map(func(x: Dictionary) -> int: return int((x["at"] as Vector2).distance_to(come)))))
	# ---- the ruler before their door
	var door: Vector2 = me._seats[sid]["door"]
	var spot := me._ruler_at(sid)
	await c.D.run_to(LC.LJ.ground(c.v, Vector3((door + (spot - door) * 5.0).x, 0.0, (door + (spot - door) * 5.0).y)))
	await c.pass_to_hour(8.6)                       # the next morning: the walk here took its hours
	await c.seconds(3.0)
	var early: int = me.present(tl, c.v, sid).size()
	var early_key: bool = me.part_candidates(tl, c.v, Vector3(spot.x, 0.0, spot.y)).is_empty()
	await c.pass_to_hour(10.3)
	for _i2 in 200:
		await c.seconds(0.5)
		if me.present(tl, c.v, sid).size() >= 4 and me.two(tl, c.v, sid).size() == 2:
			break
	var there: int = me.present(tl, c.v, sid).size()
	var quarrel: bool = me.two(tl, c.v, sid).size() == 2
	for tw: SettlementCrowd.Town in SettlementTalk.crowd_of(c.v).towns:
		for x: Dictionary in me._those(tl, c.v, sid) if "s%d" % int(tw.rec.get("settlement_id", 0)) == sid else []:
			var g: SettlementCrowd.Agent = tw.by_key.get(String(x["id"]), null)
			print("  WHO %s, %s: %s, custom %s" % [x["name"], x["age_band"], "none" if g == null else "phase %s, %s, %.0f m off" % [g.phase, g.place_kind, g.pos2.distance_to(me._seats[sid]["door"])], str(tw.customs.get(String(x["id"]), []))])
	print("  ARMS %s" % str(arms.rows.map(func(x: Dictionary) -> String: return "%s %d m" % [x["id"], int((x["at"] as Vector2).distance_to(come))])))
	var stands: bool = is_instance_valid(me._stand) and me._stand.has_person("ruler:" + sid)
	c.gate("FS3", early == 0 and early_key and stands and is_instance_valid(me._cloth.get(sid)) and there >= 3 and quarrel, "%s before the door, %d with them, two of them with a quarrel" % [f["ruler"], there], "early %s, key shut %s, stands %s, there %s, quarrel %s, %.1f h" % [early, early_key, stands, there, quarrel, TownLife.hour_of(c.v)])
	TownHearing.planted = "alone"
	var alone: bool = me.open_now(tl, c.v, sid)
	TownHearing.planted = ""
	c.gate("planted", not alone, "nobody is heard while nobody comes")
	# ---- he is asked
	var said := ""
	for stop: float in [1.2, 2.0, 0.6, 2.8]:
		said = await c.walk_and_press(LC.LJ.ground(c.v, Vector3(spot.x, 0.0, spot.y)), stop)
		if tl.card_open() and String(tl.last_card.get("title", "")) == String(f["ruler"]):
			break
		await _leave()
		await c.D.press(&"ui_cancel")
	var opened: bool = tl.card_open() and String(tl.last_card.get("title", "")) == String(f["ruler"])
	print("  ASKED '%s' | %s | %s" % [said, String(tl.last_card.get("body", "")).replace("\n\n", " / "), str((tl.last_card.get("choices", []) as Array).map(func(x: Dictionary) -> String: return x["text"]))])
	var whole: bool = not str(tl.last_card).contains("{a}") and not String(tl.last_card.get("body", "")).contains("{")
	var fame := TownLifeLog.of(c.v.session).fame(c.v.local_slot, sid)
	var clicked: bool = opened and await c.D.click("hearing:" + say)
	var end := String(tl.last_card.get("body", ""))
	print("  SAID %s | %s" % [say, end])
	c.gate("FS4", opened and whole and said.contains(String(f["ruler"])) and clicked and TownLifeLog.of(c.v.session).fame(c.v.local_slot, sid) > fame and not c.D.card_ids().has("hearing:" + say) and end == String(me.last.get("text", "")) and not me._asks(c.v, sid),
		"%s asks him, he answers, and it is done" % f["ruler"], "prompt '%s', opened %s, whole %s, clicked %s, fame %d to %d" % [said, opened, whole, clicked, fame, TownLifeLog.of(c.v.session).fame(c.v.local_slot, sid)])
	var on: bool = await c.D.click("hearing:court")
	c.gate("FS5", on and String(tl.last_card.get("title", "")).contains(String(f["realm"])), "from there on to the court's page", "%s; %s" % [tl.last_card.get("title", ""), str(c.D.card_ids())])
	await _leave()
	# ---- it stays so
	await c.save_load()
	tl = c.tl()
	me = _me()
	me.seats(tl, c.v)
	me.last = {}
	await c.seconds(3.0)
	var again := me.last.is_empty() and _told(sid) and not me._asks(c.v, sid)
	var today: Array = TownAbout.about_lines(tl, c.v, tl.town_of(c.v, sid))
	await c.pass_to_hour(11.0)
	ValleyOrientation.pass_minutes(c.v, 1440)
	await c.D.frames(40)
	var later: Array = TownAbout.about_lines(tl, c.v, tl.town_of(c.v, sid))
	print("  LATER %s" % str(later))
	c.gate("FS6", again and me.about_more(tl, c.v, sid).size() == 1 and later.has(me.about_more(tl, c.v, sid)[0]) and not str(later).contains("{") and str(today) != str(later), "after F5 and F9 not told and not asked again; the next day it is spoken of", "again %s" % again)
