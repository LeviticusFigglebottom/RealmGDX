extends SceneTree
## What the dwellers below do when he shoots at them from afar (DungeonBestiary._under_fire; the lead: "a bow may not fell two
## thirds of all foes before they arrive without cost ... foes that take cover, close in by zigzag ... count before damage
## does"). A hall 30 m long made by hand, a dweller of a real plan's roster, shots of a drawn shortbow led as a good archer
## leads them.
##   UF1  a nimble one comes on slantwise to both sides, sooner than it walks, and fewer of the shots find it
##   UF2  one that is not nimble comes straight and faster; bones come as ever
##   UF3  not shot at, nobody does any of it; a shot gone past counts, one behind a wall does not
##   UF4  he stands on a ledge without a way up: shot at, it goes where he cannot see it, and is not gone for good
##   UF5  near him it fights as ever: no weaving within near_m
##   BI1  a shot that a body hardly feels glances: the bar says so, the hand is stopped less; the second time he is told once
##        what it fears; planted: a wolf's hide is no such thing, and nothing is told
##   BI2  silver does more to what fears a blessing, by the table, and nothing more to a beast
##   UFP  planted: a dweller that is not told of the shots walks up their line and all find it
##   godot --headless --path game --script res://world/dungeons/tests/test_under_fire.gd

const S := 1.0 / 16.0
const HZ := 20.0
const ARROW_MPS := 46.0
const EVERY_S := 0.92

var _p := 0
var _f := 0
var hero: RigActor
var b: DungeonBestiary
var one: Dictionary


