extends SceneTree
## Lane creatures: the tame animals of Belorgard and its farm (game/ai/yard_animals.gd), in the real Living Valley.
##   PLACE   every flock of the data is there, on walkable ground, out of the walls
##   PENS    the fences stand whole, each a closed ring with one gate, clear of props, and hold their stock
##   KEEP    an hour of their day: none strays, walks into a wall or stands in another's place
##   SHY     a hen gives way to somebody who walks at her; a cow does not walk into him
##   GREET   a dog runs up to somebody who comes quietly, stops short of him, and goes home after
##   NIGHT   at 23:00 they lie down to sleep
##   DOG     by night a dog barks at a stranger's step, wakes who sleeps near it and makes a witness of them; one who creeps
##           is heard from much nearer, and without the dog (planted) nobody is at the window
##   DRAWS   one draw a species
##   ORPHANS none after the valley is freed
## Run: godot --headless --path game --script res://ai/tests/test_yard_animals.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s - %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s - %s" % [gate, label, detail])


func _first(y: YardAnimals, species: String) -> YardAnimals.Beast:
	for b in y.beasts:
		if b.species == species:
			return b
	return null


func _at(p: Vector2, gait: String) -> Array:
	return [{"pos": Vector3(p.x, 0.0, p.y), "gait": gait}]


