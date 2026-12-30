extends SceneTree
## Does a lord go under the roof of his own hall, wherever in it he can be reached? Every boss with a body of his own, in every
## kind of place he may live in (data/dungeons/db/bosses.json) at tiers TIERS, in a new journey (LordHalls.fits). Asked is every
## place of the boss's room a man can stand on; what each posture needs says data/dungeons/db/lord_tops.json, ring by ring round
## him and whichever way he faces (tools/creatures/lord_tops.py). At MOST of the floor or more there is air for him
##   LM1  standing, seeing somebody, struck       LM2  walking and running
##   LM3  reeling and falling                     LM4  in what he shows when a new part of the fight begins
##   LM5  flying and coming down (who flies), over the middle: there she lands, and her shadow says so (the lead, 30 December)
##                                                LM6  with a pillar in his hands, in the place that is called his
##   LM9  on her way down from the ledge she sleeps on (RoostBeast.on_the_way) the dragon passes neither rock nor the sky over the hole;
##        not asked where her hall has its stones: there she sleeps on no ledge and comes through the roof (LordRoost)
##   LM7  every lord with a body has a row in lord_tops.json, and a hall that was asked
## The end of the level's volume is a roof too: over a roost hangs its piece of sky there. Walls are not asked.
## Planted: in the halls as they were before (LordHalls.planted_low) some lord does not stand upright.
## godot --headless --path game --script res://world/dungeons/tests/test_lord_rooms.gd [-- --kinds a,b]

const TIERS := [2, 3, 5]
const MOST := 0.95
const GAP_M := 0.05                    # between his crown and the stone
const S := DungeonBestiary.S
const CHEST := 24                      # cells: stone that stands higher than this from the floor is a wall, not a roof
const FOOT := 8                        # cells: with something solid between here and CHEST it is no roof that is over it but the next board of a rack,
                                       # the lintel of a niche: what bears it keeps him off (a crypt's hall, 5 m high all over, failed by one
                                       # rack for the dead in its corner; DB, 30 December). A step or a dais is lower, and its roof is asked
const ROWS := [["LM1", ["stands", "struck"]], ["LM2", ["walks"]], ["LM3", ["reels", "falls"]], ["LM4", ["shows"]]]
const LANDS_M := 5.0                   # so near the middle of her hall the dragon comes down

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


## The air over each place of the boss's room of this plan: for every place the lowest roof in each ring of a metre about it, `rings` of them.
static func air_of(plan: Dictionary, rings: int, within_m := INF) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	var pk := DbBossBook.boss_pack(plan)
	if pk.is_empty():
		return out
	var lv := int(pk.get("level", 0))
	var built := SiteDungeonBuilder.build_level(plan, lv)
	var w := SiteDungeonWalk.lint(built, plan, lv, {keep_reach = true})
	var reach: Dictionary = w.get("reach", {})
	var room: Dictionary = (built.rooms as Dictionary).get(String(pk.get("room", built.get("hero_room", ""))), {})
	if room.is_empty():
		return out
	var vol := built.volume as VoxelVolume
	var sz := vol.get_size()
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo := ((room.lo as Vector3i) - o).clamp(Vector3i.ZERO, sz)
	var hi := ((room.hi as Vector3i) - o).clamp(Vector3i.ZERO, sz)
	lo += Vector3i(2, 0, 2)                # (the mouldings of a dressed wall stand out from it by one voxel, 6 cm: they are the wall)
	hi -= Vector3i(2, 0, 2)
	var fy := int(room.get("floor_y", (room.lo as Vector3i).y)) - o.y
	var great := rings > 8
	var fine := 8 if great else 4
	var step := 16 if great else 8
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
			var bears := false
			for k in range(FOOT, CHEST):
				bears = bears or vol.get_voxel(x, fy + k, z) != 0
			if bears:
				roof[iz * nx + ix] = INF
				continue
			while y < sz.y and vol.get_voxel(x, y, z) == 0:
				y += 1
			roof[iz * nx + ix] = float(y)
	var about: Array[Vector3i] = []
	var r := ceili(rings / S / fine)
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var ring := int(Vector2(dx, dz).length() * fine * S)
			if ring < rings:
				about.append(Vector3i(dx, ring, dz))
	for z in range(lo.z + 4, hi.z - 4, step):
		for x in range(lo.x + 4, hi.x - 4, step):
			if Vector2(x - (lo.x + hi.x) * 0.5, z - (lo.z + hi.z) * 0.5).length() * S > within_m:
				continue
			for dy in range(-6, 24):
				if not reach.has(Vector3i(x, fy + dy, z)):
					continue
				var low := PackedFloat32Array()
				low.resize(rings)
				low.fill(INF)
				var cx := (x - lo.x) / fine
				var cz := (z - lo.z) / fine
				for a in about:
					var ix := cx + a.x
					var iz := cz + a.z
					if ix >= 0 and iz >= 0 and ix < nx and iz < nz:
						low[a.y] = minf(low[a.y], (roof[iz * nx + ix] - float(fy + dy)) * S)
				out.append(low)
				break
	return out