func _initialize() -> void:
	create_timer(600.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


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
	if not _dweller():
		_ok("UF1", false, "a dweller")
		quit(1)
		return
	_hall()
	var near := float(EncounterTuning.under_fire().near_m)
	var a := Vector3(40, 10, 100)
	var far := Vector3(430, 10, 100)
	var calm := _go("pack_hunter", a, far, false, true)
	var plain := _go("pack_hunter", a, far, true, false)
	var hunted := _go("pack_hunter", a, far, true, true)
	_ok("UF1", hunted.left > 0.4 and hunted.right > 0.4 and hunted.t < plain.t and hunted.hits < plain.hits * 0.75,
		"shot at it goes %.1f m to the one side and %.1f to the other, is there after %.1f s (not told of the shots %.1f), and %d of %d shots find it" % [hunted.left, hunted.right, hunted.t, plain.t, hunted.hits, hunted.shots])
	_ok("UFP", plain.shots >= 3 and plain.hits == plain.shots and maxf(plain.left, plain.right) < 0.2, "planted, not told: %d of %d shots find it, %.1f m off the line" % [plain.hits, plain.shots, maxf(plain.left, plain.right)])
	var bear := _go("great_beast", a, far, true, true)
	var bear0 := _go("great_beast", a, far, true, false)
	var bones := _go("restless_dead", a, far, true, true)
	var bones0 := _go("restless_dead", a, far, true, false)
	_ok("UF2", bear.t < bear0.t * 0.85 and maxf(bear.left, bear.right) < 0.3 and is_equal_approx(bones.t, bones0.t), "a great beast comes straight, in %.1f s and not %.1f; bones as ever, %.1f s and %.1f" % [bear.t, bear0.t, bones.t, bones0.t])
	_ok("UF3", maxf(calm.left, calm.right) < 0.2 and is_equal_approx(calm.t, plain.t), "not shot at it walks straight, %.1f s" % calm.t)
	_place("pack_hunter", a, far)
	b.register_projectile_hit({position = b.cell_to_world(a + Vector3(-30, 14, 14)), dir = Vector3(-1, 0, 0), variant = "arrow", damage = 0.0, attacker_slot = 0})
	var past := one.has("shot_t")
	one.erase("shot_t")
	one.cell = Vector3(230, 10, 24)                                       # behind the pillar's wall, the shot falls before it
	b.register_projectile_hit({position = b.cell_to_world(Vector3(230, 24, 52)), dir = Vector3(0, 0, -1), variant = "arrow", damage = 0.0, attacker_slot = 0})
	_ok("UF3", past and not one.has("shot_t"), "a shot that goes by 0.9 m off is noticed, one that strikes the wall before it is not")

	# the ledge: he stands 2 m up on a block without a stair, in the middle of the hall's far end
	_ledge()
	var hw := Vector3(430, 42, 100)
	_place("pack_hunter", Vector3(250, 10, 100), hw)
	var hid := -1.0
	var seen_s := 0.0
	var t := 0.0
	while t < 14.0:
		if fmod(t, EVERY_S) < 1.0 / HZ and not b.wall_between(Vector3(one.cell), hw):
			_shoot(true)
		_tick()
		t += 1.0 / HZ
		if b.wall_between(Vector3(one.cell), hw):
			hid = t if hid < 0.0 else hid
		else:
			seen_s += 1.0 / HZ
	_ok("UF4", hid > 0.0 and hid < 5.0 and seen_s < 9.0, "out of his sight after %.1f s; of 14 s it stands %.1f in the open" % [hid, seen_s])
	b._stand_cols = _low
	b.paths = DungeonPaths.build(_low)

	_place("pack_hunter", Vector3(430.0 - (near - 0.6) / S, 10, 100), far)
	var off := 0.0
	for i in 60:
		one["shot_t"] = b.sim_time
		_tick()
		off = maxf(off, absf(float(one.cell.z) - 100.0) * S)
	_ok("UF5", off < 0.5 and not one.has("cover"), "%.1f m from him it is shot at and comes as ever, %.2f m off the line" % [near - 0.6, off])
	_bite_rows(a, far)
	print("SUMMARY: %d passed, %d failed" % [_p, _f])
	b.free()
	quit(0 if _f == 0 else 1)


func _bite_rows(a: Vector3, far: Vector3) -> void:
	var said: Array[String] = []
	b.notice.connect(func(t: String) -> void: said.append(t))
	var ai: MonsterAI = one.ai
	var hit := func(matter: Dictionary, tier: String, variant := "arrow") -> Dictionary:
		_place("restless_dead", a, far)
		ai.species_data["matter"] = matter
		return b.register_projectile_hit({position = b.cell_to_world(a + Vector3.UP * 14.0), dir = Vector3(-1, 0, 0), variant = variant, damage = 20.0, attacker_slot = 0, target_id = String(one.id), tier = tier})
	var dead := {"weak": {"sanctity": 2.5, "heat": 1.3, "crush": 1.3}, "resist": {"pierce": 0.5}}
	var beast := {"weak": {"heat": 1.3}, "resist": {}}
	one.species = "test_dead"
	var plain: Dictionary = hit.call(beast, "steel")
	hit.call(beast, "steel")
	var quiet := said.is_empty()
	var steel: Dictionary = hit.call(dead, "steel")
	var once := said.size()
	hit.call(dead, "steel")
	hit.call(dead, "steel")
	var ev := func(r: Dictionary) -> Dictionary: return CombatImpactFeel.resolve({"kind": "hit_dealt", "weight": "medium", "damage_frac": 0.1, "bite": float(r.bite)})
	var f0: Dictionary = ev.call(plain)
	var f1: Dictionary = ev.call(steel)
	_ok("BI1", quiet and once == 0 and said.size() == 1 and "a point" in said[0] and "silver" in said[0] and f1.word == "Glances off" and f0.word == "Hit" and f1.hitstop_s < f0.hitstop_s, "\"%s\"; the bar says %s, of a beast %s" % ["; ".join(said), f1.word, f0.word])
	var silver: Dictionary = hit.call(dead, "silvered")
	var silver0: Dictionary = hit.call(beast, "silvered")
	var stone: Dictionary = hit.call(dead, "steel", "sling_stone")
	_ok("BI2", is_equal_approx(silver.damage, 25.0) and is_equal_approx(steel.damage, 10.0) and is_equal_approx(silver0.damage, plain.damage) and is_equal_approx(stone.damage, 26.0), "of 20: steel %.0f, silver %.0f, a stone %.0f; on a beast steel %.0f, silver %.0f" % [steel.damage, silver.damage, stone.damage, plain.damage, silver0.damage])


## Some plan's first dweller with legs, its level's matter and doors out of the way.
func _dweller() -> bool:
	for s in range(1, 9):
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "fire_%d" % s, seed = 7000 + s * 131, kind = "cave", tier = 1}), DungeonRoster.resolve_knobs({}))
		var built := SiteDungeonBuilder.build_level(p, 0)
		var reach: Dictionary = SiteDungeonWalk.lint(built, p, 0, {keep_reach = true}).get("reach", {})
		var occ: Array = SiteDungeonOccupants.plan(p, 0, built, reach).get("occupants", [])
		if occ.is_empty():
			continue
		var roster: Array = ValleySiteDungeons.field_roster(occ, []).roster
		var pre := DungeonBestiary.plan_data(built, reach, 1, roster)
		pre["layout"] = ValleySiteDungeons.layout_of(occ, [], pre["monster_data"])
		b = DungeonBestiary.new()
		root.add_child(b)
		b.pre_planned = pre
		b.setup(built, reach, 1, Vector3.ZERO, Vector3.ZERO, false, roster)
		for rec: Dictionary in b.occupants:
			if one.is_empty() and not rec.has("db_boss") and not bool(rec.get("lurk", false)) and not bool(rec.get("dormant", false)):
				one = rec
		if one.is_empty():
			b.free()
			continue
		b.occupants.assign([one])
		b.arenas.clear()
		one.arena = ""
		return true
	return false


var _low := {}
const PILLAR := Rect2i(210, 34, 40, 8)       # a piece of wall in the hall
const BLOCK := Rect2i(400, 60, 72, 80)       # the ledge

