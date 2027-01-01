extends SceneTree
## Cloud U (QA AUDIT_10 row 8, the lead's word on it, and the two names of Gwynestead). New Journey, seed 1, the near country.
##   FV1  home's election is neither cried nor told in a town of the country; planted: it is
##   FV2  below the ground nobody looks far across the valley; planted: he does
##   FV3  nor in a wood, nor in fog, nor by night, nor with hills round him; on an open height by day he does; planted: everywhere
##   godot --headless --path game --script res://tests/rumours/test_far_view_and_vote.gd

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	c = LC.new()
	if not c.gate("FV0", await c.boot_seed(self, "far_view_and_vote", 1, {}), "New Journey with the near country"):
		quit(await c.end("FAR VIEW AND VOTE"))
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
	await _election(sid)
	await _view()
	quit(await c.end("FAR VIEW AND VOTE"))


func _election(sid: int) -> void:
	var tl := ValleyLife.of(c.v).provider("townlife") as TownLife
	var el := tl.handlers.get("election") as TownElection
	if not c.gate("FV1a", el != null and int(c.v.session.active_settlement_id) == sid, "he stands in the country's town"):
		return
	while TownElection.next_day(TownLife.today(c.v)) > TownLife.today(c.v):
		await c.pass_to_hour(9.0)
		await c.pass_to_hour(10.0)
	print("[SETUP] the day of the election, day %d, %.1f h" % [TownLife.today(c.v), TownLife.hour_of(c.v)])
	var posts := func() -> int: return (c.v.session.quest_board.proclamations as Array).filter(func(p: Dictionary) -> bool:
		return String(p.get("quest_id", "")).begins_with("council:election") and int(p.get("settlement_id", 0)) == sid).size()
	el.refresh(tl, c.v)
	c.gate("FV1", el.eve_line(tl, c.v) == "" and el.here(tl, c.v).is_empty() and int(posts.call()) == 0, "no word of home's election there", el.eve_line(tl, c.v))
	TownElection.planted_anywhere = true
	el.refresh(tl, c.v)
	var line := el.eve_line(tl, c.v)
	TownElection.planted_anywhere = false
	c.gate("FV1p", line != "" and int(posts.call()) > 0, "PLANTED: home's two are told there", line)


func _view() -> void:
	var ru := ValleyLife.of(c.v).provider("rumours") as ValleyRumours
	if not c.gate("FV2a", ru != null, "the rumours are there"):
		return
	var slot := int(c.v.local_slot)
	ru._look_out(c.v, slot, c.v.player_actor.global_position)
	var under := ValleyWorld.dungeon_origin(1) + Vector3(8.0, 0.0, 8.0)
	ru._town_y = ru._ground_y(c.v, under.x, under.z) - 40.0          # the height that was read there: forty metres up
	var n := (ru._views.get(slot, {}) as Dictionary).size()
	ru._look_out(c.v, slot, under)
	c.gate("FV2", (ru._views.get(slot, {}) as Dictionary).size() == n, "no look-out below the ground")
	ValleyRumours.planted_deep_view = true
	ru._look_out(c.v, slot, under)
	ValleyRumours.planted_deep_view = false
	await _far(ru)
	c.gate("FV2p", (ru._views.get(slot, {}) as Dictionary).size() == n + 1, "PLANTED: he looks out over the valley from there")


func _far(ru: ValleyRumours) -> void:
	var view: Dictionary = ru._words("view")
	var hill := func(x: float, z: float) -> float: return maxf(0.0, 40.0 - Vector2(x, z).length() * 0.2)
	var bowl := func(x: float, z: float) -> float: return Vector2(x, z).length() * 0.2
	c.gate("FV3a", ValleyRumours.open_sides(hill, Vector3.ZERO, view) == 16 and ValleyRumours.open_sides(bowl, Vector3.ZERO, view) == 0 \
		and ValleyRumours.open_sides(func(_x: float, _z: float) -> float: return 30.0, Vector3.ZERO, view) == 0, "a hill looks out, a bowl and a high plain do not")
	var corner := func(x: float, z: float) -> float: return 30.0 - 0.1 * x if absf(z) < x * 1.2 else 30.0 + 0.07 * Vector2(x, z).length()
	var hillside := func(x: float, _z: float) -> float: return 30.0 - 0.1 * x
	var was := view.merged({"open_sides": 5}, true)
	c.gate("FV3c", ValleyRumours.open_sides(hillside, Vector3.ZERO, view) >= int(view["open_sides"]) and ValleyRumours.open_sides(corner, Vector3.ZERO, view) < int(view["open_sides"]) \
		and ValleyRumours.open_sides(corner, Vector3.ZERO, view) >= int(was["open_sides"]), "a hillside looks out; land open on a corner and rising behind him does not (PLANTED, the old limit of five sides: it did)",
		"%d, %d" % [ValleyRumours.open_sides(hillside, Vector3.ZERO, view), ValleyRumours.open_sides(corner, Vector3.ZERO, view)])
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
	if not c.gate("FV3b", open_at != Vector3.INF and wood_at != Vector3.INF, "this country has an open height and a wooded one", "%s %s" % [open_at, wood_at]):
		return
	var ws := WeatherActs.sim_of(c.v.session)
	ws.set_weather_override("clear", "Summer", 12, 40, 90, 200, 0, 800, 0)
	var day := ValleyRumours.blind_why(c.v, open_at, view)
	var wood := ValleyRumours.blind_why(c.v, wood_at, view)
	ws.set_weather_override("fog", "Autumn", 12, 5, 90, 80, 0, 100, 0)
	var fog := ValleyRumours.blind_why(c.v, open_at, view)
	ws.set_weather_override("rain", "Summer", 12, 5, 90, 200, 0, 800, 0)
	var rain := ValleyRumours.blind_why(c.v, open_at, view)
	c.gate("FV3d", rain == "air" and ValleyRumours.blind_why(c.v, open_at, view.merged({"sight_least": 0.7}, true)) == "", "nobody sees far in rain (PLANTED, the old limit: he did)", "'%s', %.2f" % [rain, WeatherActs.sight(c.v.session)])
	ValleyRumours.planted_sees_all = true
	var all := ValleyRumours.blind_why(c.v, open_at, view) + ValleyRumours.blind_why(c.v, wood_at, view)
	ValleyRumours.planted_sees_all = false
	ws.set_weather_override("clear", "Summer", 12, 40, 90, 200, 0, 800, 0)
	await c.pass_to_hour(23.0)
	ws.set_weather_override("clear", "Summer", 23, 40, 90, 200, 0, 800, 0)
	var night := ValleyRumours.blind_why(c.v, open_at, view)
	c.gate("FV3", [day, wood, fog, night] == ["", "wood", "air", "dark"], "an open height by day, a wood, fog, night", str([day, wood, fog, night]))
	c.gate("FV3p", all == "", "PLANTED: asked nothing, he sees far in fog and wood")
