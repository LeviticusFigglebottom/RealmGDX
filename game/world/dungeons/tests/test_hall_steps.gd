extends SceneTree
## A man on a table, a dais or a fallen stone in a hall is no safe man, PLAYED (the crag's camp, 1 January: there he was). In one level of
## each kind, its own dwellers: where he can jump up to (JUMP_V and the mantle: 18 voxels above where a body walks), the place farthest from
## all ground a body walks on. He stands there and draws nothing; one dweller who fights with his hands is set three metres off.
##   HS1  in 25 s a blow of his lands, or he stands out of his sight (DungeonBestiary._from_archer)
##   HS2  nobody's feet leave the ground a body walks on
##   HS3  planted: the same man 3 m from all ground is reached by none (the measure can tell)
## It prints for each kind how far the worst place is from the ground, and how many places lie beyond an arm's reach.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_hall_steps.gd [-- --kinds=crypt,mine]

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const UP := 18                       # voxels: a jump of 0.65 m and the mantle of 0.5
const HEAD := 26
const DT := 0.05
const SECS := 25.0
const S := DungeonBestiary.S

var _p := 0
var _f := 0
var _hero: RigActor


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(3000.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])


func _run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	_hero = Rig.hero(holder, 0, 2502)
	var kinds: Array = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			kinds = Array(a.substr(8).split(","))
	var planted := false
	for kind: String in kinds:
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "hs", seed = 4242, kind = kind, tier = 2, biome = "mixed_forest"}), DungeonRoster.resolve_knobs({}))
		var li := 0
		var built := SiteDungeonBuilder.build_level(plan, li)
		for b: Dictionary in built.get("blockers", []):
			ValleySiteDungeons.clear_blocker(built, String(b.id))
		var reach: Dictionary = SiteDungeonWalk.lint(built, plan, li, {keep_reach = true}).get("reach", {})
		var rows: Array = SiteDungeonOccupants.plan(plan, li, built, reach).occupants
		if rows.is_empty() or reach.is_empty():
			print("  (%s: nobody on its first level)" % kind)
			continue
		var tops := _tops(built.volume, reach)
		var far: Array = tops.filter(func(t: Array) -> bool: return float(t[0]) > 1.3)
		print("  %s: %d places to jump up to, %d of them more than 1.3 m from the ground, the worst %.2f m" % [kind, tops.size(), far.size(), float(tops[0][0]) if not tops.is_empty() else 0.0])
		if tops.is_empty():
			continue
		_play(kind, plan, built, reach, rows, tops[0])
		if not planted and float(tops[0][0]) < 1.5:
			planted = true
			var lonely := _played(plan, built, reach, rows, Vector3(tops[0][1]) + Vector3(0, 48, 0), tops[0][2])
			_ok(int(lonely.landed) == 0, "HS3 planted: three metres over everybody no blow lands: %d" % lonely.landed)
	_ok(planted, "HS3 was played")
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)


func _play(kind: String, plan: Dictionary, built: Dictionary, reach: Dictionary, rows: Array, top: Array) -> void:
	var r := _played(plan, built, reach, rows, Vector3(top[1]), top[2])
	_ok(int(r.landed) >= 1 or bool(r.hidden), "HS1 %s: %.2f m from the ground and %.2f m up, a %s: %d blows begun, %d landed, %.1f m off at the end%s" % [
		kind, float(top[0]), (top[1].y - top[2].y) * S, r.who, r.begun, r.landed, r.off, ", out of sight" if r.hidden else ""])
	_ok(int(r.astray) == 0, "HS2 %s: its feet stay on the ground (%d steps off it)" % [kind, r.astray])


