extends SceneTree
## Gates for "reasons to go" (docs/slice/b1/SETTLEMENTS.md step 5, section 14): with the region on, the work that
## exists today points at real places in the outlying settlements and its results are heard there; the plan's dungeon
## entrances lead into the dungeon and back out by the same mouth.
##   P  (seeds 1 and 2, a live ValleySession, the region design the world would build, a ValleyWorld holding it)
##      quest board pins, the pinned quest's waypoint, deeds, caravans and contracts at ValleyWorld.place_of; results:
##      proclamations, deed and contract rumours as the settlement's news, Chronicle prices there; talk says the news.
##   O  region off: the same calls pin as before (the roster's encoding) and nothing is bound.
##   E  (seeds 1 and 2, a stand-in valley) the entrance hook: in at a mouth, out at that mouth, the portal unchanged.
##   L  (seed 1, the whole Living Valley, region on) the interact key at an entrance's mouth enters the barrow; the way
##      out sets the player down at that mouth; Belorgard's portal still comes out at the portal.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_reasons.gd   (two to four minutes)
## REASONS_LIVE=0 skips L; REASONS_ONLY_LIVE=1 runs L alone.

const SEEDS: Array[int] = [1, 2]
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 150000

var fails := 0
var checks := 0
var passes := 0
var _tmp_dirs: Array[String] = []


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(x: float, z: float) -> float:
		var reg := region as FakeRegion
		return reg.design.sample_height(x, z) if reg != null and reg.design != null else 0.0


class Viewer extends Node3D:
	var crouched := false
	var sprint := false
	var velocity := Vector3.ZERO
	var slot := 0
	var face_yaw := 0.0


## Stands in for LivingValley in E: the same door (action_toggle_dungeon) with the same way out.
class FakeValley extends Node:
	var world: Object = null
	var session: Object = null
	var local_slot := 0
	var _in_dungeon := false
	var player_pos := Vector3.ZERO
	var portal := Vector3(10, 1, 10)

	func action_toggle_dungeon(_restoring := false) -> void:
		_in_dungeon = not _in_dungeon
		if _in_dungeon:
			player_pos = ValleyWorld.dungeon_origin(0)
		else:
			player_pos = SettlementEntrances.way_back(self, portal + Vector3(-1.5, 0.3, 0.0))


func _run() -> void:
	if OS.get_environment("REASONS_ONLY_LIVE") != "1":
		for s: int in SEEDS:
			await _seed(s)
		_region_off()
	if OS.get_environment("REASONS_LIVE") != "0":
		await _live(1)
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SETTLEMENT REASONS: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passes, fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)


func _boot_session(sd: int) -> ValleySession:
	var s := ValleySession.new()
	var boot := s.boot({"seed": sd, "player_slots": [0], "jump_in_year": 8})
	_ok(bool(boot.get("ok", false)), "seed %d: the valley session boots" % sd)
	return s


func _design(s: ValleySession, sd: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var plan := RegionDesign.plan_for(s, int(s.active_settlement_id), sd, {})
	var inp := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = inp.get("facts", {})
	d.settlement_knobs = inp.get("knobs", {})
	d.setup(bel, sd, plan, true)
	return d


static func _v2(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x), roundi(p.z))


func _last_pin(s: ValleySession) -> Dictionary:
	var pins: Array = s.surfaces.player_state(0).map_pins
	return pins[pins.size() - 1] if not pins.is_empty() else {}


# ------------------------------------------------------------------ P: pins, waypoint, results

