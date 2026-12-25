extends SceneTree
## Gates for the settlements' people as actors and talk (docs/slice/b1/SETTLEMENTS.md section 12): with the region on,
## a viewer at a settlement brings it to life and draws residents within the caps (through the AiDirector's crowd rig
## factory); a far viewer leaves it data only; positions follow the schedule hour on the streets; the same seed gives
## the same positions; talking to a drawn resident gives that settlement's own talk; a notable keeps their Chronicle
## id; region off (Belorgard) builds no SettlementCrowd.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_actors.gd

const D := preload("res://world/region/region_design.gd")
const SEEDS: Array[int] = [1, 4]

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


## Cloud WE: what the engine itself calls an error while this suite runs (a director without a valley, a host without a slot).
class ErrCount extends Logger:
	var n := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			return
		n += 1
		if first == "":
			first = "%s:%d %s %s %s" % [file, line, function, code, rationale]


var _errors := ErrCount.new()


func _initialize() -> void:
	OS.add_logger(_errors)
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


class FakeChronicle extends RefCounted:
	var rows: Array = []

	func get_notables(_kind: int) -> Array:
		return rows


class FakeSession extends RefCounted:
	var chronicle: Object = null


class FakeValley extends Node:
	var session: Object = null


func _director(world: FakeWorld, minute: float, valley: Node = null) -> AiDirector:
	var d := AiDirector.new()
	root.add_child(d)
	d.setup(valley, world, {"world_seed": 1, "visuals": true, "threaded_rigs": false, "fixed_minute": minute,
		"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false})
	return d


func _world(design: RegionDesign) -> FakeWorld:
	var w := FakeWorld.new()
	if design != null:
		var r := FakeRegion.new()
		r.design = design
		w.region = r
	root.add_child(w)
	var v := Viewer.new()
	w.add_child(v)
	w.players = [v]
	return w


func _free(d: AiDirector, w: Node) -> void:
	if d != null:
		d.teardown()
		d.get_parent().remove_child(d)
		d.free()
	if w != null:
		w.get_parent().remove_child(w)
		w.free()


## The schedule entry SettlementPlaces.where gives for an hour: the last entry whose hour is not later.
static func _entry_at(sched: Array, hour: int) -> int:
	var e := 0
	for i in sched.size():
		if int(sched[i][0]) <= hour:
			e = i
	return e


static func _on_street(rec: Dictionary, p: Vector2) -> bool:
	if p.distance_to(rec["pos"]) <= SettlementCrowd.CENTRE_JOIN_M + 2.0:
		return true
	for st: Dictionary in rec["streets"]:
		if SettlementPlanner.poly_dist(p, st["points"]) <= float(st["half_width"]) + SettlementCrowd.JOIN_M:
			return true
	return false


## Legs of the live residents' walks that no street and no link to the centre leads along (their own doorstep aside).
static func _astray(rec: Dictionary, tw: SettlementCrowd.Town) -> int:
	var n := 0
	var c: Vector2 = rec["pos"]
	for a: SettlementCrowd.Agent in tw.agents:
		for rt: Dictionary in a.routes.values():
			var pts: PackedVector2Array = rt["pts"]
			for i in range(1, pts.size()):
				var p := pts[i - 1]
				var q := pts[i]
				var l := p.distance_to(q)
				var own := l <= SettlementCrowd.JOIN_M or (minf(p.distance_to(c), q.distance_to(c)) < 0.1 and l <= SettlementCrowd.CENTRE_JOIN_M + 0.1)
				for sp: Dictionary in a.spots:
					own = own or minf(p.distance_to(sp["pt"]), q.distance_to(sp["pt"])) < 0.1 or minf(p.distance_to(sp["apt"]), q.distance_to(sp["apt"])) < 0.1
				if own:
					continue
				var d := INF
				for st: Dictionary in rec["streets"]:
					d = minf(d, SettlementPlanner.poly_dist((p + q) * 0.5, st["points"]) - float(st["half_width"]))
				n += int(d > SettlementCrowd.JOIN_M * 0.5)
	return n


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var needed: Array[String] = []         # the seeds whose walks need a link, by the planted fault below
	for s: int in SEEDS:
		var design := RegionDesign.new()
		design.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		var recs: Array = design.settlement_recs
		_ok(not recs.is_empty(), "seed %d: the region design has %d settlements" % [s, recs.size()])
		if recs.is_empty():
			continue
		var rec: Dictionary = recs[0]
		var c: Vector2 = rec["pos"]
		var w := _world(design)
		var d := _director(w, 10.0 * 60.0 + 45.0)
		var sc := d.settlements
		_ok(sc != null and sc.towns.size() == recs.size(), "seed %d: the AiDirector mounts a SettlementCrowd over every settlement" % s)
		if sc == null:
			_free(d, w)
			continue
		# A viewer far from everything: data only.
		var v := w.players[0] as Viewer
		v.position = Vector3(c.x + 5000.0, 0.0, c.y + 5000.0)
		for _i in 10:
			d.tick(0.05)
		_ok(sc.counts["live"] == 0 and sc.drawn_mesh_count() == 0 and sc.drawn_agents().is_empty(),
			"seed %d: far viewer: no settlement live, 0 drawn" % s)
		# The viewer walks into the first settlement's centre at 10:00.
		v.position = Vector3(c.x + 3.0, design.sample_height(c.x + 3.0, c.y), c.y + 3.0)
		var max_a := 0
		var max_b := 0
		var max_sh := 0
		var max_posed := 0
		var max_eval := 0
		var max_us := 0
		for _i in 90:
			var t0 := Time.get_ticks_usec()
			d.tick(0.05)
			max_us = maxi(max_us, Time.get_ticks_usec() - t0)
			max_a = maxi(max_a, int(sc.counts["tier_a"]))
			max_b = maxi(max_b, int(sc.counts["tier_b"]))
			max_sh = maxi(max_sh, int(sc.counts["shadow"]))
			max_posed = maxi(max_posed, int(sc.last_frame["posed"]))
			max_eval = maxi(max_eval, int(sc.last_frame["evaluated"]))
		# Steady state: what a frame costs once the rigs are built.
		var steady_us := 0
		var steady_posed := 0
		for _i in 60:
			var t1 := Time.get_ticks_usec()
			d.tick(0.05)
			steady_us = maxi(steady_us, Time.get_ticks_usec() - t1)
			steady_posed = maxi(steady_posed, int(sc.last_frame["posed"]))
			max_eval = maxi(max_eval, int(sc.last_frame["evaluated"]))
		var drawn := sc.drawn_agents()
		var n_res := int(sc.counts["agents"])
		_ok(sc.counts["live"] == 1 and drawn.size() > 0 and sc.drawn_mesh_count() > 0,
			"seed %d: viewer at %s: it is live, %d of %d residents drawn, %d rigs on screen" % [s, rec["id"], drawn.size(), n_res, sc.drawn_mesh_count()])
		_ok(max_a <= SettlementCrowd.TIER_A_CAP and max_b <= SettlementCrowd.TIER_B_CAP and max_sh <= SettlementCrowd.SHADOW_CASTERS,
			"seed %d: caps hold: tier A max %d (cap %d), tier B max %d (cap %d), shadows max %d (cap %d)" % [s, max_a, SettlementCrowd.TIER_A_CAP, max_b, SettlementCrowd.TIER_B_CAP, max_sh, SettlementCrowd.SHADOW_CASTERS])
		_ok(max_eval <= SettlementCrowd.SCAN_PER_FRAME + SettlementCrowd.TIER_A_CAP + SettlementCrowd.TIER_B_CAP and max_posed <= SettlementCrowd.TIER_A_CAP + SettlementCrowd.TIER_B_CAP,
			"seed %d: per-frame work bounded by the caps: at most %d residents evaluated, %d posed a frame (%d live); slowest tick %.1f ms while rigs were built (unthreaded here), %.2f ms after" % [s, max_eval, max_posed, n_res, max_us / 1000.0, steady_us / 1000.0])
		var y_ok := true
		var rig_ok := true
		for a: SettlementCrowd.Agent in drawn:
			y_ok = y_ok and absf(a.pos.y - w.ground_y_at(a.pos.x, a.pos.z)) < 0.01
			if a.rig != null:
				rig_ok = rig_ok and a.rig is CrowdRig and a.rig.visible and a.rig.position.is_equal_approx(a.pos + Vector3.UP * SettlementCrowd.lift(a))      # (who sits on a bench is lifted to its seat)
		_ok(y_ok and rig_ok, "seed %d: drawn residents stand on world.ground_y_at, their CrowdRig where they are" % s)
		# The schedule hour: everybody home at 03:00; at 10:59 each at (or walking to) their place for 10:00.
		var night := sc.roster_at(3.0 * 60.0)
		var out_night := night.filter(func(r: Dictionary) -> bool: return r["phase"] != "indoors").size()
		var tw: SettlementCrowd.Town = sc.live_towns()[0]
		var by_key := {}
		for r: Dictionary in tw.cast["residents"]:
			by_key[String(r["id"])] = r
		var day := sc.roster_at(10.0 * 60.0 + 59.0)
		var hour_ok := true
		var n_at := 0
		var n_walk := 0
		var n_out := 0
		for r: Dictionary in day:
			var want := _entry_at(by_key[r["key"]]["schedule"], 10)
			hour_ok = hour_ok and int(r["entry"]) == want
			if r["phase"] == "walk":
				n_walk += 1
			else:
				n_at += 1
				hour_ok = hour_ok and (r["pos"] as Vector2).is_equal_approx(r["spot"])
			if r["phase"] != "indoors":
				n_out += 1
		_ok(out_night == 0, "seed %d: at 03:00 all %d residents are indoors (none drawn)" % [s, night.size()])
		_ok(hour_ok and n_out > 0, "seed %d: at 10:59 every resident is at, or walking to, the 10:00 place of their schedule (%d there, %d walking, %d outdoors)" % [s, n_at, n_walk, n_out])
		# Walkers keep to the streets: sample the 07:00 to 08:00 walk to work every clock minute.
		var walks := 0
		var off := 0
		var off_at := Vector2.ZERO
		for mi in 60:
			for r: Dictionary in sc.roster_at(7.0 * 60.0 + float(mi)):
				if r["phase"] != "walk":
					continue
				walks += 1
				var p: Vector2 = r["pos"]
				var a2: SettlementCrowd.Agent = sc.agent(r["key"])
				var near_spot := false
				for sp: Dictionary in a2.spots:
					near_spot = near_spot or p.distance_to(sp["pt"]) <= 6.0 or p.distance_to(sp["apt"]) <= 6.0
				if not (near_spot or _on_street(rec, p)):
					off += 1
					off_at = p
		_ok(walks > 0 and off == 0, "seed %d: %d walking samples between 07:00 and 08:00, %d off the streets %s" % [s, walks, off, str(off_at) if off > 0 else ""])
		# ... and leg by leg: within 16 m of the centre the look above lets everything pass.
		var tw0: SettlementCrowd.Town = sc.towns.filter(func(t: SettlementCrowd.Town) -> bool: return t.live)[0]
		for mi in 180:                                    # the whole day's ways, not the morning's only
			sc.roster_at(7.0 * 60.0 + float(mi) * 5.0)
		var stray := _astray(rec, tw0)
		var kept_adj := tw0.adj
		tw0.adj = kept_adj.map(func(_x: Variant) -> PackedInt32Array: return PackedInt32Array())     # planted: a net without links
		tw0.trees.clear()
		for a3: SettlementCrowd.Agent in tw0.agents:
			a3.routes.clear()
		for mi in 180:
			sc.roster_at(7.0 * 60.0 + float(mi) * 5.0)
		var cut := _astray(rec, tw0)
		tw0.adj = kept_adj
		tw0.trees.clear()
		for a3: SettlementCrowd.Agent in tw0.agents:
			a3.routes.clear()
		if cut > 0:
			needed.append("seed %d: %d" % [s, cut])
		_ok(stray == 0, "seed %d: every leg of a walk follows a street or a link (%d astray); without links %d are found astray" % [s, stray, cut])
		# Determinism: another director on the same seed puts everyone in the same place.
		var w2 := _world(design)
		var d2 := _director(w2, 10.0 * 60.0)
		(w2.players[0] as Viewer).position = v.position
		d2.tick(0.05)
		var same := true
		for m: float in [7.0 * 60.0 + 20.0, 10.0 * 60.0 + 30.0, 18.0 * 60.0 + 10.0]:
			var r1 := sc.roster_at(m)
			var r2 := d2.settlements.roster_at(m)
			same = same and r1.size() == r2.size() and r1.size() > 0
			for i in mini(r1.size(), r2.size()):
				same = same and r1[i]["key"] == r2[i]["key"] and (r1[i]["pos"] as Vector2) == (r2[i]["pos"] as Vector2) and r1[i]["phase"] == r2[i]["phase"]
		_ok(same, "seed %d: same seed, same positions at 07:20, 10:30 and 18:10" % s)
		_free(d2, w2)
		# Talk to a drawn resident: a line of their own (SettlementVoice, cloud X 25 December: the place's four to eight sentences, which this row
		# asked for before, are said under "Rumours?" only).
		var talk := SettlementTalk.new()
		talk.crowd_override = sc
		root.add_child(talk)
		talk.mount(0, null, null, String(rec.get("culture", "hearthfolk")))
		var ad: SettlementCrowd.Agent = drawn[0]
		var resp := talk.talk_to_key(ad.key)
		var pool := SettlementPeople.talk(rec, recs, design.seed_val)
		var hit := ""
		for l: Dictionary in resp.get("lines", []):
			if String(l.get("kind", "")) == "place" and not String(l.get("text", "")) in pool:
				hit = String(l["text"])
		_ok(not resp.is_empty() and String(resp.get("speaker", "")) == ad.name and hit != "",
			"seed %d: talk to %s (%s) opens with something of their own: \"%s\"" % [s, ad.name, ad.r.get("role", ""), hit])
		var rr := talk.choose("topic:rumours")
		var more := 0
		for l: Dictionary in rr.get("lines", []):
			if String(l.get("text", "")) in pool:
				more += 1
		_ok(more >= 1, "seed %d: \"Rumours?\" adds %d more lines of the place and its neighbours" % [s, more])
		_ok(sc.agent(ad.key).held, "seed %d: the resident stops while the talk is open" % s)
		talk.close()
		_ok(not sc.agent(ad.key).held, "seed %d: and goes back to their day once it shuts" % s)
		talk.get_parent().remove_child(talk)
		talk.free()
		# The viewer leaves: back to data, every rig gone.
		v.position = Vector3(c.x + 5000.0, 0.0, c.y + 5000.0)
		d.tick(0.05)
		var rigs_left := 0
		for ch in sc.get_children():
			rigs_left += ch.get_child_count()
		_ok(sc.counts["live"] == 0 and sc.drawn_agents().is_empty() and rigs_left == 0 and sc.get_child_count() == 0,
			"seed %d: the viewer leaves: data only again, 0 drawn, no rig nodes left" % s)
		_free(d, w)
	_ok(not needed.is_empty(), "planted: a net without links leaves walkers off the streets (%s)" % ", ".join(needed))

	# Notables keep their Chronicle person id, in the cast and in the talk's PersonStore.
	var design1 := RegionDesign.new()
	design1.setup(bel, 1, D.make_plan(1, [], 0, {}), true)
	var r0: Dictionary = design1.settlement_recs[0]
	var sid := int(r0.get("settlement_id", 0))
	if sid == 0:
		sid = 77
		r0["settlement_id"] = sid
	var chron := FakeChronicle.new()
	chron.rows = [{"id": 9001, "name": "Notable One", "role": "smith", "residence": sid, "age": 44},
		{"id": 9002, "name": "Elsewhere Two", "role": "farmer", "residence": sid + 1000, "age": 30}]
	var ses := FakeSession.new()
	ses.chronicle = chron
	var fv := FakeValley.new()
	fv.session = ses
	root.add_child(fv)
	var wn := _world(design1)
	var dn := _director(wn, 12.0 * 60.0, fv)
	var notable := {}
	var elsewhere := false
	for r: Dictionary in dn.settlements.towns[0].cast["residents"]:
		if int(r["person"]) == 9001:
			notable = r
		elsewhere = elsewhere or int(r["person"]) == 9002
	_ok(not notable.is_empty() and notable["name"] == "Notable One" and not elsewhere, "a notable of the settlement is cast with their Chronicle id; one of another settlement is not")
	var talk2 := SettlementTalk.new()
	talk2.crowd_override = dn.settlements
	root.add_child(talk2)
	talk2.mount(0, null, null)
	(wn.players[0] as Viewer).position = Vector3(Vector2(r0["pos"]).x, 0.0, Vector2(r0["pos"]).y)
	dn.tick(0.05)
	var bk := talk2.book(dn.settlements.towns[0])
	var st: Object = bk["store"]
	var pid := int(st.call(&"person_by_key", StringName(String(notable.get("id", "")))))
	_ok(pid != 0 and int(((st.get(&"extra") as Dictionary)[pid] as Dictionary).get("chronicle_person", 0)) == 9001 and st.call(&"display_name", pid) == "Notable One",
		"the talk's PersonStore keeps the notable's name and Chronicle person id")
	talk2.get_parent().remove_child(talk2)
	talk2.free()
	_free(dn, wn)
	fv.get_parent().remove_child(fv)
	fv.free()

	# Region off (Belorgard): no SettlementCrowd, no talk node.
	var wb := _world(null)
	var db := _director(wb, 10.0 * 60.0)
	_ok(db.settlements == null and db.get_node_or_null("SettlementCrowd") == null, "region off: the AiDirector builds no SettlementCrowd")
	var fv2 := FakeValley.new()
	root.add_child(fv2)
	_ok(SettlementTalk.crowd_of(fv2) == null and fv2.get_node_or_null(SettlementTalk.NODE_NAME) == null,
		"region off: the interact hook finds no crowd and makes nothing")
	fv2.get_parent().remove_child(fv2)
	fv2.free()
	_free(db, wb)

	# Cloud WE: the look at the sky with no valley at all, and with one that has no slot.
	for host: Node in [null, Node.new()] as Array[Node]:
		var d := AiDirector.new()
		d.valley = host
		var we := WeWeatherLife.new()
		we.director = d
		we.read(true)
		we.answer(1)
		d.free()
		if host != null:
			host.free()
	_ok(_errors.n == 0, "the whole suite without one script error (%d) %s" % [_errors.n, _errors.first])
	var fault := ErrCount.new()                     # (a true one would be printed, and the runner counts what is printed)
	fault._log_error("read", "we_weather_life.gd", 121, "int(null)", "", false, Logger.ERROR_TYPE_SCRIPT, [] as Array[ScriptBacktrace])
	_ok(fault.n == 1, "planted: a script error is counted")
	print("PASS" if fails == 0 else "FAILED (%d)" % fails)
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
