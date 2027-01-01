extends SceneTree
## Cloud DB (docs/cloud/db/HOME_SITE.md): the chamber with a door off one of the first halls of the barrow every journey has.
##   RF1  over many seeds and every crypt: there is one, off a hall that is neither the king's nor on the far side of him; the place
##        still walks clean, and with the door open one walks in
##   RF2  a journey from before it has none, and its barrow is the same voxel for voxel; in a new one nobody lives otherwise for it
##   RF3  the door is a wall for bodies and for the dwellers' ways until it is opened; opened, it is no wall; it is saved and loaded
##   RF4  who stands before it is offered the key there; a voice behind it takes prompt and key over
##   RF6  somebody lives between that door and the way out: he who shut himself in has a reason
##   RF5  the way back is clear once nobody lives in the halls between it and the way out, and not before
## Planted: RP1 a chamber whose doorway was never cut is not walked into.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_barrow_refuge.gd

const KING := preload("res://world/dungeons/db/tests/test_db_barrow_king.gd")
const HERE := DbBarrow.HERE
const SEEDS := [4001, 42, 7, 99, 123456, 2, 31, 800, 77, 1234567, 90210, 5, 8]

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _place(seed_v: int, theme: StringName) -> Dictionary:
	var built := DungeonGrammar.build(BarrowHalls.plan_for(seed_v, &"lakeland", theme), null, Vector3i.ZERO)
	var w := DungeonWalkability.lint(built, {keep_reach = true})
	var pre := DungeonBestiary.plan_data(built, w.reach, seed_v)
	return {seed = seed_v, built = built, lint = w, reach = w.reach, pre = pre, found = DbBarrow.survey(built, w.reach, pre.layout.occupants)}


static func _on_the_way(who: Array, u: Dictionary) -> int:
	return who.filter(func(o: Dictionary) -> bool: return (u.back as Array).has(String(o.room_id))).size()


func _homes(p: Dictionary) -> Array:
	return (p.pre.layout.occupants as Array).map(func(o: Dictionary) -> String: return "%s@%s" % [o.id, o.cell])


