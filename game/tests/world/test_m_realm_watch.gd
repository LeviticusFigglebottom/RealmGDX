extends SceneTree
## Lane M (docs/cloud/m/REACH.md §2-3): "the world moves while you play" for politics and war.
##   B1  the binding: events carry actors, realms, a home settlement and the secret flag; realms carry enemies,
##       their army, last succession and a public succession crisis; armies carry goal, home and leader name;
##   N1  realm-aware routing in LivingClock._ingest_events (a scripted Chronicle): a war of the valley's realm declared
##       far away toasts; a peace of it toasts; a battle with no place lands at the army's home; an army raised
##       (importance 0.2) passes for the valley's realm and not for another; a secret plot never surfaces;
##   W1  RealmWatch at journey start on seed 12 (the valley's realm is already at war, its host besieging a town 0.6 km
##       away): the war, the siege and the levy are proclaimed on the board and told on screen with the Chronicle's
##       names and numbers; named residents are away (store and schedule table);
##   W2  day rollovers through the clock's day jobs: no repeat heralds, the snapshot refresh touches the ledger,
##       density and mercenary board in place, and each job stays under 8 ms of main thread;
##   W3  the levy comes home (peace): some whole, some hurt, some not at all, deterministic; grief rumours;
##   W8  the market lives: six worlds, six hosts each and a second one on top: three of the five stall-keepers at least are left at home; the town's levy is as large as the Chronicle says; who stayed is named with the reason on the board and in
##       talk. Planted: with the rule at none (keepers_left 0) some levy leaves fewer, and the same count says so;
##   W9  (cloud W) the levy read while he stands in another town is still the home town's, and he can read it; planted: as that town's own
##   W4  save / load keeps the levy roll and the absences; W5 the knobs are read live; W6 determinism.
##
##   godot --headless --path game --script res://tests/world/test_m_realm_watch.gd

const _LivingClockT := preload("res://world/clock/living_clock.gd")
const SEED := 12
# live_cadence false: the W1-W7 scenario (seed 12's war, siege and levy) is the monthly-politics world, whatever
# LiveCadence.ENABLED_BY_DEFAULT says (REALM_LIVE_CADENCE=1 still turns it on for a measurement run).
const BOOT := {"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "live_cadence": false}
const T_SETTLEMENT := 3
const T_FACTION := 5

var _passed := 0
var _failed := 0
var _digest: PackedStringArray = []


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


func _boot(overrides: Dictionary = {}) -> ValleySession:
	var s := ValleySession.new()
	var opts := BOOT.duplicate(true)
	if not overrides.is_empty():
		opts["config_overrides"] = overrides
	var r := s.boot(opts)
	if not bool(r.get("ok", false)):
		printerr("boot failed: %s" % str(r))
		return null
	return s


## The valley as ValleyClockHooks.mount builds it: clock, journey start at dusk, the watch bound and run once.
func _journey(overrides: Dictionary = {}) -> Dictionary:
	var s := _boot(overrides)
	var clock: Node = _LivingClockT.new(s)
	root.add_child(clock)
	clock.set_process(false)
	clock.call(&"begin_journey", 18.0)
	s.realm_watch.bind_clock(clock)
	var first: Dictionary = s.realm_watch.update(true)
	return {"session": s, "clock": clock, "first": first}


func _end(j: Dictionary) -> void:
	var c: Node = j.get("clock")
	if c != null:
		c.get_parent().remove_child(c)
		c.free()
	var s: ValleySession = j.get("session")
	if s != null:
		s.release()


func _run() -> void:
	print("\n==========================================================================")
	print("LANE M: REALM WATCH -- heralds, levy, refugees, realm-aware news")
	print("==========================================================================")
	if not ClassDB.class_exists(&"Chronicle"):
		_ok("ENV", false, "Chronicle GDExtension class is not registered")
		_finish()
		return
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_test_binding()
	_test_routing()
	var j := _journey()
	var summary := _test_journey_start(j)
	_test_days(j)
	_test_levy_home(j)
	_test_realm_changes(j)
	_test_save_load(j)
	_end(j)
	_test_knobs()
	_test_market_kept()
	_test_read_elsewhere()
	_test_determinism(summary)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("ORPHANS", orphans <= 0, "no orphan nodes left (delta=%d)" % orphans, "o")
	_finish()


# ------------------------------------------------------------------ B1
func _test_binding() -> void:
	print("\n-- B1. The binding exposes actors, realms, enemies and armies (read-only) --")
	var s := _boot()
	var ch: Object = s.chronicle
	var evs: Array = ch.call(&"events_since", 0, 0.0, false)
	var with_keys := 0
	var battles := 0
	var battles_homed := 0
	var wars := 0
	var wars_two := 0
	for e: Dictionary in evs:
		if e.has("actors") and e.has("realms") and e.has("home") and e.has("secret"):
			with_keys += 1
		var k := int(e.kind)
		if k == 6:      # EK_BATTLE
			battles += 1
			if int(e.home) != 0 and ((int(e.home) >> 56) & 0xFF) == T_SETTLEMENT:
				battles_homed += 1
		if k == 4:      # EK_WAR_DECLARED
			wars += 1
			if (e.realms as PackedInt64Array).size() >= 2:
				wars_two += 1
	_ok("B1", with_keys == evs.size() and evs.size() > 0, "every event carries actors/realms/home/secret (%d events)" % evs.size(), "keys")
	_ok("B1", wars > 0 and wars_two == wars, "every WarDeclared names both realms (%d wars)" % wars, "wars=%d" % wars)
	_ok("B1", battles_homed == battles, "every Battle (place 0) has a home settlement (%d/%d)" % [battles_homed, battles], "b=%d" % battles)
	var owner := 0
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st.id) == s.active_settlement_id:
			owner = int(st.owner)
	var rv: Dictionary = {}
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.id) == owner:
			rv = r
	var ok_r := rv.has("enemies") and rv.has("war_since") and rv.has("army") and rv.has("last_succession_tick") and rv.has("crisis_claimant")
	_ok("B1", ok_r and int(rv.wars) == (rv.enemies as PackedInt64Array).size() and int(rv.wars) >= 1,
		"the valley's realm %s: wars=%d enemies=%s army=%d" % [String(rv.get("name", "?")), int(rv.get("wars", 0)),
		str(rv.get("enemies")), int(rv.get("army", 0))], "realm")
	var army: Dictionary = {}
	for p: Dictionary in ch.call(&"get_parties"):
		if int(p.id) == int(rv.get("army", -1)):
			army = p
	_ok("B1", not army.is_empty() and army.has("goal") and army.has("home") and String(army.get("leader_name", "")) != "",
		"the realm's army: %d troops under %s, goal %d" % [int(army.get("troops", 0)), String(army.get("leader_name", "")),
		int(army.get("goal", 0))], "army")
	s.release()


