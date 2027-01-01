extends SceneTree
## Lane M part 3: the realm felt through people who arrive (RealmCollectors / RealmArrivalsView), on seed 12 (the
## valley's realm is at war at journey start, its host besieging a town 0.6 km away), two player slots:
##   C1  RealmCollectors is a session subsystem bound to the clock; journey start tells each slot the bridge toll with
##       its reasons (notice + journal) and puts the first collector on the next morning;
##   C2  the toll follows the realm: base, treasury pressure and war from the Chronicle (numbers match), capped; the
##       knobs are read live; crossing pays once a game day; a Sworn slot is waved through, an Initiate pays;
##   C3  the collector arrives on the hour of the visit: a named official of the valley's realm, the realm's own rate
##       (get_realm_policy) + the war surcharge, board proclamation and notices for both slots;
##   C4  per-slot dues: purse + holdings at the rate (exact numbers on the card, "why higher" at war);
##   C5  slot 0 (Outsider) pleads (refused, naming the rank), then pays: the purse falls by the due, a civic deed;
##   C6  slot 1 (Initiate) pleads (25% relief), then refuses: a deed against standing, a rumour heard by slot 0, the
##       debt carried as arrears; at the next visit it comes back with the surcharge; what a refusal costs goes by the sum
##       (five copper never the whole); the visit closes: who saw the roll and gave no answer has it written down, who
##       never met the collector owes nothing (planted: he does, as it was);
##   C7  refugees in person: the siege's refugees are named walkers on the road from the place they fled, rumours name
##       the place, the GDScript market's food is dearer while they stay and back to the board's price when they go;
##   C8  save / load keeps the visit, the dues, the arrears and the refugees; C9 determinism (two boots, same names
##       and numbers);
##   C10 in the real Living Valley: the arrivals are drawn, the collector walks in from the road to the notice board,
##       the interact rule offers him and his card has pay / plead / refuse; the warden stands by the bridge and
##       crossing it charges the toll; the market page's line carries the toll.
##
##   godot --headless --path game --script res://tests/world/test_m_collectors_live.gd

const _LivingClockT := preload("res://world/clock/living_clock.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const SEED := 12
const BOOT := {"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0, 1]}

## Cloud U laws: a toll and a tithe stand only where the realm's laws say so (docs/cloud/u/LAWS.md), and which realm has
## them follows the seed. This suite is about the collectors, so it pins both laws; what they do elsewhere (no law, no
## collector, a free bridge) is C11 here and res://tests/laws/.
const LAWS := ["tolls", "tithes", "alms", "guest_right"]

var _passed := 0
var _failed := 0
var _digest: PackedStringArray = []
var _tmp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, cond: bool, msg: String, token: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])
	_digest.append("%s|%s|%s" % [tag, "1" if cond else "0", token])


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot(BOOT.duplicate(true))
	if not bool(r.get("ok", false)):
		printerr("boot failed: %s" % str(r))
		return null
	return s


func _journey() -> Dictionary:
	var s := _boot()
	if s == null:
		return {}
	RealmLawBook.of(s).pins = {0: LAWS}
	var clock: Node = _LivingClockT.new(s)
	root.add_child(clock)
	clock.set_process(false)
	clock.call(&"begin_journey", 18.0)
	s.realm_watch.bind_clock(clock)
	s.realm_watch.update(true)
	var rc := RealmCollectors.of(s)
	rc.bind_clock(clock)
	var first := rc.update(true)
	return {"session": s, "clock": clock, "rc": rc, "first": first}


func _end(j: Dictionary) -> void:
	var c: Node = j.get("clock")
	if c != null:
		c.get_parent().remove_child(c)
		c.free()
	var s: ValleySession = j.get("session")
	if s != null:
		s.release()


func _set_rank(s: ValleySession, slot: int, standing: int, trust: int, deeds: int) -> Dictionary:
	var fl := s.progression.faction_ledger
	var fid := ValleyRankVerbs.of(s).home_faction(slot)
	var rep: Dictionary = (fl._slots[slot]["factions"] as Dictionary)[fid]
	rep["standing"] = standing
	rep["trust"] = trust
	rep["positive_deeds"] = deeds
	return fl.promote_rank(slot, fid, true, 0)


func _to(j: Dictionary, tick: int) -> void:
	var s: ValleySession = j.session
	var now := int(s.chronicle.call(&"get_tick"))
	if tick > now:
		j.clock.call(&"advance_minutes", tick - now)
		j.clock.call(&"flush_jobs")


func _notices(s: ValleySession, slot: int, key: String) -> Array:
	return (s.notice_feed.get_toasts(slot) + s.notice_feed.get_pending_toasts(slot)).filter(func(t: Dictionary) -> bool: return String(t.entry_key) == key)


func _rumours(s: ValleySession, slot: int, needle: String) -> Array:
	return s.quest_log.get_rumors(slot).filter(func(r: Dictionary) -> bool: return String(r.get("text", "")).contains(needle))


