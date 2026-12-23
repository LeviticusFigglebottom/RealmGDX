extends SceneTree
## A door is shut in a beast's face in a real plan that has another way to where the hero stands: it WALKS that way, through
## the rooms, on its own legs (DungeonBestiary.tick_combat), and leaves the door whole (lead: "a way laid into the graph does
## not show whether he gets through the rooms"). Every door of every level of the seeds is tried from both sides, with
## everything else in the level open.
##   WR1  the seeds have such doors: how many, with how long a way round
##   WR2  every one that has a way within DungeonBestiary.ROUND_DOOR_M is walked: from the door to the hero, the seconds, the metres
##        walked and the rooms gone through in its row; nobody throws himself at the door
##   WR4  no way and no walk goes through the wood of a shut leaf, at whatever cell it is felt (the leaf is one cell thick)
##        (these plans hardly have a loop of ordinary length: one place made by hand has, and is walked with the rest)
##   WR3  planted: the way is blocked half along it, and the ways do not know it: it does not arrive
## Told: a door one gets past beside its leaf (a way round under BESIDE_M), with a map of the spot.
##   godot --headless --path game --script res://world/dungeons/tests/test_door_way_round.gd [-- --kinds=delve_hold,mine|all --seeds=1-12]

const S := 1.0 / 16.0
const HZ := 20.0
const BESIDE_M := 5.0

var _p := 0
var _f := 0
var hero: RigActor
var arena: RigArena
var doors := 0
var none := 0
var far := 0
var walked := 0
var blows := 0
var lengths: Array[float] = []
var beside: Array[String] = []
var fell_short: Array[String] = []
var planted := {}
var _hand_done := false
var _leaf := AABB()
var through: Array[String] = []


func _initialize() -> void:
	create_timer(1400.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _arg(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return d


func _ok(id: String, good: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if good else "FAIL", id, what])
	_p += int(good)
	_f += int(not good)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	arena = RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	hero = RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), 0.0, arena.mat, arena.glow).actor
	hero.process_mode = Node.PROCESS_MODE_DISABLED                       # (he only stands there)
	var span := _arg("seeds", "1-12").split("-")
	var asked := _arg("kinds", "delve_hold")
	var kinds: PackedStringArray = PackedStringArray((ThemeData.table("dungeons/kinds.json").kinds as Dictionary).keys()) if asked == "all" else asked.split(",")
	for kind: String in kinds:
		for s in range(int(span[0]), int(span[-1]) + 1):
			var rec := SiteDungeonRecord.from_dict({site_id = "round_%s_%d" % [kind, s], seed = 7000 + s * 131, kind = kind, tier = 1 + s % 3})
			var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
			for lv in (p.levels as Array).size():
				_level("%s/s%d/L%d" % [kind, s, lv], p, lv)
				await process_frame
	lengths.sort()
	_ok("WR1", walked > 0, "%d doors tried from both sides: %d times no other way, %d times one longer than %.0f m, %d within it; the ways round (m): %s" % [doors, none, far, DungeonBestiary.ROUND_DOOR_M, walked,
		", ".join(lengths.map(func(l: float) -> String: return "%.0f" % l))])
	for bs: String in beside:
		print("  PAST THE LEAF %s" % bs)
	_ok("WR2", walked > 0 and fell_short.is_empty() and blows == 0, "%d walked, %d did not arrive %s, %d threw themselves at the door" % [walked, fell_short.size(), str(fell_short), blows])
	_ok("WR3", not planted.is_empty() and not bool(planted.came), "planted, the way blocked half along it: %s" % str(planted.get("row", "nobody to plant")))
	_ok("WR4", through.is_empty(), "%d ways or walks went through a shut leaf %s" % [through.size(), str(through)])
	print("SUMMARY: %d passed, %d failed" % [_p, _f])
	quit(0 if _f == 0 else 1)


func _level(label: String, p: Dictionary, lv: int) -> void:
	var built := SiteDungeonBuilder.build_level(p, lv)
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	for bk: Dictionary in built.get("blockers", []):
		ValleySiteDungeons.clear_blocker(built, String(bk.id))
	var leaves: Array = (built.get("blockers", []) as Array).filter(func(b: Dictionary) -> bool: return SiteDoors.is_door(b) and b.has("leaf"))
	if leaves.is_empty():
		return
	var reach: Dictionary = SiteDungeonWalk.lint(built, p, lv, {keep_reach = true}).get("reach", {})
	var occ: Array = SiteDungeonOccupants.plan(p, lv, built, reach).get("occupants", [])
	if occ.is_empty():
		return
	var roster: Array = ValleySiteDungeons.field_roster(occ, []).roster
	var pre := DungeonBestiary.plan_data(built, reach, 1, roster)
	pre["layout"] = ValleySiteDungeons.layout_of(occ, [], pre["monster_data"])
	var b := DungeonBestiary.new()
	root.add_child(b)
	b.pre_planned = pre
	b.setup(built, reach, 1, Vector3.ZERO, Vector3.ZERO, false, roster)
	b.door_hand = func(_id: String, _rec: Dictionary, _act: StringName, _force: float) -> bool:
		blows += 1
		return false
	var one: Dictionary = {}
	for rec: Dictionary in b.occupants:
		if one.is_empty() and not rec.has("db_boss") and not bool(rec.get("lurk", false)) and not bool(rec.get("dormant", false)):
			one = rec
		else:
			rec.alive = false
	if not one.is_empty() and not _hand_done:
		_hand_done = true
		_hand_made(b, one)
	if not one.is_empty():
		var ai: MonsterAI = one.ai
		ai.species_data = ai.species_data.duplicate(true)
		ai.species_data["archetype_id"] = "great_beast"                     # it has no hands: it would have to beat the door down
		for bk2: Dictionary in leaves:
			_door(label, b, one, bk2, o, built)
	b.free()


