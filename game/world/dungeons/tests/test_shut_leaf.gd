extends SceneTree
## A shut door, gate or seal is shut for everybody (a leaf is one cell thick, and foes went through it between two of the
## places a step is felt at). Every one of every level of the seeds, as built: shut from the start.
##   SL1  no way of the graph leads through a leaf
##   SL2  no body gets through it on its legs, at any pace up to a leap, pressing on it from either side
##   SL3  nobody sees, strikes or spits through it (DungeonBestiary.wall_between), over its whole width
##   SL4  a shot that sticks in it does not hurt who stands behind it; with the door gone the same shot does
##   SL5  what lurks on the ceiling behind it does not drop on him; with the door gone it stirs
##   SL6  a body that stands in the leaf when it shuts, or against it, gets free, and to its own side
##   SLP  planted: felt as thin as it is, ways lead through it
## (Companions do not come below ground; hired and hostile people walk by the same DungeonPaths.)
##   godot --headless --path game --script res://world/dungeons/tests/test_shut_leaf.gd [-- --kinds=delve_hold,sewer|all --seeds=1-3]  (seeds 1-5 when not told: in 1 and 2 no thin leaf stands where the planted fault could show)

const S := 1.0 / 16.0
const PACES: Array[float] = [0.9, 1.6, 2.9, 5.0, 8.0, 14.0, 30.0]

var _p := 0
var _f := 0
var hero: RigActor
var leaves := 0
var sides := 0
var bad := {SL1 = [], SL2 = [], SL3 = [], SL4 = [], SL5 = [], SL6 = []}
var shots := 0
var lurks := 0
var held := 0
var thin := 0
var bars := 0
var plant_ways := 0
var plant_shots := 0
var plant_lurks := 0
var open_shots := [0, 0]               # a plain arrow at him in the open: shot, hurt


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
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	hero = RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), 0.0, arena.mat, arena.glow).actor
	hero.process_mode = Node.PROCESS_MODE_DISABLED                       # (he only stands there)
	var span := _arg("seeds", "1-5").split("-")
	var asked := _arg("kinds", "delve_hold,sewer")
	var kinds: PackedStringArray = PackedStringArray((ThemeData.table("dungeons/kinds.json").kinds as Dictionary).keys()) if asked == "all" else asked.split(",")
	for kind: String in kinds:
		for s in range(int(span[0]), int(span[-1]) + 1):
			var rec := SiteDungeonRecord.from_dict({site_id = "leaf_%s_%d" % [kind, s], seed = 7000 + s * 131, kind = kind, tier = 1 + s % 3})
			var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
			for lv in (p.levels as Array).size():
				_level("%s/s%d/L%d" % [kind, s, lv], p, lv)
				await process_frame
	_ok("SL1", leaves > 0 and (bad.SL1 as Array).is_empty(), "%d doors, gates and seals of %d kinds (%d of them thinner than a step): %d ways through %s" % [leaves, kinds.size(), thin, (bad.SL1 as Array).size(), _few("SL1")])
	_ok("SL2", sides > 0 and (bad.SL2 as Array).is_empty(), "%d sides pressed on at paces of 0.06 to 1.9 m: %d got through %s" % [sides, (bad.SL2 as Array).size(), _few("SL2")])
	_ok("SL3", (bad.SL3 as Array).is_empty(), "%d doors and seals one sees through %s (and %d gates of bars, which one may)" % [(bad.SL3 as Array).size(), _few("SL3"), bars])
	_ok("SL4", shots > 0 and plant_shots >= shots * 0.8 and (bad.SL4 as Array).is_empty(), "%d shots stuck in the leaf, %d hurt who stood behind %s; with the door gone %d did" % [shots, (bad.SL4 as Array).size(), _few("SL4"), plant_shots])
	_ok("SL4", open_shots[0] > 0 and open_shots[1] == open_shots[0], "%d plain arrows at one who stands in the open, %d hurt him" % open_shots)
	_ok("SL5", lurks > 0 and plant_lurks > 0 and (bad.SL5 as Array).is_empty(), "%d lurkers, %d stirred or dropped %s; with the door gone %d did" % [lurks, (bad.SL5 as Array).size(), _few("SL5"), plant_lurks])
	_ok("SL6", held > 0 and (bad.SL6 as Array).is_empty(), "%d bodies held by a leaf, %d not free on their own side %s" % [held, (bad.SL6 as Array).size(), _few("SL6")])
	_ok("SLP", plant_ways > 0, "planted, a leaf felt as thin as it is: %d ways lead through" % plant_ways)
	print("SUMMARY: %d passed, %d failed" % [_p, _f])
	quit(0 if _f == 0 else 1)