func _run() -> void:
	print("\n==========================================================================")
	print("LANE M: COLLECTORS, TOLLS AND REFUGEES IN PERSON (seed %d)" % SEED)
	print("==========================================================================")
	if not ClassDB.class_exists(&"Chronicle"):
		_ok("ENV", false, "Chronicle GDExtension class is not registered")
		_finish()
		return
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j := _journey()
	if j.is_empty():
		_ok("ENV", false, "the valley session boots")
		_finish()
		return
	var sum := {}
	_c1(j, sum)
	_c2(j, sum)
	_c3(j, sum)
	_c4_c6(j, sum)
	_c7(j, sum)
	_c8(j)
	_c11(j)
	_end(j)
	_c9(sum)
	await _c10()
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("ORPHANS", orphans <= 0, "no orphan nodes left (delta=%d)" % orphans, "o")
	_finish()


# ------------------------------------------------------------------ C1
func _c1(j: Dictionary, sum: Dictionary) -> void:
	print("\n-- C1. Subsystem, clock, the toll told on arrival --")
	var s: ValleySession = j.session
	var rc: RealmCollectors = j.rc
	_ok("C1", s.game_session.get_subsystem("realm_collectors") == rc, "realm_collectors is a GameSession subsystem", "sub")
	var jobs: Array = (j.clock.get(&"_day_job_order") as Array)
	_ok("C1", &"realm_collectors" in jobs and j.clock.is_connected(&"chronicle_advanced", rc._on_advanced), "bound to the clock (day job + every step)", "bound")
	var now := int(s.chronicle.call(&"get_tick"))
	_ok("C1", rc.anchor_day == now / 1440 + 1, "the first collector is due the next morning (day %d)" % rc.anchor_day, "anchor")
	for slot in [0, 1]:
		var t := _notices(s, slot, "event.Toll")
		var jr := _rumours(s, slot, "The toll at")
		_ok("C1", t.size() >= 1 and jr.size() >= 1, "slot %d is told the toll on arrival and it is in the journal: %s" % [slot, String(t[0].text) if not t.is_empty() else "-"], "told%d" % slot)


# ------------------------------------------------------------------ C2
func _c2(j: Dictionary, sum: Dictionary) -> void:
	print("\n-- C2. The toll follows the realm --")
	var s: ValleySession = j.session
	var rc: RealmCollectors = j.rc
	var ch: Object = s.chronicle
	var q := rc.toll_quote(0)
	var owner := 0
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st.id) == s.active_settlement_id:
			owner = int(st.owner)
	var pol: Dictionary = ch.call(&"get_realm_policy", owner)
	var realm: Dictionary = {}
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.id) == owner:
			realm = r
	print("     toll: %d cp · %s (treasury %.1f, pop %d, wars %d)" % [int(q.amount), String(q.why), float(pol.get("treasury", 0.0)), int(realm.get("population", 0)), int(realm.get("wars", 0))])
	_ok("C2", int(q.realm) == owner and owner != 0, "the toll is the valley's realm's (%s)" % String(q.get("realm_name", "")), "realm")
	var tph := float(pol.get("treasury", 0.0)) / float(maxi(1, int(realm.get("population", 1))))
	var pbp := int(round(clampf((2.0 - tph) / 2.0, 0.0, 1.0) * 10000.0))
	var wbp := int(realm.get("wars", 0)) * 5000
	# Cloud U laws: the ruler's greed is a fourth part of the sum (the Chronicle's trait, 80 bp a point, 5000..20000).
	var greedy := 0
	for p: Dictionary in ch.call(&"get_notables", 0):
		if int(p.id) == int(realm.get("leader", 0)):
			greedy = int((p.traits as PackedInt32Array)[3])
	var gbp := clampi(10000 + greedy * 80, 5000, 20000) - 10000
	var want := clampi(int(round(3.0 * float(10000 + pbp + wbp + gbp) / 10000.0)), 0, 30)
	_ok("C2", int(q.pressure_bp) == pbp and int(q.war_bp) == wbp and int(q.law_bp) == gbp and gbp != 0 and int(q.amount) == want,
		"base 3 cp x (1 + treasury %d bp + war %d bp + the ruler's greed %d: %d bp) = %d cp, from the Chronicle's numbers" % [pbp, wbp, greedy, gbp, want], "amount=%d" % want)
	_ok("C2", String(q.law) != "" and String(rc.toll_card(0).body).contains(String(q.law)), "the warden names the law: %s" % String(rc.toll_card(0).body), "law")
	_ok("C2", int(realm.get("wars", 0)) > 0 and String(q.why).contains("war"), "the reason names the war: %s" % String(q.why), "why")
	# S12: asked why, the warden says it with the same figures; and to one he waves through, that too.
	var told := rc.toll_answer(0)
	var says_all := func(t: String) -> bool: return t.contains(String(q.realm_name)) and t.contains(str(int(q.base))) and t.contains(RealmCollectors._share(int(q.war_bp))) \
		and (q.enemies as Array).all(func(e: String) -> bool: return t.contains(e)) and (pbp == 0 or t.contains(RealmCollectors._share(pbp))) and t.contains(str(int(q.amount))) \
			and (int(q.law_bp) == 0 or t.contains(RealmCollectors._share(absi(int(q.law_bp)))) and t.contains(String(q.law)))
	_ok("C2", says_all.call(told) and not told.contains("%") and not says_all.call(String((rc.toll_card(0) as Dictionary)["body"])),
		"asked why, he tells every reason (planted: his card's first line does not): %s" % told, "told_why")
	sum["toll"] = int(q.amount)
	s.game_session.config_overrides["politics.toll_base_cp"] = 10
	var q2 := rc.toll_quote(0)
	s.game_session.config_overrides["politics.toll_max_cp"] = 5
	var q3 := rc.toll_quote(0)
	s.game_session.config_overrides.erase("politics.toll_base_cp")
	s.game_session.config_overrides.erase("politics.toll_max_cp")
	_ok("C2", int(q2.amount) > int(q.amount) and int(q3.amount) == 5, "knobs live: base 10 -> %d cp; capped at 5 -> %d cp" % [int(q2.amount), int(q3.amount)], "knobs")
	var p0 := rc._purse(0)
	var pay := rc.pass_toll(0)
	var again := rc.pass_toll(0)
	_ok("C2", String(pay.get("outcome", "")) == "paid" and rc._purse(0) == p0 - int(q.amount) and not bool(again.get("ok", true)),
		"slot 0 (Outsider) pays %d cp crossing, once a day (purse %d -> %d)" % [int(q.amount), p0, rc._purse(0)], "paid")
	var pr := _set_rank(s, 1, 300, 150, 3)
	var p1 := rc._purse(1)
	var w1 := rc.pass_toll(1)
	_ok("C2", int(pr.get("rank_index", 0)) == 2 and String(w1.get("outcome", "")) == "waived" and rc._purse(1) == p1,
		"slot 1, Sworn, is waved through: %s" % String(w1.get("text", "")), "waived")
	_ok("C2", rc.toll_answer(1).contains(String(rc.toll_quote(1).waive)), "and told that none of it is for them: %s" % rc.toll_answer(1), "told_waived")
	# Back to Initiate for the plea below.
	var fl := s.progression.faction_ledger
	var fid := ValleyRankVerbs.of(s).home_faction(1)
	var rep: Dictionary = (fl._slots[1]["factions"] as Dictionary)[fid]
	rep["rank_index"] = 1
	rep["rank_id"] = String((FactionLedger.RANK_LADDER[1] as Dictionary)["id"])
	rep["standing"] = 120
	_ok("C2", int(rc._rank_of(1, owner).get("rank_index", -1)) == 1 and not bool(rc.toll_quote(1).waived), "slot 1 at Initiate pays again (not waived)", "init")


