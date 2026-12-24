extends SceneTree
## QA PLAY_1 (explorer, 07:11 day 3): after a waystone trip the card said "It is y  5 m07." and the HUD's place stayed
## "Belorgard Village" in Zanigard. From New Journey: the wayfarers' waystone, E, `trip_1`, and what the player reads.
##   AT1  the News on arrival card names the day in the game's calendar (day, month name, year), the same day the
##        calendar on the HUD shows
##   AT2  the HUD's place, its banner and the calendar's place all name the town the card names
##   AT3  walked out past the last houses, the country is that town's, never Belorgard's
##   AT4  back by the waystone, Belorgard's ground is "Belorgard Village" again
##   AT5  planted faults: QA's own card line and place name fail the checks of AT1 and AT2, and so does the walked
##        world with its ground's name put back (built as Belorgard's)
##   AT6  the travellers on the roads there come from and go to that town, and the road that led there leads home; the
##        roads as they were named before the trip (what they stayed) fail the same check
##   AT7  the same three as a player has them now, with the country on (REALM_REGION=1; with it off no trip is offered, QA
##        audit 2 #2): the card's day and town, the HUD's place in that town, and home again by its road post
## AT1-AT6 walk the ground built anew as the other town (ValleyRoadTravel.rebuild_trips, a developer's switch since then):
## the words that ground gives itself still have to be its own.
## The trips go with the road encounters off (travel.encounter_rate 0), so the news card is what opens.
## Run: godot --headless --path game --script res://tests/w_travel/test_arrival_truth.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## What is wrong with a card's date line, "" when it is a day of the calendar: "17 Ciderfall, Year 5".
static func date_fault(text: String) -> String:
	var re := RegEx.create_from_string("It is (\\d{1,2}) (\\w+), Year (\\d+)\\.")
	var m := re.search(text)
	if m == null:
		return "no calendar date in '%s'" % text
	if not CalendarHud.month_names().has(m.get_string(2)):
		return "'%s' is no month of the calendar" % m.get_string(2)
	return ""


## What is wrong with the place the HUD shows in `town`, "" when it is the town's.
static func place_fault(shown: String, town: String) -> String:
	if town != ValleyMap.HOME_NAME and shown.contains(ValleyMap.HOME_NAME):
		return "the HUD says '%s' in %s" % [shown, town]
	return "" if shown.contains(town) else "'%s' does not name %s" % [shown, town]


## What is wrong with the valley roads' names in `town`: they start there, and none leads from the town to itself.
static func roads_fault(roads: Dictionary, town: String) -> String:
	var from_town := 0
	for id: String in roads.keys():
		var rec: Dictionary = roads[id]
		if bool(rec["from_hub"]):
			from_town += 1
			if String(rec["inner_words"]) != town:
				return "%s starts at '%s'" % [id, String(rec["inner_words"])]
		for o: Dictionary in (rec["outer"] as Array):
			if String(o["words"]) == town:
				return "%s leads to %s itself" % [id, town]
	return "" if from_town > 0 else "no road starts at the square"


func _shown() -> String:
	v._sync_district_banner()
	return String(v.hud.get(&"_last_district_name"))


## The realm's collector may cross the square and put his question first: paid, as a man in a hurry does, and the stone is
## asked again (as test_w_travel_live has it).
func _pay_the_official(rec: Dictionary) -> void:
	for _i in 3:
		var ids := LJ.card_ids(v)
		if not ("refuse" in ids and "pay" in ids):
			return
		LJ.press_card(v, "pay")
		await _frames(4)
		var view := v.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
		if view != null and view._card != null and view._card.is_open():      # his receipt
			view._card.dismiss()
		await _frames(6)
		await LJ.walk_to(self, v, rec["use"], 0.0)
		LJ.face(v, rec["pos"])
		await _frames(2)
		await LJ.press(self, v, &"interact")
		await _frames(2)


