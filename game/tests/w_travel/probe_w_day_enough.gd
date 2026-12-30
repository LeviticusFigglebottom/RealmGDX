extends SceneTree
## Not a test (cloud W, the lead of 25 December: does a day still hold enough?). New Journey's own world and session, five seeds, no valley drawn:
## the way by horse from Belorgard to the second nearest place of the country and back, by the road post's own plan (ValleyRoadTravel.destinations asks
## the same ValleySession.plan_settlement_travel), on every day of a year of this journey's weather. He sets out at the hour the game wakes him.
## One row a season for its middle day, and what the other days of the season are like. docs/cloud/w/DAY_ENOUGH.md is written from it.
##   godot --headless --path game --script res://tests/w_travel/probe_w_day_enough.gd -- [seeds=1,2,3,4,5] [way=wizard]
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LETTER_H := 1.0          # a letter brought: from the road in to the one it is for, a talk, and back (measured live)
const WORK_H := 3.0            # a village's own matter: the middle of what its ways take (data/themes/fantasy/hamlets/matters.json: 2 to 12)
var wizard := false            # way=wizard: the country the wizard's own pages grow (another five), not Quick Begin's
const RIDDEN := 0.6            # who rides himself is there in this share of the post's hours (test_w_one_time_live: 1.2 for 2)


func _initialize() -> void:
	_run.call_deferred()


static func clock(h: float) -> String:
	return "%s%02d:%02d" % ["" if h < 24.0 else "+1 ", int(fposmod(h, 24.0)), int(roundf(fposmod(h, 1.0) * 60.0)) % 60]


## The first and the last minute of the day with the sun over the hills in `season`.
static func light(season: String) -> Array:
	var up := -1
	var down := -1
	for m in 1440:
		if AtmosphereRig.sun_altitude_deg_for(m / 60.0, season) >= 0.0:
			up = m if up < 0 else up
			down = m
	return [up / 60.0, down / 60.0]


## A day that begins at tick `t0`: {there, back, why, dry} in the post's hours, his errand `errand` hours long; {shut} when no road goes.
func _day(s: ValleySession, home: Dictionary, to: Dictionary, t0: int, errand: float) -> Dictionary:
	var ws := s.weather_sim
	var from := ValleyOrientation.WAKE_HOUR
	ws.advance_to_tick(t0 + from * 60)
	s.slot_locations[0] = int(home["settlement_id"])
	var a := s.plan_settlement_travel(0, int(to["settlement_id"]))
	if not bool(a.get("ok", false)):
		return {"shut": true}
	var there := float(a["travel_hours"])
	var snap := ws.export_state_dict()
	ws.advance_to_tick(t0 + int((from + there + errand) * 60.0))
	ws.set_biome(String(to["biome"]), true)
	s.slot_locations[0] = int(to["settlement_id"])
	var b := s.plan_settlement_travel(0, int(home["settlement_id"]))
	ws.import_state_dict(snap)
	return {"there": there, "dry": float(a["dry_hours"]), "back": float(b.get("travel_hours", 99.0)), "home": from + there + errand + float(b.get("travel_hours", 99.0)),
		"why": String(WeatherActs.pace_why(s, WeatherActs.MOUNT)), "sky": ws.weather_state}


func _run() -> void:
	var seeds := PackedInt32Array([1, 2, 3, 4, 5])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = PackedInt32Array(Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x)))
		wizard = wizard or a == "way=wizard"
	for se: String in ["Spring", "Summer", "Autumn", "Winter"]:
		var l := light(se)
		print("LIGHT %s: the sun up %s, down %s; the last light gone %s" % [se, clock(l[0]), clock(l[1]), clock(20.6)])
	print("WAKES %02d:00" % ValleyOrientation.WAKE_HOUR)
	for sd: int in seeds:
		await _seed(sd)
	quit(0)


## New Journey, the first way to begin, Begin Journey, by their buttons (as town_drive.gd, which the live test uses).
func _quick(menu: Node, sd: int) -> Dictionary:
	var got: Array = []
	menu.connect(&"start_world", func(c: Dictionary) -> void: got.append(c))
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 3:
		await process_frame
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = sd
	await process_frame
	for b: Node in menu.find_child("ExperienceRow", true, false).get_children():
		if b is Button:
			(b as Button).pressed.emit()
			break
	await process_frame
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	for _i in 600:
		if not got.is_empty():
			return {"ok": true, "cfg": got[0]}
		await process_frame
	return {"ok": false, "error": "Begin Journey began nothing"}