# ------------------------------------------------------------------ C3
func _c3(j: Dictionary, sum: Dictionary) -> void:
	print("\n-- C3. The collector arrives --")
	var s: ValleySession = j.session
	var rc: RealmCollectors = j.rc
	var ch: Object = s.chronicle
	var arrive := rc.anchor_day * 1440 + 540
	_to(j, arrive - 60)
	_ok("C3", not rc.collector_here() and int(rc.visit.get("day", -1)) == rc.anchor_day, "the visit is scheduled for day %d, not yet here at 08:00" % rc.anchor_day, "sched")
	_to(j, arrive)
	var v := rc.visit
	_ok("C3", rc.collector_here() and String(v.get("collector", "")) != "", "on the hour he is here: %s (%s), from the %s" % [String(v.get("collector", "")), String(v.get("collector_role", "")), String(v.get("road", ""))], "here")
	if not rc.collector_here():
		return
	var liege := 0
	for n: Dictionary in ch.call(&"get_notables", 512):
		if int(n.id) == int(v.collector_id):
			liege = int(n.liege)
	_ok("C3", int(v.collector_id) == 0 or liege == int(v.realm), "a notable of the valley's realm (liege == realm), or its reeve", "liege")
	var pol: Dictionary = ch.call(&"get_realm_policy", int(v.realm))
	var base_bp := int(round(float(pol.get("tax_rate", 0.0)) * 10000.0))
	_ok("C3", int(v.base_bp) == base_bp and int(v.war_bp) == int(v.wars) * 150 and int(v.rate_bp) == base_bp + int(v.law_bp) + int(v.wars) * 150 and int(v.wars) > 0
		and absi(int(v.law_bp)) <= base_bp * 8 / 10,
		"rate %d bp = the realm's own %d bp + the ruler's piety %d bp + %d war(s) x 150 bp" % [int(v.rate_bp), base_bp, int(v.law_bp), int(v.wars)], "rate=%d" % int(v.rate_bp))
	var procs: Array = s.quest_board.proclamations.filter(func(p: Dictionary) -> bool: return String(p.get("kind", "")) == "collector")
	_ok("C3", procs.size() == 1 and _notices(s, 0, "event.TaxCollector").size() >= 1 and _notices(s, 1, "event.TaxCollector").size() >= 1,
		"on the board and told to both slots: %s" % (String(procs[0].text) if not procs.is_empty() else "-"), "told")
	sum["collector"] = String(v.collector)
	sum["rate"] = int(v.rate_bp)


