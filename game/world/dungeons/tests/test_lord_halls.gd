extends SceneTree
## The hall is raised to its lord (data/themes/.../dungeons/kinds.json `boss_clear`, `boss_ceil`): every kind that says so, at tiers
## TIERS, the level with the hall in it as SiteDungeonBuilder builds it.
##   LH1  `boss_clear` stands clear over every bit of floor inside the lord's ring (DungeonSpace.BOSS_R)
##   LH2  a cavern is at its highest over the middle of the ring, and there higher than at its rim
##   LH3  no crumb of rock hangs loose in a cavern's air (pieces of up to CRUMB voxels, corners count as touching)
##   LH4  a cavern's wall is no drum: of the rock seen from the floor's side, at most DRUM stands in upright runs of 2 m and more
## Planted: one voxel hung in every hall fails LH1 and, in the caverns, LH3; the wall filled up straight again fails LH4.
## godot --headless --path game --script res://world/dungeons/tests/test_lord_halls.gd [-- --kinds a,b]

const TIERS := [2, 5]
const CRUMB := 400
const RUN := 32
const DRUM := 0.26

var _pass := 0
var _fail := 0
var _mutex := Mutex.new()
static var _last := 0                 # voxels in the last loose piece (a hint for the eye, not a check)


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if ok else "FAIL", id, what])
	_pass += int(ok)
	_fail += int(not ok)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## {low, floor, rim, mid, crumbs, cavern}: floor columns in the ring and those with less than `need` clear; the mean height
## in the ring's outer and inner part; loose pieces.
static func measure(plan: Dictionary, need: int, plant: bool) -> Dictionary:
	var br := SiteMission.room(plan, String(plan.mission.boss.room))
	var built := SiteDungeonBuilder.build_level(plan, int(br.level))
	var room: Dictionary = (built.rooms as Dictionary).get(String(br.id), {})
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo := (room.lo as Vector3i) - o
	var hi := (room.hi as Vector3i) - o
	var fy := int(room.floor_y) - o.y
	var vol: VoxelVolume = built.volume
	var size := vol.get_size()
	var d := vol.get_data()
	var sx := size.x
	var lay := size.x * size.z
	var mx := floori((lo.x + hi.x) * 0.5)
	var mz := floori((lo.z + hi.z) * 0.5)
	if plant:
		d[mx + 9 + sx * (mz + 9) + lay * (fy + need - 6)] = 1
	var out := {low = 0, floor = 0, least = 999, crumbs = 0, cavern = String(room.shape) == "blob", rim = 0.0, mid = 0.0, at = Vector3i.ZERO, over = "", hung = {}}
	var pal: VoxelPalette = built.pal
	var sums := [0.0, 0.0, 0.0, 0.0]
	var seen := {}
	for z in range(maxi(lo.z, 1), mini(hi.z, size.z - 1)):
		for x in range(maxi(lo.x, 1), mini(hi.x, sx - 1)):
			var i := x + sx * z
			if d[lay * fy + i] != 0 or d[lay * (fy - 1) + i] == 0:
				continue
			var y := fy
			while y < size.y - 1 and d[lay * y + i] == 0:
				y += 1
			var far := Vector2(float(x - mx), float(z - mz)).length()
			if far <= float(DungeonSpace.BOSS_R):
				out.floor += 1
				if y - fy < need:
					out.low += 1
				if y - fy < int(out.least):
					out.least = y - fy
					out.at = Vector3i(x, y, z)
					out.over = _group(pal, d[lay * y + i])
				var part := 0 if far > 80.0 else (2 if far < 32.0 else -1)
				if part >= 0:
					sums[part] = float(sums[part]) + float(y - fy)
					sums[part + 1] = float(sums[part + 1]) + 1.0
			if bool(out.cavern) and y < hi.y + 2 and _loose(d, sx, lay, size, Vector3i(x, y, z), seen):
				out.crumbs += 1
				out.hung[_group(pal, d[lay * y + i])] = [Vector3i(x, y - fy, z), _last]
	out.drum = drum(d, size, lo, hi, fy, plant) if bool(out.cavern) else 0.0
	out.rim = float(sums[0]) / maxf(1.0, float(sums[1]))
	out.mid = float(sums[2]) / maxf(1.0, float(sums[3]))
	return out


## The part of the wall's bare faces that stands in upright runs of RUN voxels and more. `filled`: the rock behind the floor's
## edge is put back first, straight up, as it was before the builder broke it.
static func drum(d: PackedByteArray, size: Vector3i, lo: Vector3i, hi: Vector3i, fy: int, filled: bool) -> float:
	var sx := size.x
	var lay := size.x * size.z
	var top := mini(hi.y - 4, size.y - 2)
	var x0 := maxi(lo.x - 16, 2)
	var x1 := mini(hi.x + 16, size.x - 2)
	var z0 := maxi(lo.z - 16, 2)
	var z1 := mini(hi.z + 16, size.z - 2)
	var wall := PackedByteArray()
	wall.resize(lay)
	for z in range(z0, z1):
		for x in range(x0, x1):
			wall[x + sx * z] = int(d[lay * (fy + 1) + x + sx * z] != 0)
	if filled:
		for z in range(z0, z1):
			for x in range(x0, x1):
				if wall[x + sx * z] == 1:
					for y in range(fy + 1, top):
						d[lay * y + x + sx * z] = 1
	var all := 0
	var long := 0
	for z in range(z0, z1):
		for x in range(x0, x1):
			if wall[x + sx * z] == 0:
				continue
			var run := 0
			for y in range(fy + 4, top + 1):
				var i := lay * y + x + sx * z
				if y < top and d[i] != 0 and (d[i - 1] == 0 or d[i + 1] == 0 or d[i - sx] == 0 or d[i + sx] == 0):
					run += 1
					continue
				all += run
				long += run if run >= RUN else 0
				run = 0
	return float(long) / maxf(1.0, float(all))