func _seed(sd: int) -> void:
	print("--- P seed %d" % sd)
	var s := _boot_session(sd)
	var d := _design(s, sd)
	var vw := ValleyWorld.new()
	vw.session = s
	var pager := RegionPager.new()
	pager.design = d
	vw.region = pager
	SettlementReasons.bind(s, vw)
	var outlying: Dictionary = {}       # settlement id -> rec
	for rec: Dictionary in d.settlement_recs:
		if int(rec["settlement_id"]) != 0:
			outlying[int(rec["settlement_id"])] = rec
	_ok(not outlying.is_empty() and SettlementReasons.world_of(s) == vw, "seed %d: %d outlying settlements stand for Chronicle settlements; the world is bound to the session" % [sd, outlying.size()])
	if outlying.is_empty():
		_free_world(vw, pager)
		return
	var unknown := 0
	for sid: int in outlying:
		if s.valley_map.hamlet_by_settlement(sid).is_empty():
			unknown += 1
	print("     the map's 4-slot roster knows %d of the %d outlying settlements" % [outlying.size() - unknown, outlying.size()])
	# 1. The settlement alone: its centre; a notable of it: where place_of has them at the Chronicle's hour.
	var sids: Array = outlying.keys()
	sids.sort()
	var sid0 := int(sids[0])
	var hour := SettlementReasons.hour_of(s)
	var t0 := SettlementReasons.target(s, sid0)
	_ok(not t0.is_empty() and _v2(t0["pos"]) == _v2(Vector3((outlying[sid0]["pos"] as Vector2).x, 0, (outlying[sid0]["pos"] as Vector2).y)) and (t0["pos"] as Vector3) == vw.place_of(sid0, 0, hour),
		"seed %d: settlement %d alone leads to its centre, the same as ValleyWorld.place_of (hour %.2f)" % [sd, sid0, hour])
	_ok(SettlementReasons.target(s, int(s.valley_map.hub_settlement_id())).is_empty() and SettlementReasons.region_settlement(s, 424242) == 0,
		"seed %d: Belorgard and settlements the region does not hold are not ours (the old pins stand)" % sd)
	var notables: Array = s.chronicle.call(&"get_notables", 0)
	var nb_hit := 0
	var nb_moved := 0
	for n: Dictionary in notables:
		var res := int(n.get("residence", 0))
		if not outlying.has(res):
			continue
		var pid := int(n["id"])
		var at9 := SettlementReasons.target(s, res, pid, 9.0)
		var at3 := SettlementReasons.target(s, res, pid, 3.0)
		var w9 := SettlementPlaces.where(d, res, pid, notables, 9.0)
		if not at9.is_empty() and _v2(at9["pos"]) == _v2(Vector3((w9["pos"] as Vector2).x, 0, (w9["pos"] as Vector2).y)):
			nb_hit += 1
		if not at9.is_empty() and not at3.is_empty() and (at9["pos"] as Vector3) != (at3["pos"] as Vector3):
			nb_moved += 1
	print("     notables living in outlying settlements: %d placed, %d somewhere else at 09:00 than at 03:00" % [nb_hit, nb_moved])
	_ok(nb_hit > 0, "seed %d: %d Chronicle notables of outlying settlements lead to their spot for the hour" % [sd, nb_hit])
	# 2. The quest board: a quest of an outlying settlement pins its giver's (or the centre's) real place.
	var bd: ValleyQuestBoard = s.quest_board
	var qid := ""
	var qsid := 0
	var qgiver := 0
	for q: Dictionary in s.quest_director.get_quests_by_state("active"):
		if outlying.has(int(q.get("settlement_id", 0))):
			qid = String(q.quest_id)
			qsid = int(q.settlement_id)
			qgiver = int(q.get("giver_id", 0))
			break
	if qid != "":
		var acc := bd.accept(0, qid)
		var pin := _last_pin(s)
		var want := SettlementReasons.target(s, qsid, qgiver)
		_ok(bool(acc.get("ok", false)) and not want.is_empty() and pin.get("pos") == _v2(want["pos"]),
			"seed %d: a board quest of settlement %d (giver %d) is pinned at %s, place_of's spot" % [sd, qsid, qgiver, str(pin.get("pos"))])
		s.quest_log.pin_quest(0, qid)
		var wp := SettlementReasons.waypoint(s, 0)
		_ok(String(wp.get("quest_id", "")) == qid and (wp.get("pos", Vector3.INF) as Vector3) == vw.place_of(qsid, qgiver, hour),
			"seed %d: the pinned quest's waypoint is its giver's spot at this hour %s" % [sd, str(wp.get("pos"))])
	else:
		print("     no Chronicle quest of an outlying settlement is posted; pinning one through the board's own _pin")
	var ps0 := (s.surfaces.player_state(0).map_pins as Array).size()
	bd._pin(0, "Test notice", sid0)
	_ok((s.surfaces.player_state(0).map_pins as Array).size() == ps0 + 1 and _last_pin(s).get("pos") == _v2(t0["pos"]),
		"seed %d: ValleyQuestBoard._pin for settlement %d pins its centre %s (not the roster's hamlet slot)" % [sd, sid0, str(_last_pin(s).get("pos"))])
	# 3. Results there: a proclamation of a quest closed in that settlement is its news, and the pin says how it ended.
	var fake_q := {"quest_id": "q_reasons_test_%d" % sd, "settlement_id": sid0, "settlement_name": String(outlying[sid0]["name"]),
		"surfaces": {"title": "A test of reasons", "giver_thanks": "Thanks are given."}, "state": "resolved"}
	bd._proclaim(fake_q, "resolved", "m5")
	var news := SettlementReasons.news_for(s, 0, sid0)
	_ok(not news.is_empty() and news[0].contains("A test of reasons"), "seed %d: a quest closed there is the settlement's news: \"%s\"" % [sd, news[0] if not news.is_empty() else ""])
	if qid != "":
		var before := (s.surfaces.player_state(0).map_pins as Array).size()
		bd._proclaim(s.quest_director.get_quest(qid), "failed", "chronicle")
		_ok((s.surfaces.player_state(0).map_pins as Array).size() == before + 1 and String(_last_pin(s).get("label", "")).begins_with("Too late") and _last_pin(s).get("pos") == _v2(SettlementReasons.target(s, qsid)["pos"]),
			"seed %d: the accepted quest failing pins \"%s\" at the settlement's centre" % [sd, _last_pin(s).get("label", "")])
	# 4. A deed there (what an escorted caravan bound there does): pinned there, its prices move in the Chronicle, heard there.
	var rec0: Dictionary = outlying[sid0]
	var pr0 := SettlementPeople.prices_for(rec0, s.chronicle)
	var deed := s.perform_deed(0, "deliver_grain", {"settlement_id": sid0, "amount": 6000, "advance_days": 1})
	var pr1 := SettlementPeople.prices_for(rec0, s.chronicle)
	var moved := 0
	for k: String in pr1:
		if absf(float(pr1[k]) - float(pr0.get(k, pr1[k]))) > 0.0001:
			moved += 1
	_ok(bool(deed.get("ok", false)) and _last_pin(s).get("pos") == _v2(t0["pos"]), "seed %d: a deed at settlement %d is pinned at its centre %s" % [sd, sid0, str(_last_pin(s).get("pos"))])
	_ok(moved > 0, "seed %d: grain given there moves %d of its %d Chronicle prices (SettlementPeople.prices_for, its stalls)" % [sd, moved, pr1.size()])
	var news2 := SettlementReasons.news_for(s, 0, sid0)
	_ok(news2.size() >= 2 and news2[0].contains(s.settlement_name(sid0)), "seed %d: the deed is news there too (%d lines, newest: \"%s\")" % [sd, news2.size(), news2[0] if not news2.is_empty() else ""])
	# 5. A caravan bound for an outlying settlement: the escort pins where it is going; done, it is heard there.
	var cv_dest := 0
	var cv_id := 0
	for c: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		if c is Dictionary and outlying.has(int((c as Dictionary).get("destination", 0))) and String((c as Dictionary).get("status", "idle")) != "idle":
			cv_dest = int(c["destination"])
			cv_id = int(c["id"])
			break
	if cv_id != 0:
		var carts := [{"id": 7001, "type": "cart", "pos": Vector3(1, 0, 1), "s": 0.0, "road": "test_road", "wagon": false, "names": []}]
		var parties := ValleyCaravanParties.new(s, func() -> Array: return carts)
		parties._st(7001)["caravan_id"] = cv_id
		var esc := parties.begin_escort(0, 7001)
		_ok(bool(esc.get("ok", false)) and _last_pin(s).get("pos") == _v2(SettlementReasons.target(s, cv_dest)["pos"]),
			"seed %d: escorting caravan %d pins where it is bound, settlement %d at %s" % [sd, cv_id, cv_dest, str(_last_pin(s).get("pos"))])
		var fin := parties._finish_escort(0, parties.get_party(7001))
		var heard_c := false
		for l: String in SettlementReasons.news_for(s, 0, cv_dest):
			heard_c = heard_c or l.contains(s.settlement_name(cv_dest))
		_ok(bool(fin.get("chronicle_deed_ok", false)) and _last_pin(s).get("pos") == _v2(SettlementReasons.target(s, cv_dest)["pos"]) and heard_c,
			"seed %d: the escort done is pinned and heard at settlement %d, where it went" % [sd, cv_dest])
	else:
		print("     no caravan of this Chronicle is bound for an outlying settlement today (caravan gates not run)")
	# 6. A contract of the notice board at an outlying settlement: taken, its issuer's spot; hushed, heard and pinned there.
	var eng := RumourContractEngine.new(sd, int(s.chronicle.call(&"get_tick")))
	eng.join_slot(0, (0x14 << 56) | 1, "Slot_0", 250)
	eng.synthesize_from_chronicle(s.chronicle)
	var cid := 0
	for c: Dictionary in eng.list_contracts("open"):
		if outlying.has(int(c.get("settlement_id", 0))):
			cid = int(c["contract_id"])
			break
	if cid == 0:
		var made: Dictionary = eng._generate_emergent_contract(String(eng.ARCHETYPE_ORDER[0]), {"settlement_id": sid0, "pressure_score": 50}, false, 0)
		cid = int(made.get("contract_id", 0))
		print("     no synthesized contract is in an outlying settlement; one is made at %d (%s)" % [sid0, made.get("error", "ok")])
	var con := eng.get_contract(cid)
	var csid := int(con.get("settlement_id", 0))
	eng.accept_contract(0, cid)
	SettlementReasons.on_contract(s, 0, eng, &"emergent_accept_contract", cid)
	var ct := SettlementReasons.target(s, csid, int(con.get("issuer_id", 0)))
	_ok(cid != 0 and not ct.is_empty() and _last_pin(s).get("pos") == _v2(ct["pos"]) and String(_last_pin(s).get("label", "")) == String(con.get("title", "")),
		"seed %d: contract %d taken: \"%s\" pinned at its issuer's spot in settlement %d %s" % [sd, cid, con.get("title", ""), csid, str(_last_pin(s).get("pos"))])
	var cu := eng.cover_up(0, cid, s.chronicle)
	SettlementReasons.on_contract(s, 0, eng, &"emergent_cover_up", cid)
	var n3 := SettlementReasons.news_for(s, 0, csid)
	var heard := false
	for l: String in n3:
		heard = heard or l.contains(String(con.get("title", "")))
	_ok(bool(cu.get("ok", false)) and heard and String(_last_pin(s).get("label", "")).begins_with("Hushed"),
		"seed %d: hushed, it is pinned \"%s\" and the settlement says so" % [sd, _last_pin(s).get("label", "")])
	var pins_n := (s.surfaces.player_state(0).map_pins as Array).size()
	SettlementReasons.on_contract(s, 0, eng, &"emergent_cover_up", cid)
	_ok((s.surfaces.player_state(0).map_pins as Array).size() == pins_n, "seed %d: the same close told twice is pinned once" % sd)
	_entrances(d, sd)
	# 7. Talk there says the news first.
	await _talk_news(s, d, sid0, sd)
	_free_world(vw, pager)