# ------------------------------------------------------------------ N1
## A scripted Chronicle: two realms (R = the valley's, E = the enemy), three settlements.
class FakeChronicle extends RefCounted:
	var tick := 1440 * 400 + 18 * 60
	var events: Array = []
	var setl: Array = []

	func get_tick() -> int:
		return tick

	func event_count() -> int:
		return events.size()

	func events_since(index: int, min_importance: float, _major: bool) -> Array:
		var out: Array = []
		for i in range(maxi(0, index), events.size()):
			if float(events[i].importance) >= min_importance - 1e-9:
				out.append(events[i])
		return out

	func get_settlements() -> Array:
		return setl

	func run_to_tick(t: int) -> void:
		tick = t


func _test_routing() -> void:
	print("\n-- N1. Realm-aware routing of Chronicle news (LivingClock._ingest_events) --")
	var s := ValleySession.new()
	var fake := FakeChronicle.new()
	var R := (T_FACTION << 56) | 1
	var E := (T_FACTION << 56) | 2
	var valley := (T_SETTLEMENT << 56) | 1
	var r_cap := (T_SETTLEMENT << 56) | 2
	var e_cap := (T_SETTLEMENT << 56) | 3
	fake.setl = [{"id": valley, "owner": R}, {"id": r_cap, "owner": R}, {"id": e_cap, "owner": E}]
	s.chronicle = fake
	s.active_settlement_id = valley
	s.notice_feed.register_slot(0)
	s.quest_log.ensure_slot(0)
	var clock: Node = _LivingClockT.new(s)
	root.add_child(clock)
	clock.set_process(false)
	var t := fake.tick
	var mk := func(id: int, kind: int, place: int, imp: float, realms: Array, home: int, secret: bool, text: String) -> Dictionary:
		return {"index": id - 1, "id": id, "tick": t, "kind": kind, "place": place, "importance": imp,
			"realms": PackedInt64Array(realms), "home": home, "secret": secret, "text": text, "actors": []}
	fake.events = [
		mk.call(1, 4, e_cap, 0.9, [R, E], 0, false, "WAR the realm declares war on the enemy"),    # far away
		mk.call(2, 6, 0, 0.42, [R, E], r_cap, false, "BATTLE at the ford"),                        # no place
		mk.call(3, 24, r_cap, 0.2, [R], 0, false, "ARMY raised by the realm"),                     # ours, 0.2
		mk.call(4, 24, e_cap, 0.2, [E], 0, false, "ARMY raised by the enemy"),                     # theirs, 0.2
		mk.call(5, 9, valley, 0.3, [R], 0, true, "PLOT formed in secret"),                         # EF_SECRET
		mk.call(6, 5, r_cap, 0.7, [R, E], 0, false, "PEACE between the realm and the enemy"),       # next_visit -> now
	]
	clock.call(&"_ingest_events")
	var nf := s.notice_feed
	var toasts := nf.get_toasts(0) + nf.get_pending_toasts(0)
	var keys := {}
	for x: Dictionary in toasts:
		keys[String(x.entry_key)] = true
	var journal_ids := {}
	for x2: Dictionary in nf.get_journal(0):
		journal_ids[int(x2.event_id)] = true
	var queued := nf.pending_arrival_count(0, r_cap)
	var rum_ids := {}
	for r: Dictionary in s.quest_log.get_rumors(0):
		rum_ids[String(r.rumor_id)] = true
	_ok("N1", keys.has("event.WarDeclared"), "a war of the valley's realm declared at the enemy's capital toasts in the valley", "war")
	_ok("N1", keys.has("event.Peace"), "its peace (a next_visit entry) is told now for the valley's realm", "peace")
	_ok("N1", queued >= 2, "the battle (place 0) and our army raised land at the realm's capital (%d queued there)" % queued, "q=%d" % queued)
	_ok("N1", nf.pending_arrival_count(0, e_cap) == 0, "the enemy's army raised (0.2, not our realm) stays below the floor", "theirs")
	_ok("N1", not journal_ids.has(5) and not rum_ids.has("chron_5"), "the secret plot reaches neither notices nor rumours", "secret")
	var perf: Dictionary = clock.call(&"perf_report")
	_ok("N1", int(perf.secret_skipped) == 1 and int(perf.realm_routed) >= 3,
		"perf counters: secret_skipped=%d realm_routed=%d" % [int(perf.secret_skipped), int(perf.realm_routed)], "perf")
	clock.get_parent().remove_child(clock)
	clock.free()
	s.release()


