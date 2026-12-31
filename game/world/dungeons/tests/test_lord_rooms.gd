extends SceneTree
## Does a lord go under the roof of his own hall, wherever in it he can be reached? Every boss with a body of his own, in every
## kind of place he may live in (data/dungeons/db/bosses.json) at tiers TIERS, in a new journey (LordHalls.fits). Asked is every
## place of the boss's room a man can stand on and he has the width to stand on (DungeonPaths.width_of), and at each he faces FACES ways;
## what a posture needs says data/dungeons/db/lord_tops.json, by direction and metre by metre from his middle outward
## (tools/creatures/lord_tops.py). In MOST of these or more there is air for him
##   LM1  standing, seeing somebody, struck       LM2  walking and running
##   LM3  reeling and falling                     LM4  in what he shows when a new part of the fight begins
##   LM5  flying and coming down (who flies), within LANDS_M of the middle: only there she does, and her shadow says so (the lead, 30 December)
##                                                LM6  with a pillar in his hands, in the place that is called his
##   LM9  on her way down from the ledge she sleeps on (RoostBeast.on_the_way) the dragon passes neither rock nor the sky over the hole;
##        not asked of a hall with its stones: there she sleeps on no ledge and comes through the roof (LordRoost)
##        TODAY THIS ROW PRINTS NOTHING, and the leap off the ledge is seen by no player: of 180 roosts drawn at tiers 3 to 5 (31 December)
##        every one had its stones, and a place of an older journey never ends in a roost. Asked all the same the row is red: up to 3.8 m
##        of rock in her, and her tail goes through the ledge's edge. Whoever makes a roost without stones mends that first, or better
##        gives that roost its way through the roof too
##   LM7  every lord with a body has a row in lord_tops.json, and a hall that was asked
## The end of the level's volume is a roof too: over a roost hangs its piece of sky there. Walls are not asked.
## Planted: in the halls as they were before (LordHalls.planted_low) some lord does not stand upright.
## godot --headless --path game --script res://world/dungeons/tests/test_lord_rooms.gd [-- --kinds a,b]

const TIERS := [2, 3, 5]
const MOST := 0.95
const FACES := 8
const GAP_M := 0.05                    # between his crown and the stone
const S := DungeonBestiary.S
const CHEST := 24                      # cells: stone that stands higher than this from the floor is a wall, not a roof
const FOOT := 8                        # cells: lower than this it is a step or a dais, and its roof is asked
const LANDS_M := 5.0                   # so near the middle of her hall the dragon flies and comes down
const GRAZES_M := 0.75                 # her flank along the rock of a niche hewn to her measure, a wing tip
const SOLE_M := 0.6                    # the stone she lies and lands on is not level
const ROWS := [["LM1", ["stands", "struck"]], ["LM2", ["walks"]], ["LM3", ["reels", "falls"]], ["LM4", ["shows"]], ["LM5", ["flies"]]]

var _pass := 0
var _fail := 0
var _mutex := Mutex.new()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if ok else "FAIL", id, what])
	_pass += int(ok)
	_fail += int(not ok)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## The boss's room of this plan: {roof: the first stone over each column, in cells, `fine` apart from `lo`, `nx` by `nz`; at: the
