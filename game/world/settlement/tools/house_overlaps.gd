extends SceneTree
## Which houses of a journey's places stand in one another, and how deep; reads only.
##   godot --headless --path game --script res://world/settlement/tools/house_overlaps.gd -- [seeds=1,2,3] [revs=2,3] [preset=old_empire]
## Depth is the least way, in metres, one of the two would have to move. Rows of one terrace share their walls: a tenth is theirs.
## Also how often each place was planned (a town short of its houses is planned again, reaching farther).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	for rev: String in String(args.get("revs", "2,3")).split(",", false):
		var all := 0
		var houses := 0
		for sv: String in String(args.get("seeds", "1,2,3")).split(",", false):
			var got := _one(int(sv), int(rev), String(args.get("preset", "old_empire")))
			houses += got.x
			all += got.y
		print("OVERLAPS rev %s: %d pairs among %d houses" % [rev, all, houses])
	quit()


func _one(sv: int, rev: int, preset: String) -> Vector2i:
	var s := ValleySession.new()
	s.boot({"seed": sv, "jump_in_year": 2, "player_slots": [0], "preset": preset})
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
	var d := RegionDesign.new()
	d.country_rev = rev
	d.settlement_facts = given.get("facts", {})
	d.settlement_knobs = given.get("knobs", {})
	d.variant_of = given.get("variant_of", Callable())
	d.ruined = given.get("ruined", {})
	var laps := {}
	SettlementPlanner._Ctx.on_lap = func(what: String) -> void: laps[what] = int(laps.get(what, 0)) + 1
	d.setup(bel, s.world_seed, plan, true)
	SettlementPlanner._Ctx.on_lap = Callable()
	var out := Vector2i.ZERO
	for rec: Dictionary in d.settlement_recs:
		var bs: Array = rec["buildings"]
		out.x += bs.size()
		for i in bs.size():
			for k in range(i + 1, bs.size()):
				if SettlementCity.overlap(bs[i], bs[k]):
					out.y += 1
					print("IN rev %d seed %d %s %s: %s %s and %s %s, %.2f m, at %s and %s" % [rev, sv, rec["hamlet_id"], rec["tier"],
						bs[i]["type"], bs[i]["id"], bs[k]["type"], bs[k]["id"], depth(bs[i], bs[k]), bs[i]["pos"], bs[k]["pos"]])
	print("PLACES rev %d seed %d: %s | laps %s" % [rev, sv, ", ".join(d.settlement_recs.map(func(r: Dictionary) -> String: return "%s %s %d" % [r["hamlet_id"], r["tier"], (r["buildings"] as Array).size()])), laps])
	return out


static func depth(a: Dictionary, b: Dictionary) -> float:
	var row: bool = String(a.get("row", "")) != "" and a["row"] == b.get("row", "")
	var da: Vector2 = a["dir"] if row else SettlementPlanner.in_world(a, Vector2(0, 1))
	var db: Vector2 = b["dir"] if row else SettlementPlanner.in_world(b, Vector2(0, 1))
	var ha: Vector2 = a["wall_l"] if row else SettlementPlanner.own_half(a)
	var hb: Vector2 = b["wall_l"] if row else SettlementPlanner.own_half(b)
	var v := (b["pos"] as Vector2) - (a["pos"] as Vector2)
	var least := INF
	for ax: Vector2 in [da, Vector2(da.y, -da.x), db, Vector2(db.y, -db.x)]:
		least = minf(least, absf(da.dot(ax)) * ha.y + absf(da.cross(ax)) * ha.x + absf(db.dot(ax)) * hb.y + absf(db.cross(ax)) * hb.x - absf(v.dot(ax)))
	return least