# ------------------------------------------------------------------ W9
func _test_read_elsewhere() -> void:
	print("\n-- W9. The levy of the home town, read in another --")
	for planted: bool in [false, true]:
		RealmWatch.planted_levy_anywhere = planted
		var j := _journey()
		var s: ValleySession = j["session"]
		var rw: RealmWatch = s.realm_watch
		var home := AwayTown.home_of(s)
		var away := 0
		for h: Dictionary in s.valley_map.hamlets:
			if int(h["settlement_id"]) != home and away == 0:
				away = int(h["settlement_id"])
		rw.reset()
		s.active_settlement_id = away
		s.slot_locations[0] = away
		rw.update(true)
		var said := ""
		for rec: Dictionary in rw.log:
			if String(rec.kind) == "levy":
				said = String(rec.text)
		var names_home := said.contains(s.settlement_name(home)) and not said.contains(s.settlement_name(away))
		if planted:
			_ok("W9", not names_home, "PLANTED: in the other town the levy is that town's, or there is none: %s" % said, "planted")
		else:
			var nf := s.notice_feed
			var on_screen := (nf.get_toasts(0) + nf.get_pending_toasts(0)).any(func(n: Dictionary) -> bool: return String(n.get("text", "")) == said)
			var kept := nf.pending_arrival_count(0, home) > 0 or nf.get_journal(0).any(func(n2: Dictionary) -> bool: return String(n2.get("text", "")) == said)
			_ok("W9", names_home and kept, "it is the home town's, and he can read it (on the screen there: %s): %s" % [on_screen, said], "levy")
		_end(j)
	RealmWatch.planted_levy_anywhere = false