static func _group(pal: VoxelPalette, id: int) -> String:
	for g: StringName in pal.groups:
		if (pal.groups[g] as Array).has(id):
			return String(g)
	return "?"


## The piece this voxel is part of hangs free (and was not counted yet).
static func _loose(d: PackedByteArray, sx: int, lay: int, size: Vector3i, at: Vector3i, seen: Dictionary) -> bool:
	if seen.has(at):
		return false
	var mine := {at: true}
	var q: Array[Vector3i] = [at]
	var n := 0
	while n < q.size():
		var c := q[n]
		n += 1
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var e := c + Vector3i(dx, dy, dz)
					if mine.has(e):
						continue
					if e.x < 1 or e.y < 1 or e.z < 1 or e.x >= size.x - 1 or e.y >= size.y - 1 or e.z >= size.z - 1:
						return false
					if d[e.x + sx * e.z + lay * e.y] == 0:
						continue
					if q.size() >= CRUMB:
						seen.merge(mine)
						return false
					mine[e] = true
					q.append(e)
	seen.merge(mine)
	_last = q.size()
	return true


func _run() -> void:
	print("== test_lord_halls ==")
	var args := OS.get_cmdline_user_args()
	var at := args.find("--kinds")
	var only: PackedStringArray = args[at + 1].split(",") if at >= 0 else PackedStringArray()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	SiteDungeonBuilder.species_family("")
	var kinds: Dictionary = SiteDungeonPlanner.theme_kinds().kinds
	var jobs: Array = []
	for kind: String in kinds:
		var need := int((kinds[kind] as Dictionary).get("boss_clear", 0))
		if need <= 0 or not (only.is_empty() or only.has(kind)):
			continue
		for tier: int in TIERS:
			jobs.append([kind, tier, need, SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "hall_%s_%d" % [kind, tier], seed = 9000 + tier * 173, kind = kind, tier = tier}), knobs)])
	var got := {}
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var plain := measure(jobs[j][3] as Dictionary, int(jobs[j][2]), false)
		var planted := measure(jobs[j][3] as Dictionary, int(jobs[j][2]), true) if j % 4 == 0 else {}
		_mutex.lock()
		got[j] = [plain, planted]
		_mutex.unlock(), jobs.size(), 4)
	while not WorkerThreadPool.is_group_task_completed(grp):
		await process_frame
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var low: Array[String] = []
	var flat: Array[String] = []
	var loose: Array[String] = []
	var drums: Array[String] = []
	var caverns := 0
	var tried := 0
	var caught := 0
	for j in jobs.size():
		var m: Dictionary = got[j][0]
		var who := "%s %d" % [jobs[j][0], jobs[j][1]]
		print("HALL %s: %d of %d floor low, least %d of %d at %s (%s), rim %.0f middle %.0f, crumbs %d %s, drum %.2f" % [who, m.low, m.floor, m.least, jobs[j][2], m.at, m.over, m.rim, m.mid, m.crumbs, m.hung, m.drum])
		if int(m.low) > 0 or int(m.floor) == 0:
			low.append(who)
		if bool(m.cavern):
			caverns += 1
			if float(m.mid) < float(m.rim) + 8.0:
				flat.append(who)
			if int(m.crumbs) > 0:
				loose.append(who)
			if float(m.drum) > DRUM:
				drums.append(who)
		var p: Dictionary = got[j][1]
		if not p.is_empty():
			tried += 1
			caught += int(int(p.low) > int(m.low) and (not bool(p.cavern) or (int(p.crumbs) > int(m.crumbs) and float(p.drum) > DRUM)))
	_ok("LH1", not jobs.is_empty() and low.is_empty(), "%d halls, %d with something lower than the lord needs: %s" % [jobs.size(), low.size(), ", ".join(low)])
	_ok("LH2", caverns > 0 and flat.is_empty(), "%d caverns, %d no higher in the middle: %s" % [caverns, flat.size(), ", ".join(flat)])
	_ok("LH3", loose.is_empty(), "%d caverns with rock loose in the air: %s" % [loose.size(), ", ".join(loose)])
	_ok("LH4", drums.is_empty(), "%d caverns with a wall like a drum: %s" % [drums.size(), ", ".join(drums)])
	_ok("PLANTED", tried > 0 and caught == tried, "a voxel hung in the hall is found in %d of %d" % [caught, tried])
	print("SUMMARY: %d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