# ------------------------------------------------------------------ C4-C6
func _c4_c6(j: Dictionary, sum: Dictionary) -> void:
	print("\n-- C4. Dues, per slot --")
	var s: ValleySession = j.session
	var rc: RealmCollectors = j.rc
	if not rc.collector_here():
		_ok("C4", false, "the collector is here")
		return
	var d0 := rc.assess(0)
	var want := (int(d0.base) * int(d0.rate_bp) + 9999) / 10000
	_ok("C4", int(d0.base) == int(d0.purse) + int(d0.holdings) and int(d0.tax) == want and int(d0.amount) == want and want > 0,
		"slot 0: purse %d + holdings %d = %d at %d bp -> %d cp" % [int(d0.purse), int(d0.holdings), int(d0.base), int(d0.rate_bp), want], "due0=%d" % want)
	var card := rc.tithe_card(0)
	var keys := {}
	for f: Dictionary in card.facts:
		keys[String(f.k)] = String(f.v)
	var ids: Array = (card.choices as Array).map(func(c: Dictionary) -> String: return String(c.id))
	_ok("C4", keys.has("Rate") and keys.has("Assessed on") and keys.has("Why higher") and String(keys.get("Owed now", "")) == "%d cp" % want
		and ids == ["pay", "plead", "refuse", "leave"], "the card shows rate (%s), base, why higher (%s) and pay/plead/refuse" % [keys.get("Rate", ""), keys.get("Why higher", "")], "card")
	print("     %s" % String(card.body))
	print("\n-- C5. Slot 0: plead (Outsider), pay --")
	var pl := rc.tithe_act(0, "plead")
	_ok("C5", String(pl.get("outcome", "")) == "plead_refused" and String(pl.get("text", "")).contains("Initiate"), "an Outsider's plea is refused, naming the rank: %s" % String(pl.get("text", "")), "plead0")
	var p0 := rc._purse(0)
	var fl := s.progression.faction_ledger
	var fid := ValleyRankVerbs.of(s).home_faction(0)
	var st0 := int(fl.get_faction_rep(0, fid).get("standing", 0))
	var pay := rc.tithe_act(0, "pay")
	_ok("C5", String(pay.get("outcome", "")) == "paid" and rc._purse(0) == p0 - want and int(fl.get_faction_rep(0, fid).get("standing", 0)) >= st0,
		"slot 0 pays %d cp (purse %d -> %d), a civic deed (standing %d -> %d)" % [want, p0, rc._purse(0), st0, int(fl.get_faction_rep(0, fid).get("standing", 0))], "pay0")
	var cr0: Dictionary = pay.get("chronicle", {})
	_ok("C5T", bool(cr0.get("ok", false)) and absf(float(cr0.get("treasury_delta", 0.0)) - float(want) / 10.0) < 0.001
		and String(pay.get("text", "")).contains("treasury of") and String(rc.tithe_card(0).get("body", "")).contains("treasury of"),
		"OP_P_TAX: slot 0's %d cp reach the realm's treasury as %.1f coin (%.1f -> %.1f); card and notice say so: %s" % [want,
		float(cr0.get("treasury_delta", 0.0)), float(cr0.get("treasury_before", 0.0)), float(cr0.get("treasury_after", 0.0)),
		String(pay.get("text", ""))], "treasury")
	sum["treasury_delta"] = float(cr0.get("treasury_delta", 0.0))
	_ok("C5", not bool(rc.tithe_act(0, "refuse").get("ok", true)), "a paid slot cannot then refuse", "paid_done")
	print("\n-- C6. Slot 1: plead (Initiate), refuse; arrears; absence --")
	var d1 := rc.assess(1)
	var a1 := int(d1.amount)
	var pl1 := rc.tithe_act(1, "plead")
	var relief := (a1 * 2500 + 9999) / 10000
	_ok("C6", String(pl1.get("outcome", "")) == "relief" and int(pl1.get("relief", -1)) == relief and int(rc.assess(1).amount) == a1 - relief,
		"an Initiate wins 25%% relief: %d -> %d cp (%s)" % [a1, a1 - relief, String(pl1.get("text", ""))], "relief")
	var st1 := int(fl.get_faction_rep(1, fid).get("standing", 0))
	var rf := rc.tithe_act(1, "refuse")
	var heard := _rumours(s, 0, "empty-handed")
	_ok("C6", String(rf.get("outcome", "")) == "refused" and int(fl.get_faction_rep(1, fid).get("standing", 0)) < st1 and int(rc.slot_state(1).arrears) == a1 - relief,
		"slot 1 refuses: standing %d -> %d (%s), %d cp in arrears" % [st1, int(fl.get_faction_rep(1, fid).get("standing", 0)), String(rf.get("deed_kind", "")), int(rc.slot_state(1).get("arrears", 0))], "refuse")
	_ok("C6", heard.size() == 1 and _notices(s, 0, "event.TaxCollector").size() >= 2, "slot 0 hears it in the square: %s" % (String(heard[0].text) if not heard.is_empty() else "-"), "heard")
	var cr1: Dictionary = rf.get("chronicle", {})
	var du := float(cr1.get("unrest_after", 0.0)) - float(cr1.get("unrest_before", 0.0))
	var dr := int(cr1.get("regard_before", 0)) - int(cr1.get("regard_after", 0))
	var share := int(rf.get("share_bp", 0))
	var few := rc.refusal_share(0, 5)
	RealmCollectors.planted_whole = true
	var whole := rc.refusal_share(0, 5)
	RealmCollectors.planted_whole = false
	_ok("C6", share == clampi((a1 - relief) * 10000 / 50, 100, 10000) and few * 80 / 10000 <= 8 and rc.refusal_share(0, 500) == 10000 and whole == 10000,
		"the price goes by the sum: %d copper %d of 10000, five copper %d (planted: the whole)" % [a1 - relief, share, few], "share")
	_ok("C6T", bool(cr1.get("ok", false)) and (absf(du - 0.05 * share / 10000.0) < 0.0002 or float(cr1.get("unrest_after", 0.0)) >= 1.0) and dr == 80 * share / 10000
		and int(cr1.get("officers_before", 0)) >= int(cr1.get("officers_after", 0)) and is_equal_approx(float(cr1.get("treasury_delta", 1.0)), 0.0)
		and String(rf.get("text", "")).contains("worse of you") and String(rc.tithe_card(1).get("body", "")).contains("worse of you")
		and _notices(s, 1, "event.TaxCollector").any(func(n: Dictionary) -> bool: return String(n.get("text", "")).contains("worse of you")),
		"OP_P_TAX: slot 1's refusal raises unrest in the town %.0f%% -> %.0f%% and costs %d regard with the ruler (%+d -> %+d), officers' mean %+d -> %+d: %s" % [
		float(cr1.get("unrest_before", 0.0)) * 100.0, float(cr1.get("unrest_after", 0.0)) * 100.0, dr, int(cr1.get("regard_before", 0)),
		int(cr1.get("regard_after", 0)), int(cr1.get("officers_before", 0)), int(cr1.get("officers_after", 0)), String(rf.get("text", ""))], "refuse_chronicle")
	_to(j, rc.anchor_day * 1440 + 1020)
	_ok("C6", not rc.collector_here() and bool(rc.visit.get("closed", false)), "he leaves the valley at 17:00", "left")
	var every := RealmKnobs.i(s, RealmKnobs.TITHE_EVERY_DAYS)
	_to(j, (rc.anchor_day + every) * 1440 + 540)
	_ok("C6", rc.collector_here() and int(rc.visit.get("day", -1)) == rc.anchor_day + every, "the next visit comes %d days on" % every, "next")
	var d1b := rc.assess(1)
	var arrears := a1 - relief
	_ok("C6", int(d1b.get("arrears", -1)) == arrears and int(d1b.get("arrears_with", -1)) == arrears + arrears * 2500 / 10000 and int(d1b.get("amount", -1)) == int(d1b.get("tax", 0)) + int(d1b.get("arrears_with", 0)),
		"slot 1's arrears come back with the surcharge: %d + %d = %d cp owed" % [int(d1b.get("tax", 0)), int(d1b.get("arrears_with", 0)), int(d1b.get("amount", 0))], "arrears")
	var a0 := int(rc.assess(0).get("amount", 0))
	var seen := rc.tithe_card(1)
	var hints := str(seen.choices)
	_ok("C6", hints.contains("Walk off") and hints.contains("take it as a refusal") and hints.contains("worse of you"), "the card says what walking off is, and what it costs: %s" % hints.left(400), "walk_off")
	_to(j, (rc.anchor_day + every) * 1440 + 1020)
	_ok("C6", int(rc.slot_state(0).get("arrears", -1)) == 0 and a0 > 0 and _rumours(s, 0, "without your answer").is_empty(),
		"slot 0 never met him: of %d cp nothing is written down" % a0, "absent")
	_ok("C6", int(rc.slot_state(1).get("arrears", 0)) == int(d1b.get("amount", -1)) and _rumours(s, 1, "without your answer").size() == 1,
		"slot 1 saw the roll and gave no answer: %d cp written as arrears when he left" % int(rc.slot_state(1).get("arrears", 0)), "silent")
	var kept := [rc.slots.duplicate(true), rc.visit.duplicate(true)]
	rc.slots[0]["due"]["outcome"] = ""
	rc.slots.erase(1)
	RealmCollectors.planted_absent_owes = true
	rc._close_visit(int(s.chronicle.call(&"get_tick")))
	RealmCollectors.planted_absent_owes = false
	_ok("C6", int(rc.slot_state(0).get("arrears", 0)) == a0, "planted: with the old rule he owes %d cp for having been away" % a0, "absent_p")
	rc.slots = kept[0]
	rc.visit = kept[1]
	sum["due0"] = want


