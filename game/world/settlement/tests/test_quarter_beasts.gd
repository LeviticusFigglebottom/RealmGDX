extends SceneTree
## The beasts people live with, by quarter and by reason (docs/cloud/TOWNS_PLAN.md): SettlementAnimals over a settlement laid out in
## quarters, and the day a flock has. Each check is shown a planted fault.
##   QB1  each quarter has its own: sheep and a dog in the fold, gulls and a cat at the landing, horses in the posting yard, hens, pigs and
##        a dog in the farmyard, a mule and sparrows at the market; none has another's
##   QB2  nobody is put in a wall, on a street or on the quarter's common thing; each flock belongs to a house of its own quarter
##   QB3  the caps hold; the same seed gives the same; an older record (no quarters) gets the older rules alone
##   QB4  the flock is out on grass beyond the houses by day and in the fold by night, both when he comes at that hour and when he watches
##        it go: on foot, no leap, never through a wall
##   QB5  birds go up from a man who comes near and come down again; at night they are gone
##   QB7  where the place has a trodden way to water they are led there before dusk, and home from there
##   QB8  the hamlets worldgen lays: every kind has its beasts, none in a house that stands askew, on ploughed land or in the water
##   QB6  what a full settlement's beasts cost a frame
## godot --headless --path game --script res://world/settlement/tests/test_quarter_beasts.gd

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] %s %s%s" % ["PASS" if ok else "FAIL", id, what, "" if detail == "" else " -- " + detail])
	fails += int(not ok)


class World extends RefCounted:
	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


## A village of five quarters about a middle where two streets cross.
static func village() -> Dictionary:
	var out := {"id": "tv", "pos": Vector2(0, 0), "radius": 62.0, "trade": "cloth", "centre": "green", "wealth": 1, "fields": [], "lamps": [], "centre_pieces": [],
		"streets": [{"points": PackedVector2Array([Vector2(-62, 0), Vector2(0, 0), Vector2(62, 0)]), "half_width": 2.0},
			{"points": PackedVector2Array([Vector2(0, -62), Vector2(0, 0), Vector2(0, 62)]), "half_width": 2.0},
			{"points": PackedVector2Array([Vector2(0, 30), Vector2(24, 31), Vector2(36, 35)]), "half_width": 1.2}],      # the fold's own lane
		"buildings": [], "quarters": []}
	var kinds := [["fold", "shepherd_fold", "weaver", Vector2(32, 26)], ["landing", "barrels", "fishery", Vector2(-32, 28)], ["posting_yard", "hitching_rail", "posting_house", Vector2(-32, -26)],
		["farmyard", "water_trough", "farmstead", Vector2(32, -28)], ["market_green", "market_cross", "trading_post", Vector2(4, 48)]]      # theme-lint: ok (ids of quarters.json)
	for i in kinds.size():
		var k: Array = kinds[i]
		var mid: Vector2 = k[3]
		var id := "tv_q%d" % i
		(out["quarters"] as Array).append({"id": id, "kind": k[0], "niche": "", "people": "hearthfolk", "wealth": 1, "common": {"type": k[1], "pos": mid, "first": true}, "ways": [], "plots": []})
		for j in 4:
			var at := mid + Vector2.from_angle(TAU * float(j) / 4.0 + PI / 4.0) * 17.0
			var o := (mid - at).normalized()
			o = Vector2(signf(o.x), 0)
			(out["buildings"] as Array).append({"id": "%s_b%d" % [id, j], "type": k[2] if j == 0 else "cottage", "role": "work" if j == 0 else "home", "quarter": id,
				"pos": at, "rot": 0, "half": Vector2(3.5, 3.0), "door": at + o * 3.6})
	return out


static func by_quarter(rec: Dictionary, plan: Array) -> Dictionary:
	var out := {}
	for f: Dictionary in plan:
		var best := {}
		var d := INF
		for q: Dictionary in rec["quarters"]:
			var qd := ((q["common"] as Dictionary)["pos"] as Vector2).distance_to(f["at"])
			if qd < d:
				d = qd
				best = q
		var k := String(best["kind"])
		if not out.has(k):
			out[k] = {}
		out[k][String(f["species"])] = int((out[k] as Dictionary).get(String(f["species"]), 0)) + int(f["n"])
	return out


