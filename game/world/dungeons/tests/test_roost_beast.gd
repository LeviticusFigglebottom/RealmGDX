extends SceneTree
## The beast of a roost (RoostBeast, DungeonBestiary) in the roost itself (SiteLayouts style "roost"), over SEEDS plans:
##   RB1  it sleeps on the ledge: on its stone, inside its rock wall and with its body on it, its open side to the crater
##   RB2  nothing on the floor wakes it from the way in; near, it lifts its head, comes down in one leap, clear of him, and
##        only on the floor shows what it is, before any blow
##   RB3  asleep no blade reaches it, an arrow does, and wakes it
##   RB4  saved asleep it is asleep again on its ledge; saved awake it is on the floor
##   RB5  its marks lie on stone, in its own colour, in one draw
##   RB6  planted: without its ledge it sleeps on the floor; a man on its landing place moves the landing
## godot --headless --path game --script res://world/dungeons/tests/test_roost_beast.gd [-- seeds=2]

const DT := 0.05

var _p := 0
var _f := 0


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := 2
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
	var th: Dictionary = SiteDungeonPlanner.theme_kinds().duplicate(true)
	(th.kinds.lair as Dictionary)["last_style"] = "roost"
	var knobs := DungeonRoster.resolve_knobs({})
	for s in seeds:
		var kind := "river_drake" if s % 2 == 0 else "canyon_wyvern"
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "r%d" % s, seed = 700 + s * 37, kind = "lair", tier = 4, biome = "badlands"}),
			knobs, SiteDungeonPlanner.rules(), th)
		var n: int = (p.levels as Array).size() - 1
		var built := SiteDungeonBuilder.build_level(p, n)
		var walk := SiteDungeonWalk.lint(built, p, n, {keep_reach = true})
		await _one(p, n, built, walk.get("reach", {}), kind, s)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _bestiary(p: Dictionary, n: int, built: Dictionary, reach: Dictionary, kind: String) -> DungeonBestiary:
	var rows: Array = (SiteDungeonOccupants.plan(p, n, built, reach).occupants as Array).filter(func(r: Dictionary) -> bool: return bool(r.boss))
	for r: Dictionary in rows:
		r.species = kind
	var fielded := ValleySiteDungeons.field_roster(rows, [])
	var pre := DungeonBestiary.plan_data(built, reach, 5, fielded.roster)
	pre["layout"] = ValleySiteDungeons.layout_of(rows, [], pre["monster_data"])
	var b := DungeonBestiary.new()
	root.add_child(b)
	b.pre_planned = pre
	b.setup(built, reach, 5, Vector3.ZERO, ValleySiteDungeons.local_off_of((built.volume as VoxelVolume).get_size()), true, fielded.roster)
	return b