func _run() -> void:
	print("== test_db_barrow_refuge ==")
	var vs := DelveBotRun.boot("")
	var theme := StringName(vs.valley_map.dungeon_zone().get("dungeon_theme", &"reliquary"))
	var home := int(vs.valley_map.dungeon_zone().dungeon_seed)
	var none: Array = []
	var unclean: Array = []
	var wrong: Array = []
	var moved: Array = []
	var unkept: Array = []
	var empty_before := 0
	var hosts := {}
	var sizes := {}
	var many := 0
	RegionSwitch.play(RegionSwitch.GROUNDED)
	for th: StringName in [&"reliquary", &"crypt", &"strongroom"]:
		for sd: int in (SEEDS + [home] + range(1001, 1031) if th == theme else SEEDS.slice(0, 5)):
			many += int(th == theme)
			var p := _place(sd, th)
			var plan: DungeonGrammar.Plan = p.built.plan
			var u: Dictionary = p.found.refuge
			if u.is_empty():
				none.append([th, sd, plan.refuge.is_empty()])
				continue
			hosts["%s/%d ways" % [(plan.rooms[StringName(String(u.host))] as Dictionary).kind, (u.back as Array).size()]] = int(hosts.get("%s/%d ways" % [(plan.rooms[StringName(String(u.host))] as Dictionary).kind, (u.back as Array).size()], 0)) + 1
			if not bool(p.lint.ok):
				unclean.append([th, sd, p.lint.violations])
			if String(u.host) == String(plan.hero_room_id) or (u.back as Array).has(String(plan.hero_room_id)) or not (u.back as Array).has(String(plan.entrance_room_id)):
				wrong.append([th, sd, u.host, u.back])
			sizes[u.size] = int(sizes.get(u.size, 0)) + 1
			if th == theme and sd in SEEDS:
				RegionSwitch.play(RegionSwitch.MOUTHS)
				var q := _place(sd, th)
				RegionSwitch.play(RegionSwitch.GROUNDED)
				var a := _homes(p)
				var b := _homes(q)
				var other := range(a.size()).filter(func(i: int) -> bool: return a[i] != b[i]) if a.size() == b.size() else range(99)
				if other.size() > 1 or other.size() == 1 and not String(a[other[0]]).contains("goblin") or p.found.seat != q.found.seat:
					moved.append(sd)
				empty_before += int(_on_the_way(q.pre.layout.occupants, u) == 0)
			if _on_the_way(p.pre.layout.occupants, u) == 0:
				unkept.append([th, sd, u.host])
	_ok(none.is_empty(), "RF1 every barrow of %d has its chamber, and its floor is walked to" % many, "none %s; hosts %s; sizes %s" % [none, hosts, sizes])
	_ok(unclean.is_empty() and wrong.is_empty(), "RF1 the place walks clean, and the king is never on the way to it", "%s %s" % [unclean, wrong])
	_ok(moved.is_empty(), "RF2 nobody lives otherwise for it but one of the goblins, nor does the king sit elsewhere", str(moved))
	_ok(unkept.is_empty(), "RF6 somebody lives between his door and the way out", "nobody in %s" % str(unkept))
	_ok(empty_before > 0, "RP6 planted: where nobody was moved for it RF6 is red", "%d of %d" % [empty_before, SEEDS.size()])
	_old(home, theme)
	_planted(home, theme)
	_live(vs, home, theme)
	print("SUMMARY: %d PASS, %d FAIL" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _old(seed_v: int, theme: StringName) -> void:
	RegionSwitch.play(RegionSwitch.MOUTHS)
	var was := DungeonGrammar.build(BarrowHalls.plan_for(seed_v, &"lakeland", theme), null, Vector3i.ZERO)
	RegionSwitch.play(RegionSwitch.GROUNDED)
	var now := DungeonGrammar.build(BarrowHalls.plan_for(seed_v, &"lakeland", theme), null, Vector3i.ZERO)
	var u: Dictionary = (now.plan as DungeonGrammar.Plan).refuge
	_ok((was.plan as DungeonGrammar.Plan).refuge.is_empty() and not u.is_empty(), "RF2 a journey from before it has none")
	# outside the chamber and its doorway not a voxel differs
	var a: VoxelVolume = was.volume
	var b: VoxelVolume = now.volume
	var lo := (u.lo as Vector3i).min(u.face as Vector3i) - Vector3i(16, 3, 16)
	var hi := (u.hi as Vector3i).max(u.face as Vector3i) + Vector3i(16, 6, 16)
	var hall: Dictionary = (now.plan as DungeonGrammar.Plan).rooms[&"hero_room"]      # (his ceiling is clear now: from a man's height up it may differ)
	var hlo: Vector3i = hall.lo
	var hhi: Vector3i = hall.hi
	var old_lights: Array = was.anchors.torches
	var new_lights: Array = (now.anchors.torches as Array).filter(func(t: Vector3) -> bool: return not old_lights.has(t))
	_ok(new_lights.size() <= 2 and new_lights.all(func(t: Vector3) -> bool: return t.x >= hlo.x and t.x < hhi.x and t.z >= hlo.z and t.z < hhi.z),
		"RF2 the only new lights are two torches on the king's own walls, where his lamps hung", str(new_lights))
	var count := func() -> Vector2i:              # (voxels that differ elsewhere, voxels of the torches' own)
		var by_torch := 0
		var other := 0
		var sz := a.get_size()
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					if a.get_voxel(x, y, z) != b.get_voxel(x, y, z) and (x < lo.x or y < lo.y or z < lo.z or x >= hi.x or y >= hi.y or z >= hi.z) \
							and not (y >= int(hall.floor_y) + 34 and x >= hlo.x and x < hhi.x and z >= hlo.z and z < hhi.z):
						var at := Vector3(x + 0.5, y + 0.5, z + 0.5)
						if new_lights.any(func(t: Vector3) -> bool: return Vector2(t.x - at.x, t.z - at.z).length() <= 3.0 and at.y <= t.y and at.y >= t.y - 10.0):
							by_torch += 1                # (the torch's own iron and stick hang a hand lower than that)
						else:
							other += 1
		return Vector2i(other, by_torch)
	var found: Vector2i = count.call()
	var other := found.x
	var by_torch := found.y
	_ok(other == 0 and a.get_data() != b.get_data(), "RF2 and beside the chamber the new barrow is the old one", "%d voxels differ elsewhere, %d are the torches' own" % [other, by_torch])
	if new_lights.is_empty():
		return
	var t := Vector3i((new_lights[0] as Vector3).floor())              # one voxel more, a hand beside the torch and lower than the hall's line
	var spot := Vector3i(-1, -1, -1)
	for step: Vector3i in [Vector3i(5, 0, 0), Vector3i(-5, 0, 0), Vector3i(0, 0, 5), Vector3i(0, 0, -5)]:
		var q := Vector3i(t.x, int(hall.floor_y) + 30, t.z) + step
		if b.get_voxel(q.x, q.y, q.z) == a.get_voxel(q.x, q.y, q.z):
			spot = q
	var kept := b.get_voxel(spot.x, spot.y, spot.z)
	b.set_voxel(spot.x, spot.y, spot.z, 0 if kept != 0 else 1)
	var planted: Vector2i = count.call()
	b.set_voxel(spot.x, spot.y, spot.z, kept)
	_ok(planted.x == 1 and planted.y == by_torch, "RP2 planted: one voxel more beside a torch and the row above is red", str(planted))


func _planted(seed_v: int, theme: StringName) -> void:
	var built := DungeonGrammar.build(BarrowHalls.plan_for(seed_v, &"lakeland", theme), null, Vector3i.ZERO)
	var u: Dictionary = (built.plan as DungeonGrammar.Plan).refuge
	var dir: Vector3i = u.dir
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	var stone := (built.volume as VoxelVolume).get_voxel(u.lo.x - 4 if dir.x == 0 else int(u.face.x) + dir.x * 4, int(u.face.y) + 10, u.lo.z - 4 if dir.z == 0 else int(u.lo.z) - 4)
	for d in range(3, 6):
		for s in range(-14, 15):
			for y in 40:
				var q: Vector3i = (u.face as Vector3i) + dir * d + side * s + Vector3i(0, y, 0)
				(built.volume as VoxelVolume).set_voxel(q.x, q.y, q.z, maxi(stone, 1))
	var reach: Dictionary = DungeonWalkability.lint(built, {keep_reach = true}).reach
	_ok(DbBarrowRefuge.survey(built.plan, reach).is_empty(), "RP1 a chamber whose doorway was never cut is not walked into")


func _live(vs: ValleySession, seed_v: int, theme: StringName) -> void:
	var world := KING.BarrowWorld.new()
	root.add_child(world)
	world.setup(vs)
	world.take(_place(seed_v, theme))
	var save := SiteDungeonSave.of(vs)
	save.load_shared_dict({})
	world.mount(HERE, 0)
	var here := world.site_dungeons as DbBarrow
	var rf := here.refuge
	var ways: DungeonPaths = here.state(HERE).bestiary.paths
	var out := rf.outside()
	var within := rf.inside()
	var bars := func() -> bool:
		return ways.shut.has(DbBarrowRefuge.ID)
	_ok(not rf.is_open() and bars.call() and rf._leaf.transform.basis.is_equal_approx(rf._leaf.get_meta(&"shut")), "RF3 shut: the leaf stands in the way, and the dwellers' ways end at it", "%.1f m from the door to him" % out.distance_to(within))
	var u := here.nearest_use(HERE, out)
	_ok(String(u.get("kind", "")) == "r" and here.words_at(out) != "", "RF4 the key is offered before the door", "%s '%s'" % [u, here.words_at(out)])
	var asked: Array = []
	rf.voice = func(what: StringName, _slot: int) -> String:
		asked.append(what)
		return "somebody"
	_ok(here.words_at(out) == "somebody" and rf.use("door", 0) == "somebody" and asked == [&"prompt", &"use"] and not rf.is_open(), "RF4 a voice takes prompt and key over, and opens nothing by itself", str(asked))
	rf.voice = Callable()
	# RF5
	var best: DungeonBestiary = here.state(HERE).bestiary
	var living := 0
	for rec: Dictionary in best.occupants:
		living += int((rf.at.back as Array).has(String(rec.room_id)))
	var was := rf.way_back_clear()
	for rec2: Dictionary in best.occupants:
		if (rf.at.back as Array).has(String(rec2.room_id)):
			rec2.alive = false
	_ok(was == (living == 0) and rf.way_back_clear(), "RF5 the way back is clear when nobody lives on it, and not before", "%d lived there" % living)
	var told := [0]
	rf.opened.connect(func() -> void: told[0] += 1)
	rf.open(0)
	_ok(rf.is_open() and told[0] == 1 and not bars.call(), "RF3 opened: told once, and the dwellers' ways run through")
	var kept: Dictionary = save.save_shared_dict().duplicate(true)
	save.load_shared_dict({})
	_ok(not rf.is_open(), "RF3 a save that knows nothing of it has it shut")
	save.load_shared_dict(JSON.parse_string(JSON.stringify(kept)))
	world.mount(HERE, 0)
	_ok(here.refuge.is_open() and not here.state(HERE).bestiary.paths.shut.has(DbBarrowRefuge.ID), "RF3 built again it stands open", str(kept.keys()).left(80))
	world.release()
	root.remove_child(world)
	world.free()
