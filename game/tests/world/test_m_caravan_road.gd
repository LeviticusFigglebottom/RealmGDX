extends SceneTree
## Lane M: caravans that arrive late or never (SIM_CONTRACT §20.11). While a player is joined the Chronicle holds a
## caravan on the road for whole days (weather, a host at war, brigands, beasts) or loses it to a road raid; the
## valley's economy news tells it. Seed 12, the valley's realm at war at journey start.
##   R1  no hold-up before the join: every CaravanDelayed in the Chronicle is at or after the player's join tick;
##   R2  with the staged economy.caravan_* knobs at their defaults, 12 days of play: the Chronicle's hold-ups and road
##       losses of the valley's caravans (read here, independently) are exactly what the news told, each text names the
##       place, the cause and the days ("held up near X by Y: N days late", "lost on the road near X");
##   R3  with the knobs raised (x10), 24 days: hold-ups happen to the valley's caravans; an arrival after a hold-up
##       says "late by N days because ...", N = the sum of that caravan's CaravanDelayed days, and lands no earlier
##       than the last hold-up's new arrival; the ETA of a held caravan is its new arrival - now (Due/ETA card rule);
##   R4  a road raid (if any) is told "lost on the road near <town>" naming the Chronicle event's town.
##
##   godot --headless --path game --script res://tests/world/test_m_caravan_road.gd

const _LivingClockT := preload("res://world/clock/living_clock.gd")
const _PeopleEnums := preload("res://people/people_enums.gd")
const TPD := 1440
const SEED := 12

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])


func _journey(overrides: Dictionary) -> Dictionary:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "config_overrides": overrides})
	if not bool(r.get("ok", false)):
		printerr("boot failed: %s" % str(r))
		return {}
	var clock: Node = _LivingClockT.new(s)
	root.add_child(clock)
	clock.set_process(false)
	clock.call(&"begin_journey", 8.0)
	var news := ValleyEconomyNews.new(s)
	news.bind_clock(clock)
	return {"session": s, "clock": clock, "news": news}


func _end(j: Dictionary) -> void:
	var c: Node = j.get("clock")
	if c != null:
		(j.news as ValleyEconomyNews).unbind_clock()
		c.get_parent().remove_child(c)
		c.free()
	var s: ValleySession = j.get("session")
	if s != null:
		s.release()


static func _kind(ev: Dictionary) -> String:
	var k := int(ev.get("kind", 0))
	return String(_PeopleEnums.EVENT_KINDS[k]) if k > 0 and k < _PeopleEnums.EVENT_KINDS.size() else ""


static func _actor(ev: Dictionary, type: int, nth: int = 0) -> int:
	var n := 0
	for a: Dictionary in ev.get("actors", []):
		if int(a.get("type", 0)) == type:
			if n == nth:
				return int(a.id)
			n += 1
	return 0