func _one(p: Dictionary, n: int, built: Dictionary, reach: Dictionary, kind: String, s: int) -> void:
	var b := _bestiary(p, n, built, reach, kind)
	var rec: Dictionary = b.occupants[0]
	var vol: VoxelVolume = built.volume
	var ledge := RoostBeast.ledge_of(built)
	var abed := bool(rec.get("abed", false))
	_ok("RB1", abed and not ledge.is_empty(), "seed %d: a %s sleeps on its ledge, %.1f m deep, %.1f m over the floor" % [s, kind, (float(ledge.get("back", 0.0)) - float(ledge.get("lip", 0.0))) / 16.0, ((rec.get("bed", rec.cell) as Vector3).y - Vector3(rec.cell).y) / 16.0])
	if not abed:
		b.free()
		return
	# where its body lies: every point of it as it is drawn, against the stone
	var fig := CreatureLibrary.spec_of(kind)
	var lies := _points(fig, "rest", float(rec.size_k))
	var turn := Basis(Vector3.UP, float(rec.yaw))
	var stone := 0
	var borne := 0
	var under := 0
	var deepest := 0.0
	for q: Vector3 in lies:
		var w: Vector3 = (rec.bed as Vector3) + turn * q * 16.0
		if q.y > 0.5 and vol.get_voxel(int(w.x), int(w.y), int(w.z)) != 0:
			stone += 1
		if q.y < 0.5:
			under += 1
			var y := RoostBeast.top_at(vol, Vector3(w.x, float(ledge.y) + 24.0, w.z))
			borne += int(y >= 0 and absf(float(y) - (rec.bed as Vector3).y) <= RoostBeast.SAME)
			deepest = maxf(deepest, float(y) - w.y if y >= 0 else 0.0)
	var share := float(borne) / maxf(1.0, float(under))
	_ok("RB1", float(stone) / lies.size() < 0.04 and share > 0.8, "seed %d: %.1f of 100 points in the rock, %.0f of 100 of what lies lie on the ledge, deepest %.2f m" % [s, 100.0 * stone / lies.size(), 100.0 * share, deepest / 16.0])
	var open: float = (turn * Vector3.RIGHT).dot(-(ledge.out as Vector3))
	_ok("RB1", open > 0.95, "seed %d: its open side looks at the crater (%.2f)" % [s, open])
	_ok("RB5", b.has_node("RoostMarks") and _marks_lie(b, vol), "seed %d: %d marks on the stone, one draw" % [s, (b._ledge.marks as Array).size()])
	# he comes in
	var hero := RigActor.new()
	root.add_child(hero)
	var row := {"slot": 0, "actor": hero, "untouchable": false}
	hero.global_position = b.cell_to_world(Vector3((built.entrance_pos as Vector3i) - (built.get("origin", Vector3i.ZERO) as Vector3i)))
	for i in 60:
		b.tick_combat(DT, [row])
	var cap := b.capture_state()
	_ok("RB2", bool(rec.abed) and not bool(rec.awake), "seed %d: from the way in it sleeps on" % s)
	var home := Vector3(rec.home)
	hero.global_position = b.cell_to_world(home) + Vector3(0.0, 0.1, 0.0)
	var hit := b.apply_player_melee_hit(hero.global_position, Vector3.FORWARD, {"reach_m": 3.0, "arc_deg": 360.0}, hero.global_position)
	_ok("RB3", not bool(hit.get("hit", false)), "seed %d: a blade under the ledge touches nothing" % s)
	# he stands on the very spot it would come down on
	var seen: Array = []
	var high := 0.0
	var fell := -1.0
	var said_high := false
	for i in roundi(9.0 / DT):
		b.tick_combat(DT, [row])
		var c := String(rec.get("clip", "")).trim_suffix("2")
		if seen.is_empty() or seen[-1] != c:
			seen.append(c)
		said_high = said_high or c == "signature" and b._aloft(rec)
		high = maxf(high, b._body_pos(rec).y - b.cell_to_world(home).y)
		if fell < 0.0 and not b._aloft(rec):
			fell = b.cell_to_world(rec.cell).distance_to(hero.global_position)
			hero.global_position = b.cell_to_world(rec.cell) + Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw))) * 9.0
	var up := seen.find("notice")
	var fly := maxi(seen.find("leap"), seen.find("fly"))      # (the fly of old, while its bake has no leap)
	var says := seen.find("signature")
	var blow := seen.size()
	for c: String in ["rear", "rear2", "strike", "strike2"]:
		blow = mini(blow, seen.find(c)) if seen.has(c) else blow
	_ok("RB2", up >= 0 and fly > up and says > fly and says < blow and not said_high and high > 5.0, "seed %d: %s, %.1f m up" % [s, str(seen), high])
	_ok("RB6", fell > float(rec.radius) + 1.5, "seed %d: he stood on its landing place: it came down %.1f m off" % [s, fell])
	var cap2 := b.capture_state()
	b.free()
	# saved asleep, saved awake
	var again := _bestiary(p, n, built, reach, kind)
	var err := again.restore_state(cap)
	var r2: Dictionary = again.occupants[0]
	_ok("RB4", err == "" and bool(r2.abed) and again._body_pos(r2).distance_to(again.cell_to_world(r2.bed)) < 0.1, "seed %d: saved asleep: on its ledge %s" % [s, err])
	err = again.restore_state(cap2)
	_ok("RB4", err == "" and not again._aloft(r2) and absf(again._body_pos(r2).y - again.cell_to_world(home).y) < 1.0, "seed %d: saved awake: on the floor %s" % [s, err])
	again.restore_state(cap)
	hero.global_position = again.cell_to_world(home) + Vector3(0.0, 0.0, 0.0) - (ledge.out as Vector3) * 16.0
	var mid := again._body_pos(r2) + Vector3(0.0, 1.0, 0.0)
	var arrow := again.projectile_sweep(mid - (ledge.out as Vector3) * 8.0, mid)
	again._damage_occupant(r2, 5.0, "pierce", 0, ledge.out as Vector3, 0, "projectile")
	again.tick_combat(DT, [row])
	for i in 6:
		again.tick_combat(DT, [row])
	_ok("RB3", not arrow.is_empty() and not bool(r2.abed), "seed %d: an arrow finds it and it comes" % s)
	again.free()
	# planted: the same level without its ledge
	var bare := built.duplicate()
	bare["anchors"] = (built.anchors as Dictionary).duplicate()
	(bare["anchors"] as Dictionary).erase("ledge")
	var low := _bestiary(p, n, bare, reach, kind)
	_ok("RB6", not low._aloft(low.occupants[0]) and not low.has_node("RoostMarks"), "seed %d: planted: no ledge, no bed" % s)
	low.free()
	hero.free()
	await process_frame


## Every fifth point of a figure in the middle of a clip, metres.
func _points(spec: Dictionary, clip: String, k: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var arr: Array = CreatureMesh.new(spec).arrays({})
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var m := CreatureMotion.new(spec)
	m.begin()
	for c in m.clip_list:
		if String(c.name) == clip:
			m.add(c, 0.0)
	m.solve()
	for v in range(0, vs.size(), 5):
		out.append((m.xf[bi[v * 4]] * vs[v]) * k)
	return out


func _marks_lie(b: DungeonBestiary, vol: VoxelVolume) -> bool:
	var bad := 0
	for q: Array in b._ledge.marks:
		var at := (q[0] as Transform3D).origin * 16.0 - b.local_off
		var y := RoostBeast.top_at(vol, at + Vector3(0.0, 6.0, 0.0))
		bad += int(y < 0 or absf(float(y) - at.y) > 2.5)
	return (b._ledge.marks as Array).size() > 40 and bad == 0