func _hall() -> void:
	var size := Vector3i(480, 90, 200)
	var vol := VoxelVolume.new()
	vol.create(size)
	for x in size.x:
		for z in size.z:
			var wall := x < 8 or z < 8 or x >= size.x - 8 or z >= size.z - 8 or PILLAR.has_point(Vector2i(x, z))
			for y in (range(0, 88) if wall else range(8, 10)):
				vol.set_voxel(x, y, z, 1)
			if not wall and x > 12 and z > 12 and x < size.x - 13 and z < size.z - 13 and not PILLAR.grow(5).has_point(Vector2i(x, z)):
				_low[Vector2i(x, z)] = PackedInt32Array([10])
	b._stand_cols = _low
	b.paths = DungeonPaths.build(_low)
	b._walls = vol


func _ledge() -> void:
	var cols := _low.duplicate()
	for x in range(BLOCK.position.x, BLOCK.end.x):
		for z in range(BLOCK.position.y, BLOCK.end.y):
			for y in range(10, 42):
				b._walls.set_voxel(x, y, z, 1)
	for c: Vector2i in _low:
		if BLOCK.grow(-5).has_point(c):
			cols[c] = PackedInt32Array([42])
		elif BLOCK.grow(5).has_point(c):
			cols.erase(c)
	b._stand_cols = cols
	b.paths = DungeonPaths.build(cols)


func _place(kind: String, from: Vector3, to: Vector3) -> void:
	hero.global_position = b.cell_to_world(to)
	for k: String in ["way", "hunt", "last_hero", "lost_t", "still_at", "look_at", "round", "tells", "shot_t", "hide", "hide_at", "weave_side", "weave_until", "weave_n"]:
		one.erase(k)
	one["hunt"] = {}
	one.species = "wolf"
	one.radius = 0.4
	one["room_c"] = DungeonPaths.TIGHT
	one.cell = from
	one.home = from
	one.awake = true
	one.alive = true
	one.seen_t = -1.0
	one.reel_t = 0.0
	one.hold_t = 0.0
	one.special = ""
	one.max_poise = 0.0
	one.hurt_by_slot = 0
	one["leash_m"] = 60.0
	one.pace = float(EncounterTuning.kind(kind).pace_mps) / DungeonBestiary.AI_WALK_MPS
	var ai: MonsterAI = one.ai
	ai.species_data = ai.species_data.duplicate(true)
	ai.species_data["archetype_id"] = kind
	ai.max_hp = 9000.0
	ai.hp = 9000.0
	ai.call("_transition", &"idle")


var _was := Vector3.ZERO
func _tick() -> void:
	_was = Vector3(one.cell)
	b.tick_combat(1.0 / HZ, [{"slot": 0, "actor": hero}])
	hero.vitals.reset()


## A shot leaves the bow now, led by how it has moved in the last 0.2 s: [where it will pass, when].
func _aim(v: Vector3) -> Array:
	var me := Vector3(one.cell)
	var fly := me.distance_to(b.world_to_cell(hero.global_position)) * S / ARROW_MPS
	return [me + v * fly, b.sim_time + fly]


func _shoot(tell: bool) -> void:
	if tell:
		var c := Vector3(one.cell)
		var d := (c - b.world_to_cell(hero.global_position)).normalized()
		b.register_projectile_hit({position = b.cell_to_world(c + Vector3.UP * 14.0), dir = d, variant = "arrow", damage = 0.0, attacker_slot = 0, target_id = String(one.id)})
		one.reel_t = 0.0
		one.hold_t = 0.0


## Down the hall at him, till it is within near_m (or 20 s): how far to either side, how long, how many shots found it.
func _go(kind: String, from: Vector3, to: Vector3, shots: bool, tell: bool) -> Dictionary:
	_place(kind, from, to)
	var out := {left = 0.0, right = 0.0, t = 0.0, shots = 0, hits = 0}
	var trail: Array[Vector3] = []
	var flying: Array = []
	while float(out.t) < 20.0 and Vector3(one.cell).distance_to(to) * S > float(EncounterTuning.under_fire().near_m):
		if shots and fmod(float(out.t), EVERY_S) < 1.0 / HZ and trail.size() > 4:
			flying.append(_aim((Vector3(one.cell) - trail[-5]) / (4.0 / HZ)))
			out.shots = int(out.shots) + 1
		_tick()
		out.t = float(out.t) + 1.0 / HZ
		trail.append(Vector3(one.cell))
		var z := (float(one.cell.z) - from.z) * S
		out.left = maxf(float(out.left), z)
		out.right = maxf(float(out.right), -z)
		for f: Array in flying.duplicate():
			if b.sim_time >= float(f[1]):
				flying.erase(f)
				if absf((f[0] as Vector3).z - float(one.cell.z)) * S < float(one.radius):
					out.hits = int(out.hits) + 1
				if tell:
					_shoot(true)
	return out
