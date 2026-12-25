extends SceneTree
## Lane M: the economy felt in live valley play (docs/cloud/m/REACH.md §1), inside the real Living Valley scene:
##   E1  the Market page is today's board right after the clock's midnight (before the clock's own &"prices" job),
##       with each good's change since yesterday, smoothed price and a cause from the board's last_shock_event;
##   E2  the dialogue's Prices topic speaks the live board's numbers (no "Mossby", no 6/4/40);
##   E3  caravans: ETA = arrive - now on the meet card's parties and in the Chronicle book; arrivals found by diffing
##       the valley's caravan Parties at midnight and told through the NoticeFeed (per slot) and the rumour log;
##   E4  PriceShock / Famine events under the clock's 0.3 floor at the valley's settlements become notices and
##       rumours with the price numbers; nothing at or above the floor is told twice.
## Every expected number is read back from the Chronicle here, independently of the code under test.
##
##   godot --headless --path game --script res://tests/world/test_m_economy_live.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const TPD := 1440

var _passed := 0
var _failed := 0
var _tmp_dirs: Array[String] = []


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


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _tmp(tag: String) -> String:
	var d := OS.get_user_data_dir().path_join("test_m_economy_live_" + tag)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


static func _prices(session: ValleySession, sid: int) -> Dictionary:
	var out := {}
	for g: Dictionary in session.chronicle.call(&"view").call(&"prices", sid).get("goods", []):
		out[String(g["theme_id"])] = g
	return out