## The valley's road events from the Chronicle since `ev0`: CaravanDelayed whose home or goal is the valley's, and
## CaravanLost at a valley home.
func _road_events(ch: Object, ev0: int, ids: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ev: Dictionary in ch.call(&"events_since", ev0, 0.0, false):
		var kn := _kind(ev)
		if kn == "CaravanDelayed":
			if _actor(ev, 3, 0) in ids or _actor(ev, 3, 1) in ids:
				out.append(ev)
		elif kn == "CaravanLost" and int(ev.get("place", 0)) in ids:
			out.append(ev)
	return out


func _days(j: Dictionary, n: int, road: Array, arrivals: Array) -> void:
	var news: ValleyEconomyNews = j.news
	for _d in n:
		j.clock.call(&"advance_minutes", TPD)
		j.clock.call(&"flush_jobs")
		road.append_array(news.last_road)
		arrivals.append_array(news.last_arrivals)


func _run() -> void:
	print("\n==========================================================================")
	print("LANE M: CARAVANS LATE OR NEVER (seed %d)" % SEED)
	print("==========================================================================")
	if not ClassDB.class_exists(&"Chronicle"):
		_ok("R0", false, "Chronicle GDExtension is registered")
		quit(1)
		return
	# ---------------------------------------------------------------- R1 + R2: defaults
	print("\n-- R1/R2. Defaults: the news tells exactly the Chronicle's hold-ups and losses --")
	var j := _journey({})
	if j.is_empty():
		_ok("R0", false, "journey boots")
		quit(1)
		return
	var s: ValleySession = j.session
	var ch: Object = s.chronicle
	var news: ValleyEconomyNews = j.news
	var ids := news.valley_ids()
	var join_tick := -1
	for ev: Dictionary in ch.call(&"events_since", 0, 0.0, false):
		if _kind(ev) == "PlayerJoined":
			join_tick = int(ev.tick)
	var before := 0
	var first_delay := -1
	for ev: Dictionary in ch.call(&"events_since", 0, 0.0, false):
		if _kind(ev) == "CaravanDelayed":
			if int(ev.tick) < join_tick:
				before += 1
			elif first_delay < 0:
				first_delay = int(ev.tick)
	var ev0 := int(ch.call(&"event_count"))
	var road: Array = []
	var arrivals: Array = []
	_days(j, 12, road, arrivals)
	var want := _road_events(ch, ev0, ids)
	_ok("R1", join_tick >= 0 and before == 0, "no caravan is held up before the player joins (join tick %d)" % join_tick)
	var told_set := {}
	for r: Dictionary in road:
		told_set[int(r.event_id)] = true
	var real := {}
	for ev: Dictionary in ch.call(&"events_since", ev0, 0.0, false):
		if _kind(ev) in ["CaravanDelayed", "CaravanLost"]:
			real[int(ev.id)] = true
	var missed := want.filter(func(e: Dictionary) -> bool: return not told_set.has(int(e.id))).size()
	var made_up := road.filter(func(r: Dictionary) -> bool: return not real.has(int(r.event_id))).size()
	var texts_ok := true
	for r: Dictionary in road:
		var t := String(r.text)
		if String(r.kind) == "CaravanDelayed":
			texts_ok = texts_ok and t.contains("held up near %s" % s.settlement_name(int(r.near))) and t.contains("%d day" % int(r.days))
		elif int(r.hazard) != 0:
			texts_ok = texts_ok and t.contains("lost on the road near %s" % s.settlement_name(int(r.near)))
		print("  [INFO] road: %s" % t)
	_ok("R2", missed == 0 and made_up == 0 and texts_ok,
		"12 days: the Chronicle held up or lost %d of the valley's caravans; the news told every one (%d told, none made up), naming place, cause and days" % [want.size(), road.size()])
	var in_feed := 0
	var feed_txt := JSON.stringify(s.notice_feed.to_dict(0))
	var rum := s.quest_log.get_rumors(0)
	for r: Dictionary in road:
		if (feed_txt.contains(String(r.text)) or feed_txt.contains(String(r.text).json_escape())) \
				and rum.any(func(x: Dictionary) -> bool: return String(x.get("text", "")) == String(r.text)):
			in_feed += 1
	_ok("R2", in_feed == road.size(), "each told through slot 0's NoticeFeed and rumour log (%d/%d)" % [in_feed, road.size()])
	_end(j)

	# ---------------------------------------------------------------- R3 + R4: knobs raised
	print("\n-- R3/R4. Knobs x10: late by N days because ..., lost on the road near ... --")
	j = _journey({"economy.caravan_weather_delay": 10.0, "economy.caravan_war_delay": 10.0, "economy.caravan_raid_rate": 10.0})
	if j.is_empty():
		_ok("R3", false, "journey boots with the raised knobs")
		quit(1)
		return
	s = j.session
	ch = s.chronicle
	news = j.news
	ids = news.valley_ids()
	ev0 = int(ch.call(&"event_count"))
	road = []
	arrivals = []
	var eta_checked := 0
	var eta_ok := 0
	for _d in 24:
		_days(j, 1, road, arrivals)
		# ETA of a held caravan: the card's rule (arrive - now) on the Party after its hold-up.
		var now_t := int(ch.call(&"get_tick"))
		for car: int in news.road_delays.keys():
			var party: Dictionary = ch.call(&"view").call(&"party", car)
			if party.is_empty() or not (String(party.get("status", "")) in ["trade", "return"]):
				continue
			var eta := news.caravan_eta(party)
			var want_eta := ChronicleFormat.caravan_eta(int(party.get("arrive", 0)), now_t, String(party.get("status", "")))
			eta_checked += 1
			if String(eta.get("text", "")) == String(want_eta.get("text", "")) and int(party.get("arrive", 0)) > now_t - TPD:
				eta_ok += 1
	var evs := _road_events(ch, ev0, ids)
	# Every hold-up of every caravan (the news follows a caravan that touched the valley on any leg).
	var all_delays: Array[Dictionary] = []
	var road_ids := {}
	for ev: Dictionary in ch.call(&"events_since", ev0, 0.0, false):
		var kn := _kind(ev)
		if kn == "CaravanDelayed":
			all_delays.append(ev)
		if kn == "CaravanDelayed" or kn == "CaravanLost":
			road_ids[int(ev.id)] = true
	print("  [INFO] %d road events for the valley's caravans in 24 days; %d told; %d arrivals" % [evs.size(), road.size(), arrivals.size()])
	var late_ok := 0
	var late_n := 0
	for a: Dictionary in arrivals:
		if int(a.get("delay_days", 0)) <= 0:
			continue
		late_n += 1
		var car := int(a.caravan_id)
		var t := String(a.get("text", ""))
		print("  [INFO] arrival: %s" % t)
		# The caravan's hold-ups before it landed: the last one's new arrival is when it could land at the earliest; the
		# days told are at least the last hold-up's and at most all of its hold-ups'.
		var sum := 0
		var last: Dictionary = {}
		for ev: Dictionary in all_delays:
			if _actor(ev, 6, 0) == car and int(ev.tick) <= int(a.arrived_tick):
				sum += int(ev.get("payload0", 0))
				last = ev
		if t.contains("late by %d day" % int(a.delay_days)) and t.contains("because of") and not last.is_empty() \
				and int(a.delay_days) >= int(last.get("payload0", 0)) and int(a.delay_days) <= sum \
				and int(a.arrived_tick) >= int(last.get("payload1", 0)):
			late_ok += 1
	var told := {}
	for r: Dictionary in road:
		told[int(r.event_id)] = true
	var missed_told := evs.filter(func(e: Dictionary) -> bool: return not told.has(int(e.id))).size()
	var made_up_r3 := road.filter(func(r: Dictionary) -> bool: return not road_ids.has(int(r.event_id))).size()
	_ok("R3", evs.size() > 0 and missed_told == 0 and made_up_r3 == 0,
		"the Chronicle held up or lost the valley's caravans (%d events): every one told, nothing told that the Chronicle did not do (%d told)" % [evs.size(), road.size()])
	_ok("R3", late_n > 0 and late_ok == late_n, "%d arrival(s) after a hold-up say \"late by N days because ...\" with the Chronicle's days, landing no earlier than the new due" % late_n)
	_ok("R3", eta_checked > 0 and eta_ok == eta_checked, "a held caravan's ETA follows its new arrival (%d/%d checks)" % [eta_ok, eta_checked])
	var raids := evs.filter(func(e: Dictionary) -> bool: return _kind(e) == "CaravanLost" and int(e.get("subkind", 0)) != 0)
	var raid_ok := 0
	for e: Dictionary in raids:
		var near := _actor(e, 3, 1)
		for r: Dictionary in road:
			if int(r.event_id) == int(e.id) and String(r.text).contains("lost on the road near %s" % s.settlement_name(near)):
				raid_ok += 1
	if raids.is_empty():
		print("  [INFO] no road raid on the valley's caravans in these 24 days (the Chronicle decides)")
	_ok("R4", raid_ok == raids.size(), "%d road raid(s) told as lost on the road near the Chronicle's town" % raids.size())
	_end(j)
	print("\n==========================================================================")
	print("CARAVANS LATE OR NEVER: %d passed, %d failed" % [_passed, _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