func _played(plan: Dictionary, built: Dictionary, reach: Dictionary, rows: Array, at: Vector3, below: Vector3i) -> Dictionary:
	var fr := ValleySiteDungeons.field_roster(rows, [])
	var best := DungeonBestiary.new()
	root.add_child(best)
	var pre := DungeonBestiary.plan_data(built, reach, 5, fr.roster)
	pre["layout"] = ValleySiteDungeons.layout_of(rows, [], pre["monster_data"])
	best.pre_planned = pre
	best.delve = DelveSettings.profile(DelveSettings.default_id())
	best.setup(built, reach, 5, Vector3.ZERO, Vector3.ZERO, false, fr.roster)
	var out := {begun = 0, landed = 0, astray = 0, off = 0.0, hidden = false, who = "nobody"}
	var rec := {}
	for o: Dictionary in best.occupants:
		if bool(o.get("lurk", false)) or String(o.get("special_kind", "")) != "":
			continue
		if rec.is_empty() or float(o.radius) < float(rec.radius):
			rec = o
	if rec.is_empty():
		rec = best.occupants[0]
	for o: Dictionary in best.occupants:
		o.hold_t = 0.0 if o == rec else 1e9
	var from := Vector3i.ZERO
	var bd := INF
	for c: Vector3i in reach:
		var d := absf(Vector3(c).distance_to(Vector3(below)) * S - 3.0)
		if d < bd and best.paths.room_at(Vector3(c), best._wide(rec)):
			bd = d
			from = c
	rec.cell = Vector3(from)
	rec.awake = true
	out.who = String(rec.species)
	_hero.global_position = best.cell_to_world(at)
	best.enemy_attack_resolved.connect(func(b: Dictionary) -> void:
		if String(b.get("attacker_id", "")) == String(rec.id) and String(b.result) != "missed":
			out.landed += 1)
	var was := int(rec.swing_n)
	for i in int(SECS / DT):
		_hero.hp = 100.0
		if _hero.vitals != null:
			_hero.vitals.hp = 100.0
		best.tick_combat(DT, [{slot = 0, actor = _hero, untouchable = false, gait = "walk"}])
		if best._stand_at(rec.cell).x < 0:
			out.astray += 1
	out.begun = int(rec.swing_n) - was
	out.off = best.cell_to_world(rec.cell).distance_to(_hero.global_position)
	out.hidden = best.wall_between(rec.cell, best.world_to_cell(_hero.global_position))
	root.remove_child(best)
	best.free()
	return out


## Where he can get up to and a body of the level does not walk: [[metres from the nearest ground, the cell, that ground]], the worst first.
func _tops(vol: VoxelVolume, reach: Dictionary) -> Array:
	var sz := vol.get_size()
	var seen := {}
	var q: Array = []                  # [cell, its ground]
	for c: Vector3i in reach:
		q.append([c, c])
	var h := 0
	var out: Array = []
	while h < q.size():
		var c: Vector3i = q[h][0]
		var g: Vector3i = q[h][1]
		h += 1
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var n := c + d
			if n.x < 1 or n.z < 1 or n.x >= sz.x - 1 or n.z >= sz.z - 1:
				continue
			for y in range(mini(c.y + UP, sz.y - HEAD - 1), maxi(c.y - 6, 1), -1):
				if vol.get_voxel(n.x, y - 1, n.z) == 0 or vol.get_voxel(n.x, y, n.z) != 0:
					continue
				var s := Vector3i(n.x, y, n.z)
				if reach.has(s) or seen.has(s) or y > g.y + UP:
					continue
				var free := true
				for k in range(0, HEAD, 3):
					free = free and vol.get_voxel(n.x, y + k, n.z) == 0
				if not free:
					continue
				seen[s] = true
				q.append([s, g])
				# (his body is 9 voxels broad: a place with a wall beside it is none)
				var wide := true
				for e: Vector3i in [Vector3i(4, 0, 0), Vector3i(-4, 0, 0), Vector3i(0, 0, 4), Vector3i(0, 0, -4)]:
					wide = wide and vol.get_voxel(clampi(n.x + e.x, 0, sz.x - 1), y + 10, clampi(n.z + e.z, 0, sz.z - 1)) == 0
				if wide and y - g.y > 4:
					out.append([Vector2(s.x - g.x, s.z - g.z).length() * S, s, g])
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	return out