func _dogs(lv: LivingValley, y: YardAnimals) -> void:
	var dp := lv._deeds_presenter()
	var dl := dp._deeds() as ValleyDeeds
	dl.ensure()
	var best: YardAnimals.Beast = null
	var up: Array = []
	for b in y.beasts:                                  # the dog with the most sleepers round it
		if b.species == "dog":
			var r := ValleyPeople.observers_woken(dl.store, lv.ai_director.residents, b.pos, dp.WOKEN_M, 9)
			if best == null or r.size() > up.size():
				best = b
				up = r
	_ok("DOG", "people sleep round a dog of the town", not up.is_empty(), "%d within %.0f m" % [up.size(), dp.WOKEN_M])
	var dog := best
	var heard := func(gait: String) -> float:
		for d10 in range(300, 10, -5):
			dog.mode = YardAnimals.Mode.DO
			dog.rest = 0.0
			dog.left = 100.0
			y.tick(0.1, _at(dog.pos + Vector2(d10 * 0.1, 0.0), gait))
			if dog.mode == YardAnimals.Mode.ALARM:
				return d10 * 0.1
		return 0.0
	var creeping: float = heard.call("sneak")
	var walking: float = heard.call("walk")
	_ok("DOG", "it hears one who creeps from much nearer than one who walks", creeping > 2.0 and creeping < walking * 0.6, "%.1f m against %.1f" % [creeping, walking])
	for b in y.beasts:                                  # the others heard it too: quiet, all of them
		if b.species == "dog":
			b.mode = YardAnimals.Mode.DO
			b.barked = 0.0
			b.rest = 0.0 if b == dog else 1000.0
	var at := dog.pos + Vector2(6.0, 0.0)
	lv.player_actor.global_position = Vector3(at.x, y._ground(at), at.y)
	var before := dp.observers().size()
	var barks := 0
	for i in 60:
		y.tick(0.1, _at(at, "walk"))
		barks += 1 if dog.clip == "bark" else 0
	var after := dp.observers()
	_ok("DOG", "it barks, and somebody is at the window for it", barks > 15 and after.size() > before and String((after.back() as Dictionary).activity) == "woken", "%d barking ticks, %d eyes before, %d now" % [barks, before, after.size()])
	var w: Dictionary = after.back()
	var saw := CrimeWitness.witnesses(dl.store, -1, 0, (w.pos as Vector3) + (w.facing as Vector3) * 6.0, [w], Callable(), "lenient")
	_ok("DOG", "and sees what is done before the house", saw == [int(w.id)], str(saw))
	var mode := dog.mode                                # planted: the same step with the dog gone
	dog.mode = YardAnimals.Mode.DO
	_ok("DOG", "with no dog barking nobody is woken", dp.observers().size() == before, "%d eyes" % dp.observers().size())
	dog.mode = mode
	for i in 400:
		y.tick(0.1, _at(at, "walk"))
	_ok("DOG", "it tires of one who only stands there", dog.mode != YardAnimals.Mode.ALARM, "mode %d" % dog.mode)


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("test_yard_animals")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv := (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 4:
		await physics_frame
		await process_frame
	lv.set_process(false)
	lv.set_physics_process(false)
	var d := lv.ai_director
	var y := d.yard
	d.set_hour(11.0, 0)
	var want := 0
	for f: Dictionary in (AiData.load_doc("yard_animals")["flocks"] as Array):
		want += int(f["n"])
	_ok("PLACE", "every animal of the data is placed", y.beasts.size() == want, "%d of %d" % [y.beasts.size(), want])
	var rows: Array = AiData.load_doc("yard_animals")["pens"]
	var gaps := 0
	var through: Array[String] = []
	for id: String in y.pens.pens:
		var pen: Dictionary = y.pens.pens[id]
		gaps += int(pen["gaps"])
		for k: Vector3 in lv.world.overworld.keep_clear:
			var off := (Vector2(k.x, k.y) - (pen["centre"] as Vector2)).abs() - (pen["half"] as Vector2)
			var rail := absf(maxf(off.x, off.y)) if maxf(off.x, off.y) <= 0.0 else off.max(Vector2.ZERO).length()
			if rail < k.z:
				through.append("%s at (%.1f, %.1f)" % [id, k.x, k.y])
	_ok("PENS", "every pen of the data stands whole", y.pens.pens.size() == rows.size() and gaps == 0, "%d of %d, %d gaps" % [y.pens.pens.size(), rows.size(), gaps])
	var rings: Array[String] = []
	var open_rings: Array[String] = []
	for id: String in y.pens.pens:
		var r := _ring(y.pens, id)
		rings.append("%s %.0f m round, gate %.1f m" % [id, r["round"], r["gate"]])
		if int(r["openings"]) != 1 or absf(float(r["gate"]) - float(r["want"])) > 0.51:
			open_rings.append("%s: %d openings %s, gate should be %.1f m" % [id, r["openings"], r["widths"], r["want"]])
	_ok("PENS", "every pen is a closed ring with one gate (measured piece to piece round the fence)", open_rings.is_empty() and rings.size() == rows.size(), str(open_rings if not open_rings.is_empty() else rings))
	_ok("PENS", "no rail runs through a rick, a cart or a stall", through.is_empty(), str(through))
	var ground_was := _terrain(lv)
	var again := StockPens.new()
	root.add_child(again)
	again.setup(lv.world, rows, lv.world.get_landmarks(), TownNav.new(), Callable(), false)
	_ok("PENS", "building them moves no terrain digest", again.pens.size() == rows.size() and int(again.counts["pieces"]) > 300 and _terrain(lv) == ground_was, "%d pieces, terrain %s" % [int(again.counts["pieces"]), ground_was.left(12)])
	root.remove_child(again)
	again.free()
	var out_of: Array[String] = []
	for b in y.beasts:
		if b.pen != "" and not y.pens.inside(b.pen, b.pos):
			out_of.append("%s of %s" % [b.species, b.pen])
	_ok("PENS", "the stock starts inside its own pen", out_of.is_empty(), str(out_of))
	var walled := _walled(y)
	_ok("PLACE", "none stands in a wall or on ground nobody can walk", walled.is_empty(), str(walled))

	var none: Array = []
	var strayed := 0.0
	var worst_step := 0.0
	for i in 3600:
		var was: Array[Vector2] = []
		for b in y.beasts:
			was.append(b.pos)
		y.tick(0.1, none)
		for k in y.beasts.size():
			worst_step = maxf(worst_step, y.beasts[k].pos.distance_to(was[k]))
			strayed = maxf(strayed, y.beasts[k].pos.distance_to(y.beasts[k].home) - y.beasts[k].radius)
	walled = _walled(y)
	_ok("KEEP", "six minutes of their day: each keeps to its own ground, out of the walls, and never jumps", strayed < 0.6 and walled.is_empty() and worst_step < 0.5,
		"strayed %.2f m, in walls %s, longest step %.2f m" % [strayed, str(walled), worst_step])

	var hen := _first(y, "hen")
	var by := hen.pos + Vector2(1.0, 0.0)
	for _i in 30:
		y.tick(0.1, _at(by, "walk"))
	_ok("SHY", "a hen gives way to somebody who walks at her", hen.pos.distance_to(by) > 1.6, "%.2f m off" % hen.pos.distance_to(by))
	var cow := _first(y, "cow")
	var in_field := (y.pens.pens[cow.pen]["centre"] as Vector2) - cow.pos
	cow.yaw = atan2(in_field.x, in_field.y)          # this walk is the test's own: not through her fence
	cow.mode = YardAnimals.Mode.GO
	cow.goal = cow.pos + Vector2(sin(cow.yaw), cos(cow.yaw)) * 4.0
	var man := cow.pos + Vector2(sin(cow.yaw), cos(cow.yaw)) * 2.4
	var least := INF
	for _i in 80:
		y.tick(0.1, _at(man, "walk"))
		least = minf(least, cow.pos.distance_to(man))
	_ok("SHY", "a cow waits for somebody in her way, and she is solid", least > 1.5 and cow.body != null and cow.body.position.distance_to(Vector3(cow.pos.x, cow.y, cow.pos.y)) < 0.05, "nearest %.2f m" % least)

	var dog := _first(y, "dog")
	dog.rest = 0.0
	var guest := _guest(dog, d.nav)
	var close := INF
	var wagged := false
	for _i in 100:
		y.tick(0.1, _at(guest, "walk"))
		close = minf(close, dog.pos.distance_to(guest))
		wagged = wagged or dog.clip == "wag"
	_ok("GREET", "a dog runs up to somebody who comes quietly, wags, and stops short of him", y.greetings >= 1 and close > 0.9 and close < 1.6 and wagged, "nearest %.2f m" % close)
	for _i in 600:
		y.tick(0.1, _at(Vector2(guest.x + 40.0, guest.y), "walk"))
	var on_step: Array[String] = []
	var stood := 0
	var g := func(x: float, z: float) -> float: return d.world.ground_y_at(x, z)
	for b in y.beasts:
		if b.mode == YardAnimals.Mode.DO and b.stand_yaw == INF:
			stood += 1
			if not CreatureGround.level(g, b.pos, b.yaw, CreatureGround.feet(b.species) * 0.9):
				on_step.append(b.species)
	_ok("LEVEL", "a tame animal that has stopped has all four feet on one level", stood > 12 and on_step.is_empty(), "%d standing, across a step: %s" % [stood, on_step])
	for _i in 200:                                    # in the country the herds are there where somebody walks
		d.wildlife.tick(0.1, _at(Vector2.ZERO, "walk"))
	var wild := 0
	var off := 0
	for a in d.wildlife.animals:
		if a.state == 0 and a.walk_to == Vector2.INF and a.stand_yaw == INF:
			wild += 1
			off += 0 if CreatureGround.level(g, a.pos, a.yaw, CreatureGround.feet(String(WildlifeHerds.CREATURE[a.species])) * 0.9) else 1
	_ok("LEVEL", "and so has nearly every wild one (steep banks leave a few no choice)", wild > 30 and off * 12 <= wild, "%d of %d across a step" % [off, wild])

	guest = _guest(dog, d.nav)                       # the dog has wandered since: the rider comes to where it is now
	var horse := Node3D.new()
	horse.add_to_group(&"horses")
	y.get_parent().add_child(horse)
	horse.global_position = Vector3(guest.x, 0.0, guest.y)
	dog.rest = 0.0
	var before := y.greetings
	var beside := INF
	for _i in 100:
		y.tick(0.1, _at(guest, "walk"))
		beside = minf(beside, dog.pos.distance_to(guest))
	horse.free()
	_ok("GREET", "a rider is greeted from beside his horse, not from under her", y.greetings == before + 1 and beside > 1.8 and beside < 3.2, "nearest %.2f m, %d greeting(s), dog %.1f m from home, mode %d" % [beside, y.greetings - before, dog.pos.distance_to(dog.home), dog.mode])
	for _i in 600:
		y.tick(0.1, _at(Vector2(guest.x + 40.0, guest.y), "walk"))
	_ok("GREET", "and goes home again", dog.pos.distance_to(dog.home) < dog.radius + 1.0, "%.1f m from home" % dog.pos.distance_to(dog.home))

	d.set_hour(23.0, 0)
	for _i in 1500:
		y.tick(0.1, none)
	var asleep := 0
	for b in y.beasts:
		asleep += 1 if b.clip == String(b.habit["sleep"]) else 0
	_ok("NIGHT", "at 23:00 they lie down", asleep == y.beasts.size(), "%d of %d" % [asleep, y.beasts.size()])
	_dogs(lv, y)
	var kinds := {}
	for b in y.beasts:
		kinds[b.species] = true
	var strays := 0
	for b in y.beasts:
		strays += 1 if b.pen != "" and not y.pens.inside(b.pen, b.pos) else 0
	_ok("PENS", "and is still inside after the day", strays == 0, "%d outside" % strays)
	_ok("DRAWS", "no more than one draw a species", y.drawn_mesh_count() <= kinds.size(), "%d draws, %d species" % [y.drawn_mesh_count(), kinds.size()])

	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	for _i in 4:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("ORPHANS", "none after the valley is freed", orphans == 0, str(orphans))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


## Somebody five metres before the dog, with nothing between them. The dog looks his way: it walks the way it is facing, and one that had to turn
## first left the clear line in an arc, met a corner and gave up, or did not, by where it happened to stand after the valley's first frames.
func _guest(dog: YardAnimals.Beast, nav: TownNav) -> Vector2:
	for k in 24:
		var to := Vector2.RIGHT.rotated(TAU * float(k) / 24.0) * 5.0
		if nav.is_clear(dog.pos, dog.pos + to):
			dog.yaw = atan2(to.x, to.y)
			return dog.pos + to
	return dog.pos


func _walled(y: YardAnimals) -> Array:
	var out := []
	for b in y.beasts:
		if not y._open(b.pos) and y.nav.box_index_at(b.pos, 0.1) >= 0:
			out.append("%s %s" % [b.species, b.pos])
	return out


## Hash of the ground as it stands: the world's digest, the field's own, and every height, material and road cell.
func _terrain(lv: LivingValley) -> String:
	var f: Variant = lv.world.landscape.voxel_field
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(("%s|%s" % [lv.world.landscape_digest, f.digest()]).to_utf8_buffer())
	for t in f.TILES * f.TILES:
		c.update((f.tiles_h[t] as PackedInt32Array).to_byte_array())
		c.update(f.tiles_m[t] as PackedByteArray)
		c.update(f.tiles_r[t] as PackedByteArray)
	return c.finish().hex_encode()


## Walks a pen's fence from piece to piece, clockwise from the north-west corner, by where the pieces stand (not by
## what the builder counted): {round: metres of fence line, openings: places with no piece within a step, widths: their
## clear widths, gate: the widest, want: the data's gate}.
func _ring(pens: StockPens, id: String) -> Dictionary:
	var pen: Dictionary = pens.pens[id]
	var c: Vector2 = pen["centre"]
	var h: Vector2 = pen["half"]
	var along: Array[float] = []
	for pc: Dictionary in pens.pieces:
		if pc["pen"] != id:
			continue
		var q := Vector2((pc["pos"] as Vector3).x, (pc["pos"] as Vector3).z) - c
		if absf(q.y + h.y) < 0.05:
			along.append(q.x + h.x)
		elif absf(q.x - h.x) < 0.05:
			along.append(2.0 * h.x + q.y + h.y)
		elif absf(q.y - h.y) < 0.05:
			along.append(2.0 * h.x + 2.0 * h.y + h.x - q.x)
		elif absf(q.x + h.x) < 0.05:
			along.append(4.0 * h.x + 2.0 * h.y + h.y - q.y)
	along.sort()
	var round := 4.0 * (h.x + h.y)
	var widths: Array[float] = []
	for i in along.size():
		var step := (along[i + 1] - along[i]) if i + 1 < along.size() else (along[0] + round - along[i])
		if step > StockPens.CELL + 0.05:
			widths.append(step - StockPens.CELL)          # clear width between the two pieces
	var want := 0.0
	for g: Array in pen["gates"]:
		want += float(g[2])
	return {"round": round, "pieces": along.size(), "openings": widths.size(), "widths": widths, "gate": (widths.max() if not widths.is_empty() else 0.0), "want": want}