# ------------------------------------------------------------------ C7
func _c7(j: Dictionary, sum: Dictionary) -> void:
	print("\n-- C7. Refugees in person --")
	var s: ValleySession = j.session
	var rc: RealmCollectors = j.rc
	var rw: RealmWatch = s.realm_watch
	var raised := rw.log.filter(func(r: Dictionary) -> bool: return String(r.kind) == "refugees")
	var walked := rc.log.filter(func(r: Dictionary) -> bool: return String(r.kind) == "refugees_walk")
	_ok("C7", not raised.is_empty() and walked.size() == raised.size(), "every refugee herald of RealmWatch (%d) put named walkers on the road (%d)" % [raised.size(), walked.size()], "raised")
	if walked.is_empty():
		return
	var first: Dictionary = walked[0]
	var names: Array = first.get("names", [])
	sum["refugees"] = names.duplicate()
	_ok("C7", names.size() >= 1 and names.size() <= 3 and String(names[0]).contains(" "), "named: %s" % ", ".join(PackedStringArray(names)), "names")
	var told := _rumours(s, 0, String(names[0]))
	_ok("C7", told.size() >= 1 and String(told[0].text).contains("fled"), "a rumour names them and where they fled: %s" % (String(told[0].text) if not told.is_empty() else "-"), "rumour")
	# Bring a fresh group in now (the journey-start ones may have left by now) to check the walkers and the market.
	var now0 := int(s.chronicle.call(&"get_tick"))
	var from := int(first.get("from", 0))
	var g := rc.refugees_arrive("ref|test|%d" % now0, "refugees_besieged", from, {"place": s.settlement_name(from)}, now0)
	var ws := rc.walkers().filter(func(w: Dictionary) -> bool: return String(w.role) == "refugee" and String(w.phase) == "stay")
	_ok("C7", not g.is_empty() and ws.size() >= (g.names as Array).size(), "they are walkers for the valley, on the %s (%d standing)" % [String(g.get("road", "")), ws.size()], "walkers")
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	# Cloud W, one price: the sync settles the refugees' mouths with it, so what the town asked without them is asked of the market.
	var base := s.surfaces.price_bp(&"grain", &"refugees")
	rc.apply_market()
	var bumped := int(s.surfaces.market.price_mult_bp[&"grain"])
	rc.apply_market()
	var twice := int(s.surfaces.market.price_mult_bp[&"grain"])
	var bp := rc._food_bp()
	_ok("C7", bp > 0 and bumped == clampi(base * (10000 + bp) / 10000, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP) and twice == bumped,
		"grain on the valley market %d -> %d bp while they stay (+%d bp, not applied twice)" % [base, bumped, bp], "bump")
	var line := rc.market_line(0)
	_ok("C7", line.to_lower().contains("toll") and line.to_lower().contains("refugees from"), "the market line: %s" % line, "line")
	var last := 0
	for g2: Dictionary in rc.refugees:
		last = maxi(last, int(g2.leave_tick))
	_to(j, last + 60)
	var after := int(s.surfaces.market.price_mult_bp[&"grain"])
	var tid := String(g.hid)
	var mine := rc.walkers().filter(func(w: Dictionary) -> bool: return String(w.id).begins_with("refugee:%s:" % tid) and String(w.phase) == "stay")
	var active := rc.refugees.filter(func(g3: Dictionary) -> bool: return not bool(g3.get("left", false))).size()
	_ok("C7", mine.is_empty() and rc._food_bp() == active * 400 and (active > 0 or s.surfaces.price_bp(&"grain", &"refugees") == after),
		"they move on after their stay; the bump follows who is left (%d group(s), grain %d bp)" % [active, after], "gone")


