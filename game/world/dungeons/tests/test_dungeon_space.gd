extends SceneTree
## Room to move and fight (docs/prod/dungeons/SPACE.md): every level of SEEDS plans a kind is built and measured by
## DungeonSpace.check: main ways 3 m, side ways 2.25 m, one crawl a level at most, a clear disc 8 m across where a pack
## stands and 12 m where the boss does. Then the planted faults: a wall drawn in on a main way so that two bodies cannot
## pass, a post inside the reach of a two-handed swing, a low beam where the lens rests; each must be reported.
## godot --headless --path game --script res://world/dungeons/tests/test_dungeon_space.gd -- [--seeds N] [--kinds a,b]

var _pass := 0
var _fail := 0
var _mutex := Mutex.new()


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	call_deferred("_run")


func _arg(name: String, def: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(name)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else def


static func _plan(kind: String, seed: int, tier: int) -> Dictionary:
	return SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "d%d" % seed, seed = seed, kind = kind, tier = tier, biome = "mixed_forest"}),
		DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]}), SiteDungeonPlanner.rules(), SiteDungeonPlanner.theme_kinds())


func _run() -> void:
	var seeds := int(_arg("--seeds", "3"))
	var kinds: Array = Array(_arg("--kinds", "").split(",", false))
	if kinds.is_empty():
		kinds = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
		kinds.sort()
	SiteDungeonBuilder.species_family("")      # warm the data cache on the main thread
	print("=== DUNGEON SPACE (seeds per kind: %d) ===" % seeds)
	for kind: String in kinds:
		var jobs: Array = []
		for i in seeds:
			var p := _plan(kind, 300 + i * 7, 1 + (i * 2) % 6)
			for lv in (p.levels as Array).size():
				jobs.append([p, lv])
		var out: Array = []
		out.resize(jobs.size())
		var gid := WorkerThreadPool.add_group_task(func(j: int) -> void:
			var t0 := Time.get_ticks_msec()
			var b := SiteDungeonBuilder.build_level(jobs[j][0], int(jobs[j][1]))
			var t1 := Time.get_ticks_msec()
			var r := DungeonSpace.check(b, jobs[j][0], int(jobs[j][1]))
			r["build_ms"] = t1 - t0
			r["check_ms"] = Time.get_ticks_msec() - t1
			var hits := {}                       # the stuff that stands in the way, by its palette group
			for id: String in r.ways:
				var at: Vector3i = r.ways[id].hit
				var vid := (b.volume as VoxelVolume).get_voxel(at.x, at.y, at.z)
				for g: Variant in (b.pal as VoxelPalette).groups:
					if vid in (b.pal as VoxelPalette).groups[g]:
						hits[id] = String(g)
			r["hits"] = hits
			r["size"] = (b.volume as VoxelVolume).get_size()
			_mutex.lock()
			out[j] = r
			_mutex.unlock()
			, jobs.size(), 6)
		WorkerThreadPool.wait_for_group_task_completion(gid)
		var bad: Array = []
		var tally := {}
		var least := {main = 1 << 20, side = 1 << 20, fight = 1 << 20, boss = 1 << 20}
		var nf := 0
		var big := 0
		var ms := 0
		for j in out.size():
			var r: Dictionary = out[j]
			big = maxi(big, maxi(int(r.size.x), int(r.size.z)))
			ms += int(r.build_ms)
			for id: String in r.ways:
				var k := "main" if bool(r.ways[id].main) else "side"
				least[k] = mini(int(least[k]), int(r.ways[id].w))
			for id: String in r.rooms:
				nf += 1
				var k2 := "boss" if bool(r.rooms[id].boss) else "fight"
				least[k2] = mini(int(least[k2]), int(r.rooms[id].clear))
			for v: String in r.violations:
				var t := v.get_slice(":", 0)
				if t.begins_with("WAY") and OS.get_cmdline_user_args().has("--why"):
					print("    why ", kind, " way ", r.ways[v.get_slice(":", 1)], " ", v, " ", r.hits.get(v.get_slice(":", 1), ""))
				if t == "FIGHT_ROOM_TIGHT" and OS.get_cmdline_user_args().has("--why"):
					var rr: Dictionary = jobs[j][0].levels[int(jobs[j][1])].rooms[v.get_slice(":", 1)]
					var fs: Array = (rr.features as Array).map(func(f: Dictionary) -> String: return String(f.id))
					print("    why ", kind, " ", rr.shape, " ", rr.role, " ", rr.purpose, " ", fs, " box ", (rr.hi as Vector3i) - (rr.lo as Vector3i), " ", v, " ", r.rooms[v.get_slice(":", 1)].why)
				tally[t] = int(tally.get(t, 0)) + 1
				if bad.size() < 6:
					bad.append("s%d:%s" % [int((jobs[j][0] as Dictionary).seed), v])
		_ok("S:%s" % kind, tally.is_empty(), "%d levels, %d fought rooms, all with room" % [jobs.size(), nf],
			"least clear: main %d, side %d, fight r %d, boss r %d; largest side %d, build mean %d ms %s %s" % [least.main, least.side, least.fight, least.boss, big, ms / maxi(1, out.size()), tally if not tally.is_empty() else "", bad if not bad.is_empty() else ""])
	_faults()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