# ------------------------------------------------------------------ W1
func _test_journey_start(j: Dictionary) -> Dictionary:
	print("\n-- W1. Journey start on seed %d: an ongoing war, a siege within reach and the levy are surfaced --" % SEED)
	var s: ValleySession = j["session"]
	var rw: RealmWatch = s.realm_watch
	var first: Dictionary = j["first"]
	var kinds := {}
	for rec: Dictionary in rw.log:
		kinds[String(rec.kind)] = rec
		print("     herald %-12s %s | %s" % [String(rec.kind), String(rec.title), String(rec.text)])
	var war: Dictionary = kinds.get("war_ongoing", kinds.get("war_new", {}))
	_ok("W1", not war.is_empty() and String(war.text).contains("at war with") and String(war.text).contains("Towns: "),      # cloud W: the reason stands where the heads were counted
		"the war already running is proclaimed: %s" % String(war.get("text", "")), "war")
	var siege: Dictionary = kinds.get("siege", {})
	_ok("W1", not siege.is_empty() and String(siege.text).contains("besieged by") and String(siege.text).contains("walk from"),
		"the siege within reach is proclaimed: %s" % String(siege.get("text", "")), "siege")
	var levy: Dictionary = kinds.get("levy", kinds.get("levy_ongoing", {}))
	var marched: Array = levy.get("marched", [])
	_ok("W1", not levy.is_empty() and marched.size() >= 1 and String(levy.text).contains("levy of")
		and String(levy.text).contains("under arms"), "the levy: %s" % String(levy.get("text", "")), "levy=%d" % marched.size())
	var town := int(levy.get("town_levy", 0))
	var expect := maxi(1, int(roundf(float(_valley_pop(s)) * float(int(levy.get("troops", 0))) / float(maxi(1, int(levy.get("realm_pop", 1)))))))
	_ok("W1", town == expect and String(levy.text).begins_with(str(town)),
		"the town's levy is the army's share of the realm (%d troops of %d souls) times the town's %d people = %d" % [
		int(levy.get("troops", 0)), int(levy.get("realm_pop", 0)), _valley_pop(s), town], "town=%d" % town)
	var store: Object = s.deeds.ensure()
	var away_ok := true
	for k: String in marched:
		var pid: int = store.call(&"person_by_key", StringName(k))
		away_ok = away_ok and pid != 0 and String((store.extra[pid] as Dictionary).get("away", "")) == "levy" and rw.absent_keys.has(k)
	_ok("W1", away_ok and not marched.is_empty(), "the named residents are away in the store and the absence roll: %s" % str(marched), "away")
	var table := ResidentScheduleTable.new(1, false)
	table.absent = rw.absent_keys
	var plan_ok := true
	for p: Dictionary in table.people:
		var plan := table.at_person(p, 12 * 60, false)
		if rw.absent_keys.has(String(p.key)):
			plan_ok = plan_ok and String(plan.activity) == "road_traffic" and String(plan.source) == "absent"
		else:
			plan_ok = plan_ok and String(plan.source) != "absent"
	_ok("W1", plan_ok, "the schedule table sends the levied down the road and no one else", "sched")
	var board: Array = s.quest_board.proclamations
	var realm_procs := 0
	for p2: Dictionary in board:
		if String(p2.get("source", "")) == "realm":
			realm_procs += 1
	_ok("W1", realm_procs >= 3 and String((board[0] as Dictionary).get("quest_id", "")).begins_with("realm:"),
		"%d proclamations on Belorgard's board; the newest: %s" % [realm_procs, String((board[0] as Dictionary).get("title", ""))], "board")
	var toasts := s.notice_feed.get_toasts(0)
	var realm_toasts := 0
	for t: Dictionary in toasts:
		if String(t.entry_key) in ["event.WarDeclared", "event.Siege", "event.Levy", "event.ArmyNear", "event.Refugees"]:
			realm_toasts += 1
	_ok("W1", realm_toasts >= 3, "%d on-screen notices for slot 0 (none held back)" % realm_toasts, "toasts")
	var rumours := 0
	for r: Dictionary in s.quest_log.get_rumors(0):
		if String(r.rumor_id).begins_with("levy_") or String(r.rumor_id).begins_with("realm_"):
			rumours += 1
	_ok("W1", rumours >= marched.size(), "%d rumours in the journal (each levied name, refugees)" % rumours, "rum")
	# The first run builds Belorgard's PersonStore (deeds.ensure) during loading, before the first frame; a run on a
	# built store is what a later day costs.
	var again: Dictionary = rw.update(true)
	print("     journey-start watch: %.2f ms on loading (store build included), %.2f ms on a built store" % [
		float(first.get("usec", 0)) / 1000.0, float(again.get("usec", 0)) / 1000.0])
	_ok("W1", int(again.get("usec", 0)) < 8000 and int(again.get("heralds", 0)) == 0,
		"a second journey-start run repeats nothing and takes %.2f ms" % (float(again.get("usec", 0)) / 1000.0), "us")
	var out := {"texts": [], "marched": marched.duplicate()}
	for rec2: Dictionary in rw.log:
		(out.texts as Array).append(String(rec2.text))
	return out


func _valley_pop(s: ValleySession) -> int:
	for st: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(st.id) == s.active_settlement_id:
			return int(st.population)
	return 0