## Two rooms with a door between them and a passage that leads round by the south: the plans hardly have such a loop
## within reach (told to the dungeons lane), so the way of ordinary length is walked here, with the same legs.
func _hand_made(b: DungeonBestiary, one: Dictionary) -> void:
	var size := Vector3i(152, 52, 112)
	var open: Array[Rect2i] = [Rect2i(8, 8, 64, 64), Rect2i(80, 8, 64, 64), Rect2i(72, 30, 8, 20), Rect2i(8, 84, 136, 20),
		Rect2i(12, 72, 24, 12), Rect2i(116, 72, 24, 12)]
	var vol := VoxelVolume.new()
	vol.create(size)
	var free := {}
	for x in size.x:
		for z in size.z:
			var air := open.any(func(q: Rect2i) -> bool: return q.has_point(Vector2i(x, z)))
			if air:
				free[Vector2i(x, z)] = true
			for y in size.y:
				if y < 10 or y >= 48 or not air:
					vol.set_voxel(x, y, z, 1)
	var cols := {}
	for c: Vector2i in free:
		var clear := true
		for dx in range(-4, 5):
			for dz in range(-4, 5):
				clear = clear and (dx * dx + dz * dz > 20 or free.has(c + Vector2i(dx, dz)))
		if clear:
			cols[c] = PackedInt32Array([10])
	var leaf := PackedInt32Array()
	leaf.resize(20 * 38)
	leaf.fill(1)
	var was := [b._stand_cols, b.paths, b._walls]
	b._stand_cols = cols
	b.paths = DungeonPaths.build(cols)
	b._walls = vol
	var ai: MonsterAI = one.ai
	ai.species_data = ai.species_data.duplicate(true)
	ai.species_data["archetype_id"] = "great_beast"
	var built := {volume = vol, blockers = [], rooms = {
		north_west = {lo = Vector3i(8, 10, 8), hi = Vector3i(72, 48, 72)}, north_east = {lo = Vector3i(80, 10, 8), hi = Vector3i(144, 48, 72)},
		passage = {lo = Vector3i(8, 10, 84), hi = Vector3i(144, 48, 104)}}}
	_door("made by hand", b, one, {id = "lock:hand", lo = Vector3i(75, 10, 30), hi = Vector3i(76, 48, 50), leaf = leaf}, Vector3i.ZERO, built)
	b._stand_cols = was[0]
	b.paths = was[1]
	b._walls = was[2]


func _door(label: String, b: DungeonBestiary, one: Dictionary, bk: Dictionary, o: Vector3i, built: Dictionary) -> void:
	var id := String(bk.id)
	var lo := (bk.lo as Vector3i) - o
	var hi := (bk.hi as Vector3i) - o
	SiteDoors.leaf_back(built.volume as VoxelVolume, lo, hi, bk.leaf as PackedInt32Array)
	b.door_shut(id, lo, hi)
	doors += 1
	var mid := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	var out := Vector3(1, 0, 0) if hi.x - lo.x < hi.z - lo.z else Vector3(0, 0, 1)
	var thick := absf(Vector3(hi - lo).dot(out)) * 0.5
	var spots: Array[Vector3] = []
	for s: float in [1.0, -1.0]:
		var c := mid + out * s * (thick + 18.0)
		var y := b.paths.stand(c)
		spots.append(Vector3(c.x, y, c.z) if y >= 0 else b.paths.roomy(c))
	for side in 2:
		var from := spots[side]
		var to := spots[1 - side]
		one.radius = 0.4
		one.room_c = DungeonPaths.TIGHT
		var pts := b.paths.way(from, to)
		var last := from
		for q: Vector3 in pts:
			if AABB(Vector3(lo) - Vector3(0, 24, 0), Vector3(hi - lo) + Vector3(0, 24, 0)).intersects_segment(last, q) != null:
				through.append("%s %s side %d, the way" % [label, id, side])
				break
			last = q
		if not b._comes_to(pts, to, 2.0):
			none += 1
			continue
		var m := DungeonPaths.length_of(pts) * S
		lengths.append(m)
		if m > DungeonBestiary.ROUND_DOOR_M:
			far += 1
			continue
		if m < BESIDE_M and side == 0:
			beside.append("%s %s, %.1f m" % [label, id, m])
			_map(b, built, mid, lo, hi, from, to, pts)
		walked += 1
		_leaf = AABB(Vector3(lo) - Vector3(0, 24, 0), Vector3(hi - lo) + Vector3(0, 24, 0))
		var got := _walk(b, one, from, to, m, built, o)
		var row := "%s %s side %d: a way round of %.1f m, %s after %.1f s and %.1f m on foot, through %s" % [label, id, side, m, "at the hero" if got.came else "%.1f m from the hero" % got.left, got.t, got.went, " > ".join(got.rooms)]
		print("    " + row)
		if bool(got.crossed):
			through.append("%s %s side %d, on foot" % [label, id, side])
		if not bool(got.came):
			fell_short.append("%s %s side %d" % [label, id, side])
		elif planted.is_empty() and m > 6.0:
			var half := pts[pts.size() / 2]
			b.paths.shut["planted"] = [Vector3i(half) - Vector3i(24, 8, 24), Vector3i(half) + Vector3i(24, 24, 24)]     # (its joins stay: the ways do not know it)
			var hits := blows
			var no := _walk(b, one, from, to, m, built, o)
			blows = hits
			b.paths.shut.erase("planted")
			planted = {came = no.came, row = "%s %s side %d, %.1f m from the hero after %.1f s" % [label, id, side, no.left, no.t]}
	b.door_opened(id)
	ValleySiteDungeons.clear_blocker(built, id)


