extends SceneTree
## Site dungeon plans (docs/slice/site-dungeons/PLAN_FORMAT.md): every kind of data/themes/fantasy/dungeons/kinds.json
## plans for SEEDS seeds at every depth tier without a lint violation (solvable, no softlock, every room reached, the
## boss behind every spine lock, secrets hidden, a shortcut out, geometry inside the level and clear, corridors of
## different edges apart), the same record gives the same digest, a different seed a different plan, neighbouring
## seeds never give the same first level and each kind takes many shapes, tiers grow the dungeon, and the dungeon.*
## knobs change what is planned. Plan level only (no voxels): see test_site_dungeon_build.gd for the voxel gates.
## godot --headless --path game --script res://world/dungeons/tests/test_site_dungeon_plan.gd [-- --seeds N --kinds a,b]

var _pass := 0
var _fail := 0
var SEEDS := 200
var only := PackedStringArray()          # these kinds alone (none named: all)


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		SEEDS = int(args[i + 1])
	var k := args.find("--kinds")
	if k >= 0 and k + 1 < args.size():
		only = args[k + 1].split(",", false)
	call_deferred("_run")


func _rec(kind: String, seed: int, tier: int, biome := "mixed_forest") -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "d%d" % seed, seed = seed, kind = kind, tier = tier, biome = biome}).merged({"fits": true} if OS.get_cmdline_user_args().has("--new") else {}, true)      # --new: a place of a new journey, its lord's hall made for him (LordHalls)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== SITE DUNGEON PLANS ===")
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	_ok("D0", not RU.is_empty() and not TH.is_empty(), "rules and theme kinds load")
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	if not only.is_empty():
		kinds = kinds.filter(func(x: String) -> bool: return only.has(x))
		_ok("D1", kinds.size() == only.size(), "every kind asked for is there", str(kinds))
	var sig_by_kind := {}
	for kind: String in kinds:
		var bad := 0
		var first_bad := ""
		var rooms_by_tier := {}
		var t_kind := Time.get_ticks_msec()
		for s in SEEDS:
			var tier := 1 + (s % 6)
			var p := SiteDungeonPlanner.plan(_rec(kind, 1000 + s * 7919, tier), knobs, RU, TH)
			var l := SiteDungeonLint.lint(p, RU)
			if not bool(l.ok):
				bad += 1
				if first_bad == "":
					first_bad = "seed %d tier %d: %s" % [1000 + s * 7919, tier, str((l.violations as Array).slice(0, 4))]
			# cloud DB: a den (size band below tier 1, 2-3 rooms: test_db_kinds K2) is not a tier-1 hold; the growth
			# check reads the holds and delves only
			if String(p.get("size", "")) != "den":
				rooms_by_tier[tier] = (rooms_by_tier.get(tier, []) as Array) + [int(p.stats.rooms)]
		_ok("K:%s" % kind, bad == 0, "%d seeds x tiers 1-6 lint clean" % SEEDS, first_bad if bad > 0 else "%d ms" % (Time.get_ticks_msec() - t_kind))
		# planted: an open way beside a locked door is told
		var p0 := SiteDungeonPlanner.plan(_rec(kind, 1000 + 2 * 7919, 3), knobs, RU, TH)
		var told := false
		var lk0: Dictionary = {}
		for lock: Dictionary in p0.mission.get("locks", []):
			for L0: Dictionary in p0.levels:
				for e0: Dictionary in (L0.edges as Array).duplicate():
					if lk0.is_empty() and String(e0.id) == String(lock.edge):
						lk0 = lock
						var by := e0.duplicate(true)
						by.id = "beside"
						by.lock = ""
						by.kind = "open"
						(L0.edges as Array).append(by)
		for told_v: Variant in SiteDungeonLint.lint(p0, RU).violations:
			told = told or not lk0.is_empty() and String(told_v) == "LOCK_GONE_ROUND:%s" % lk0.id
		_ok("G:%s" % kind, told or lk0.is_empty(), "planted: an open way beside lock %s is told" % lk0.get("id", "(no lock in this one)"))
		var means := []
		for t in range(1, 7):
			var a: Array = rooms_by_tier.get(t, [0])
			var sum := 0
			for x: int in a:
				sum += x
			means.append(sum / maxi(a.size(), 1))
		var grows := true
		for t in range(1, 6):
			if int(means[t]) < int(means[t - 1]):
				grows = false
		var scale := float((TH.kinds[kind] as Dictionary).get("room_scale", 1.0))
		_ok("T:%s" % kind, grows and int(means[0]) >= 4 and int(means[4]) >= int(40 * scale), "rooms grow with tier (mean rooms t1..t6)", str(means))
		# determinism and seed sensitivity
		var a1 := SiteDungeonPlanner.plan(_rec(kind, 4242, 3), knobs, RU, TH)
		var a2 := SiteDungeonPlanner.plan(_rec(kind, 4242, 3), knobs, RU, TH)
		var b1 := SiteDungeonPlanner.plan(_rec(kind, 4243, 3), knobs, RU, TH)
		_ok("S:%s" % kind, a1.digest == a2.digest and a1.digest != b1.digest, "same record same digest, next seed differs")
		if not sig_by_kind.has(String(a1.style)):
			sig_by_kind[String(a1.style)] = _signature(a1)
	# no two seeds give the same place: for each kind at tiers 2..5, 24 consecutive seeds, the first level's layout
	# (rooms, degrees, grid cells and links, room boxes to the metre) differs between every pair of neighbouring
	# seeds, and its pure topology (rooms, degrees, grid cells and links) takes at least 8 shapes
	for kind: String in kinds:
		var worst := ""
		var ok := true
		var line := []
		for tier in range(2, 6):
			var topo := {}
			var same := 0
			var prev := ""
			for s in 24:
				var p := SiteDungeonPlanner.plan(_rec(kind, 7000 + s, tier), knobs, RU, TH)
				var L0: Dictionary = p.levels[0]
				var t := level_topology(L0)
				var full := t + "|" + level_boxes(L0)
				topo[t] = true
				if full == prev:
					same += 1
					if worst == "":
						worst = "tier %d seeds %d/%d alike" % [tier, 7000 + s - 1, 7000 + s]
				prev = full
			line.append("t%d %d shapes %d alike" % [tier, topo.size(), same])
			if same > 0 or topo.size() < 8:
				ok = false
		_ok("V:%s" % kind, ok, "24 consecutive seeds x tiers 2-5: neighbours never alike, >= 8 level-0 topologies", worst if worst != "" else ", ".join(line))
	# structure differs between kinds (not only skin): the topology signature of each kind at tier 3
	var sigs := {}
	for k: String in sig_by_kind.keys():
		sigs[sig_by_kind[k]] = true
	_ok("X1", sigs.size() == sig_by_kind.size(), "every layout style has its own structure signature (style name left out)", str(sig_by_kind))
	# knobs obeyed
	var base := SiteDungeonPlanner.plan(_rec("cave", 77, 5), DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]}), RU, TH)
	var shallow := SiteDungeonPlanner.plan(_rec("cave", 77, 5), DungeonRoster.resolve_knobs({"dungeon.depth": [1, 2]}), RU, TH)
	_ok("N1", int(base.stats.levels) == 5 and int(shallow.stats.levels) == 2, "dungeon.depth caps the levels", "%d vs %d" % [int(base.stats.levels), int(shallow.stats.levels)])
	var lo_loop := SiteDungeonPlanner.plan(_rec("catacomb", 78, 4), DungeonRoster.resolve_knobs({"dungeon.loop_ratio": 0.0}), RU, TH)
	var hi_loop := SiteDungeonPlanner.plan(_rec("catacomb", 78, 4), DungeonRoster.resolve_knobs({"dungeon.loop_ratio": 1.0}), RU, TH)
	_ok("N2", int(lo_loop.stats.loops) == 0 and int(hi_loop.stats.loops) > 3, "dungeon.loop_ratio sets the loops", "%d vs %d" % [int(lo_loop.stats.loops), int(hi_loop.stats.loops)])
	var no_trap := SiteDungeonPlanner.plan(_rec("barrow", 79, 4), DungeonRoster.resolve_knobs({"dungeon.trap_rate": 0.0}), RU, TH)
	var many_trap := SiteDungeonPlanner.plan(_rec("barrow", 79, 4), DungeonRoster.resolve_knobs({"dungeon.trap_rate": 2.0}), RU, TH)
	_ok("N3", int(no_trap.stats.traps) == 0 and int(many_trap.stats.traps) > 4, "dungeon.trap_rate sets the traps", "%d vs %d" % [int(no_trap.stats.traps), int(many_trap.stats.traps)])
	var no_sp := SiteDungeonPlanner.plan(_rec("delve_hold", 80, 4), DungeonRoster.resolve_knobs({"dungeon.set_pieces": [0, 0]}), RU, TH)
	var sp3 := SiteDungeonPlanner.plan(_rec("delve_hold", 80, 4), DungeonRoster.resolve_knobs({"dungeon.set_pieces": [3, 3]}), RU, TH)
	_ok("N4", (no_sp.mission.set_pieces as Array).size() == 0 and (sp3.mission.set_pieces as Array).size() == 3, "dungeon.set_pieces sets the set pieces")
	var one_era := SiteDungeonPlanner.plan(_rec("mine", 81, 3), DungeonRoster.resolve_knobs({"dungeon.era_layers": 1}), RU, TH)
	var two_era_n := 0
	for s in 20:
		var pe := SiteDungeonPlanner.plan(_rec("mine", 81 + s, 3), DungeonRoster.resolve_knobs({"dungeon.era_layers": 2}), RU, TH)
		if (pe.era_layers as Array).size() == 2:
			two_era_n += 1
	_ok("N5", (one_era.era_layers as Array).size() == 1 and two_era_n > 0, "dungeon.era_layers caps the era layers", "%d/20 with two" % two_era_n)
	var poor := SiteDungeonPlanner.plan(_rec("ruin_hideout", 82, 4), DungeonRoster.resolve_knobs({"dungeon.loot_richness": 0.0}), RU, TH)
	var rich := SiteDungeonPlanner.plan(_rec("ruin_hideout", 82, 4), DungeonRoster.resolve_knobs({"dungeon.loot_richness": 3.0}), RU, TH)
	_ok("N6", int(rich.stats.rewards) > int(poor.stats.rewards), "dungeon.loot_richness sets the rewards", "%d vs %d" % [int(poor.stats.rewards), int(rich.stats.rewards)])
	# kind choice follows the POI and the biome
	var lava := 0
	for s in 40:
		var r := SiteDungeonRecord.from_dict({site_id = "v%d" % s, seed = 9000 + s, poi = "lava_tube", tier = 2, biome = "ashlands"})
		if String(SiteDungeonPlanner.plan(r, knobs, RU, TH).kind) == "lava_depth":
			lava += 1
	_ok("P1", lava >= 30, "a lava tube in the ashlands is mostly a lava depth", "%d/40" % lava)
	print("time %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


## A level's topology: room count, sorted degree sequence, the rooms' grid blocks and the links between them.
static func level_topology(L: Dictionary) -> String:
	var deg := {}
	for e: Dictionary in L.edges:
		deg[e.a] = int(deg.get(e.a, 0)) + 1
		deg[e.b] = int(deg.get(e.b, 0)) + 1
	var ds: Array = []
	var cells: Array = []
	for id: String in (L.rooms as Dictionary).keys():
		ds.append(int(deg.get(id, 0)))
		var b: Rect2i = L.rooms[id].cell
		cells.append("%d,%d,%d,%d" % [b.position.x, b.position.y, b.size.x, b.size.y])
	ds.sort()
	cells.sort()
	var es: Array = []
	for e: Dictionary in L.edges:
		var a: Vector2i = (L.rooms[e.a].cell as Rect2i).position
		var b: Vector2i = (L.rooms[e.b].cell as Rect2i).position
		var x := "%d,%d" % [a.x, a.y]
		var y := "%d,%d" % [b.x, b.y]
		es.append(x + "-" + y if x < y else y + "-" + x)
	es.sort()
	return "%d|%s|%s|%s" % [(L.rooms as Dictionary).size(), str(ds), ";".join(cells), ";".join(es)]


## The level's room boxes, quantized to the metre (16 voxels), sorted.
static func level_boxes(L: Dictionary) -> String:
	var out: Array = []
	for r: Dictionary in (L.rooms as Dictionary).values():
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		out.append("%d,%d,%d,%d,%d" % [lo.x / 16, lo.z / 16, hi.x / 16, hi.z / 16, int(r.floor_y) / 16])
	out.sort()
	return ";".join(out)


## A coarse topology signature: mean degree, loop share, dead-end share, rooms per level, level count, mean room
## area bucket.
func _signature(p: Dictionary) -> String:
	var st: Dictionary = p.stats
	var rooms := maxi(int(st.rooms), 1)
	var area := 0
	for L: Dictionary in p.levels:
		for r: Dictionary in (L.rooms as Dictionary).values():
			area += ((r.hi as Vector3i).x - (r.lo as Vector3i).x) * ((r.hi as Vector3i).z - (r.lo as Vector3i).z)
	return "deg%.1f|loop%.2f|dead%.2f|lv%d|area%d" % [2.0 * float(st.edges) / rooms, float(st.loops) / maxf(1.0, float(st.edges)),
		float(st.dead_ends) / rooms, int(st.levels), area / rooms / 400]