# ------------------------------------------------------------------ W2
func _test_days(j: Dictionary) -> void:
	print("\n-- W2. Day rollovers through the clock's day jobs --")
	var s: ValleySession = j["session"]
	var clock: Node = j["clock"]
	var rw: RealmWatch = s.realm_watch
	var n0 := rw.log.size()
	clock.call(&"reset_perf")
	for _d in 3:
		clock.call(&"advance_minutes", 1440)
		clock.call(&"flush_jobs")
	var perf: Dictionary = clock.call(&"perf_report")
	var jm: Dictionary = perf.get("job_max_usec", {})
	_ok("W2", jm.has(&"realm_watch") and jm.has(&"realm_refresh"), "both day jobs ran (%s)" % str(jm.keys()), "jobs")
	var repeats := 0
	var seen := {}
	for rec: Dictionary in rw.log:
		if seen.has(String(rec.id)):
			repeats += 1
		seen[String(rec.id)] = true
	_ok("W2", repeats == 0, "no herald repeated over 3 days (%d new: %s)" % [rw.log.size() - n0,
		str(rw.log.slice(n0).map(func(r: Dictionary) -> String: return String(r.kind)))], "rep")
	var ref := rw.refresh_snapshots()
	_ok("W2", int(ref.factions) >= 1 and int(ref.settlements) >= 1, "the faction ledger is refreshed in place (%d realms, %d settlements)" % [
		int(ref.factions), int(ref.settlements)], "ledger")
	_ok("W2", int(ref.density) >= 1, "the M5 density director's famine/siege stress is refreshed (%d settlements)" % int(ref.density), "density")
	var ms := MercenaryCompanySim.new(SEED + 853, 1440)
	ms.sync_from_chronicle(s.chronicle, DataRoot.dir())
	var contracts := ms.contracts.size()
	rw.mercenary_getter = func() -> Object: return ms
	var ref2 := rw.refresh_snapshots()
	_ok("W2", int(ref2.mercenary) >= 1 and ms.contracts.size() == contracts,
		"the mercenary board's wars, owners and sieges are refreshed and its %d contracts kept" % contracts, "merc")
	rw.mercenary_getter = Callable()
	var wj := int(jm.get(&"realm_watch", 0))
	var rj := int(jm.get(&"realm_refresh", 0))
	print("     main thread: realm_watch max %.2f ms, realm_refresh max %.2f ms (mercenary %.2f ms), ingest max %.2f ms" % [
		wj / 1000.0, rj / 1000.0, rw.last_refresh_usec / 1000.0, int(jm.get(&"ingest", 0)) / 1000.0])
	_ok("W2", wj < 8000 and rj < 8000 and rw.last_refresh_usec < 8000, "each job under 8 ms (watch %.2f, refresh %.2f, refresh+merc %.2f)" % [
		wj / 1000.0, rj / 1000.0, rw.last_refresh_usec / 1000.0], "perf")


# ------------------------------------------------------------------ W3
func _test_levy_home(j: Dictionary) -> void:
	print("\n-- W3. Peace: the levy comes home --")
	var s: ValleySession = j["session"]
	var rw: RealmWatch = s.realm_watch
	var open_ids: Array = []
	for aid: int in rw.levies.keys():
		if not bool(rw.levies[aid].closed):
			open_ids.append(aid)
	_ok("W3", open_ids.size() == 1, "one levy in the field (%s)" % str(open_ids), "open")
	if open_ids.is_empty():
		return
	var aid: int = open_ids[0]
	var lv: Dictionary = rw.levies[aid]
	var marched: Array = (lv.marched as Array).duplicate()
	var before := rw.levies.duplicate(true)
	var absent_before := rw.absent_keys.duplicate()
	# The world as peace leaves it: the realm at war with no one and its army gone (as the Chronicle disbands it).
	var w := rw._read_world(s.chronicle)
	var r: Dictionary = (w.realms[int(lv.realm)] as Dictionary).duplicate()
	r["wars"] = 0
	w.realms[int(lv.realm)] = r
	w.armies = []
	var now := int(s.chronicle.call(&"get_tick"))
	var res := rw._watch_levy(w, s.active_settlement_id, int(lv.realm), now)
	var fates: Dictionary = rw.levies[aid].fates
	var home: Dictionary = rw.log[-1]
	print("     %s | %s" % [String(home.title), String(home.text)])
	_ok("W3", String(home.kind) == "levy_return" and fates.size() == marched.size(),
		"every levied resident has a fate: %s" % str(fates), "fates")
	var consistent := true
	for k: String in marched:
		var f := String(fates[k])
		consistent = consistent and ((f == "fell") == (String(rw.absent_keys.get(k, "")) == "fell")) and (f == "fell" or not rw.absent_keys.has(k))
	_ok("W3", consistent and int(res.returned) == marched.size() - (home.fell as Array).size(),
		"the returned are back on their schedules, the fallen stay away (%d back, %d fell)" % [int(res.returned), (home.fell as Array).size()], "back")
	var grief := 0
	for rr: Dictionary in s.quest_log.get_rumors(0):
		if String(rr.rumor_id).begins_with("levy_fell_") or String(rr.rumor_id).begins_with("levy_hurt_"):
			grief += 1
	_ok("W3", grief == (home.fell as Array).size() + (home.hurt as Array).size(), "a rumour for each fallen and hurt (%d)" % grief, "grief")
	# Deterministic: the same roll from the same army and raise tick.
	var fates1 := fates.duplicate()
	rw.levies = before
	rw.absent_keys.clear()
	rw.absent_keys.merge(absent_before)
	rw.proclaimed.erase("levy_return|%d" % aid)
	rw._watch_levy(w, s.active_settlement_id, int(lv.realm), now)
	_ok("W3", str(rw.levies[aid].fates) == str(fates1), "the same fates on a second roll", "det")
	# Force the dead path: with a fell rate of 0.9 and the army destroyed, most do not come back.
	rw.levies = before.duplicate(true)
	rw.absent_keys.clear()
	rw.absent_keys.merge(absent_before)
	rw.proclaimed.erase("levy_return|%d" % aid)
	(rw.levies[aid] as Dictionary)["troops_last"] = 0
	s.game_session.config_overrides["politics.levy_fell_rate"] = 0.9
	rw._watch_levy(w, s.active_settlement_id, int(lv.realm), now)
	var fell := 0
	for k2: String in marched:
		if String(rw.levies[aid].fates[k2]) == "fell":
			fell += 1
	_ok("W3", fell >= 1, "with the knob at 0.9 and the host destroyed, %d of %d fell (the knob is read live)" % [fell, marched.size()], "fell")
	s.game_session.config_overrides.erase("politics.levy_fell_rate")
	# Put the levy back in the field for the save test.
	rw.levies = before
	rw.absent_keys.clear()
	rw.absent_keys.merge(absent_before)
	rw.proclaimed.erase("levy_return|%d" % aid)
	rw._apply_absence()