func _few(id: String) -> String:
	return str((bad[id] as Array).slice(0, 12))


func _level(label: String, p: Dictionary, lv: int) -> void:
	var built := SiteDungeonBuilder.build_level(p, lv)
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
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
	var one: Dictionary = {}
	for rec: Dictionary in b.occupants:
		if one.is_empty() and not rec.has("db_boss"):
			one = rec
		else:
			rec.alive = false
	if not one.is_empty() and b.paths != null:
		one.radius = 0.4
		one.room_c = DungeonPaths.TIGHT
		one.lurk = false
		one.dormant = false
		one.immune = []
		for bk: Dictionary in built.get("blockers", []):
			if b.paths.shut.has(String(bk.id)):
				_leaf(label, b, one, bk, o, built)
	b.free()


func _leaf(label: String, b: DungeonBestiary, one: Dictionary, bk: Dictionary, o: Vector3i, built: Dictionary) -> void:
	var id := String(bk.id)
	var lo := (bk.lo as Vector3i) - o
	var hi := (bk.hi as Vector3i) - o
	var out := Vector3(1, 0, 0) if hi.x - lo.x < hi.z - lo.z else Vector3(0, 0, 1)
	var along := Vector3(out.z, 0, out.x)
	var mid := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	var half := absf(Vector3(hi - lo).dot(out)) * 0.5
	var wood := AABB(Vector3(lo) - Vector3(0, 24, 0), Vector3(hi - lo) + Vector3(0, 24, 0))
	var name := "%s %s" % [label, id]
	leaves += 1
	thin += int(half * 2.0 < DungeonPaths.TIGHT)
	var spots: Array[Vector3] = [Vector3.INF, Vector3.INF]
	for i in 2:
		var c := mid + out * (1.0 if i == 0 else -1.0) * (half + 14.0)
		for dy: float in [0.0, 5.0, -5.0, 10.0, -10.0]:
			var y := b.paths.stand(c + Vector3(0, dy, 0))
			if y >= 0:
				spots[i] = Vector3(c.x, y, c.z)
				break
	var both := spots[0].is_finite() and spots[1].is_finite()
	if both:
		if _through(b.paths.way(spots[0], spots[1]), wood):
			bad.SL1.append(name)
		if half * 2.0 < DungeonPaths.TIGHT:
			DungeonPaths.thin_grow = 0
			b.paths.open_door(id)
			b.paths.shut_door(id, lo, hi)
			plant_ways += int(_through(b.paths.way(spots[0], spots[1]), wood))
			DungeonPaths.thin_grow = 1
			b.paths.open_door(id)
			b.paths.shut_door(id, lo, hi)
	for i in 2:
		if not spots[i].is_finite():
			continue
		sides += 1
		var side := 1.0 if i == 0 else -1.0
		for pace: float in PACES:
			for k: float in [-5.0, 0.0, 5.0]:
				var at := spots[i] + along * k
				if not b.paths.room_at(at):
					continue
				for n in 24:
					var next := b._move_clamped(one, at, at - out * side * pace)
					if wood.intersects_segment(at, next) != null:
						if bad.SL2.is_empty() or bad.SL2[-1] != name:
							bad.SL2.append(name)
						break
					at = next
		for d0: float in [0.0, half, half + 2.0, half + 4.0]:
			for want: Vector3 in [out * side, along]:
				var at2 := mid + out * side * d0
				at2.y = spots[i].y
				held += 1
				for n in 24:
					at2 = b._move_clamped(one, at2, at2 + want * 1.6)
				if not b.paths.room_at(at2) and _arg("why", "") != "":
					_why(b, name, mid, out, half, at2)
				if not b.paths.room_at(at2) or (d0 > 0.0 and (at2 - mid).dot(out) * side < 0.0):
					if bad.SL6.is_empty() or bad.SL6[-1] != name:
						bad.SL6.append(name)
	if not both:
		return
	for k in range(int(-absf(Vector3(hi - lo).dot(along)) * 0.5) + 2, int(absf(Vector3(hi - lo).dot(along)) * 0.5) - 1):
		if String(bk.kind) in ["gate", "valve"]:
			bars += 1                                       # iron bars: one sees through them, and an arrow finds its way
			break
		if not b.wall_between(spots[0] + along * k, spots[1] + along * k):
			bad.SL3.append("%s at %d" % [name, k])
			break
	var stuck := mid + out * (half + 0.4)
	stuck.y = spots[1].y + minf(18.0, b._height_of(one) * 0.6 / S)      # (at the height of his chest, or it flies over him)
	one.alive = true
	one.cell = spots[1] + out * 7.0
	shots += 1
	if _shot(b, stuck, -out):
		bad.SL4.append(name)
	var hangs := _hangs(b, one, spots)
	lurks += 1
	if hangs:
		bad.SL5.append(name)
	ValleySiteDungeons.clear_blocker(built, id)
	b.paths.open_door(id)
	one.lurk = false
	one.cell = spots[1] + out * 7.0                          # (the row of the lurkers had moved him a step back, out of a shot's reach)
	plant_shots += int(_shot(b, stuck, -out))
	open_shots[0] += 1
	open_shots[1] += int(_shot(b, one.cell + Vector3(0, minf(18.0, b._height_of(one) * 0.6 / S), 0), -out))
	plant_lurks += int(_hangs(b, one, spots))
	one.lurk = false


