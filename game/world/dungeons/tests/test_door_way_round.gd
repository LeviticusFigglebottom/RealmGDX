extends SceneTree
## A door is shut in a beast's face in a real plan that has another way to where the hero stands: it WALKS that way, through
## the rooms, on its own legs (DungeonBestiary.tick_combat), and leaves the door whole (lead: "a way laid into the graph does
## not show whether he gets through the rooms"). Every door of every level of the seeds is tried from both sides, with
## everything else in the level open.
##   WR1  the seeds have such doors: how many, with how long a way round
##   WR2  every one that has a way within DungeonBestiary.LEASH_M is walked: from the door to the hero, the seconds, the metres
##        walked and the rooms gone through in its row; nobody throws himself at the door
##   WR3  planted: the way is blocked half along it, and the ways do not know it: it does not arrive
##   godot --headless --path game --script res://world/dungeons/tests/test_door_way_round.gd [-- --kinds=delve_hold --seeds=1-12]

const S := 1.0 / 16.0
const HZ := 20.0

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
var fell_short: Array[String] = []
var planted := {}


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
	for kind: String in _arg("kinds", "delve_hold").split(","):
		for s in range(int(span[0]), int(span[-1]) + 1):
			var rec := SiteDungeonRecord.from_dict({site_id = "round_%s_%d" % [kind, s], seed = 7000 + s * 131, kind = kind, tier = 1 + s % 3})
			var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
			for lv in (p.levels as Array).size():
				_level("%s/s%d/L%d" % [kind, s, lv], p, lv)
				await process_frame
	lengths.sort()
	_ok("WR1", walked > 0, "%d doors tried from both sides: %d times no other way, %d times one longer than %.0f m, %d within it; the ways round (m): %s" % [doors, none, far, DungeonBestiary.LEASH_M, walked,
		", ".join(lengths.map(func(l: float) -> String: return "%.0f" % l))])
	_ok("WR2", walked > 0 and fell_short.is_empty() and blows == 0, "%d walked, %d did not arrive %s, %d threw themselves at the door" % [walked, fell_short.size(), str(fell_short), blows])
	_ok("WR3", not planted.is_empty() and not bool(planted.came), "planted, the way blocked half along it: %s" % str(planted.get("row", "nobody to plant")))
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
	if not one.is_empty():
		var ai: MonsterAI = one.ai
		ai.species_data = ai.species_data.duplicate(true)
		ai.species_data["archetype_id"] = "great_beast"                     # it has no hands: it would have to beat the door down
		for bk2: Dictionary in leaves:
			_door(label, b, one, bk2, o, built)
	b.free()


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
		if not b._comes_to(pts, to, 2.0):
			none += 1
			continue
		var m := DungeonPaths.length_of(pts) * S
		lengths.append(m)
		if m > DungeonBestiary.LEASH_M:
			far += 1
			continue
		walked += 1
		var got := _walk(b, one, from, to, m, built, o)
		var row := "%s %s side %d: a way round of %.1f m, %s after %.1f s and %.1f m on foot, through %s" % [label, id, side, m, "at the hero" if got.came else "%.1f m from the hero" % got.left, got.t, got.went, " > ".join(got.rooms)]
		print("    " + row)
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
	while t < m / 1.2 + 12.0 and not came:
		t += 1.0 / HZ
		var was := Vector3(one.cell)
		b.tick_combat(1.0 / HZ, [{"slot": 0, "actor": hero}])
		hero.vitals.reset()
		var now := Vector3(one.cell)
		went += was.distance_to(now) * S
		for rid: String in built.rooms:
			var rm: Dictionary = built.rooms[rid]
			if AABB(Vector3((rm.lo as Vector3i) - o), Vector3((rm.hi as Vector3i) - (rm.lo as Vector3i))).has_point(now + Vector3.UP * 2.0) and (rooms.is_empty() or rooms[-1] != rid):
				rooms.append(rid)
		left = now.distance_to(to) * S
		came = left < 2.2 and not b.wall_between(now, to)
	return {came = came, t = t, went = went, left = left, rooms = rooms}