# ------------------------------------------------------------------ W7
func _test_realm_changes(j: Dictionary) -> void:
	print("\n-- W7. A new ruler, a succession crisis and a peace of the valley's realm are heralded --")
	var s: ValleySession = j["session"]
	var rw: RealmWatch = s.realm_watch
	var snap := rw.to_save_dict()
	var now := int(s.chronicle.call(&"get_tick"))
	var w := rw._read_world(s.chronicle)
	var vrealm := 0
	for st: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(st.id) == s.active_settlement_id:
			vrealm = int(st.owner)
	var r: Dictionary = (w.realms[vrealm] as Dictionary).duplicate()
	var n0 := rw.log.size()
	r["leader"] = int(r.leader) + 7
	r["leader_name"] = "Queen Test of Somewhere"
	w.realms[vrealm] = r
	rw._watch_realm(w, vrealm, now, false)
	r["crisis_claimant"] = 12345
	r["crisis_claimant_name"] = "Lord Rival"
	r["crisis_since"] = now
	rw._watch_realm(w, vrealm, now, false)
	r["enemies"] = PackedInt64Array()
	r["war_since"] = PackedInt64Array()
	r["wars"] = 0
	rw._watch_realm(w, vrealm, now, false)
	var kinds: Array = rw.log.slice(n0).map(func(x: Dictionary) -> String: return String(x.kind))
	for x2: Dictionary in rw.log.slice(n0):
		print("     %s | %s" % [String(x2.title), String(x2.text)])
	_ok("W7", kinds == ["new_ruler", "crisis", "peace"], "heralds in order: %s" % str(kinds), "kinds")
	var keys := {}
	for t: Dictionary in s.notice_feed.get_toasts(0) + s.notice_feed.get_pending_toasts(0):
		keys[String(t.entry_key)] = true
	_ok("W7", keys.has("event.Succession") and keys.has("event.SuccessionCrisis") and keys.has("event.Peace"),
		"each is told on screen to slot 0 (Succession and Peace are next_visit entries, told now for the own realm)", "toasts")
	# W7b: towns that break away are cried, with how many, once, on both sides; after a load not again; planted: a save without the list tells nothing old
	var mine: Array[int] = [vrealm]
	rw._watch_breaks(w, mine, now, true)
	var n1 := rw.log.size()
	var new_id := 72057594037927936 + 999
	w.realms[new_id] = {"id": new_id, "alive": true, "origin": vrealm, "settlements": 14, "name": "the Duchy of Test", "leader_name": "Isolde of Test", "capital": s.active_settlement_id}
	rw._watch_breaks(w, mine, now, false)
	var lost: Array = rw.log.slice(n1)
	rw.from_save_dict(rw.to_save_dict())
	rw._watch_breaks(w, mine, now, false)
	var twice := rw.log.size() - n1
	rw.realms_seen.erase(new_id)
	rw.proclaimed.clear()
	rw._watch_breaks(w, [new_id] as Array[int], now, false)
	var ours: Array = rw.log.slice(n1 + twice)
	rw.proclaimed.clear()
	rw.realms_seen.clear()
	var n2 := rw.log.size()
	rw._watch_breaks(w, mine, now, false)
	for x3: Dictionary in lost + ours:
		print("     %s | %s" % [String(x3.title), String(x3.text)])
	_ok("W7b", lost.size() == 1 and String(lost[0].text).contains("14 of its %d towns" % (int(r["settlements"]) + 14)) and String(lost[0].text).contains("Duchy of Test") and twice == 1
		and ours.size() == 1 and String(ours[0].text).contains("with 13 towns more") and rw.log.size() == n2, "towns that break away are cried once, with how many; and where the town itself has gone", "broke")
	var k8 := {}
	for t8: Dictionary in s.notice_feed.get_toasts(0) + s.notice_feed.get_pending_toasts(0):
		k8[String(t8.entry_key)] = true
	_ok("W7b", k8.has("event.Revolt"), "told on screen as well", "toast")
	rw.from_save_dict(snap)


