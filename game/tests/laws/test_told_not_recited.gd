extends SceneTree
## Cloud U (QA AUDIT_10 rows 5 and 8, and the two names of Gwynestead). New Journey, seed 1, the near country.
##   TN1  the laws of a country town's realm change: of twelve people greeted there one tells one law, in words that are not the board's;
##        the board has the whole text; planted: they recite it
##   TN2  after F5 and F9 nobody tells it again
##   TN3  home's election is neither cried nor told in that town; planted: it is
##   TN4  below the ground nobody looks far across the valley; planted: he does
##   TN5  nor in a wood, nor in fog, nor by night, nor with hills round him; on an open height by day he does; planted: everywhere
## Set up by hand, and printed so: which laws stand (RealmLawBook.pins), the election's eve.
##   godot --headless --path game --script res://tests/laws/test_told_not_recited.gd

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	c = LC.new()
	if not c.gate("TN0", await c.boot_seed(self, "told_not_recited", 1, {}), "New Journey with the near country"):
		quit(await c.end("TOLD NOT RECITED"))
		return
	var rec: Dictionary = {}
	for r: Dictionary in SettlementServices.design_of(c.v).settlement_recs:
		if int(r.get("settlement_id", 0)) != 0:
			rec = r
			break
	await c.pass_to_hour(10.0)
	await c.into(rec)
	await c.seconds(1.0)
	var s: Object = c.v.session
	var sid := int(rec["settlement_id"])
	print("     %s; the session's town is %s" % [rec["name"], "this one" if int(s.get(&"active_settlement_id")) == sid else "another"])
	var b := RealmLawBook.of(s)
	b.check(b._now())
	b.pins = {b.realm_of(int(s.get(&"active_settlement_id"))): ["tolls", "curfew", "guest_right"]}
	b.check(b._now())                        # taken as they are now
	b.pins = {b.realm_of(int(s.get(&"active_settlement_id"))): ["forest_law", "alms", "conscription", "guest_right"]}
	var ch := b.check(b._now())
	print("[SETUP] two laws are struck out, three are new: %s" % str(ch.get("text", "")).left(160))
	var whole := String(ch.get("text", ""))
	var told := _ask(rec, whole)
	c.gate("TN1", bool(ch.get("changed", false)) and (told[0] as Array).size() == 1 and (told[1] as Array).is_empty() and int(told[2]) >= 8, "one of %d tells one law, nobody recites the board" % int(told[2]), str(told))
	c.gate("TN1b", (s.get(&"quest_board") as Object).get(&"proclamations").any(func(p: Dictionary) -> bool: return String(p.get("text", "")) == whole), "the board has all of it")
	RealmLawBook.planted_recited = true
	var bad := _ask(rec, whole)
	RealmLawBook.planted_recited = false
	c.gate("TN1p", not (bad[1] as Array).is_empty(), "PLANTED: they recite it as they did", str(bad[1]).left(200))
	await c.save_load()
	await c.seconds(2.0)
	s = c.v.session
	b = RealmLawBook.of(s)
	var after := b.tell(c.v.local_slot, sid, "farmer", 1)
	c.gate("TN2", after == "" and not b.news.is_empty(), "after F5 and F9 it is not told again", after)
	await c.into(rec)
	await _election(sid)
	await _view()
	quit(await c.end("TOLD NOT RECITED"))


## Greets twelve of the place: [lines that tell a law in own words, lines out of the cry, how many answered].
func _ask(rec: Dictionary, whole: String) -> Array:
	var talk := SettlementTalk.of(c.v)
	var own := {}
	for tag: String in (RealmLaws.words_doc()["told"]["laws"] as Dictionary).keys():
		for way: String in ["in", "out"]:
			for how: String in ["glad", "sour"]:
				own[String(RealmLaws.words_doc()["told"]["laws"][tag][way][how]).get_slice(".", 0).get_slice("{", 0).left(24)] = true
	var told: Array = []
	var cried: Array = []
	var n := 0
	for t: SettlementCrowd.Town in talk.crowd().towns:
		if String(t.rec["id"]) != String(rec["id"]):
			continue
		talk.book(t).erase("news_said")
		for a: SettlementCrowd.Agent in t.agents:
			if n >= 12 or a.age == "child":
				continue
			var r: Dictionary = talk.talk_to_key(a.key)
			n += int(not r.is_empty())
			for l: Dictionary in r.get("lines", []):
				var text := String(l.get("text", ""))
				if text.contains("is struck out") or text.contains("From today") or (whole != "" and text.contains(whole)):
					cried.append(text)
				elif own.keys().any(func(k: String) -> bool: return k != "" and text.begins_with(k)):
					told.append("%s (%s): %s" % [a.name, a.r["role"], text])
			talk.close()
	return [told, cried, n]


