extends SceneTree
## Site dungeon voxels (docs/slice/site-dungeons/REALIZER.md): for every kind of data/themes/fantasy/dungeons/kinds.json,
## SEEDS plans across tiers 1..6 (tier = 1 + seed index % 6), every level built by SiteDungeonBuilder and walked by
## SiteDungeonWalk (every room, link point and mission point reached by the capsule, headroom, doors, stairs), the
## occupants of each level placed by DungeonOccupants on the flood (every one reachable), the same plan builds the
## same voxel_hash, a different seed a different one, and (once per kind) the fast flood agrees with
## DungeonWalkability's whole-volume _WalkGrid on which rooms are reached. Levels build and lint on the
## WorkerThreadPool (the builder is pure).
## godot --headless --path game --script res://world/dungeons/tests/test_site_dungeon_build.gd -- [--seeds N]
##     [--kinds a,b] [--no-xcheck]

var _pass := 0
var _fail := 0
var SEEDS := 4
var KINDS: Array = []
var XCHECK := true
var _mutex := Mutex.new()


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
	i = args.find("--kinds")
	if i >= 0 and i + 1 < args.size():
		KINDS = Array(args[i + 1].split(","))
	if args.has("--no-xcheck"):
		XCHECK = false
	call_deferred("_run")


func _rec(kind: String, seed: int, tier: int, biome := "mixed_forest") -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "d%d" % seed, seed = seed, kind = kind, tier = tier, biome = biome})


## The occupant roster of one level from the plan's packs (DungeonOccupants' line shape): a pack in the built
## level's hero room (or on a level with no side room) holds the hero room, the rest take side rooms.
static func roster(p: Dictionary, level: int, b: Dictionary) -> Array:
	var out: Array = []
	var sides := 0
	for rid: String in (b.rooms as Dictionary).keys():
		if not String((b.rooms[rid] as Dictionary).kind) in ["hero_room", "vestibule"]:
			sides += 1
	for pk: Dictionary in (p.occupants as Dictionary).get("packs", []):
		if int(pk.level) != level:
			continue
		var hero := String(pk.role) == "boss" or String(pk.room) == String(b.hero_room) or sides == 0
		out.append({species = String(pk.species), count = pk.count, where = "hero_room" if hero else "side_room", matter = ""})
	return out


## One job: build a level, walk it, place its occupants. Returns a small report.
static func job(p: Dictionary, level: int) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var b := SiteDungeonBuilder.build_level(p, level)
	var t1 := Time.get_ticks_usec()
	var w := SiteDungeonWalk.lint(b, p, level, {keep_reach = true})
	var t2 := Time.get_ticks_usec()
	var reach: Dictionary = w.get("reach", {})
	var occ_ok := true
	var occ_n := 0
	var occ_err := ""
	var ros := roster(p, level, b)
	if not ros.is_empty() and not reach.is_empty():
		var o := DungeonOccupants.plan(b, reach, int(p.seed) + level, null, ros)
		for oc: Dictionary in o.occupants:
			occ_n += 1
			if not DungeonOccupants.is_reachable(reach, oc.cell):
				occ_ok = false
				occ_err = "unreachable %s at %s" % [oc.species, oc.cell]
		if (o.occupants as Array).is_empty():
			occ_ok = false
			occ_err = "none placed: %s" % str(o.errors)
	var t3 := Time.get_ticks_usec()
	return {level = level, ok = bool(w.ok), violations = w.violations, hash = String(b.voxel_hash), occ_ok = occ_ok, occ_n = occ_n,
		occ_err = occ_err, build_ms = (t1 - t0) / 1000.0, walk_ms = (t2 - t1) / 1000.0, occ_ms = (t3 - t2) / 1000.0,
		links = (b.link_points as Dictionary).size(), points = (b.mission_points as Dictionary).size(), style = String(b.style)}