# ------------------------------------------------------------------ W4
func _test_save_load(j: Dictionary) -> void:
	print("\n-- W4. Save / load keeps the levy roll and the absences --")
	var s: ValleySession = j["session"]
	var rw: RealmWatch = s.realm_watch
	var dir := OS.get_user_data_dir().path_join("test_m_realm_watch")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("realm.rlmsav")
	var sv := s.save_valley(path)
	_ok("W4", bool(sv.get("ok", false)), "saved (%s)" % String(sv.get("error", "ok")), "save")
	var want_absent := rw.absent_keys.duplicate()
	var want_levies := str(rw.levies)
	var want_procl := rw.proclaimed.size()
	var s2 := _boot()
	var ld := s2.load_valley(path)
	_ok("W4", bool(ld.get("ok", false)), "loaded into a fresh session (%s)" % String(ld.get("error", "ok")), "load")
	var rw2: RealmWatch = s2.realm_watch
	rw2.update(true)
	_ok("W4", rw2.absent_keys == want_absent and str(rw2.levies) == want_levies and rw2.proclaimed.size() >= want_procl,
		"the roll (%s), the levies and %d heralds came back" % [str(rw2.absent_keys.keys()), rw2.proclaimed.size()], "roll")
	var store: Object = s2.deeds.ensure()
	var ok_away := not want_absent.is_empty()
	for k: String in want_absent.keys():
		var pid: int = store.call(&"person_by_key", StringName(k))
		ok_away = ok_away and pid != 0 and String((store.extra[pid] as Dictionary).get("away", "")) == String(want_absent[k])
	_ok("W4", ok_away, "Belorgard's store has them away after the load", "store")
	_ok("W4", rw2.log.size() == rw.log.size(), "no herald was repeated after the load (%d)" % rw2.log.size(), "norepeat")
	s2.release()
	DirAccess.remove_absolute(path)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


# ------------------------------------------------------------------ W5
func _test_knobs() -> void:
	print("\n-- W5. The knobs are read live --")
	var j := _journey({"politics.levy_named_max": 1, "politics.watch_reach_km": 0.3})
	var s: ValleySession = j["session"]
	var rw: RealmWatch = s.realm_watch
	var marched := 0
	var siege := false
	for rec: Dictionary in rw.log:
		if String(rec.kind) in ["levy", "levy_ongoing"]:
			marched = (rec.marched as Array).size()
		if String(rec.kind) == "siege":
			siege = true
	_ok("W5", marched == 1, "politics.levy_named_max=1: one named resident (%d)" % marched, "named")
	_ok("W5", not siege, "politics.watch_reach_km=0.3: the siege 0.6 km away is out of reach", "reach")
	_end(j)


# ------------------------------------------------------------------ W8
const MARKET_SEEDS := [3, 7, 11, 12, 21, 42]
const MARKET_HOSTS := 6
const MARKET_KEEPERS := ["maelis_coin", "vela_loom", "dain_copper", "tessa_road", "harl_tenpenny"]   # by key, not by the rule's own list