# ------------------------------------------------------------------ C8
func _c8(j: Dictionary) -> void:
	print("\n-- C8. Save / load --")
	var s: ValleySession = j.session
	var rc: RealmCollectors = j.rc
	rc.summon_collector(300)
	rc.assess(0)
	var now0 := int(s.chronicle.call(&"get_tick"))
	rc.refugees_arrive("ref|save|%d" % now0, "refugees_famine", s.active_settlement_id, {"place": "Testford"}, now0)
	var tmp := OS.get_user_data_dir().path_join("m_collectors_live")
	DirAccess.make_dir_recursive_absolute(tmp)
	_tmp_dirs.append(tmp)
	var path := tmp.path_join("collect.rlmsav")
	# As in a Continue after the Chronicle was moved outside the clock (a deed's days): the visit's evening has passed
	# and nobody settled it; the toll's next notice is due. A load must tell and settle none of it.
	s.chronicle.call(&"advance_days", 1)
	var ql_before := RealmRng.canonical_json(s.quest_log.to_save_dict())
	var nf_before := s.notice_feed.get_toasts(0).size() + s.notice_feed.get_pending_toasts(0).size()
	var sv: Dictionary = s.save_valley(path)
	_ok("C8", bool(sv.get("ok", false)), "the journey saves %s" % str(sv.get("error", "")), "save")
	var s2 := ValleySession.new()
	var ld: Dictionary = s2.load_valley(path)
	var rc2 := RealmCollectors.of(s2)
	_ok("C8", bool(ld.get("ok", false)) and rc2 != null and rc2.visit == rc.visit and rc2.anchor_day == rc.anchor_day,
		"the visit and the schedule survive (%s)" % (String(rc2.visit.get("collector", "")) if rc2 != null else "-"), "visit")
	_ok("C8", rc2 != null and rc2.slot_state(0) == rc.slot_state(0) and rc2.slot_state(1) == rc.slot_state(1) and rc2.refugees == rc.refugees and not rc2.refugees.is_empty(),
		"per-slot dues, arrears and the refugees survive", "slots")
	if rc2 != null:
		var ql_load := RealmRng.canonical_json(s2.quest_log.to_save_dict())
		var res := rc2.resume()       # what ValleyClockHooks.mount does for a loaded journey
		var ql_after := RealmRng.canonical_json(s2.quest_log.to_save_dict())
		var nf_after := s2.notice_feed.get_toasts(0).size() + s2.notice_feed.get_pending_toasts(0).size()
		_ok("C8", bool(res.get("resumed", false)) and ql_load == ql_before and ql_after == ql_before and nf_after <= nf_before,
			"Continue tells and writes nothing: the quest log is byte-exact after resume (%d bytes), no new notices" % ql_after.length(), "resume_ql")
		_ok("C8", rc2.visit == rc.visit and not bool(rc2.visit.get("closed", false)) and rc2.slot_state(0) == rc.slot_state(0) and rc2.toll_last == rc.toll_last,
			"nothing is settled by the load: the visit stays open, the dues and the told toll as saved", "resume_state")
	s2.release()