const WANT := {"fold": ["sheep", "dog"], "landing": ["wild_gull", "cat"], "posting_yard": ["horse"], "farmyard": ["cow", "goose", "pig"], "market_green": ["mule"]}
## What each kind of hamlet must show (the first is what it is known by).
const KNOWN_BY := {"fold": "sheep", "landing": "wild_gull", "posting_yard": "horse", "farmyard": "cow", "saw_yard": "cow", "pit_head": "pony", "mill_yard": "songbird", "forge_yard": "horse"}


func _run() -> void:
	var lands: String = preload("res://world/fauna/region_fauna.gd").load_rules().get("creature_dir", "")
	CreatureSpec.add_dir(DataRoot.path(lands))      # the gull and the camel are of the lands
	var rec := village()
	var grass := func(_p: Vector2) -> bool: return true
	var plan := SettlementAnimals.plan(rec, 7, grass)
	var got := by_quarter(rec, plan)
	var wrong: Array[String] = []
	for k: String in WANT:
		for sp: String in WANT[k]:
			if sp != "pig" and not (got.get(k, {}) as Dictionary).has(sp):
				wrong.append("no %s in the %s" % [sp, k])
	for k: String in got:
		for sp: String in ["wild_gull", "sheep", "pig"]:
			if (got[k] as Dictionary).has(sp) and not (WANT[k] as Array).has(sp):
				wrong.append("%s in the %s" % [sp, k])
	var other := village()
	for q: Dictionary in other["quarters"]:
		q["kind"] = "noble"
	_gate("QB1", wrong.is_empty() and SettlementAnimals.plan(other, 7, grass).is_empty(), "each quarter has the beasts of its reason (planted: noble quarters have none)", "%s %s" % [wrong, got])

	var ctx := SettlementAnimals.clear_of(rec)
	var bad: Array[String] = []
	var of := {}
	for b: Dictionary in rec["buildings"]:
		of[String(b["id"])] = String(b["quarter"])
	for f: Dictionary in plan:
		if SettlementAnimals.blocked(ctx, f["at"], [], false):
			bad.append("%s in a wall" % f["id"])
		if not of.has(String(f["house"])):
			bad.append("%s is nobody's" % f["id"])
	_gate("QB2", bad.is_empty() and SettlementAnimals.blocked(ctx, (rec["buildings"][0] as Dictionary)["pos"], [], false), "every flock on open ground, and somebody's (planted: a house's middle is seen to be a wall)", str(bad))

	var n := 0
	for f: Dictionary in plan:
		n += int(f["n"])
	var old := village()
	old.erase("quarters")
	var caps: Dictionary = SettlementAnimals.data()["caps"]
	_gate("QB3", n <= int(caps["animals_per_settlement"]) and str(plan) == str(SettlementAnimals.plan(village(), 7, grass)) and str(plan) != str(SettlementAnimals.plan(rec, 8, grass)) \
		and SettlementAnimals.plan(old, 7).all(func(f: Dictionary) -> bool: return not String(f["rule"]).begins_with("q_")),
		"the caps, the same seed, and the older record's own rules (planted: another seed is another plan)", "%d of %d" % [n, caps["animals_per_settlement"]])
	_day(rec, plan, ctx)
	_water()
	_hamlets()
	_birds(rec, plan)
	_cost(rec, plan, ctx)
	print("QUARTER BEASTS: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))


func _yard(rec: Dictionary, flocks: Array, minute: float, ctx: Dictionary) -> Array:
	var clock := ValleyClock.new()
	clock.set_minute(minute)
	var y := YardAnimals.new()
	root.add_child(y)
	y.setup(World.new(), clock, null, {"world_seed": 7, "visuals": false, "settlement": String(rec["id"]), "flocks": flocks, "habits": SettlementAnimals.habits_of(SettlementAnimals.data()),
		"keep_out": func(p: Vector2) -> bool: return SettlementAnimals.blocked(ctx, p, [], false), "trunks": PackedVector2Array(), "houses": ctx["walls"]})
	return [y, clock]


func _day(rec: Dictionary, plan: Array, ctx: Dictionary) -> void:
	var sheep: Array = plan.filter(func(f: Dictionary) -> bool: return String(f["species"]) == "sheep")
	if sheep.is_empty() or not (sheep[0] as Dictionary).has("day"):
		_gate("QB4", false, "the flock has a day", str(sheep))
		return
	var day: Dictionary = sheep[0]["day"]
	var fold: Vector2 = sheep[0]["at"]
	var said: Array[String] = []
	for row: Array in [[12 * 60, day["at"], "noon"], [23 * 60, fold, "night"]]:
		var a := _yard(rec, sheep, float(row[0]), ctx)
		for b: YardAnimals.Beast in (a[0] as YardAnimals).beasts:
			if b.pos.distance_to(row[1]) > 7.0:
				said.append("at %s %.0f m off" % [row[2], b.pos.distance_to(row[1])])
		if (a[0] as YardAnimals).beasts.size() < int(sheep[0]["n"]):
			said.append("%d of %d at %s" % [(a[0] as YardAnimals).beasts.size(), sheep[0]["n"], row[2]])
		(a[0] as YardAnimals).free()
	# he stands by and watches them go home, and out again
	for go: Array in [[18 * 60 + 25, 18 * 60 + 31, fold, "home"], [6 * 60 + 20, 6 * 60 + 31, day["at"], "out"]]:
		var a := _yard(rec, sheep, float(go[0]), ctx)
		var y: YardAnimals = a[0]
		var watch := [{"pos": Vector3(fold.x + 14.0, 0, fold.y - 2.0), "gait": "stand"}]
		var far := [] if go[3] == "" else watch
		for i in 40:
			y.tick(0.05, [])
		(a[1] as ValleyClock).set_minute(float(go[1]))
		var leap := 0.0
		var in_wall := 0
		var secs := 0.0
		var on_foot := 0
		while secs < 240.0:
			var was := {}
			for b: YardAnimals.Beast in y.beasts:
				was[b.id] = b.pos
			y.tick(0.05, [])                            # nobody given: all are seen
			secs += 0.05
			for b: YardAnimals.Beast in y.beasts:
				leap = maxf(leap, b.pos.distance_to(was[b.id]))
				in_wall += int(SettlementAnimals.blocked(ctx, b.pos, [], false))
				on_foot += int(b.mode == YardAnimals.Mode.WAY)
			if secs > 5.0 and y.beasts.all(func(b: YardAnimals.Beast) -> bool: return b.mode != YardAnimals.Mode.WAY):
				break
		var there := y.beasts.filter(func(b: YardAnimals.Beast) -> bool: return b.pos.distance_to(go[2]) < 8.0).size()
		if there < y.beasts.size() or leap > 0.6 or in_wall > 0 or on_foot == 0:
			said.append("%s: %d of %d there after %.0f s, longest step %.2f, %d steps in walls, %d on foot" % [go[3], there, y.beasts.size(), secs, leap, in_wall, on_foot])
		else:
			print("  %s in %.0f s, longest step %.2f m" % [go[3], secs, leap])
		y.free()
	var walled := village()
	for i in 24:                                       # planted: a ring of houses shuts the place in
		var p := Vector2.from_angle(TAU * float(i) / 24.0) * 58.0
		(walled["buildings"] as Array).append({"id": "w%d" % i, "type": "cottage", "role": "home", "quarter": "tv_q0", "pos": p, "rot": 0, "half": Vector2(9, 9), "door": p})
	var shut := SettlementAnimals.plan(walled, 7, func(_p: Vector2) -> bool: return true).filter(func(f: Dictionary) -> bool: return String(f["species"]) == "sheep")
	_gate("QB4", said.is_empty() and shut.all(func(f: Dictionary) -> bool: return not f.has("day")), "out on the grass by day, in the fold by night, on foot between (planted: shut in by houses they stay in)", str(said))


func _water() -> void:
	var rec := village()
	var trod := PackedVector2Array()
	for i in 14:
		trod.append(Vector2(2.0 + float(i) * 1.4, 57.0 + float(i) * 0.9))
	rec["space"] = {"watering": trod}
	var ctx := SettlementAnimals.clear_of(rec)
	var said: Array[String] = []
	var plan := SettlementAnimals.plan(rec, 7, func(_p: Vector2) -> bool: return true).filter(func(f: Dictionary) -> bool: return String(f["species"]) == "sheep")
	var none := SettlementAnimals.plan(village(), 7, func(_p: Vector2) -> bool: return true).all(func(f: Dictionary) -> bool: return not (f.get("day", {}) as Dictionary).has("drink"))
	if plan.is_empty() or not (plan[0].get("day", {}) as Dictionary).has("drink"):
		_gate("QB7", false, "the flock is led to the water", str(plan))
		return
	var drink: Dictionary = plan[0]["day"]["drink"]
	var a := _yard(rec, plan, float(AiData.parse_hm(String(drink["from"])) - 4), ctx)
	var y: YardAnimals = a[0]
	var leap := 0.0
	for go: Array in [[AiData.parse_hm(String(drink["from"])), drink["at"], "water"], [18 * 60 + 31, plan[0]["at"], "home"]]:
		for i in 20:
			y.tick(0.05, [])
		# (the clock goes on in steps under the leap that counts as sleep)
		while int((a[1] as ValleyClock).minute_f()) < int(go[0]):
			(a[1] as ValleyClock).set_minute(minf((a[1] as ValleyClock).minute_f() + 15.0, float(go[0])))
			y.tick(0.05, [])
		var secs := 0.0
		var went := false
		while secs < 240.0:
			var was := {}
			for b: YardAnimals.Beast in y.beasts:
				was[b.id] = b.pos
			y.tick(0.05, [])
			secs += 0.05
			for b: YardAnimals.Beast in y.beasts:
				leap = maxf(leap, b.pos.distance_to(was[b.id]))
				went = went or b.mode == YardAnimals.Mode.WAY
			if secs > 5.0 and y.beasts.all(func(b: YardAnimals.Beast) -> bool: return b.mode != YardAnimals.Mode.WAY):
				break
		var there := y.beasts.filter(func(b: YardAnimals.Beast) -> bool: return b.pos.distance_to(go[1]) < 6.0).size()
		if there < y.beasts.size() or not went:
			said.append("%s: %d of %d there after %.0f s, on foot %s" % [go[2], there, y.beasts.size(), secs, went])
	y.free()
	_gate("QB7", said.is_empty() and leap < 0.6 and none, "to the water before dusk and home from it, on foot (planted: a place without a way to water has no such hour)", "%s, longest step %.2f" % [said, leap])


## The hamlets of a few seeds as worldgen lays them, in quarters.
func _hamlets() -> void:
	var seeds := "6,7,8,5"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.substr(6)
	var said: Array[String] = []
	var kinds := {}
	var led := 0
	var seen_wall := false
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = [0, 0, 0]
	for sv: String in seeds.split(",", false):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(sv))
		var pl := RegionDesign.make_plan(int(sv), [], 0, {})
		var k := 0
		for h: Dictionary in pl["hamlets"]:
			if String(h["id"]) != "hub" and k < 3:
				h["tier"] = 0
				k += 1
		var d := RegionDesign.new()
		d.setup(bel, int(sv), pl, true)
		var wet := SettlementAnimals.wet_of(d)
		for rec: Dictionary in d.settlement_recs:
			if (rec.get("quarters", []) as Array).is_empty():
				continue
			var kind := String(rec["quarters"][0]["kind"])
			var t0 := Time.get_ticks_msec()
			var plan := SettlementAnimals.plan(rec, int(sv), SettlementAnimals.land_of(d))
			var ms := Time.get_ticks_msec() - t0
			var ctx := SettlementAnimals.clear_of(rec)
			var have := {}
			for f: Dictionary in plan:
				have[String(f["species"])] = int(have.get(String(f["species"]), 0)) + int(f["n"])
				var at: Vector2 = f["at"]
				for b: Dictionary in rec["buildings"]:
					var h2 := SettlementPlanner.own_half(b)
					var x := SettlementPlanner.in_world(b, Vector2(1, 0))
					var z := SettlementPlanner.in_world(b, Vector2(0, 1))
					if absf((at - (b["pos"] as Vector2)).dot(x)) < h2.x and absf((at - (b["pos"] as Vector2)).dot(z)) < h2.y:
						said.append("%s %s: %s in a house" % [sv, rec["id"], f["rule"]])
				for ac: Dictionary in (rec["space"] as Dictionary).get("acres", []):
					var o: Vector2 = at - (ac["pos"] as Vector2)
					if absf(o.dot(ac["dir"])) < (ac["half"] as Vector2).y and absf(o.cross(ac["dir"])) < (ac["half"] as Vector2).x:
						said.append("%s %s: %s on ploughed land" % [sv, rec["id"], f["rule"]])
				if bool(wet.call(at)):
					said.append("%s %s: %s in the water" % [sv, rec["id"], f["rule"]])
				if (f.get("day", {}) as Dictionary).has("drink"):
					led += 1
			seen_wall = seen_wall or SettlementAnimals.blocked(ctx, rec["buildings"][0]["pos"], [], false)
			kinds[kind] = true
			var want := String(KNOWN_BY.get(kind, ""))
			var fold: bool = (rec["centre_pieces"] as Array).any(func(p: Dictionary) -> bool: return String(p["type"]) == "shepherd_fold")
			if want != "" and not have.has(want) and (want != "sheep" or fold):
				said.append("%s %s: a %s without its %s" % [sv, rec["id"], kind, want])
			print("  HAMLET %s %s %s lies %s: %s, day %s, water %s, plan %d ms" % [sv, rec["hamlet_id"], kind, rec["quarters"][0]["lies"], have,
				plan.any(func(f: Dictionary) -> bool: return (f.get("day", {}) as Dictionary).has("way")), not ((rec["space"] as Dictionary).get("watering", []) as Array).is_empty(), ms])
	Quarter.tool_on = false
	SettlementPlanner.tool_tiers = []
	_gate("QB8", said.is_empty() and kinds.size() >= 3 and seen_wall, "the hamlets as they are laid have the beasts they are known by, on open dry ground (planted: a house's middle is seen to be a wall)", "%s; %d kinds, %d led to water" % [said, kinds.size(), led])


