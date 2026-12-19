extends SceneTree
## P5 gate: the player's estate lives in the valley on the Chronicle's days (ValleyManor over ManorEstateSim).
##   M1 the exchequer's deeds office offers the three holdings; a lord's manor is refused below Sworn (named);
##   M2 a cottage is bought through the property path: the one purse pays, the deed stands on the P page;
##   M3 staff hired from the purse; a week of days: the steward's balance sheet reaches the NoticeFeed with rent at
##      the Chronicle price board's grain index, produce at the market's price, the realm's tax, wages from the purse;
##      the P page's deed carries the numbers;
##   M4 raids: risk from the Chronicle (hostile hosts, unrest), rolled on the counter RNG; the watchman holds,
##      an unguarded estate is plundered, the levy (Warden) holds; player.manor_raid_rate is read live;
##   M5 two slots isolated (per-slot save sections); save/load gives back the same estates and the same next week;
##   M6 determinism: a twin session with the same seed and the same acts keeps the same estate hash.
##   godot --headless --path game --script res://tests/world/test_m_manor_live.gd

const U := preload("res://people/tests/t_util.gd")
const SEED := 42


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0, 1], "threads": 2})
	if not bool(r.get("ok", false)):
		return null
	for sl: int in [0, 1]:
		s.purse.reconcile(sl)
		s.surfaces.credit_coin(sl, 3000)
		s.purse.reconcile(sl)
	return s


func _set_rank(s: ValleySession, slot: int, fid: String, standing: int, trust: int, deeds: int) -> void:
	var fl := s.progression.faction_ledger
	var rep: Dictionary = (fl._slots[slot]["factions"] as Dictionary)[fid]
	rep["standing"] = standing
	rep["trust"] = trust
	rep["positive_deeds"] = deeds
	fl.promote_rank(slot, fid, true, 0)


## Days pass as the living clock passes them: the Chronicle moves, then day_rolled.
func _days(s: ValleySession, n: int) -> void:
	for i in n:
		s.chronicle.call(&"advance_days", 1)
		s._on_p5_day(0, 1)


func _notices(s: ValleySession, slot: int, needle: String) -> Array:
	var out: Array = []
	var d: Dictionary = s.notice_feed.to_dict(slot)
	var txt := JSON.stringify(d)
	var at := txt.find(needle)
	while at >= 0:
		out.append(at)
		at = txt.find(needle, at + 1)
	return out


func _acts(s: ValleySession) -> Dictionary:
	var m := ValleyManor.of(s)
	var a := m.acquire(0, "rustic_cottage")
	m.hire(0, "steward")
	m.hire(0, "watchman")
	_days(s, 7)
	return a