func _seed(sd: int) -> void:
	var tmp := OS.get_user_data_dir().path_join("w_day_enough")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher := FD.make_launcher(self, tmp, "s%d" % sd)
	for _i in 3:
		await process_frame
	for c: Dictionary in launcher.menu_node.start_world.get_connections():      # the journey's papers, and no valley behind them
		launcher.menu_node.start_world.disconnect(c["callable"])
	var j := {}
	if wizard:
		j = FD.wizard_journey(launcher, "old_empire", sd, 0, "market_craft")
	else:
		j = await _quick(launcher.menu_node, sd)
	if not bool(j.get("ok", false)):
		print("SEED %d: %s" % [sd, j.get("error", "")])
		return
	var lv := LivingValley.new()
	lv.session_config = j["cfg"]
	var s := ValleySession.new()
	var bt := s.boot(lv._journey_boot_opts({"preset": String(j["cfg"]["preset"]), "seed": sd, "jump_in_year": 0, "config_overrides": (j["cfg"]["overrides"] as Dictionary).duplicate(true), "player_slots": [0]}))
	lv.free()
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	s.valley_map.adopt_plan(plan["hamlets"], s.chronicle)
	s.valley_map.ways_m = RoadWays.between(plan, float(ValleyRoadTravel.cfg("way").get("off_road", 1.4)))
	ValleyMountSave.adapter_of(s).capture_slot = func(_slot: int) -> Dictionary: return {"horses": [{"id": "bramble"}]}
	var hams: Array = s.valley_map.hamlets
	var home: Dictionary = hams[0]
	var near: Array = hams.filter(func(h: Dictionary) -> bool: return h != home and (s.valley_map.ways_m[int(home["settlement_id"])] as Dictionary).has(int(h["settlement_id"])))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return s._road_km(int(home["settlement_id"]), int(a["settlement_id"])) < s._road_km(int(home["settlement_id"]), int(b["settlement_id"])))
	print("SEED %d (booted %s, rev %d) home %s; %s" % [sd, bt.get("ok", false), s.country_rev, home["name"], ", ".join(PackedStringArray(near.map(func(h: Dictionary) -> String:
		return "%s %.1f km (%s, tier %d)" % [h["name"], s._road_km(int(home["settlement_id"]), int(h["settlement_id"])), h["biome"], int(h.get("tier", 0))])))])
	if near.size() < 2:
		return
	var to: Dictionary = near[1]
	print("  mounted %s; second nearest %s" % [s.slot_has_mount(0), to["name"]])
	var ws := s.weather_sim
	var day0 := ws.current_tick / 1440 + 1
	var by := {}                          # season -> its days
	for d in range(day0, day0 + ws.DAYS_PER_YEAR):
		var se := ws.season_on_day(d)
		var in_season := 0
		while ws.season_on_day(d - in_season - 1) == se and in_season < 200:
			in_season += 1
		var row := _day(s, home, to, d * 1440, LETTER_H)
		row["in"] = in_season
		by.get_or_add(se, []).append(row)
	for se2: String in ["summer", "winter"]:
		var days: Array = by[se2]
		var last: float = light(se2.capitalize())[1]
		var mid: Dictionary = days.filter(func(r: Dictionary) -> bool: return int(r["in"]) == 45)[0]
		var open := days.filter(func(r: Dictionary) -> bool: return not r.has("shut"))
		open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["home"]) < float(b["home"]))
		var fit := func(more: float) -> int: return open.filter(func(r: Dictionary) -> bool: return float(r["home"]) + more <= last).size()
		var rides := func(r: Dictionary) -> String: return "shut" if r.has("shut") else "there %.1f back %.1f home with a letter %s, with work %s; ridden %s / %s [%s, %s]" % [r["there"], r["back"], clock(r["home"]), clock(float(r["home"]) + WORK_H - LETTER_H),
			clock(ValleyOrientation.WAKE_HOUR + (float(r["there"]) + float(r["back"])) * RIDDEN + LETTER_H), clock(ValleyOrientation.WAKE_HOUR + (float(r["there"]) + float(r["back"])) * RIDDEN + WORK_H), r["why"], r["sky"]]
		print("  %s middle day: %s" % [se2, rides.call(mid)])
		if not open.is_empty():
			print("  %s median: %s\n  %s worst: %s" % [se2, rides.call(open[open.size() / 2]), se2, rides.call(open[-1])])
		print("  %s: of %d days, no road on %d, home before dark with a letter on %d, with work on %d" % [se2, days.size(), days.size() - open.size(), fit.call(0.0), fit.call(WORK_H - LETTER_H)])
	launcher.queue_free()
	await process_frame