## The valley's realm calls up host number `n` (of a fortieth of its people); the levy answers it by the watch's own rule.
## Keepers at home after it, and its herald's record.
func _call_host(s: ValleySession, n: int) -> Dictionary:
	var rw: RealmWatch = s.realm_watch
	var w: RealmWatch._World = rw._read_world(s.chronicle)
	var vr := int((w.setl[s.active_settlement_id] as Dictionary).owner)
	var r: Dictionary = (w.realms[vr] as Dictionary).duplicate()
	r["wars"] = 1
	r["army"] = 990000 + n
	w.realms[vr] = r
	var now := int(s.chronicle.call(&"get_tick"))
	for old: int in rw.levies:                                      # the hosts called before it are still in the field
		w.armies.append({"id": old, "troops": int(rw.levies[old].troops_last)})
	w.armies.append({"id": 990000 + n, "troops": maxi(40, int(r.get("population", 4000)) / 40), "created": now})
	var logged := rw.log.size()
	rw._watch_levy(w, s.active_settlement_id, vr, now)
	return {"home": MARKET_KEEPERS.filter(func(k: String) -> bool: return not rw.absent_keys.has(k)).size(),
		"rec": rw.log[-1] if rw.log.size() > logged else {}, "troops": int((w.armies[-1] as Dictionary).troops), "pop": int(r.get("population", 1))}


func _nobody_away(rw: RealmWatch) -> void:
	rw.absent_keys.clear()
	rw.levies.clear()
	rw.proclaimed.clear()


func _test_market_kept() -> void:
	print("\n-- W8. Whoever marches, the market keeps three of its five keepers --")
	var levied := 0
	var worst := 5
	var worst_two := 5
	var worst_planted := 5
	var stayed_told := true
	var stayed := 0
	var count_ok := true
	for sd: int in MARKET_SEEDS:
		var s := ValleySession.new()
		var o := BOOT.duplicate(true)
		o["seed"] = sd
		if not bool(s.boot(o).get("ok", false)):
			_ok("W8", false, "seed %d boots" % sd)
			continue
		s.deeds.ensure()
		var rw: RealmWatch = s.realm_watch
		for n in MARKET_HOSTS:
			_nobody_away(rw)
			rw.keepers_left = 0
			worst_planted = mini(worst_planted, int(_call_host(s, n).home))
			_nobody_away(rw)
			rw.keepers_left = RealmWatch.LEVY_KEEPERS_LEFT
			var a := _call_host(s, n)
			var rec: Dictionary = a.rec
			if rec.is_empty():
				continue
			levied += 1
			worst = mini(worst, int(a.home))
			count_ok = count_ok and int(rec.town_levy) == maxi(1, int(roundf(float(_valley_pop(s)) * float(int(a.troops)) / float(int(a.pop))))) \
				and (rec.marched as Array).size() >= 1
			var said := str(s.quest_log.get_rumors(0))
			for nm: String in rec.stayed:
				stayed += 1
				stayed_told = stayed_told and String(rec.text).contains(nm) and String(rec.text).contains("keeps its market") and said.contains("%s was called to the levy" % nm)
			var b := _call_host(s, n + 100)                                 # a second host while the first is out
			worst_two = mini(worst_two, int(b.home))
			if not (b.rec as Dictionary).is_empty() and (b.rec.marched as Array).is_empty():
				count_ok = count_ok and not String(b.rec.text).contains("others")      # "31 marched: 31 others" says nothing
		if sd == 12:
			print("     seed 12, the last host: %s" % String((rw.log[-1] as Dictionary).text))
		s.release()
	_ok("W8", levied == MARKET_SEEDS.size() * MARKET_HOSTS and worst == 3 and worst_two == 3, "%d levies in %d worlds: %d of five keepers at home at the least, %d with a second host out" % [
		levied, MARKET_SEEDS.size(), worst, worst_two], "keepers=%d,%d" % [worst, worst_two])
	_ok("W8", count_ok, "the town's levy stays the Chronicle's own count, and somebody marches every time")
	_ok("W8", stayed >= 1 and stayed_told, "who was called and stayed is named with the reason, on the board and in talk (%d)" % stayed, "stayed=%d" % stayed)
	_ok("W8", worst_planted < 3, "planted: without the rule a levy leaves %d of five keepers, and the count sees it" % worst_planted, "planted=%d" % worst_planted)


# ------------------------------------------------------------------ W6
func _test_determinism(first: Dictionary) -> void:
	print("\n-- W6. Determinism: the same seed gives the same heralds and the same names --")
	var j := _journey()
	var s: ValleySession = j["session"]
	var texts: Array = []
	for rec: Dictionary in s.realm_watch.log:
		texts.append(String(rec.text))
	_ok("W6", str(texts) == str(first.texts), "%d identical herald texts" % texts.size(), str(texts).sha256_text().substr(0, 12))
	_end(j)


func _finish() -> void:
	var digest := "|".join(_digest).sha256_text()
	print("\n==========================================================================")
	print("REALM WATCH: %d passed, %d failed" % [_passed, _failed])
	print("DIGEST: %s" % digest)
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