func _run() -> void:
	var u = U.new("m_manor_live")
	var s := _boot()
	u.check(s != null, "the valley session boots (slots 0 and 1, 3000 cp each)")
	if s == null:
		quit(u.finish())
		return
	var m := ValleyManor.of(s)
	var rv := ValleyRankVerbs.of(s)
	var fid := rv.home_faction(0)

	# ---- M1 the deeds office ----
	var card := m.card(0)
	var ids: Array = []
	for c: Dictionary in card["choices"]:
		ids.append(String(c["id"]))
	u.check(ids.has("manor_buy_rustic_cottage") and ids.has("manor_buy_hilltop_lord_manor"), "the exchequer offers the holdings", ids)
	var lord := m.acquire(0, "hilltop_lord_manor")
	u.check(not bool(lord["ok"]) and String(lord["reason_text"]).contains("Sworn"), "a lord's manor is refused below Sworn (named)", lord.get("reason_text", ""))

	# ---- M2 bought through the property path ----
	var p0 := s.purse.coin(0)
	var buy := m.acquire(0, "rustic_cottage")
	u.check(bool(buy["ok"]), "a cottage deed is bought", buy.get("reason_text", ""))
	var eid := int(buy.get("estate_id", 0))
	u.check(s.purse.coin(0) == p0 - 240 and s.progression.property_deeds.get_coin(0) == s.purse.coin(0), "the one purse paid 240 cp (deeds mirror agrees)", "%d -> %d" % [p0, s.purse.coin(0)])
	var deeds := s.progression.property_deeds.get_slot_deeds(0)
	var deed := {}
	for d: Dictionary in deeds:
		if int(d["building_id"]) == int(buy["building_id"]):
			deed = d
	u.check(not deed.is_empty() and String(deed["acquisition"]) == "purchased" and int(deed["settlement_id"]) == s.active_settlement_id,
		"the deed stands on the P page, in the valley's Chronicle settlement", deed.get("label", ""))
	u.check(int((m.sim.estates[eid] as Dictionary)["chronicle_settlement_id"]) == s.active_settlement_id, "the estate is tied to the valley's settlement")
	u.check(not bool(m.acquire(0, "town_merchant_house")["ok"]), "one estate per slot per place")

	# ---- M3 staff and a week ----
	var p1 := s.purse.coin(0)
	u.check(bool(m.hire(0, "steward")["ok"]) and bool(m.hire(0, "watchman")["ok"]), "a steward and a watchman are hired")
	u.check(s.purse.coin(0) == p1 - 65 - 55, "their fees come from the purse", "%d -> %d" % [p1, s.purse.coin(0)])
	var p2 := s.purse.coin(0)
	_days(s, 7)
	var last: Dictionary = (m.meta[eid] as Dictionary).get("last", {})
	u.check(not last.is_empty() and int(last["week"]) == 1, "a week of Chronicle days keeps one reckoning", last.get("week", 0))
	var pb := s.price_board(s.active_settlement_id)
	var gi := 0
	for r: Dictionary in pb["goods"]:
		if String(r["theme_id"]) == "grain":
			gi = int(round(float(r["index_ratio"]) * 10000.0))
	u.check(int(last["grain_index_bp"]) == clampi(gi, 2500, 40000), "rent is valued at the Chronicle price board's grain index", "%d bp" % int(last["grain_index_bp"]))
	u.check(int(last["produce_price_cp"]) == s.surfaces.sell_price(&"grain") and int(last["produce_cp"]) == int(last["produce_units"]) * int(last["produce_price_cp"]),
		"produce is sold at the market's grain price", "%d x %d" % [int(last["produce_units"]), int(last["produce_price_cp"])])
	u.check(int(last["wages_cp"]) == 28 + 26 and String(last["wage_from"]) == "paid from your purse" and s.purse.coin(0) <= p2 - 54,
		"wages (54 cp) come from the purse", "%d -> %d" % [p2, s.purse.coin(0)])
	# The rate is the realm's own Chronicle tax (get_realm_policy, lane 3b) when exposed, else the estate's base + war surcharge.
	var est_rid := int((m.sim.estates[eid] as Dictionary).get("chronicle_realm_id", 0))
	var want_bp := -1
	if s.chronicle != null and s.chronicle.has_method(&"get_realm_policy") and est_rid != 0:
		var pol: Variant = s.chronicle.call(&"get_realm_policy", est_rid)
		if pol is Dictionary and (pol as Dictionary).has("tax_rate"):
			want_bp = clampi(int(round(float((pol as Dictionary)["tax_rate"]) * 10000.0)), 0, 5000)
	var rate_ok := int(last["tax_rate_bp"]) == want_bp if want_bp >= 0 else int(last["tax_rate_bp"]) >= 800
	u.check(int(last["tax_cp"]) > 0 and rate_ok, "the realm takes its tax (at the realm's Chronicle rate)", "%d cp at %d bp (realm %d bp)" % [int(last["tax_cp"]), int(last["tax_rate_bp"]), want_bp])
	u.check(_notices(s, 0, "ledger for").size() >= 1, "the steward's balance sheet is in slot 0's notices", String(last["sheet"]).left(160))
	print("SHEET ", last["sheet"])
	var deed2 := s.progression.property_deeds.get_property(int(buy["building_id"]))
	u.check(String(deed2["label"]).contains("treasury") and String(deed2["label"]).contains("raid risk"), "the P page's deed carries the live numbers", deed2["label"])
	var col := m.collect(0)
	u.check(bool(col.get("ok", false)) == (int(last["treasury_cp"]) > 0), "the treasury can be taken into the purse", col)

	# ---- M4 raids ----
	var out := m.raid_outlook(eid)
	u.check(int(out["risk_bp"]) > 0 and int(out["strength"]) > 0, "raid risk and strength come from the Chronicle", out)
	s.game_session.config_overrides["player.manor_raid_rate"] = 4.0
	var out4 := m.raid_outlook(eid)
	u.check(int(out4["risk_bp"]) >= int(out["risk_bp"]) * 3, "player.manor_raid_rate is read live", "%d -> %d bp" % [int(out["risk_bp"]), int(out4["risk_bp"])])
	s.game_session.config_overrides.erase("player.manor_raid_rate")
	var held := m._raid(eid, 60, m.today())
	u.check(bool(held["repelled"]) and String(held["by"]) == "watchman", "the watchman holds the gate", held)
	_set_rank(s, 1, rv.home_faction(1), 300, 150, 3)
	var b1 := m.acquire(1, "hilltop_lord_manor")
	u.check(bool(b1.get("ok", false)), "a Sworn slot 1 may hold a lord's manor", b1.get("reason_text", ""))
	var e1 := int(b1.get("estate_id", 0))
	(m.sim.estates[e1] as Dictionary)["treasury_cp"] = 200
	var lost := m._raid(e1, 120, m.today())
	u.check(not bool(lost["repelled"]) and int(lost["stolen_coin_cp"]) > 0, "an unguarded estate is plundered", lost)
	var lv1 := m.call_levy(1)
	u.check(not bool(lv1["ok"]) and String(lv1["reason_text"]).contains("Warden"), "the levy needs a Warden", lv1.get("reason_text", ""))
	_set_rank(s, 1, rv.home_faction(1), 500, 300, 5)
	var lv2 := m.call_levy(1)
	u.check(bool(lv2["ok"]) and int(lv2["defence"]) == 70, "a Warden calls the levy to garrison the estate", lv2.get("text", ""))
	var levy_held := m._raid(e1, 60, m.today())
	u.check(bool(levy_held["repelled"]) and String(levy_held["by"]) == "levy", "the levy drives off raiders", levy_held)
	var rolled0 := int((m.meta[eid] as Dictionary)["raids_rolled"])
	u.check(rolled0 == 7, "one counter-RNG raid roll per Chronicle day", rolled0)

	# ---- M5 isolation and save/load ----
	var d0 := m.to_dict(0)
	var d1 := m.to_dict(1)
	u.check((d0["estates"] as Dictionary).size() == 1 and (d1["estates"] as Dictionary).size() == 1
		and (d0["estates"] as Dictionary).keys()[0] != (d1["estates"] as Dictionary).keys()[0], "each slot's section holds only its own estate")
	u.check(m.estate_here(1) == e1 and m.estate_here(0) == eid and bool(m.hire(1, "cook").get("ok", false)), "slot 1's household is its own")
	var tmp := OS.get_user_data_dir().path_join("m_manor_live")
	DirAccess.make_dir_recursive_absolute(tmp)
	var path := tmp.path_join("manor.rlmsav")
	var sv := s.save_valley(path)
	u.check(bool(sv.get("ok", false)), "the journey saves", sv.get("error", ""))
	var h_before := m.state_hash()
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	u.check(bool(ld.get("ok", false)), "the journey loads", ld.get("error", ""))
	var m2 := ValleyManor.of(s2)
	u.check(m2.state_hash() == h_before and h_before != "", "the estates come back exactly (state hash)", h_before.left(12))
	u.check(not s2.progression.property_deeds.get_property(int(buy["building_id"])).is_empty(), "the deed is still on the P page after the load")
	_days(s, 7)
	_days(s2, 7)
	var wk_a: Dictionary = (m.meta[eid] as Dictionary)["last"]
	var wk_b: Dictionary = (m2.meta[eid] as Dictionary)["last"]
	u.check(wk_a == wk_b and int(wk_a["week"]) == 2, "the loaded journey keeps the same next week", [wk_a.get("net_cp", 0), wk_b.get("net_cp", 0)])
	print("MEASURE manor day usec last=%d max=%d" % [m.max_day_usec, m.last_day_usec])
	u.check(m.max_day_usec < 50000, "an estate day is cheap (< 50 ms)", m.max_day_usec)
	s2.release()

	# ---- M6 determinism ----
	var t1 := _boot()
	var t2 := _boot()
	_acts(t1)
	_acts(t2)
	var h1 := ValleyManor.of(t1).state_hash()
	u.check(h1 != "" and h1 == ValleyManor.of(t2).state_hash(), "twin sessions keep the same estate hash", h1.left(12))
	t1.release()
	t2.release()
	s.release()
	quit(u.finish())