# ------------------------------------------------------------------ C11
## Cloud U laws: the two laws are struck out: the bridge is free and unkept, nobody comes for a tithe, and it is said.
func _c11(j: Dictionary) -> void:
	print("\n-- C11. Without the laws --")
	var s: ValleySession = j.session
	var rc: RealmCollectors = j.rc
	var told0 := _notices(s, 0, "event.Toll").size()
	RealmLawBook.of(s).pins = {0: ["alms", "guest_right", "water_rights", "curfew"]}
	var day0 := int(rc.visit.get("day", -1))
	_to(j, (int(s.chronicle.call(&"get_tick")) / 1440 + 9) * 1440)
	var p0 := rc._purse(0)
	var free := rc.pass_toll(0)
	_ok("C11", int(rc.toll_quote(0).amount) == 0 and not bool(free.get("ok", true)) and rc._purse(0) == p0, "no toll law: the crossing costs nothing", "free")
	_ok("C11", rc.walkers().filter(func(w: Dictionary) -> bool: return String(w.role) == "toll_keeper").is_empty() and not rc.market_line(0).to_lower().contains("toll"),
		"no warden stands by the bridge, and the market's line names no toll", "keeper")
	_ok("C11", int(rc.visit.get("day", -1)) == day0 and not rc.collector_here(), "nine days on, no collector has come", "none")
	_ok("C11", _notices(s, 0, "event.Toll").size() > told0 and not RealmLawBook.of(s).proclaimed.is_empty(),
		"the change was cried: %s" % (String(RealmLawBook.of(s).proclaimed[0].text) if not RealmLawBook.of(s).proclaimed.is_empty() else "-"), "cried")


# ------------------------------------------------------------------ C9
func _c9(sum: Dictionary) -> void:
	print("\n-- C9. Determinism --")
	var j2 := _journey()
	var rc: RealmCollectors = j2.rc
	var walked := rc.log.filter(func(r: Dictionary) -> bool: return String(r.kind) == "refugees_walk")
	var names: Array = (walked[0] as Dictionary).get("names", []) if not walked.is_empty() else []
	var toll := int(rc.toll_quote(0).amount)
	_to(j2, rc.anchor_day * 1440 + 540)
	var same: bool = String(rc.visit.get("collector", "")) == String(sum.get("collector", "?")) and int(rc.visit.get("rate_bp", -1)) == int(sum.get("rate", -2)) \
		and toll == int(sum.get("toll", -3)) and names == sum.get("refugees", [])
	_ok("C9", same, "a second boot of seed %d: same collector, rate, toll and refugees (%s; %s)" % [SEED, String(rc.visit.get("collector", "")), ", ".join(PackedStringArray(names))], "det")
	_end(j2)


# ------------------------------------------------------------------ C10
func _tmp(tag: String) -> String:
	var d := OS.get_user_data_dir().path_join("test_m_collectors_live_" + tag)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