## The check must see what it is there to see.
func _faults() -> void:
	var p := _plan("barrow", 4242, 2)
	var b := SiteDungeonBuilder.build_level(p, 0)
	var was := DungeonSpace.check(b, p, 0)
	_ok("F0", bool(was.ok), "The level the faults are planted in is sound", str(was.violations))
	var vol: VoxelVolume = b.volume
	var way := {}
	for e: Dictionary in p.levels[0].edges:
		if bool(e.main) and (e.path[0] as Vector3i).y == (e.path[1] as Vector3i).y and String(e.kind) == "open":
			way = e
			break
	var a: Vector3i = way.path[0]
	var z: Vector3i = way.path[1]
	var mid := (a + z) / 2
	var dir := Vector3i(signi(z.x - a.x), 0, signi(z.z - a.z))
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	# two capsules abreast: a wall that leaves 16 of the way
	var save := vol.get_data()
	var lo := mid + side * 8
	var hi := mid + side * 40 + dir.abs() * 6 + Vector3i(0, 40, 0)
	vol.fill_box(lo, hi, 1)
	lo = mid - side * 40
	hi = mid - side * 8 + dir.abs() * 6 + Vector3i(0, 40, 0)
	vol.fill_box(lo, hi, 1)
	var r := DungeonSpace.check(b, p, 0)
	_ok("F1", _has(r, "WAY_NARROW:%s" % way.id), "A way pinched to one body's width is reported (two abreast cannot pass)", str((r.violations as Array).slice(0, 2)))
	_restore(b, save)
	var rid := ""
	for id: String in was.rooms:
		if not bool(was.rooms[id].boss):
			rid = id
	var room: Dictionary = p.levels[0].rooms[rid]
	var c := Vector2i(((room.lo as Vector3i).x + (room.hi as Vector3i).x) / 2, ((room.lo as Vector3i).z + (room.hi as Vector3i).z) / 2)
	var fy := int(room.floor_y)
	vol = b.volume
	for off: Vector2i in [Vector2i(-26, 0), Vector2i(26, 0), Vector2i(0, 26), Vector2i(0, -26)]:
		vol.fill_box(Vector3i(c.x + off.x - 2, fy, c.y + off.y - 2), Vector3i(c.x + off.x + 2, fy + 30, c.y + off.y + 2), 1)
	r = DungeonSpace.check(b, p, 0)
	_ok("F2", _has(r, "FIGHT_ROOM_TIGHT:%s" % rid), "Posts inside a two-handed swing's reach are reported", str((r.violations as Array).slice(0, 2)))
	_restore(b, save)
	vol = b.volume
	vol.fill_box(Vector3i(c.x - 70, fy + 36, c.y - 3), Vector3i(c.x + 70, fy + 40, c.y + 3), 1)
	vol.fill_box(Vector3i(c.x - 3, fy + 36, c.y - 70), Vector3i(c.x + 3, fy + 40, c.y + 70), 1)
	r = DungeonSpace.check(b, p, 0)
	_ok("F3", _has(r, "FIGHT_ROOM_TIGHT:%s" % rid), "Beams at the height the lens rests at are reported", str((r.violations as Array).slice(0, 2)))
	_restore(b, save)
	var p2 := p.duplicate(true)
	for e: Dictionary in p2.levels[0].edges:
		if not bool(e.main):
			e.kind = "crawl"
	var many := (p2.levels[0].edges as Array).filter(func(e: Dictionary) -> bool: return String(e.kind) == "crawl").size()
	r = DungeonSpace.check(b, p2, 0)
	_ok("F4", many < 2 or _has(r, "TOO_MANY_CRAWLS"), "A level of crawls is reported", "%d crawls planted" % many)


func _has(r: Dictionary, what: String) -> bool:
	for v: String in r.violations:
		if v.begins_with(what):
			return true
	return false


func _restore(b: Dictionary, data: PackedByteArray) -> void:
	(b.volume as VoxelVolume).set_data(data)