func _talk_news(s: ValleySession, d: RegionDesign, sid: int, sd: int) -> void:
	var rec := SettlementPlaces.record_of(d, sid)
	var w := FakeWorld.new()
	var fr := FakeRegion.new()
	fr.design = d
	w.region = fr
	root.add_child(w)
	var v := Viewer.new()
	w.add_child(v)
	w.players = [v]
	var c: Vector2 = rec["pos"]
	v.position = Vector3(c.x + 3.0, d.sample_height(c.x + 3.0, c.y), c.y + 3.0)
	var dir := AiDirector.new()
	root.add_child(dir)
	dir.setup(null, w, {"world_seed": sd, "visuals": true, "threaded_rigs": false, "fixed_minute": 10.0 * 60.0 + 45.0,
		"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false})
	var sc := dir.settlements
	for _i in 600:                                  # a town wakes over frames and on a worker: give it real time
		dir.tick(0.05)
		if _i >= 60:
			if sc == null or not sc.drawn_agents().is_empty():
				break
			await process_frame
			OS.delay_msec(5)
	var host := FakeValley.new()
	host.session = s
	root.add_child(host)
	var talk := SettlementTalk.new()
	talk.crowd_override = sc
	talk.host = host
	host.add_child(talk)
	talk.mount(0, null, null, String(rec.get("culture", "hearthfolk")))
	var key := ""
	if sc != null:
		for a: SettlementCrowd.Agent in sc.drawn_agents():
			if a.age != "child" and sc.town_of(a.key) != null and int(sc.town_of(a.key).rec.get("settlement_id", 0)) == sid:      # (a child has other things to tell)
				key = a.key
				break
	var news := SettlementReasons.news_for(s, 0, sid)
	var resp := talk.talk_to_key(key) if key != "" else {}
	var said := ""
	for l: Dictionary in resp.get("lines", []):
		if String(l.get("kind", "")) == "news":
			said = String(l["text"])
	_ok(key != "" and said != "" and news.has(said), "seed %d: a resident there opens with the news: \"%s\"" % [sd, said])
	talk.close()
	host.remove_child(talk)
	talk.free()
	root.remove_child(host)
	host.free()
	dir.teardown()
	root.remove_child(dir)
	dir.free()
	root.remove_child(w)
	w.free()


func _free_world(vw: ValleyWorld, pager: RegionPager) -> void:
	vw.region = null
	pager.free()
	vw.free()


# ------------------------------------------------------------------ O: region off

func _region_off() -> void:
	print("--- O region off")
	var s := _boot_session(1)
	var vw := ValleyWorld.new()
	vw.session = s
	SettlementReasons.bind(s, vw)           # a world with no region binds nothing useful
	var ok_unbound := SettlementReasons.world_of(s) == null
	SettlementReasons.bind(s, null)
	_ok(ok_unbound and not s.has_meta(SettlementReasons.META), "region off: no world is bound to the session")
	var sid := int(s.valley_map.hamlets[1]["settlement_id"]) if s.valley_map.hamlets.size() > 1 else int(s.active_settlement_id)
	var bd: ValleyQuestBoard = s.quest_board
	var n := bd.proclamations.size()
	bd._pin(0, "Off", sid)
	var pin := _last_pin(s)
	_ok(pin.get("pos") == Vector2i(int(s.valley_map.hamlet_by_settlement(sid).get("index", 0)), 100 + n),
		"region off: the board pins as before, the roster's (hamlet index, 100 + n) %s" % str(pin.get("pos")))
	_ok(SettlementReasons.pin_pos(s, sid, Vector2i(3, 4)) == Vector2i(3, 4) and not SettlementReasons.pin(s, 0, "x", sid)
		and SettlementReasons.news_for(s, 0, sid).is_empty() and SettlementReasons.waypoint(s, 0).is_empty(),
		"region off: deeds keep their pin, no pin, news or waypoint is made here")
	var fv := FakeValley.new()
	root.add_child(fv)
	var w2 := FakeWorld.new()
	fv.world = w2
	_ok(not SettlementEntrances.interact(fv, Vector3.ZERO) and fv.get_node_or_null(SettlementEntrances.NODE_NAME) == null
		and SettlementEntrances.way_back(fv, Vector3(1, 2, 3)) == Vector3(1, 2, 3), "region off: the entrance hook does nothing and makes nothing; the way out is the portal")
	root.remove_child(fv)
	fv.free()
	w2.free()
	vw.free()


# ------------------------------------------------------------------ E: the entrance hook on a stand-in valley

func _entrances(d: RegionDesign, sd: int) -> void:
	var w := FakeWorld.new()
	var fr := FakeRegion.new()
	fr.design = d
	w.region = fr
	var fv := FakeValley.new()
	fv.world = w
	root.add_child(fv)
	var n_in := 0
	var n_named := 0
	for e: Dictionary in d.entrances:
		var m: Vector2 = e["mouth"]
		var at := Vector3(m.x, float(e["y"]) + 0.3, m.y)
		if not SettlementEntrances.interact(fv, at) or not fv._in_dungeon:
			continue
		var in_line := SettlementEntrances.enter_line(fv, "FALLBACK")
		var site := SettlementEntrances.site_name(e)
		fv.action_toggle_dungeon()
		var out_line := SettlementEntrances.out_line(fv, "FALLBACK")
		if site != "" and in_line.contains(site) and out_line.contains(site) and not in_line.contains("FALLBACK") \
				and (d.settlement_recs.is_empty() or in_line.contains(" near ")) and SettlementEntrances.out_line(fv, "FALLBACK") == "FALLBACK":
			n_named += 1
		var out := fv.player_pos
		if not fv._in_dungeon and Vector2(out.x, out.z).distance_to(m) <= SettlementEntrances.STEP_OUT_M + 0.01 and Vector2(out.x, out.z).distance_to(e["pos"]) > m.distance_to(e["pos"]):
			n_in += 1
	_ok(d.entrances.size() > 0 and n_in == d.entrances.size(), "seed %d: E %d of %d entrances: in at the mouth, out a step past that mouth" % [sd, n_in, d.entrances.size()])
	_ok(n_named == d.entrances.size(), "seed %d: E %d of %d entrances: the toasts in and out name the site and the settlement near it, once" % [sd, n_named, d.entrances.size()])
	var e0: Dictionary = d.entrances[0] if d.entrances.size() > 0 else {}
	if not e0.is_empty():
		var m0: Vector2 = e0["mouth"]
		_ok(not SettlementEntrances.interact(fv, Vector3(m0.x + 8.0, float(e0["y"]), m0.y + 8.0)) and not fv._in_dungeon,
			"seed %d: E 8 m from a mouth the key does not go in" % sd)
		# In by a mouth, the visit ended without the door (a rebuild); then the portal: out at the portal.
		SettlementEntrances.of(fv).back[0] = {"id": "stale", "pos": Vector3(1, 1, 1)}
		SettlementEntrances.interact(fv, Vector3(fv.portal.x, 0, fv.portal.z))     # the key at Belorgard's portal
		fv.action_toggle_dungeon()
		fv.action_toggle_dungeon()
		_ok(fv.player_pos == fv.portal + Vector3(-1.5, 0.3, 0.0), "seed %d: E through Belorgard's portal the way out is the portal, whatever mouth was used before" % sd)
		_ok(SettlementEntrances.enter_line(fv, "B") == "B" and SettlementEntrances.out_line(fv, "B") == "B", "seed %d: E through Belorgard's portal the toasts are Belorgard's" % sd)
	root.remove_child(fv)
	fv.free()
	w.free()


# ------------------------------------------------------------------ L: the whole Living Valley, region on

func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("settlement_reasons_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _held(lv: LivingValley) -> int:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and lv.world.is_held(lv.player_actor):
		await physics_frame
	return Time.get_ticks_msec() - t0


func _live(sd: int) -> void:
	print("--- L Living Valley, region on, seed %d" % sd)
	OS.set_environment("REALM_REGION", "1")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = sd
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	var vw: ValleyWorld = lv.world
	_ok(vw != null and vw.region != null and not vw.dungeon_built.is_empty() and SettlementReasons.world_of(lv.session) == vw,
		"L0 the valley is up with the region on, the barrow built, the world bound to the session")
	if vw == null or vw.region == null:
		return
	var d := vw.region.design
	for rec: Dictionary in d.settlement_recs:
		var p: Vector2 = rec["pos"]
		print("     settlement %s (%d) \"%s\" centre %.1f, %.1f" % [rec["hamlet_id"], int(rec["settlement_id"]), rec["name"], p.x, p.y])
	for e: Dictionary in d.entrances:
		var m: Vector2 = e["mouth"]
		var c: Vector2 = e["pos"]
		print("     entrance %s (%s) arch %.1f, %.1f mouth %.1f, %.1f y %.2f" % [e["id"], e["poi"], c.x, c.y, m.x, m.y, float(e["y"])])
	if d.entrances.is_empty():
		_ok(false, "L the plan has an entrance")
		lv.queue_free()
		return
	var e: Dictionary = d.entrances[0]
	var mouth: Vector2 = e["mouth"]
	# The sites' prefabs (every settlement building and the arches) grow once on a worker; a site's block waits for
	# them, and a held arrival gives up after 60 s. Wait for them here, as a player on the road would.
	var tw := Time.get_ticks_msec()
	while "_warm_task" in vw.region and int(vw.region.get("_warm_task")) >= 0 and Time.get_ticks_msec() - tw < 600000:
		await physics_frame
	print("     site prefabs grown %d ms after the valley was up" % (Time.get_ticks_msec() - tw))
	var stand := SettlementEntrances.exit_point(e, vw)
	vw.teleport_player(lv.player_actor, stand)
	var ms := await _held(lv)
	for _i in 30:
		await physics_frame
	var here := lv.player_actor.global_position
	if Vector2(here.x, here.z).distance_to(mouth) >= SettlementEntrances.REACH_M:
		var b: Variant = vw.region.block_at(stand.x, stand.z)
		print("     the mouth's block: %s; page ready %s; stats %s" % [str(b.state) if b != null else "none", str((b.page.ready if b != null else false)), JSON.stringify(vw.region.stats).left(600)])
		for l: String in vw.region.log_lines.slice(-12):
			print("     pager: " + l)
	_ok(Vector2(here.x, here.z).distance_to(mouth) < SettlementEntrances.REACH_M, "L1 the player stands at %s's mouth (%.2f m off, held %d ms)" % [e["id"], Vector2(here.x, here.z).distance_to(mouth), ms])
	lv.action_context_interact()
	var td := Time.get_ticks_msec()
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - td < 60000:      # its level still building: the door holds
		await physics_frame
	for _i in 10:
		await physics_frame
	var inside := lv.player_actor.global_position
	_ok(lv._in_dungeon and ValleyWorld.in_dungeon(inside) and String(SettlementEntrances.of(lv).last.get("id", "")) == String(e["id"]),
		"L2 the interact key there enters the barrow (%s, in_dungeon %s)" % [str(inside), str(ValleyWorld.in_dungeon(inside))])
	lv.action_context_interact()
	var ms2 := await _held(lv)
	for _i in 30:
		await physics_frame
	var out := lv.player_actor.global_position
	_ok(not lv._in_dungeon and not ValleyWorld.in_dungeon(out) and Vector2(out.x, out.z).distance_to(mouth) < SettlementEntrances.REACH_M and vw.respawns == 0,
		"L3 the way out sets him down at that mouth (%.2f m from it, held %d ms, no rescue)" % [Vector2(out.x, out.z).distance_to(mouth), ms2])
	# The barrow's own mouth: in and out there.
	var portal: Vector3 = vw.barrow_way_up()["pos"]
	vw.teleport_player(lv.player_actor, portal)
	await _held(lv)
	for _i in 20:
		await physics_frame
	lv.action_context_interact()
	for _i in 5:
		await physics_frame
	var was_in := lv._in_dungeon
	lv.action_context_interact()
	await _held(lv)
	for _i in 20:
		await physics_frame
	var back := lv.player_actor.global_position
	_ok(was_in and not lv._in_dungeon and Vector2(back.x - portal.x, back.z - portal.z).length() < 3.0,
		"L4 the barrow comes out at its own mouth (%.2f m from it)" % Vector2(back.x - portal.x, back.z - portal.z).length())
	root.remove_child(lv)
	lv.queue_free()
	for _i in 3:
		await process_frame