## places a man can stand on, `room`: how far (metres) about each he still can, at most 2}. {} without a room.
static func room_of(plan: Dictionary) -> Dictionary:
	var pk := DbBossBook.boss_pack(plan)
	if pk.is_empty():
		return {}
	var lv := int(pk.get("level", 0))
	var built := SiteDungeonBuilder.build_level(plan, lv)
	var w := SiteDungeonWalk.lint(built, plan, lv, {keep_reach = true})
	var reach: Dictionary = w.get("reach", {})
	var room: Dictionary = (built.rooms as Dictionary).get(String(pk.get("room", built.get("hero_room", ""))), {})
	if room.is_empty():
		return {}
	var vol := built.volume as VoxelVolume
	var sz := vol.get_size()
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo := ((room.lo as Vector3i) - o).clamp(Vector3i.ZERO, sz)
	var hi := ((room.hi as Vector3i) - o).clamp(Vector3i.ZERO, sz)
	lo += Vector3i(2, 0, 2)                # (the mouldings of a dressed wall stand out from it by one voxel, 6 cm: they are the wall. DB)
	hi -= Vector3i(2, 0, 2)
	var fy := int(room.get("floor_y", (room.lo as Vector3i).y)) - o.y
	var great := hi.x - lo.x > 400
	var fine := 8 if great else 4
	var step := 24 if great else 12
	var nx := (hi.x - lo.x) / fine
	var nz := (hi.z - lo.z) / fine
	var roof := PackedFloat32Array()
	roof.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			var x := lo.x + ix * fine
			var z := lo.z + iz * fine
			var y := fy + CHEST
			if y >= sz.y or vol.get_voxel(x, y, z) != 0:
				roof[iz * nx + ix] = INF
				continue
			var bears := false                   # the next board of a rack for the dead, the lintel of a niche: what bears it keeps him off (DB)
			for k in range(FOOT, CHEST):
				bears = bears or vol.get_voxel(x, fy + k, z) != 0
			if bears:
				roof[iz * nx + ix] = INF
				continue
			while y < sz.y and vol.get_voxel(x, y, z) == 0:
				y += 1
			roof[iz * nx + ix] = float(y)
	var at := PackedVector3Array()
	var wide := PackedFloat32Array()
	for z in range(lo.z + 4, hi.z - 4, step):
		for x in range(lo.x + 4, hi.x - 4, step):
			for dy in range(-6, 24):
				if not reach.has(Vector3i(x, fy + dy, z)):
					continue
				var most := 32
				for q in 8:
					var y := fy + dy
					for d in range(2, most + 1, 2):
						var px := x + roundi(sin(q * TAU / 8.0) * d)
						var pz := z + roundi(cos(q * TAU / 8.0) * d)
						var on := false
						for s: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
							if reach.has(Vector3i(px, y + s, pz)):
								y += s
								on = true
								break
						if not on:
							most = d - 2
							break
				at.append(Vector3(x, fy + dy, z))
				wide.append(most * S)
				break
	return {roof = roof, lo = lo, fine = fine, nx = nx, nz = nz, at = at, room = wide}


## The share of places and ways to face where a body `tall` has air, of those with `need_m` of room about him; and how many places.
static func share(room: Dictionary, tall: Array, need_m: float, within_m := INF) -> Array:
	var roof: PackedFloat32Array = room.roof
	var fine := int(room.fine)
	var nx := int(room.nx)
	var nz := int(room.nz)
	var lo: Vector3i = room.lo
	var dirs: Array[PackedVector3Array] = []       # by the way he faces: columns off him and what stands there
	var ways := tall.size()
	for f in FACES:
		var off := PackedVector3Array()
		for w in ways:
			for ring in (tall[w] as Array).size():
				var h := float(tall[w][ring])
				if h <= CHEST * S:
					continue
				for a: float in [-0.25, 0.25]:
					for m: float in [0.2, 0.7]:
						var g := f * TAU / FACES + (w + a) * TAU / ways
						off.append(Vector3(sin(g) * (ring + m) / S, (h + GAP_M) / S, cos(g) * (ring + m) / S))
		dirs.append(off)
	var n := 0
	var good := 0
	for i in (room.at as PackedVector3Array).size():
		if float(room.room[i]) < need_m or Vector2(room.at[i].x - lo.x - nx * fine * 0.5, room.at[i].z - lo.z - nz * fine * 0.5).length() * S > within_m:
			continue
		n += 1
		var c: Vector3 = room.at[i]
		for off in dirs:
			var fits := true
			for p in off:
				var ix := roundi((c.x + p.x - lo.x) / fine)
				var iz := roundi((c.z + p.z - lo.z) / fine)
				if ix >= 0 and iz >= 0 and ix < nx and iz < nz and roof[iz * nx + ix] < c.y + p.y:
					fits = false
					break
			good += int(fits)
	return [float(good) / maxf(1.0, n * FACES), n]