func _election(sid: int) -> void:
	var tl := ValleyLife.of(c.v).provider("townlife") as TownLife
	var el := tl.handlers.get("election") as TownElection
	if not c.gate("TN3a", el != null and int(c.v.session.active_settlement_id) == sid, "he stands in the country's town"):
		return
	while TownElection.next_day(TownLife.today(c.v)) > TownLife.today(c.v):
		await c.pass_to_hour(9.0)
		await c.pass_to_hour(10.0)
	print("[SETUP] the day of the election, day %d, %.1f h" % [TownLife.today(c.v), TownLife.hour_of(c.v)])
	var posts := func() -> int: return (c.v.session.quest_board.proclamations as Array).filter(func(p: Dictionary) -> bool:
		return String(p.get("quest_id", "")).begins_with("council:election") and int(p.get("settlement_id", 0)) == sid).size()
	el.refresh(tl, c.v)
	c.gate("TN3", el.eve_line(tl, c.v) == "" and el.here(tl, c.v).is_empty() and int(posts.call()) == 0, "no word of home's election there", el.eve_line(tl, c.v))
	TownElection.planted_anywhere = true
	el.refresh(tl, c.v)
	var line := el.eve_line(tl, c.v)
	TownElection.planted_anywhere = false
	c.gate("TN3p", line != "" and int(posts.call()) > 0, "PLANTED: home's two are told there", line)


func _view() -> void:
	var ru := ValleyLife.of(c.v).provider("rumours") as ValleyRumours
	if not c.gate("TN4a", ru != null, "the rumours are there"):
		return
	var slot := int(c.v.local_slot)
	ru._look_out(c.v, slot, c.v.player_actor.global_position)
	var under := ValleyWorld.dungeon_origin(1) + Vector3(8.0, 0.0, 8.0)
	ru._town_y = ru._ground_y(c.v, under.x, under.z) - 40.0          # the height that was read there: forty metres up
	var n := (ru._views.get(slot, {}) as Dictionary).size()
	ru._look_out(c.v, slot, under)
	c.gate("TN4", (ru._views.get(slot, {}) as Dictionary).size() == n, "no look-out below the ground")
	ValleyRumours.planted_deep_view = true
	ru._look_out(c.v, slot, under)
	ValleyRumours.planted_deep_view = false
	await _far(ru)
	c.gate("TN4p", (ru._views.get(slot, {}) as Dictionary).size() == n + 1, "PLANTED: he looks out over the valley from there")


func _far(ru: ValleyRumours) -> void:
	var view: Dictionary = ru._words("view")
	var hill := func(x: float, z: float) -> float: return maxf(0.0, 40.0 - Vector2(x, z).length() * 0.2)
	var bowl := func(x: float, z: float) -> float: return Vector2(x, z).length() * 0.2
	c.gate("TN5a", ValleyRumours.open_sides(hill, Vector3.ZERO, view) == 16 and ValleyRumours.open_sides(bowl, Vector3.ZERO, view) == 0 \
		and ValleyRumours.open_sides(func(_x: float, _z: float) -> float: return 30.0, Vector3.ZERO, view) == 0, "a hill looks out, a bowl and a high plain do not")
	# An open height and a wooded one of this very country, off its own plan.
	var open_at := Vector3.INF
	var wood_at := Vector3.INF
	for ix in range(-30, 31):
		for iz in range(-30, 31):
			var q := Vector3(ix * 30.0, 0.0, iz * 30.0)
			var w := HungryNight.woods_at(c.v, q)
			if open_at != Vector3.INF and wood_at != Vector3.INF:
				break
			if ValleyRumours.open_sides(func(x: float, z: float) -> float: return ValleyRumours._ground_y(c.v, x, z), q, view) < int(view["open_sides"]):
				continue
			if w < 0.1 and open_at == Vector3.INF:
				open_at = q
			elif w > 0.6 and wood_at == Vector3.INF:
				wood_at = q
	if not c.gate("TN5b", open_at != Vector3.INF and wood_at != Vector3.INF, "this country has an open height and a wooded one", "%s %s" % [open_at, wood_at]):
		return
	var ws := WeatherActs.sim_of(c.v.session)
	ws.set_weather_override("clear", "Summer", 12, 40, 90, 200, 0, 800, 0)
	var day := ValleyRumours.blind_why(c.v, open_at, view)
	var wood := ValleyRumours.blind_why(c.v, wood_at, view)
	ws.set_weather_override("fog", "Autumn", 12, 5, 90, 80, 0, 100, 0)
	var fog := ValleyRumours.blind_why(c.v, open_at, view)
	ValleyRumours.planted_sees_all = true
	var all := ValleyRumours.blind_why(c.v, open_at, view) + ValleyRumours.blind_why(c.v, wood_at, view)
	ValleyRumours.planted_sees_all = false
	ws.set_weather_override("clear", "Summer", 12, 40, 90, 200, 0, 800, 0)
	await c.pass_to_hour(23.0)
	ws.set_weather_override("clear", "Summer", 23, 40, 90, 200, 0, 800, 0)
	var night := ValleyRumours.blind_why(c.v, open_at, view)
	c.gate("TN5", [day, wood, fog, night] == ["", "wood", "air", "dark"], "an open height by day, a wood, fog, night", str([day, wood, fog, night]))
	c.gate("TN5p", all == "", "PLANTED: asked nothing, he sees far in fog and wood")