func _run() -> void:
	print("\n==========================================================================")
	print("LANE M: THE ECONOMY IN LIVE VALLEY PLAY")
	print("==========================================================================")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: Node = ps.instantiate()
	sc.set("autosave_root", _tmp("saves"))
	sc.set("prefs_dir", _tmp("prefs"))
	sc.set("enable_autosave", false)
	root.add_child(sc)
	await _frames(3)
	var session: ValleySession = sc.get("session")
	var clock: LivingClock = sc.get("living_clock") as LivingClock
	var eco := ValleyEconomyBinding.of(sc)
	var news := eco.news
	_ok("E0", session != null and clock != null and news != null and news.clock == clock,
		"the valley's economy binding follows the LivingClock (no edit to living_clock.gd)")
	if session == null or clock == null or news == null:
		_finish(sc)
		return
	var ch: Object = session.chronicle
	var hub := session.active_settlement_id
	var ids := news.valley_ids()
	print("  [INFO] valley settlements %s; hub %s (%d)" % [str(ids.map(func(i): return session.settlement_name(i))), session.settlement_name(hub), hub])

	# ---------------------------------------------------------------- E1 Market after midnight
	var t := int(ch.call(&"get_tick"))
	clock.advance_minutes(posmod(23 * 60 - posmod(t, TPD), TPD))
	clock.flush_jobs()
	var deed := session.perform_deed(0, "burn_granary", {"advance_days": 0, "settlement_id": hub})
	print("  [INFO] burn_granary at the hub: ok=%s" % str(deed.get("ok", false)))
	var ev_mark := int(ch.call(&"event_count"))
	var mv0 := clock.advance_minutes(30)   # 23:30, same day: the valley's last look at today's prices
	clock.flush_jobs()
	var p_yday := _prices(session, hub)
	var t_mark := int(ch.call(&"get_tick"))
	var roll := clock.advance_minutes(60)   # crosses midnight; the clock's refresh jobs stay queued
	_ok("E1", int(roll["days_crossed"]) == 1 and (&"prices" in clock.pending_jobs()),
		"the clock crossed midnight and its own price job is still queued (%s)" % str(clock.pending_jobs()))
	var p_today := _prices(session, hub)
	var ms: Dictionary = eco.get("_market_state")
	var rows_ok := 0
	var trend_ok := 0
	var cause_ok := 0
	var causes_expected := 0
	var sample := ""
	var slot := int(eco.call("_slot"))
	var board: Array = ch.call(&"view").call(&"prices", hub).get("goods", [])
	for r: Dictionary in ms.get("goods", []):
		var gid := String(r["id"])
		# What the stall itself asks and pays him at this moment (law, season and his own dealings in it).
		if int(r["price_cp"]) == session.surfaces.buy_price_for(slot, StringName(gid)) \
				and int(r["sell_cp"]) == session.surfaces.sell_price_for(slot, StringName(gid)):
			rows_ok += 1
		var y := float((p_yday[gid] as Dictionary)["price"])
		var n := float((p_today[gid] as Dictionary)["price"])
		var want_pct := (n - y) / y * 100.0
		var tt := String(r.get("trend_text", ""))
		var want_txt := ValleyEconomyNews.trend_text(want_pct, "yesterday")
		if absf(float(r.get("trend_pct", 999.0)) - want_pct) < 0.01 and tt == want_txt \
				and absf(float(r["price_smoothed"]) - float((p_today[gid] as Dictionary)["price_smoothed"])) < 1e-6:
			trend_ok += 1
		var shock := int((p_today[gid] as Dictionary)["last_shock_event"])
		# A nearer reason comes first: his own trade; what the dear good is short of is told only where nothing has shaken it.
		var own := ""
		if session.trade_flow != null and absf(want_pct) >= ValleyEconomyNews.STEADY_PCT:
			own = session.trade_flow.cause(hub, gid, want_pct, float((p_today[gid] as Dictionary).get("demand", 0.0)))
		if own != "":
			cause_ok += int(String(r["cause"]) == own)
		elif shock != 0:
			causes_expected += 1
			var why: Array = ch.call(&"view").call(&"why", shock)
			var body := String(ChronicleFormat.parse_event_line(String(why[0])).get("body", ""))
			for h: Dictionary in session.valley_map.hamlets:   # players read the valley's own names
				body = body.replace(String(h["recorded_name"]), String(h["name"]))
			body = body.to_lower()
			if body != "" and String(r["cause"]).to_lower().contains(body):
				cause_ok += 1
		elif (String(r["cause"]) == "") == (ValleyEconomyNews.want_behind(board, gid) == ""):
			cause_ok += 1
		if gid == "grain":
			sample = "%s %d cp %s — %s" % [String(r["label"]), int(r["price_cp"]), tt, String(r["cause"])]
	var ngoods := (ms.get("goods", []) as Array).size()
	print("  [INFO] Market row: %s" % sample)
	_ok("E1", ngoods == 8 and rows_ok == ngoods,
		"the Market state is today's board straight after midnight (%d/%d prices = what the stall asks and pays)" % [rows_ok, ngoods])
	_ok("E1", trend_ok == ngoods,
		"each good carries its change since yesterday and smoothed price, from the Chronicle (%d/%d)" % [trend_ok, ngoods])
	_ok("E1", causes_expected >= 1 and cause_ok == ngoods,
		"cause lines are the nearest reason: his own trade, the Chronicle's last_shock_event, what the good is short of (%d by a shock, %d/%d right)" % [causes_expected, cause_ok, ngoods])
	# The page itself (built and bound by the hub): its rows carry the trend.
	var sh: Variant = (sc.get("hud_orchestrator") as Object).get("screens_host") if sc.get("hud_orchestrator") != null else null
	if sh is PlayerScreensHost:
		var page := (sh as PlayerScreensHost).get_screen(&"market") as MarketScreen
		if page != null:
			eco.refresh_market_after_midnight()
			page.refresh()
			var prow: Dictionary = {}
			for g: Dictionary in page.get("_goods_rows"):
				if String(g["id"]) == "grain":
					prow = g
			print("  [INFO] Market page row: %s" % str(prow))
			_ok("E1", not prow.is_empty() and String(prow.get("trend_text", "")) != "" and String(prow.get("cause", "")) != "",
				"the Market page's grain row shows the trend and the cause")
	else:
		print("  [INFO] no screens host in this headless run; the page check is skipped")
	clock.flush_jobs()

	# ---------------------------------------------------------------- E2 dialogue Prices topic
	var dl := session.deeds
	dl.ensure()
	var pid := dl.join_slot(0)
	var npc := dl.person_by_key("torwald_reed")
	dl.dialogue.choose(pid, npc, "open")
	var resp: Dictionary = dl.dialogue.choose(pid, npc, "topic:prices")
	var said := ""
	for l: Dictionary in resp.get("lines", []):
		said += String(l["text"]) + " "
	var live := dl.dialogue_prices()
	var mover: Dictionary = (live["goods"] as Array)[int(live["mover"])]
	print("  [INFO] Prices topic: %s" % said.strip_edges())
	print("  [INFO] live board: mover %s %d cp (%+d%%), cheap %s, dear neighbour %s %d cp" % [String(mover["good"]),
		int(mover["now_cp"]), int(mover["delta_pct"]), String(live.get("cheap_good", "")), String(live.get("dear_place", "")), int(live.get("dear_place_cp", 0))])
	var raw := _prices(session, hub)
	var want_delta := int(round(float((raw[String(mover["theme_id"])] as Dictionary)["trend"]) * 100.0))
	var nb_names: Array = []
	for nb: Dictionary in ch.call(&"view").call(&"prices", hub).get("neighbours", []):
		nb_names.append(session.settlement_name(int(nb["settlement"])))
	_ok("E2", int(mover["delta_pct"]) == want_delta and (absi(want_delta) < 10 or said.contains("%d coppers now" % int(mover["now_cp"]))),
		"the topic names the Chronicle's mover and its price (%s %d cp, %+d%% against smoothed)" % [String(mover["good"]), int(mover["now_cp"]), want_delta])
	_ok("E2", not said.contains("Mossby") or nb_names.has("Mossby"),
		"no invented place: dear neighbour is one of the hub's route neighbours %s" % str(nb_names))
	_ok("E2", String(live.get("dear_place", "")) == "" or nb_names.has(String(live["dear_place"])),
		"the dearest neighbour is named from the board's neighbours (%s)" % String(live.get("dear_place", "-")))

	# ---------------------------------------------------------------- E3 caravans, E4 news over a few days
	var now_t := int(ch.call(&"get_tick"))
	var eta_rows := 0
	var eta_right := 0
	for p: Dictionary in eco.caravans.parties():
		if int(p["caravan_id"]) <= 0:
			continue
		eta_rows += 1
		var want := ChronicleFormat.caravan_eta(int(p["arrive"]), now_t, String(p["order"]))
		if String(p["eta_text"]) == String(want["text"]):
			eta_right += 1
	print("  [INFO] carts bound to Chronicle caravans: %d" % eta_rows)
	_ok("E3", eta_right == eta_rows, "the meet card's ETA is arrive - now for every bound caravan (%d/%d)" % [eta_right, eta_rows])
	var book := session.build_chronicle_book(0, hub)
	var bc: Array = ((book.get("chapters", {}) as Dictionary).get("ledger", {}) as Dictionary).get("caravans", [])
	var book_ok := 0
	var book_sample := ""
	for c: Dictionary in bc:
		var party: Dictionary = ch.call(&"view").call(&"party", int(c["id"]))
		var want := ChronicleFormat.caravan_eta(int(party.get("arrive", 0)), now_t, String(party.get("status", "idle")))
		if String(c.get("eta", "x")) == String(want["text"]):
			book_ok += 1
		if book_sample == "" and String(c["eta"]) != "":
			book_sample = "%s -> %s %s" % [String(c["origin_name"]), String(c["dest_name"]), String(c["eta"])]
	print("  [INFO] book caravan row: %s" % book_sample)
	_ok("E3", bc.size() > 0 and book_ok == bc.size(), "the Chronicle book's caravan rows carry the Party's ETA (%d/%d)" % [book_ok, bc.size()])

	var arrivals: Array[Dictionary] = []
	var told: Array[Dictionary] = []
	var moves: Array = []   # [from, to] of every clock move from here on
	for _d in 6:
		var mv := clock.advance_minutes(TPD)
		moves.append([int(mv["from_tick"]), int(mv["to_tick"])])
		clock.flush_jobs()
		arrivals.append_array(news.last_arrivals)
		told.append_array(news.last_news)
	# The midnight crossed in E1 told its own news too (collected then): include that move.
	moves.append([t_mark, int(roll["to_tick"])])
	moves.append([int(mv0["from_tick"]), int(mv0["to_tick"])])   # the deed's price shock lands in this clock move
	# Independent arrival check: each told arrival's Party was stamped depart = the arrival tick by the Chronicle.
	var arr_ok := 0
	for a: Dictionary in arrivals:
		var party: Dictionary = ch.call(&"view").call(&"party", int(a["caravan_id"]))
		var ok_party := not party.is_empty() and (int(a["destination"]) in ids or int(a["origin"]) in ids)
		if ok_party and int(a["late_ticks"]) == int(a["arrived_tick"]) - int(a["due_tick"]):
			arr_ok += 1
		print("  [INFO] arrival: %s" % String(a.get("text", "")))
	var feed := session.notice_feed
	var feed_arr := 0
	var st: Dictionary = feed.to_dict(0)
	var feed_txt := JSON.stringify(st)
	for a: Dictionary in arrivals:
		if feed_txt.contains(String(a.get("text", "#")).json_escape()) or feed_txt.contains(String(a.get("text", "#"))):
			feed_arr += 1
	_ok("E3", arr_ok == arrivals.size() and feed_arr == arrivals.size(),
		"%d caravan arrivals at the valley told through slot 0's NoticeFeed, lateness = arrived - due from the Party" % arrivals.size())
	if arrivals.is_empty():
		print("  [INFO] no valley caravan arrived in these 6 days (the sim decides); the arrival path is exercised below")
	# The arrival path on the Chronicle's own Parties: diff from a snapshot one day older than the Parties now.
	var probe := ValleyEconomyNews.new(session)
	probe.reset()
	var forged := 0
	for id_v: Variant in probe.get("_caravans").keys():
		var c: Dictionary = probe.get("_caravans")[id_v]
		if String(c.get("status", "")) == "return" and int(c.get("goal", 0)) != 0:
			# Pretend we last saw it on its trade leg to where it now comes from (its origin): an arrival there.
			var old := c.duplicate(true)
			old["status"] = "trade"
			old["goal"] = int(c.get("origin", 0))
			old["origin"] = int(c.get("home", 0))
			old["arrive"] = int(c.get("depart", 0))
			(probe.get("_caravans") as Dictionary)[id_v] = old
			forged += 1
			break
	if forged > 0:
		var found: Array = probe.call(&"_diff_caravans")
		var txt := probe.arrival_text(found[0]) if not found.is_empty() else ""
		print("  [INFO] arrival text from a real return-leg Party: %s" % txt)
		_ok("E3", found.size() == 1 and int((found[0] as Dictionary)["late_ticks"]) == 0 and txt.contains("reached") and txt.contains("on time"),
			"a Party seen on its trade leg and now on its return leg is an arrival at its old goal, timed from the Party's depart")

	# E4: the news told = the Chronicle's PriceShock/Famine below 0.3 at the valley's settlements during clock moves.
	var want_ids: Array[int] = []
	var above := 0
	for ev: Dictionary in ch.call(&"events_since", ev_mark, 0.0, false):
		var k := int(ev["kind"])
		if int(ev["place"]) in ids and k in [17, 18]:
			print("  [INFO] ev %d kind %d tick %d imp %.2f" % [int(ev["id"]), k, int(ev["tick"]), float(ev["importance"])])
		var kn := String(preload("res://people/people_enums.gd").EVENT_KINDS[k]) if k > 0 and k < 200 else ""
		if not (kn in ["PriceShock", "Famine"]) or not (int(ev["place"]) in ids):
			continue
		var in_move := false
		for m: Array in moves:
			if int(ev["tick"]) > int(m[0]) and int(ev["tick"]) <= int(m[1]):
				in_move = true
		if not in_move:
			continue
		if float(ev["importance"]) >= 0.3:
			above += 1
			continue
		want_ids.append(int(ev["id"]))
	var e1_news: Array = []
	# E1's midnight news was told at that day_rolled: find it in the rumour log.
	var rum_ids: Array[int] = []
	for r: Dictionary in session.quest_log.get_rumors(0):
		var rid := String(r.get("rumor_id", ""))
		if rid.begins_with("econ_"):
			rum_ids.append(int(rid.substr(5)))
			e1_news.append(String(r["text"]))
	rum_ids.sort()
	want_ids.sort()
	for s: String in e1_news.slice(0, 4):
		print("  [INFO] economy news: %s" % s)
	print("  [INFO] PriceShock/Famine at the valley during clock moves: %d below the floor, %d at/above (the clock's)" % [want_ids.size(), above])
	print("  [INFO] want %s told %s" % [str(want_ids), str(rum_ids)])
	_ok("E4", rum_ids == want_ids,
		"every PriceShock/Famine under the 0.3 floor at the valley became a rumour, and nothing else (%d)" % want_ids.size())
	var num_ok := 0
	for s: String in e1_news:
		if s.contains(" " + VoiceWords.unit(2)) or s.contains(" " + VoiceWords.unit(1)):
			num_ok += 1
	_ok("E4", num_ok == e1_news.size(), "each economy rumour carries the price in the money word (%d/%d)" % [num_ok, e1_news.size()])
	if want_ids.is_empty():
		print("  [INFO] the sim made no sub-floor PriceShock/Famine at the valley in these days")
	print("  [PERF] news pass %s" % str(news.perf_report()))
	_finish(sc)


func _finish(sc: Node) -> void:
	if sc != null and is_instance_valid(sc):
		if sc.has_method(&"prepare_for_teardown"):
			sc.call(&"prepare_for_teardown")
		sc.queue_free()
	await _frames(6)
	print("\n==========================================================================")
	print("LANE M ECONOMY LIVE: %d passed, %d failed" % [_passed, _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
