extends SceneTree
## Who is on the roads near him is looked at one road a frame, not all in one (RoadLife._go_round), and the whole list takes the place
## of the last one:
##   RR1  whenever a round is whole its list is what the old way gives between the moment it was begun and this one: the same parties on
##        the same roads, doing the same, in the same places; for one who stands, walks, and rides as fast as a horse
##   RR2  no frame looks at more than its share of the roads
##   RR3  nobody near leaps: from frame to frame no party goes farther than with every road looked at in one frame
##   RR4  after hours slept and after he is set down elsewhere the next look is whole in its own frame
##   RRp  PLANTED: who was found early in a round stands still till it is whole: RR1's look finds it
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/roadlife/test_road_round.gd

const LJ := preload("res://tests/life/life_journey.gd")
const OFF_M := 0.12                  # (a frame's walk, and a rider's)

var fails := 0
var v: LivingValley
var rl: RoadLife
var pa: Node3D


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Along the roads for `frames` at `mps`, starting `from_m` along each: what the rounds gave against the old way.
func _along(mps: float, frames: int) -> Dictionary:
	var g := {"rounds": 0, "parties": 0, "missing": [], "off": 0.0, "most": 0, "share": 0, "leap": 0.0}
	var dt := 1.0 / 60.0
	var no := 0
	for id: String in rl.roads(v):
		no += 1
		if no % 3 != 0:
			continue
		var r: Dictionary = rl.roads(v)[id]
		var begun := {}
		var s := 0.3 * float(r["len"])
		var was_near: Array = rl._near
		var was := {}
		for f in frames:
			s += mps * dt
			var at: Vector2 = rl.road_point(r, fposmod(s, float(r["len"])))["p"]
			pa.global_position = Vector3(at.x, float(v.world.ground_y_at(at.x, at.y)), at.y)
			var k0 := int(rl._round.get("k", 0))
			var n0 := int(rl._round.get("n", 0))
			var hold := pa.global_position
			await process_frame
			pa.global_position = hold
			if not rl._round.is_empty() and int(rl._round["k"]) == 1:
				begun = _old_way(hold)
			if not rl._round.is_empty() and n0 > 0 and int(rl._round["k"]) > k0:
				g.most = maxi(g.most, int(rl._round["k"]) - k0)
				g.share = maxi(g.share, ceili(n0 * dt / RoadLife.TICK_S))
			var now := {}
			for p: Dictionary in rl._near:
				now[p["sid"]] = p["pos"]
				if was.has(p["sid"]) and Vector2(p["pos"].x - hold.x, p["pos"].z - hold.z).length() < 90.0:
					g.leap = maxf(g.leap, (p["pos"] as Vector3).distance_to(was[p["sid"]]))
			was = now
			if is_same(rl._near, was_near):
				continue
			was_near = rl._near
			if f < 40:
				continue
			g.rounds += 1
			var now_so := _old_way(hold)
			for p: Dictionary in rl._near:
				g.parties += 1
				var best := INF
				for was_so: Dictionary in [begun, now_so]:
					var o: Dictionary = was_so.get(p["sid"], {})
					if not o.is_empty() and o["road"] == p["road"] and o["state"] == p["state"]:
						best = minf(best, Vector2(p["pos"].x - o["pos"].x, p["pos"].z - o["pos"].z).length())
				if best == INF:
					(g.missing as Array).append([p["sid"], p["road"], p["state"]])
				elif Vector2(p["pos"].x - hold.x, p["pos"].z - hold.z).length() < 185.0:
					g.off = maxf(g.off, best)
			for sid: String in now_so:
				if begun.has(sid) and rl.party(sid).is_empty() and Vector2(now_so[sid]["pos"].x - hold.x, now_so[sid]["pos"].z - hold.z).length() < 185.0:
					(g.missing as Array).append(["not found", sid])
	return g


func _old_way(at: Vector3) -> Dictionary:
	var out := {}
	for p: Dictionary in rl.parties_near(v, at, 210.0):
		out[p["sid"]] = p
	return out


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j: Dictionary = await LJ.begin(self, "road_round")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("RR0", false, "New Journey boots the valley", String(j.get("error", "")))
		quit(1)
		return
	v.session.game_session.config_overrides["travel.traffic_density"] = 3.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	pa = v.player_actor
	for i in 30:
		await process_frame
	var paces := {}
	for mps: float in [0.0, 1.6, 11.0]:
		paces[mps] = await _along(mps, 110)
	rl.one_a_frame = false
	var old := {}
	for mps: float in [1.6, 11.0]:
		old[mps] = await _along(mps, 110)
	rl.one_a_frame = true
	RoadLife.planted_no_walk = true
	var plant := await _along(1.6, 110)
	RoadLife.planted_no_walk = false
	var rounds := 0
	var parties := 0
	var off := 0.0
	var missing: Array = []
	var most_over := 0
	for mps: float in paces:
		var g: Dictionary = paces[mps]
		print("  %.1f m/s: %s" % [mps, str(g).left(300)])
		rounds += g.rounds
		parties += g.parties
		off = maxf(off, g.off)
		missing.append_array(g.missing)
		most_over = maxi(most_over, int(g.most) - int(g.share))
	_gate("RR1", rounds > 60 and parties > 100 and missing.is_empty() and off < OFF_M, "a whole round is what the old way gives that moment", "%d rounds, %d parties, %d wrong %s, %.3f m off at most" % [rounds, parties, missing.size(), str(missing.slice(0, 3)), off])
	_gate("RR2", most_over <= 0 and int(paces[1.6].most) >= 1, "a frame looks at its share of the roads and no more", "%d over; most %d" % [most_over, paces[1.6].most])
	_gate("RR3", float(paces[1.6].leap) <= float(old[1.6].leap) + 0.05 and float(paces[11.0].leap) <= float(old[11.0].leap) + 0.05, "nobody near leaps more than before", "walking %.3f (before %.3f), riding %.3f (before %.3f)" % [paces[1.6].leap, old[1.6].leap, paces[11.0].leap, old[11.0].leap])
	_gate("RRp", float(plant.off) >= OFF_M or not (plant.missing as Array).is_empty(), "PLANTED: standing still till the round is whole is found", "%.3f m" % plant.off)
	# hours pass; he is set down elsewhere
	var bad: Array = []
	for step in 4:
		if step % 2 == 0:
			ValleyOrientation.pass_minutes(v, 420)
		else:
			var ids: Array = rl.roads(v).keys()
			var r: Dictionary = rl.roads(v)[ids[(step * 3) % ids.size()]]
			var at: Vector2 = rl.road_point(r, float(r["len"]) * 0.6)["p"]
			pa.global_position = Vector3(at.x, float(v.world.ground_y_at(at.x, at.y)), at.y)
		rl._t_acc = RoadLife.TICK_S
		rl.on_valley_tick(v, 0.001)
		var here := {}
		for p: Dictionary in rl._near:
			here[p["sid"]] = true
		for p: Dictionary in rl.parties_near(v, pa.global_position, 185.0):
			if not here.has(p["sid"]):
				bad.append([step, p["sid"]])
	_gate("RR4", bad.is_empty(), "after hours slept or a leap the look is whole at once", str(bad.slice(0, 4)))
	print("ROAD ROUND: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	await LJ.finish(self, j)
	quit(fails)