## What he keeps clear about his middle, over what a man does (DungeonPaths.width_of).
static func need_of(body: String) -> float:
	var r := clampf(float(MonsterLook.stature(body).get("radius", 0.4)), 0.22, 2.2)
	return (DungeonPaths.width_of(r) - DungeonPaths.TIGHT) * S


## How many metres of rock a body has in it on its way from the ledge to each place it may come down on, one above the other between
## the lowest and the highest of it over a spot (its tail goes over the edge of the ledge, not through it; over the hole is sky);
## [the worst, where that is]. INF: the level has no ledge. `leaps`: at each of so many moments, by direction and metre by metre.
static func leap_of(plan: Dictionary, body: String, leaps: Array) -> Array:
	var built := SiteDungeonBuilder.build_level(plan, int(DbBossBook.boss_pack(plan).get("level", 0)))
	var ledge := RoostBeast.ledge_of(built)
	if ledge.is_empty():
		return [INF, "no ledge"]
	var vol := built.volume as VoxelVolume
	var sz := vol.get_size()
	var lies := RoostBeast.bed(ledge, vol, body, 1.0)
	var bed: Vector3 = lies.at
	var worst := 0.0
	var where := ""
	var n := 0
	var each := PackedFloat32Array()       # the worst of every moment, over all landings
	each.resize(leaps.size())
	for to in RoostBeast.landings(ledge):
		n += 1
		to.y = maxf(0.0, float(RoostBeast.top_at(vol, Vector3(to.x, float(ledge.y) + 24.0, to.z))))
		for i in leaps.size():
			var u := float(i) / (leaps.size() - 1)
			var at := RoostBeast.on_the_way(bed, to, u)
			var yaw := lerp_angle(float(lies.yaw), atan2(to.x - bed.x, to.z - bed.z), minf(1.0, u * 2.0))      # from how she lies to where she goes
			for q in 16:
				for ring in (leaps[i][q] as Array).size():
					var band: Array = leaps[i][q][ring]
					var x := int(at.x + sin(yaw + q * TAU / 16.0) * (ring + 0.5) / S)
					var z := int(at.z + cos(yaw + q * TAU / 16.0) * (ring + 0.5) / S)
					if band.is_empty() or x < 0 or z < 0 or x >= sz.x or z >= sz.z:
						continue
					var rock := 0
					for y in range(int(at.y + maxf(float(band[0]), SOLE_M) / S), mini(sz.y, int(at.y + float(band[1]) / S))):
						rock += int(vol.get_voxel(x, y, z) != 0)
					each[i] = maxf(each[i], rock * S)
					if rock * S > worst:
						worst = rock * S
						where = "landing %d, %.0f of a hundred of the way, side %d, %d m from her middle" % [n, u * 100.0, q, ring]
	return [worst, "%s; moment by moment %s" % [where, " ".join(Array(each).map(func(v: float) -> String: return "%.1f" % v))]]


static func record(kind: String, tier: int, more := {}) -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "roof_%s_%d" % [kind, tier], seed = 4000 + tier * 131, kind = kind, tier = tier}).merged({"fits": true}, true).merged(more, true)


func _measure(plans: Array) -> Dictionary:
	var got := {}
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var a := room_of(plans[j] as Dictionary)
		_mutex.lock()
		got[j] = a
		_mutex.unlock(), plans.size(), 4, true, "lords' rooms")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	return got