func _trip(idx: int) -> Dictionary:
	var st := ValleyWaystoneStones.find(v)
	var rec: Dictionary = st.placed["waystone_wayfarer"]
	await LJ.walk_to(self, v, rec["use"], 0.0)
	LJ.face(v, rec["pos"])
	await _frames(2)
	await LJ.press(self, v, &"interact")
	await _frames(2)
	await _pay_the_official(rec)
	var rt := ValleyRoadTravel.find(v)
	var before := rt.last_trip.duplicate(true)
	if not LJ.press_card(v, "trip_%d" % idx):
		return {"error": "no trip_%d on %s" % [idx, str(LJ.card_ids(v))]}
	for _i in 600:
		await process_frame
		if rt.last_trip != before:
			break
	await _frames(30)
	return rt.last_trip


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")       # before the launcher builds anything
	await _country()
	OS.set_environment("REALM_REGION", "0")
	await _rebuilt()
	print("ARRIVAL TRUTH: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## AT7: the trip as a player takes it, with the country on.
func _country() -> void:
	var j := await LJ.begin(self, "arrival_truth_country")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("AT7", false, "New Journey boots the valley with the country on", String(j.get("error", "")))
		await LJ.finish(self, j)
		return
	(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
	await _frames(20)
	var rt := ValleyRoadTravel.of(v)
	var t := await _trip(1)
	var town := String(t.get("to_name", ""))
	var card := rt.last_card
	var df := date_fault(String(card.get("body", "")))
	rt.close_card()
	for _i in 1800:                                  # held until the ground there is live
		if not v.world.is_held(v.player_actor):
			break
		await process_frame
	await _frames(30)
	var shown := _shown()
	var away := v.world.hamlet_index_at(v.player_actor.global_position)
	_gate("AT7", town != "" and String(card.get("title", "")).contains(town) and df == "" and String(card.get("subtitle", "")) == rt.date_said(int(t.get("tick_to", 0))),
		"country on: the arrival card names %s and the calendar's day" % town, "%s | %s | %s %s" % [String(card.get("title", "")), String(card.get("body", "")), df, String(t.get("error", ""))])
	_gate("AT7", away == v._hamlet_idx and away > 0 and place_fault(shown, town) == "" and v.session.settlement_name() == town,
		"country on: he stands at %s and the HUD says so" % town, "hamlet %d, HUD '%s'" % [away, shown])
	var post := rt.town_post(away)
	var home := {}
	if not post.is_empty():
		await LJ.walk_to(self, v, post["use"], 0.0)
		LJ.face(v, post["pos"])
		await _frames(3)
		await LJ.press(self, v, &"interact")
		await _frames(3)
		await _pay_the_official(post)
		if LJ.press_card(v, "trip_0"):
			await _frames(60)
			home = rt.last_trip
	rt.close_card()
	for _i in 1800:
		if not v.world.is_held(v.player_actor):
			break
		await process_frame
	await _frames(30)
	_gate("AT7", String(home.get("to_name", "")) == ValleyMap.HOME_NAME and _shown().contains(ValleyMap.HOME_NAME), "country on: its road post leads home, and the place is Belorgard's again",
		"post %s, '%s', HUD '%s', cards %s" % [str(not post.is_empty()), String(home.get("to_name", "")), _shown(), str(LJ.card_ids(v))])
	await LJ.finish(self, j)


func _rebuilt() -> void:
	var j := await LJ.begin(self, "arrival_truth")
	v = j.get("v")
	_gate("AT0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var ov: Dictionary = v.session.game_session.config_overrides
	ov["travel.encounter_rate"] = 0.0
	ValleyRoadTravel.of(v).rebuild_trips = true
	await _frames(20)
	var home_shown := _shown()
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var roads0 := rl.roads(v).duplicate(true)
	var t := await _trip(1)
	var town := String(t.get("to_name", ""))
	var rt := ValleyRoadTravel.find(v)
	var card := rt.last_card
	var body := String(card.get("body", ""))
	var df := date_fault(body)
	var cal := CalendarHud.decompose_tick(int(t.get("tick_to", 0)))
	_gate("AT1", String(card.get("title", "")).contains(town) and town != "" and df == ""
		and body.contains("%d %s, Year %d" % [int(cal["day"]), String(cal["month_name"]), int(cal["year"])]) and String(card.get("subtitle", "")) == rt.date_said(int(t["tick_to"])),
		"the arrival card says the day as the calendar does", "%s | %s | %s %s" % [String(card.get("title", "")), body, df, String(t.get("error", ""))])
	rt.close_card()
	await _frames(20)
	var shown := _shown()
	var banner := String(v.hud.get(&"_last_banner_key"))
	var cal_place := String(v.hud_orchestrator.get(&"_last_place_name"))
	_gate("AT2", home_shown.contains(ValleyMap.HOME_NAME) and place_fault(shown, town) == "" and place_fault(banner, town) == "" and cal_place == town
		and v.session.settlement_name() == town, "the HUD's place, its banner and the calendar name %s" % town, "HUD '%s' banner '%s' calendar '%s'; before the trip '%s'" % [shown, banner, cal_place, home_shown])
	# Out past the last houses, wherever the ground has no name of its own.
	var out := ""
	var wrong: Array[String] = []
	for k in 24:
		var a := TAU * float(k) / 24.0
		for r: float in [40.0, 60.0, 80.0, 120.0]:
			var nm := v.world.get_district_at(Vector3(sin(a) * r, 0.0, cos(a) * r))
			if nm.contains(ValleyMap.HOME_NAME):
				wrong.append(nm)
			elif nm.contains(town) and nm != town:
				out = nm
	_gate("AT3", wrong.is_empty() and out != "", "outside its houses the country is %s's too" % town, "'%s' wrong %s" % [out, str(wrong)])
	var roads1 := rl.roads(v)
	var leads_home: Array = roads1.keys().filter(func(id: String) -> bool:
		return ((roads1[id] as Dictionary)["outer"] as Array).any(func(o: Dictionary) -> bool: return String(o["words"]) == ValleyMap.HOME_NAME))
	_gate("AT6", roads_fault(roads0, ValleyMap.HOME_NAME) == "" and roads_fault(roads1, town) == "" and not leads_home.is_empty() and roads_fault(roads0, town) != "",
		"the roads start from %s and one leads home; planted fault: the roads of before the trip are caught" % town,
		"%s | home by %s | %s" % [roads_fault(roads1, town), str(leads_home), roads_fault(roads0, town)])
	# Planted faults.
	var qa_date := date_fault("2.5 hours on the road from Belorgard. It is y  5 m07.")
	var qa_place := place_fault("Belorgard Village", town)
	var idx := v.world.built_hamlet_idx
	v.world.built_hamlet_idx = 0
	var planted := place_fault(v.world.get_district_at(Vector3.ZERO), town)
	v.world.built_hamlet_idx = idx
	_gate("AT5", qa_date != "" and qa_place != "" and planted != "", "planted faults: QA's date and place are caught, in words and in the walked world", "%s | %s | %s" % [qa_date, qa_place, planted])
	var back := await _trip(0)
	rt.close_card()
	await _frames(20)
	_gate("AT4", String(back.get("to_name", "")) == ValleyMap.HOME_NAME and _shown() == "Belorgard Village", "back home the place is Belorgard's again", "%s '%s'" % [String(back.get("to_name", back.get("error", ""))), _shown()])
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