func _run() -> void:
	var t_all := Time.get_ticks_msec()
	print("=== SITE DUNGEON BUILD (seeds per kind: %d) ===" % SEEDS)
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	SiteDungeonBuilder.species_family("")      # warm the data cache on the main thread
	var kinds: Array = (TH.kinds as Dictionary).keys() if KINDS.is_empty() else KINDS
	kinds.sort()
	var tot_levels := 0
	for kind: String in kinds:
		var tk := Time.get_ticks_msec()
		var jobs: Array = []
		var plans: Array = []
		for s in SEEDS:
			var tier := 1 + (s % 6)
			var seed := 1000 + s * 7919
			var p := SiteDungeonPlanner.plan(_rec(kind, seed, tier), knobs, RU, TH)
			plans.append(p)
			for li in (p.levels as Array).size():
				jobs.append([plans.size() - 1, li, tier, seed])
		var results: Array = []
		results.resize(jobs.size())
		var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
			var jb: Array = jobs[j]
			var r := job(plans[int(jb[0])], int(jb[1]))
			r.tier = int(jb[2])
			r.seed = int(jb[3])
			_mutex.lock()
			results[j] = r
			_mutex.unlock(), jobs.size(), -1, true, "site build test")
		WorkerThreadPool.wait_for_group_task_completion(grp)
		var bad := 0
		var occ_bad := 0
		var first := ""
		var first_occ := ""
		var bms := 0.0
		var wms := 0.0
		var oms := 0.0
		var max_b := 0.0
		var max_w := 0.0
		var by_style := {}
		for r: Dictionary in results:
			bms += float(r.build_ms)
			wms += float(r.walk_ms)
			oms += float(r.occ_ms)
			max_b = maxf(max_b, float(r.build_ms))
			max_w = maxf(max_w, float(r.walk_ms))
			by_style[r.style] = int(by_style.get(r.style, 0)) + 1
			if not bool(r.ok):
				bad += 1
				if first == "":
					first = "seed %d tier %d L%d: %s" % [int(r.seed), int(r.tier), int(r.level), str((r.violations as Array).slice(0, 4))]
			if not bool(r.occ_ok):
				occ_bad += 1
				if first_occ == "":
					first_occ = "seed %d tier %d L%d: %s" % [int(r.seed), int(r.tier), int(r.level), String(r.occ_err)]
		var n := maxi(results.size(), 1)
		tot_levels += results.size()
		_ok("W:%s" % kind, bad == 0, "%d seeds, %d levels walk clean (styles %s)" % [SEEDS, results.size(), str(by_style)],
			first if bad > 0 else "build mean %.0f ms max %.0f, walk mean %.0f ms max %.0f, %.1f s wall" % [bms / n, max_b, wms / n, max_w, (Time.get_ticks_msec() - tk) / 1000.0])
		_ok("O:%s" % kind, occ_bad == 0, "occupants placed reachable on every level", first_occ if occ_bad > 0 else "occupants mean %.0f ms" % (oms / n))
		# determinism and seed sensitivity
		var pa := SiteDungeonPlanner.plan(_rec(kind, 4242, 3), knobs, RU, TH)
		var pb := SiteDungeonPlanner.plan(_rec(kind, 4243, 3), knobs, RU, TH)
		var h1 := String(SiteDungeonBuilder.build_level(pa, 0).voxel_hash)
		var h2 := String(SiteDungeonBuilder.build_level(pa, 0).voxel_hash)
		var h3 := String(SiteDungeonBuilder.build_level(pb, 0).voxel_hash)
		_ok("D:%s" % kind, h1 == h2 and h1 != h3, "same plan same voxel_hash, next seed differs", "%s / %s" % [h1.substr(0, 12), h3.substr(0, 12)])
		if XCHECK:
			_xcheck(kind, pa)
	print("levels built and walked: %d" % tot_levels)
	print("time %.1f s" % ((Time.get_ticks_msec() - t_all) / 1000.0))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


## The fast flood against DungeonWalkability's whole-volume _WalkGrid (blockers opened, the same y band): every
## room the fast flood reaches the whole-volume flood reaches too, and the other way round.
func _xcheck(kind: String, p: Dictionary) -> void:
	var li := 0
	var b := SiteDungeonBuilder.build_level(p, li)
	var w := SiteDungeonWalk.lint(b, p, li)
	var vol: VoxelVolume = b.volume
	var bytes := vol.get_data()
	var sz := vol.get_size()
	for bl: Dictionary in b.blockers:
		var lo: Vector3i = bl.lo
		var hi: Vector3i = bl.hi
		for y in range(lo.y, hi.y):
			for z in range(lo.z, hi.z):
				for x in range(lo.x, hi.x):
					bytes[x + sz.x * (z + sz.z * y)] = 0
	var v2 := VoxelVolume.new()
	v2.create(sz)
	v2.set_data(bytes)
	var fl: Array = b.floors
	var y_lo := int(fl[0]) - 14
	var y_hi := int(fl[fl.size() - 1]) + 26
	var t0 := Time.get_ticks_msec()
	var grid := DungeonWalkability._WalkGrid.new(v2, DungeonWalkability._solid_table(b.pal), Vector3i(0, y_lo, 0), Vector3i(sz.x, y_hi, sz.z), DungeonWalkability._disc_offsets())
	var reach := grid.flood(b.entrance_pos as Vector3i)
	var ms := Time.get_ticks_msec() - t0
	var agree := true
	var diff := ""
	for rid: String in (b.rooms as Dictionary).keys():
		var r: Dictionary = b.rooms[rid]
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		var a := grid.reach_area(reach, Rect2i(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z), int(r.floor_y)) > 0
		var f := int((w.reached_rooms as Dictionary).get(rid, 0)) > 0
		if a != f:
			agree = false
			diff += "%s whole=%s fast=%s " % [rid, a, f]
	_ok("X:%s" % kind, agree, "fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0)",
		diff if not agree else "whole-volume %d ms (%d cells) vs fast %.0f ms (%d stands)" % [ms, reach.size(), float(w.ms.total), int(w.reached_cells)])