func _run() -> void:
	print("== test_lord_rooms ==")
	var args := OS.get_cmdline_user_args()
	var at := args.find("--kinds")
	var only: PackedStringArray = args[at + 1].split(",") if at >= 0 else PackedStringArray()
	var tops: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path("dungeons/db/lord_tops.json"))) as Dictionary).lords
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	SiteDungeonBuilder.species_family("")
	var lords := {}                         # kind -> [body]
	var without: Array[String] = []
	var asked := {}
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		var body := String(def.get("body", "boss_" + String(def.id)))
		if not CreatureLibrary.has(body):
			continue
		if not tops.has(body):
			without.append(body)
			continue
		for kind: Variant in def.get("kinds", []):
			if only.is_empty() or only.has(String(kind)):
				lords.get_or_add(String(kind), []).append(body)
	var jobs: Array = []
	var plans: Array = []
	for kind: String in lords:
		for tier: int in TIERS:
			jobs.append([kind, tier])
			plans.append(SiteDungeonPlanner.plan(record(kind, tier), knobs))
	var got := _measure(plans)
	for j in jobs.size():
		var room: Dictionary = got[j]
		var kind := String(jobs[j][0])
		if room.is_empty():
			_ok("LM7", false, "%s tier %d has no boss's room" % jobs[j])
			continue
		for body: String in lords[kind]:
			if DbBossBook.def_of(body.trim_prefix("boss_")).has("body_style") and String((plans[j].levels[-1] as Dictionary).get("style", "")) != String(DbBossBook.def_of(body.trim_prefix("boss_")).body_style):
				_ok("LM7", false, "%s in %s tier %d: the place does not end in the hall made for this body" % [body, kind, jobs[j][1]])
				continue
			asked[body] = true
			for row: Array in ROWS:
				for posture: String in row[1]:
					if (tops[body] as Dictionary).has(posture):
						var s := share(room, tops[body][posture], need_of(body), LANDS_M if posture == "flies" else INF)
						_ok(row[0], float(s[0]) >= MOST and int(s[1]) > 0, "%s %s in %s tier %d: air for it on %.0f of a hundred of the floor (%d places)" % [body, posture, kind, jobs[j][1], floorf(float(s[0]) * 100.0), s[1]])
	for j in jobs.size():
		for body: String in lords[jobs[j][0]]:
			if (tops[body] as Dictionary).has("leaps") and LordPieces.of(plans[j]).is_empty():
				var w := leap_of(plans[j], body, tops[body]["leaps"])
				_ok("LM9", float(w[0]) <= GRAZES_M, "%s in %s tier %d comes down from her ledge: %.1f m of rock in her at the worst (%s)" % [body, jobs[j][0], jobs[j][1], w[0], w[1]])
	_called(tops, knobs, only)
	if only.is_empty():
		var bodies := tops.keys()
		_ok("LM7", without.is_empty() and bodies.all(func(b: String) -> bool: return asked.has(b)), "%d bodies measured, %d asked; without a row: %s; without a hall: %s" % [bodies.size(), asked.size(), without, bodies.filter(func(b: String) -> bool: return not asked.has(b))])
	LordHalls.planted_low = true
	var before := _measure([SiteDungeonPlanner.plan(record("blight", 2), knobs)])
	LordHalls.planted_low = false
	var was := float(share(before[0], tops["boss_bog_hag"]["stands"], need_of("boss_bog_hag"))[0])
	_ok("LM8", not (before[0] as Dictionary).is_empty() and was < MOST, "planted: in a hall as low as they were the hag stands upright on %.0f of a hundred" % (was * 100.0))
	print("SUMMARY %d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


## The troll in the place that is called his: there alone he has pillars to tear out.
func _called(tops: Dictionary, knobs: Dictionary, only: PackedStringArray) -> void:
	var plans: Array = []
	var names: Array[String] = []
	for kind: String in DbBossBook.def_of(LordHalls.LORD).get("kinds", []):
		if not only.is_empty() and not only.has(kind):
			continue
		for tier: int in [1, 3]:
			var rec := record(kind, tier, {"lord": LordHalls.LORD})
			var p := SiteDungeonPlanner.plan(rec, knobs)
			if LordHalls.stands(p, rec):
				plans.append(p)
				names.append("%s tier %d" % [kind, tier])
	if plans.is_empty():
		_ok("LM6", not only.is_empty(), "no place is called his")
		return
	var tall: Array = tops["boss_" + LordHalls.LORD]["carries"]
	var got := _measure(plans)
	for j in plans.size():
		var s := share(got[j], tall, need_of("boss_" + LordHalls.LORD))
		_ok("LM6", float(s[0]) >= MOST and int(s[1]) > 0, "the troll with his pillar in %s: air for it on %.0f of a hundred of the floor (%d places)" % [names[j], floorf(float(s[0]) * 100.0), s[1]])