func _walk(b: DungeonBestiary, one: Dictionary, from: Vector3, to: Vector3, m: float, built: Dictionary, o: Vector3i) -> Dictionary:
	hero.global_position = b.cell_to_world(to)
	one.alive = true
	one.cell = from
	one.home = from
	one.awake = true
	one.seen_t = -1.0
	one.reel_t = 0.0
	one.hold_t = 0.0
	one.hurt_by_slot = 0
	one["leash_m"] = 60.0
	for k: String in ["way", "hunt", "door_t", "last_hero", "lost_t", "still_at", "look_at", "round", "tells"]:
		one.erase(k)
	one["hunt"] = {}
	(one.ai as MonsterAI).call("_transition", &"idle")
	var rooms: Array[String] = []
	var t := 0.0
	var went := 0.0
	var left := INF
	var came := false
	var crossed := false
	while t < m / 1.2 + 12.0 and not came:
		t += 1.0 / HZ
		var was := Vector3(one.cell)
		b.tick_combat(1.0 / HZ, [{"slot": 0, "actor": hero}])
		hero.vitals.reset()
		var now := Vector3(one.cell)
		went += was.distance_to(now) * S
		crossed = crossed or _leaf.intersects_segment(was, now) != null
		for rid: String in built.rooms:
			var rm: Dictionary = built.rooms[rid]
			if AABB(Vector3((rm.lo as Vector3i) - o), Vector3((rm.hi as Vector3i) - (rm.lo as Vector3i))).has_point(now + Vector3.UP * 2.0) and (rooms.is_empty() or rooms[-1] != rid):
				rooms.append(rid)
		left = now.distance_to(to) * S
		came = left < 2.2 and not b.wall_between(now, to)
	return {came = came, t = t, went = went, left = left, rooms = rooms, crossed = crossed}


## The floor round a door from above, two cells to a letter: # wall at the chest, . a floor one stands on, D the leaf, * the way, A and B the spots.
func _map(b: DungeonBestiary, built: Dictionary, mid: Vector3, lo: Vector3i, hi: Vector3i, from: Vector3, to: Vector3, pts: PackedVector3Array) -> void:
	var vol := built.volume as VoxelVolume
	var sz := vol.get_size()
	for dz in range(-30, 31):
		var line := ""
		for dx in range(-40, 41):
			var c := Vector3i(int(mid.x) + dx * 2, lo.y, int(mid.z) + dz * 2)
			var ch := " "
			if c.x < 0 or c.z < 0 or c.x >= sz.x or c.z >= sz.z:
				ch = " "
			elif c.x >= lo.x - 1 and c.x < hi.x + 1 and c.z >= lo.z - 1 and c.z < hi.z + 1:
				ch = "D"
			elif b.paths.stand(Vector3(c)) >= 0:
				ch = "."
			elif vol.get_voxel(c.x, mini(c.y + 17, sz.y - 1), c.z) != 0:
				ch = "#"
			for q: Vector3 in pts:
				if absf(q.x - c.x) <= 1.0 and absf(q.z - c.z) <= 1.0:
					ch = "*"
			if absf(from.x - c.x) <= 1.0 and absf(from.z - c.z) <= 1.0:
				ch = "A"
			elif absf(to.x - c.x) <= 1.0 and absf(to.z - c.z) <= 1.0:
				ch = "B"
			line += ch
		print("    |" + line)