## How far (metres) a body of these heights stands through a roof or the end of the level on its way from the ledge to each place it
## may come down on; [the worst, where that is]. INF: the level has no ledge.
static func leap_of(plan: Dictionary, body: String, tall: Array) -> Array:
	var built := SiteDungeonBuilder.build_level(plan, int(DbBossBook.boss_pack(plan).get("level", 0)))
	var ledge := RoostBeast.ledge_of(built)
	if ledge.is_empty():
		return [INF, "no ledge"]
	var vol := built.volume as VoxelVolume
	var sz := vol.get_size()
	var bed: Vector3 = RoostBeast.bed(ledge, vol, body, 1.0).at
	var worst := -INF
	var where := ""
	var n := 0
	for to in RoostBeast.landings(ledge):
		n += 1
		to.y = maxf(0.0, float(RoostBeast.top_at(vol, Vector3(to.x, float(ledge.y) + 24.0, to.z))))
		for u: float in [0.0, 0.1, 0.2, 0.3, 0.4, 0.6, 0.8, 1.0]:
			var at := RoostBeast.on_the_way(bed, to, u)
			for ring in tall.size():
				for q in 16:
					var x := int(at.x + sin(q * TAU / 16.0) * (ring + 0.5) / S)
					var z := int(at.z + cos(q * TAU / 16.0) * (ring + 0.5) / S)
					var y := int(at.y) + CHEST
					if float(tall[ring]) <= 0.0 or x < 0 or z < 0 or x >= sz.x or z >= sz.z or y < sz.y and vol.get_voxel(x, y, z) != 0:
						continue
					while y < sz.y and vol.get_voxel(x, y, z) == 0:
						y += 1
					var through := float(tall[ring]) + GAP_M - (float(y) - at.y) * S
					if through > worst:
						worst = through
						where = "landing %d, %.0f of a hundred of the way, %d m from her middle, %s" % [n, u * 100.0, ring, "the sky" if y >= sz.y else "rock"]
	return [worst, where]


## The share of those places where a body of these heights has air.
static func share(air: Array[PackedFloat32Array], tall: Array) -> float:
	var n := 0
	for low in air:
		var fits := true
		for i in mini(tall.size(), low.size()):
			fits = fits and (float(tall[i]) <= 0.0 or low[i] >= float(tall[i]) + GAP_M)
		n += int(fits)
	return float(n) / maxf(1.0, air.size())


static func record(kind: String, tier: int, more := {}) -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "roof_%s_%d" % [kind, tier], seed = 4000 + tier * 131, kind = kind, tier = tier}).merged({"fits": true}, true).merged(more, true)


func _measure(plans: Array, rings: Array) -> Dictionary:
	var got := {}
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var a := air_of(plans[j] as Dictionary, int(rings[j]))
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
	var rings: Array = []
	for kind: String in lords:
		var most := 1
		for body: String in lords[kind]:
			for posture: String in tops[body]:
				if tops[body][posture] is Array and posture != "carries":
					most = maxi(most, (tops[body][posture] as Array).size())
		for tier: int in TIERS:
			jobs.append([kind, tier])
			plans.append(SiteDungeonPlanner.plan(record(kind, tier), knobs))
			rings.append(most)
	var got := _measure(plans, rings)
	for j in jobs.size():
		var air: Array[PackedFloat32Array] = got[j]
		var kind := String(jobs[j][0])
		if air.is_empty():
			_ok("LM7", false, "%s tier %d has no boss's room" % jobs[j])
			continue
		for body: String in lords[kind]:
			if DbBossBook.def_of(body.trim_prefix("boss_")).has("body_style") and String((plans[j].levels[-1] as Dictionary).get("style", "")) != String(DbBossBook.def_of(body.trim_prefix("boss_")).body_style):
				_ok("LM7", false, "%s in %s tier %d: the place does not end in the hall made for this body" % [body, kind, jobs[j][1]])
				continue
			asked[body] = true
			if (tops[body] as Dictionary).has("flies"):
				var mid := air_of(plans[j], (tops[body]["flies"] as Array).size(), LANDS_M)
				_ok("LM5", not mid.is_empty() and share(mid, tops[body]["flies"]) == 1.0, "%s comes down in %s tier %d: air for it on %.0f of a hundred of the places within %.0f m of the middle (%d)" % [body, kind, jobs[j][1], floorf(share(mid, tops[body]["flies"]) * 100.0), LANDS_M, mid.size()])
			for row: Array in ROWS:
				for posture: String in row[1]:
					if (tops[body] as Dictionary).has(posture):
						var s := share(air, tops[body][posture])
						_ok(row[0], s >= MOST, "%s %s in %s tier %d: air for it on %.0f of a hundred of the floor (%d places)" % [body, posture, kind, jobs[j][1], floorf(s * 100.0), air.size()])
	for j in jobs.size():
		for body: String in lords[jobs[j][0]]:
			if (tops[body] as Dictionary).has("flies") and LordPieces.of(plans[j]).is_empty():
				var w := leap_of(plans[j], body, tops[body]["flies"])
				_ok("LM9", float(w[0]) <= 0.0, "%s in %s tier %d comes down from her ledge: %.1f m through it at the worst (%s)" % [body, jobs[j][0], jobs[j][1], w[0], w[1]])
	_called(tops, knobs, only)
	if only.is_empty():
		var bodies := tops.keys()
		_ok("LM7", without.is_empty() and bodies.all(func(b: String) -> bool: return asked.has(b)), "%d bodies measured, %d asked; without a row: %s; without a hall: %s" % [bodies.size(), asked.size(), without, bodies.filter(func(b: String) -> bool: return not asked.has(b))])
	LordHalls.planted_low = true
	var before := _measure([SiteDungeonPlanner.plan(record("blight", 2), knobs)], [4])
	LordHalls.planted_low = false
	var was := share(before[0], tops["boss_bog_hag"]["stands"])
	_ok("LM8", not (before[0] as Array).is_empty() and was < MOST, "planted: in a hall as low as they were the hag stands upright on %.0f of a hundred" % (was * 100.0))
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
	var got := _measure(plans, names.map(func(_n: String) -> int: return tall.size()))
	for j in plans.size():
		var s := share(got[j], tall)
		_ok("LM6", s >= MOST, "the troll with his pillar in %s: air for it on %.0f of a hundred of the floor (%d places)" % [names[j], floorf(s * 100.0), (got[j] as Array).size()])