func _c10() -> void:
	print("\n-- C10. In the Living Valley --")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: Node = ps.instantiate()
	sc.call(&"apply_session_config", {"seed": SEED, "jump_in_year": 2, "enable_autosave": false,
		"saves_root": _tmp("saves"), "prefs_dir": _tmp("prefs")})
	root.add_child(sc)
	for _i in 3:
		await process_frame
	var session: ValleySession = sc.get("session")
	var view := sc.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
	var rc := RealmCollectors.of(session) if session != null else null
	_ok("C10", view != null and rc != null and rc.anchor_day >= 0, "the valley mounted RealmArrivalsView and the collectors ran at journey start", "mounted")
	if view == null or rc == null:
		await _teardown(sc)
		return
	RealmLawBook.of(session).pins = {0: LAWS}
	# Headless runs the AI stack without bodies; the photographer's build draws them. Draw them here too.
	sc.call(&"_mount_ai_stack", true)
	for _i in 60:
		await process_frame
	var roster := view.roster()
	var wait := 0
	while wait < 1500 and not roster.filter(func(r: Dictionary) -> bool: return String(r.role) == "toll_keeper" and not bool(r.drawn)).is_empty():
		await process_frame
		wait += 1
		roster = view.roster()
	var keeper := roster.filter(func(r: Dictionary) -> bool: return String(r.role) == "toll_keeper")
	var refs := roster.filter(func(r: Dictionary) -> bool: return String(r.role) == "refugee")
	var bc3 := Vector3(ValleyLandscapeBuilder.BRIDGE_CENTER.x, 0.0, ValleyLandscapeBuilder.BRIDGE_CENTER.y)
	_ok("C10", keeper.size() == 1 and Vector2((keeper[0].pos as Vector3).x, (keeper[0].pos as Vector3).z).distance_to(ValleyLandscapeBuilder.BRIDGE_CENTER) < 30.0,
		"the bridge-warden %s stands by the bridge at %s" % [String(keeper[0].name) if not keeper.is_empty() else "-", str(keeper[0].pos) if not keeper.is_empty() else "-"], "keeper")
	_ok("C10", refs.size() >= 1, "%d refugee(s) in the valley (%s)" % [refs.size(), ", ".join(PackedStringArray(refs.map(func(r: Dictionary) -> String: return "%s at %s" % [String(r.name), str(r.pos)])))], "refs")
	var drawn := roster.filter(func(r: Dictionary) -> bool: return bool(r.drawn))
	_ok("C10", drawn.size() >= 1 and not keeper.is_empty() and bool(keeper[0].drawn), "the warden is drawn (a crowd figure) after %d frames; %d of %d arrivals drawn (the far ones wait until within %d m)" % [wait, drawn.size(), roster.size(), int(RealmArrivalsView.DRAW_M)], "drawn_all")
	var v := rc.summon_collector(480)
	view._asked_visit = int(v.get("day", -1))       # G075's crossing of the square has its own suite (tests/laws/test_stop_and_ask.gd)
	view._refresh_t = 0.0
	view.tick(0.0)
	var cid := "collector:%d" % int(v.get("day", -1))
	var w0: RealmArrivalsView.Walker = view.walkers.get(cid, null)
	var stand := RealmCollectors.COLLECTOR_STAND
	var d0 := Vector2(w0.pos.x, w0.pos.z).distance_to(stand) if w0 != null else -1.0
	_ok("C10", w0 != null and d0 > 60.0, "summoned, %s appears on the %s, %.0f m out at %s" % [String(v.get("collector", "")), String(v.get("road", "")), d0, str(w0.pos) if w0 != null else "-"], "spawn")
	if w0 == null:
		await _teardown(sc)
		return
	for _i in 30:
		view.tick(0.5)
	var d1 := Vector2(w0.pos.x, w0.pos.z).distance_to(stand)
	_ok("C10", d1 < d0 - 15.0, "he walks in: %.0f m -> %.0f m from the notice board after 15 s" % [d0, d1], "walk")
	var guard := 0
	while not w0.at_stand and guard < 1200:
		view.tick(0.5)
		guard += 1
	var at := Vector2(w0.pos.x, w0.pos.z)
	_ok("C10", w0.at_stand and at.distance_to(stand) < 1.0, "he reaches the notice board (%.0f s of walking)" % (15.0 + guard * 0.5), "arrived")
	var wait2 := 0
	while wait2 < 1500 and (w0.rig == null or not w0.rig.visible):
		await process_frame
		wait2 += 1
	_ok("C10", w0.rig != null and w0.rig.visible, "he is drawn (a crowd figure, %s)" % (w0.rig.name if w0.rig != null else "-"), "drawn")
	var cands := view.interact_candidates(Vector3(at.x, 0.0, at.y + 1.5))
	var spec := view.card_spec(cid)
	var ids: Array = (spec.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c.id))
	_ok("C10", cands.size() >= 1 and String(cands[0].kind) == "realm_arrival" and ids == ["pay", "plead", "refuse", "leave"],
		"the interact rule offers him (%s) and his card asks pay / plead / refuse" % (RealmArrivalsView.prompt_for(cands[0]) if not cands.is_empty() else "-"), "card")
	var pa: Variant = sc.get("player_actor")
	var slot := int(sc.get("local_slot"))
	var p0 := rc._purse(slot)
	if pa is Node3D:
		(pa as Node3D).global_position = bc3 + Vector3(0.0, 3.0, 0.0)
		view._toll_inside = false
		view.ask = {}
		(sc.get("hud_orchestrator") as Object).call(&"close_interaction_card")
		await process_frame
		view.tick(0.016)
		# G075: the warden no longer takes it by a toast; he stops the player and waits for yes or no.
		_ok("C10", String(view.ask.get("role", "")) == "toll_keeper" and rc._purse(slot) == p0 and int(rc.slot_state(slot).get("toll_day", -1)) < 0,
			"on the bridge he is stopped and asked; nothing is taken before he answers", "asked")
		view._on_card_choice("pay")
	var st := rc.slot_state(slot)
	var paid := p0 - rc._purse(slot)
	_ok("C10", int(st.get("toll_day", -1)) >= 0 and (paid == int(rc.toll_quote(slot).amount) or bool(rc.toll_quote(slot).waived)),
		"his yes pays the toll (%d cp)" % paid, "toll")
	var eco := ValleyEconomyBinding.of(sc)
	var ms: Dictionary = eco.market_state() if eco != null else {}
	_ok("C10", String(ms.get("quote", "")).contains("toll"), "the market page's line: %s" % String(ms.get("quote", "")), "market")
	print("  [PERF] collectors day job %.2f ms max" % (rc.max_usec / 1000.0))
	await _teardown(sc)


func _teardown(sc: Node) -> void:
	if sc != null and is_instance_valid(sc):
		if sc.has_method(&"prepare_for_teardown"):
			sc.call(&"prepare_for_teardown")
		sc.queue_free()
	for _i in 6:
		await process_frame


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		_rm(path.path_join(d))
	DirAccess.remove_absolute(path)


func _finish() -> void:
	for d: String in _tmp_dirs:
		_rm(d)
	print("\n==========================================================================")
	print("COLLECTORS IN PERSON: %d passed, %d failed" % [_passed, _failed])
	print("DIGEST: %s" % "|".join(_digest).sha256_text())
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
