extends "res://tests/z/test_reach_evening.gd"
## Cloud U, 1 January (docs/cloud/u/WEEK.md): the plot's people and the war's riders stand in the town he is in, not in Belorgard. New Journey
## by its buttons, a place drawn by the seed; the stage of the plot is then SET (staged: test_plot_join plays the whole of it in Belorgard).
##   PE1  TownWays: the town's board stands among its houses, the road comes in just outside them, its inn has a door
##   PE2  the one who is to be won stands by this town's board, and E opens the page (planted: at Belorgard's board)
##   PE3  the plotters wait after dark where the road leaves this town's last houses (planted: by Belorgard's stone)
##   PE4  what is said of the place names this town, and no stone that is not there
##   PE5  a rider who is let wait stands by this town's inn
## Exit code = failures.
## Run: godot --headless --path game --script res://tests/plot/test_plot_elsewhere.gd [-- --seed=5]


func _run() -> void:
	print("== the plot, where it is not Belorgard ==")
	E = Eyes.new(self)
	opt["place"] = "drawn"
	if not _ok("PE0", "New Journey begins elsewhere", await _begin(), str(opt["place"])):
		quit(1)
		return
	v.enable_autosave = false
	await D.wait_ground()
	rec = SettlementPlanner.start_record(SettlementServices.design_of(v), String(opt["place"]))
	await D.frames(60)
	await _shut()
	await D.run_to(LJ.ground(v, Vector3(rec["pos"].x, 0.0, rec["pos"].y)))
	await D.frames(60)
	var mid: Vector2 = rec["pos"]
	var r := float(rec["radius"])
	var board := _flat(TownWays.board(v))
	var road := _flat(TownWays.road_in(v))
	_ok("PE1", "the board stands among the houses of %s" % rec["name"], board.distance_to(mid) < r, "%.0f m from its middle, radius %.0f" % [board.distance_to(mid), r])
	_ok("PE1", "the road comes in just outside them", road.distance_to(mid) > r and road.distance_to(mid) < r + 20.0, "%.0f m" % road.distance_to(mid))
	for other: Dictionary in SettlementServices.design_of(v).settlement_recs:      # every place of this country, not his alone
		var w := TownWays.way_out(SettlementServices.design_of(v), other)
		var d := w.distance_to(other["pos"])
		_ok("PE1", "so it does in %s, on a road" % other.get("name", "?"), absf(d - float(other.get("radius", 40.0)) - TownWays.OUTSIDE_M) < 1.5 and SettlementServices.design_of(v)._query_road_info(w.x, w.y).x < 1.0, "%.0f m, %.1f m off the road" % [d, SettlementServices.design_of(v)._query_road_info(w.x, w.y).x])
	var L := PlotLife.of(v)
	var who := _people()
	if not _ok("PE2", "the Chronicle has people to stand there", who.size() >= 3, str(who.size())):
		quit(1)
		return
	for planted: bool in [false, true]:
		TownWays.planted_belorgard = planted
		var at := await _staged(L, "task", who)
		var far := at.distance_to(board) if at != Vector2.INF else INF
		if planted:
			_ok("PE2", "planted: he stands at Belorgard's board", far > 200.0, "%.0f m off" % far)
		elif _ok("PE2", "whoever is to be won stands by the board of %s" % rec["name"], far < 12.0, "%.0f m off" % far):
			await D.run_to(Vector3(at.x, 0.0, at.y), LJ.ground(v, Vector3(at.x, 0.0, at.y)), 1.4)
			var b := L._body("task")
			_ok("PE2", "and E opens the page with them", b != null and not L.interact_candidates(v, v.player_actor.global_position, Vector3.FORWARD).is_empty(), D.prompt())
		at = await _staged(L, "meet", who)
		far = at.distance_to(road) if at != Vector2.INF else INF
		if planted:
			_ok("PE3", "planted: they wait by Belorgard's stone", far > 200.0, "%.0f m off" % far)
		else:
			_ok("PE3", "the plotters wait where the road leaves %s" % rec["name"], far < 12.0, "%.0f m off" % far)
	TownWays.planted_belorgard = false
	var said := [PlotLife._there(v, "meet.told"), PlotLife._there(v, "meet.missed"), PlotLife._there(v, "journal.meet", {"name": "x"})]
	_ok("PE4", "what is said of the place names %s and no stone" % rec["name"], said.all(func(t: String) -> bool: return t.contains(String(rec["name"])) and not t.contains("stone") and not t.contains("{")), str(said))
	var m := ValleyWarCampaign.of(v).messenger
	var inn := TownWays.inn(v)
	if inn.is_empty():
		print("    (no inn in this place)")
	else:
		var p := m._new_person("call", "x")
		_ok("PE5", "a rider who waits stands by the inn of %s" % rec["name"], _flat(m._inn_spot(p)).distance_to(_flat(inn["door"])) < 12.0, "%.0f m" % _flat(m._inn_spot(p)).distance_to(_flat(inn["door"])))
	print("plot_elsewhere: %d/%d checks pass" % [_checks - _fails, _checks])
	await D.finish()
	quit(1 if _fails > 0 else 0)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _people() -> Array:
	var out: Array = []
	for n: Dictionary in v.session.chronicle.call(&"get_notables", int(rec["settlement_id"])):
		out.append(int(n.get("id", 0)))
	return out


## Sets the stage and the hour, and lets the frame's own look place them: where the first of them stands.
func _staged(L: PlotLife, stage: String, who: Array) -> Vector2:
	var t := PlotThread.of(v.session).slot(v.local_slot)
	var now := int(v.session.chronicle.call(&"get_tick"))
	var h := PlotThread.hour_of(now)
	var from := PlotThread.FROM_H if stage == "task" else PlotThread.DARK_FROM_H
	t.merge({"stage": stage, "plot": 0, "member": false, "target": who[0], "by": who[1], "due": now, "until": now + 100000}, true)
	L.bodies.clear()
	L._people = who.slice(0, 3).map(func(id: int) -> Dictionary: return {"person": id, "player": false})
	L._tick = now + posmod(from + 1 - h, 24) * 60             # the look's own hour: the town's clock stands where it is
	L._town = int(v.session.active_settlement_id)
	L._sync_bodies(v)
	var b := L._body(stage)
	return _flat(b.pos) if b != null else Vector2.INF