## (-- --why=1) Who can stand where round a leaf that held somebody: # room for a body, + a place to stand, . none, W the leaf.
func _why(b: DungeonBestiary, name: String, mid: Vector3, out: Vector3, half: float, at: Vector3) -> void:
	print("  %s: stays at %s, %.1f out of the middle of a leaf %.0f thick" % [name, at, (at - mid).dot(out), half * 2.0])
	var along := Vector3(out.z, 0, out.x)
	for k in range(-12, 13):
		var row := ""
		for d in range(-22, 23):
			var c := mid + out * d + along * k
			c.y = at.y
			var x := absf(d) <= half and b.paths.in_shut(roundi(c.x), roundi(c.y), roundi(c.z))
			row += "O" if Vector2(c.x - at.x, c.z - at.z).length() < 0.6 else ("W" if x else ("#" if b.paths.room_at(c) else ("+" if b.paths.stand(c) >= 0 else ".")))
		print("    ", row)


func _through(way: PackedVector3Array, wood: AABB) -> bool:
	for i in range(1, way.size()):
		if wood.intersects_segment(way[i - 1], way[i]) != null:
			return true
	return false


func _shot(b: DungeonBestiary, at: Vector3, dir: Vector3) -> bool:
	return bool(b.register_projectile_hit({position = b.cell_to_world(at), dir = dir, damage = 0.01, variant = "arrow", attacker_slot = 0}).get("hit", false))


## Whether the one on the ceiling on the far side stirs for the hero on this side.
func _hangs(b: DungeonBestiary, one: Dictionary, spots: Array[Vector3]) -> bool:
	hero.global_position = b.cell_to_world(spots[0])
	one.cell = spots[1]
	one.lurk = true
	one.special = ""
	one["stir_t"] = -1.0
	b._begin_special(one, [{"slot": 0, "actor": hero}])
	return not bool(one.lurk) or float(one.stir_t) >= 0.0 or String(one.special) != ""