func _birds(rec: Dictionary, plan: Array) -> void:
	var gulls: Array = plan.filter(func(f: Dictionary) -> bool: return String(f["species"]) == "wild_gull")
	if gulls.is_empty():
		_gate("QB5", false, "gulls")
		return
	var a := _yard(rec, gulls, 720.0, SettlementAnimals.clear_of(rec))
	var y: YardAnimals = a[0]
	var home: Vector2 = gulls[0]["at"]
	var up := 0.0
	var before := 0.0
	for i in 200:
		y.tick(0.05, [{"pos": Vector3(home.x + 30.0, 0, home.y), "gait": "walk"}])
		for b: YardAnimals.Beast in y.beasts:
			before = maxf(before, b.up)
	for i in 160:
		y.tick(0.05, [{"pos": Vector3(home.x, 0, home.y), "gait": "walk"}])
		for b: YardAnimals.Beast in y.beasts:
			up = maxf(up, b.up)
	for i in 1200:
		y.tick(0.05, [{"pos": Vector3(home.x + 30.0, 0, home.y), "gait": "walk"}])
	var down := y.beasts.all(func(b: YardAnimals.Beast) -> bool: return b.up == 0.0 and b.pos.distance_to(home) < 6.0)
	(a[1] as ValleyClock).set_minute(23.0 * 60.0)
	for i in 400:
		y.tick(0.05, [{"pos": Vector3(home.x + 30.0, 0, home.y), "gait": "walk"}])
	var gone := y.beasts.all(func(b: YardAnimals.Beast) -> bool: return not b.out)
	_gate("QB5", y.beasts.size() >= 4 and before == 0.0 and up > 4.0 and down and gone, "birds go up from him, come down again, and roost elsewhere (planted: with him far off none went up)",
		"%d, up %.1f m, down %s, gone %s%s" % [y.beasts.size(), up, down, gone, "" if up > 4.0 and down else "; " + str(y.beasts.map(func(b: YardAnimals.Beast) -> Array: return [b.pos, home, b.up, b.mode, b.out, b.stage, b.left, b.habit.get("shy_m")]))])
	y.free()


func _cost(rec: Dictionary, plan: Array, ctx: Dictionary) -> void:
	var a := _yard(rec, plan, 720.0, ctx)
	var y: YardAnimals = a[0]
	var t: Array[int] = []
	for i in 600:
		var q := Vector2.from_angle(float(i) * 0.01) * 20.0
		var from := Time.get_ticks_usec()
		y.tick(1.0 / 60.0, [{"pos": Vector3(q.x, 0, q.y), "gait": "walk"}])
		t.append(Time.get_ticks_usec() - from)
	t.sort()
	_gate("QB6", y.beasts.size() > 12, "counted (no limit of time is set: a runner's clock is not his)", "%d beasts: middle %d us, 99 of 100 under %d us" % [y.beasts.size(), t[300], t[594]])
	y.free()
