extends SceneTree
## Belorgard is one hand-made place in every new journey, and a journey begun before that keeps the ground it was played on
## (ValleySession.home_land_seed). The old save is home_land_seed7_f3 (tools/save_audit/released/gen_home_land_fixture.gd).
##   godot --headless --path game --script res://tests/saves/test_home_land.gd [-- plant=square | plant=cell | plant=stay]
## Plants: square = a cell changed in a square ValleySitePlan.MOVED_GROUND does not name; cell = a cell changed a metre outside the stair's cut; stay = the hero and his thing left at the old height.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FIX := "res://tests/saves/fixtures/released/home_land_seed7"

const ValleySitePlanT := preload("res://world/grammar/valley_site_plan.gd")

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var tmp := OS.get_user_data_dir().path_join("home_land_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var rolled := randi_range(1000, 2000000000)
	var home := {}
	var histories := {}
	for sd: int in [1, 7, rolled]:
		var t := Time.get_ticks_msec()
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": sd})
		var took := Time.get_ticks_msec() - t
		var got: Dictionary = Lib.facts(lv)
		print("     seed %d: %d ms, field %s in %d ms, hero %.2f m over the ground" % [sd, took, got["field"], got["field_ms"], got["hero_over"]])
		if home.is_empty():
			home = got
			_ok(String(got["field"]).begins_with("ship:") or String(got["field"]).begins_with("user:"), "seed 1: the ground is read, not made")
		_ok(int(got["seed"]) == sd, "seed %d: the journey keeps its own seed" % sd)
		_ok(got["ground"] == home["ground"] and got["houses"] == home["houses"], "seed %d: the same ground and %d houses" % [sd, (got["houses"] as Array).size()])
		_ok(got["field"] == home["field"], "seed %d: from the same cache" % sd)
		_ok(absf(float(got["hero_over"])) < 0.6, "seed %d: the hero stands on it" % sd)
		histories[got["history"]] = true
		_ok(int(lv.journey_state().get("home_land_seed", 0)) == 1, "seed %d: and takes it along to other scenes" % sd)
		await Lib.close(self, lv)
	_ok(histories.size() == 3, "three seeds, three histories")

	# Begun with the country off, opened by a build that has it on: the ground stays, whatever the switch says.
	OS.set_environment("REALM_REGION", "0")
	var made: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	_ok(made.world.region == null and bool(made.action_quick_save().get("ok", false)), "a journey of seed 7 begun with the country off is saved")
	var path_off := made.quick_save_path()
	await Lib.close(self, made)
	OS.set_environment("REALM_REGION", "1")
	var opened: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": path_off})
	_ok(opened.world.region != null, "it is opened with the country on")
	var there: Dictionary = Lib.facts(opened)
	_ok(there["ground"] == home["ground"] and there["houses"] == home["houses"], "on the same ground, with the same houses")
	_ok(absf(float(there["hero_over"])) < 0.6, "and the hero stands on it (%.2f m over)" % float(there["hero_over"]))
	await Lib.close(self, opened)
	var fresh := ValleySession.new()
	fresh.boot({"seed": 7, "player_slots": [0], "jump_in_year": 1})
	_ok(fresh.home_land_seed == 7, "a journey begun with the country on writes its own seed")
	fresh.release()
	OS.set_environment("REALM_REGION", "0")

	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "_expect.json"))
	var p := tmp.path_join("old.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	_ok(want["ground"] != home["ground"], "the old save's ground is another one (so this can fail)")
	for turn in 2:                    # the old save, then the save the game of today writes from it
		var name: String = ["the old save", "saved again and loaded"][turn]
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7, "save_path": p})
		var got: Dictionary = Lib.facts(lv)
		print("     %s: hero %s, %.2f m over the ground" % [name, str(got["hero"]), got["hero_over"]])
		_ok(lv.session.home_land_seed == 7 and int(got["seed"]) == 7, "%s: home land 7" % name)
		_ok(not lv.session.own_name_forms and not PeopleNames.own_forms, "%s: its people keep the names they had" % name)
		var spoil := "square" if OS.get_cmdline_user_args().has("plant=square") else ("cell" if OS.get_cmdline_user_args().has("plant=cell") else "")
		var same := Lib.same_ground(lv, PackedStringArray(want["squares"]), spoil if turn == 0 else "")
		_ok(bool(same["ok"]), "%s: its own ground but for the places repaired since: %s" % [name, same["words"]])
		var stair_ground: String = got["ground"]
		_ok(got["houses"] == want["houses"], "%s: its own %d houses" % [name, (want["houses"] as Array).size()])
		_ok(int(got["sunk"]) == 0, "%s: no house in the earth" % name)
		var a: Array = got["hero"]
		var b: Array = want["hero"]
		_ok(Vector3(a[0], a[1], a[2]).distance_to(Vector3(b[0], b[1], b[2])) < 0.5, "%s: the hero where they stood" % name)
		_ok(bool(lv.action_quick_save().get("ok", false)), "%s: saves" % name)
		p = lv.quick_save_path()
		if turn == 1:                 # loaded inside a running journey of the new ground, and back
			await Lib.close(self, lv)
			lv = await Lib.open(self, tmp, {"seed": 7})
			_ok(Lib.facts(lv)["ground"] == home["ground"], "a new journey of seed 7: the ground of all")
			_ok(lv.session.own_name_forms and PeopleNames.own_forms, "a new journey: names in their own form")
			_ok(bool(lv.action_quick_load().get("ok", false)), "it loads the old journey")
			for _i in 30:
				await physics_frame
			_ok(Lib.facts(lv)["ground"] == stair_ground, "and stands on the old ground")
			await _in_the_mouth(tmp, lv)
			return
		await Lib.close(self, lv)


## An old journey saved in the barrow's mouth when that was a level passage four metres wide: the hero on its floor or against
## its wall, a thing lying there, the horse in it. And one saved inside the barrow. The records are written by hand with the
## old heights, by the save of today, whose player, heap and horse records have the form they had then.
func _in_the_mouth(tmp: String, lv: LivingValley) -> void:
	var w := lv.world
	var out := w.barrow_out()
	var side := out.cross(Vector3.UP)
	var mouth := w.barrow_pos                # not the world itself: it is another one after each load
	var on := func(along: float, across: float) -> Vector3:
		var p := mouth + out * along + side * across
		return Vector3(p.x, ValleySitePlanT.BARROW_FLOOR_Y, p.z)
	var plant := OS.get_cmdline_user_args().has("plant=stay")
	lv.session.ground_rev = 0                 # what a journey from before that number says
	for spot: Array in [[-1.5, 0.0, "on the passage's floor"], [-1.2, 1.7, "at its wall"]]:
		var was: Vector3 = on.call(float(spot[0]), float(spot[1]))
		lv.player_actor.global_position = was
		var gear := lv.valley_gear
		var thing: ItemModel = gear.gear.ledger.list_items(lv.local_slot)[0]
		var laid := bool(gear.gear.drop(thing.item_id, gear._place(was)).get("ok", false))
		var saved := bool(lv.action_quick_save(true).get("ok", false))
		await Lib.close(self, lv)
		lv = await Lib.open(self, tmp, {"seed": 7, "save_path": tmp.path_join("home_land.rlmsav")})
		w = lv.world
		_ok(lv.session.saved_ground_rev == 0 and lv.session.ground_rev == ValleySession.GROUND_REV, "the save is of the ground before, the next one of today's")
		lv.session.ground_rev = 0
		if plant:
			lv.player_actor.global_position = was
			lv.valley_gear.gear.take_up(thing.item_id)
			lv.valley_gear.gear.drop(thing.item_id, lv.valley_gear._place(was))
			await physics_frame
		var a := lv.player_actor
		var at := a.global_position
		var d := at - w.barrow_pos
		_ok(laid and saved and a.is_on_floor() and absf(at.y - ValleyWorld.barrow_tread_y(d.dot(out))) < 0.15 and absf(d.dot(side)) <= ValleyWorld.BARROW_WAY_HALF + 0.05 and at.distance_to(was) < 2.5,
			"saved %s: the hero stands on the stair (%.2f m over it, %.2f m from its middle, %.2f m from where he was)" % [spot[2], at.y - ValleyWorld.barrow_tread_y(d.dot(out)), absf(d.dot(side)), at.distance_to(was)])
		var heaps := lv.valley_gear.gear.heaps().filter(func(h: Dictionary) -> bool: return (h["items"] as Array).any(func(i: ItemModel) -> bool: return i.item_id == thing.item_id))
		var lies := ValleyGear._heap_at(heaps[0]) if heaps.size() == 1 else Vector3.INF
		_ok(heaps.size() == 1 and absf(lies.y - ValleyWorld.barrow_tread_y((lies - w.barrow_pos).dot(out))) < 0.1 and not lv.valley_gear.heap_near(at).is_empty(),
			"and what he laid down lies on the step in his reach (%s)" % str(lies))
		lv.valley_gear.take_heap(String(heaps[0]["id"]) if heaps.size() == 1 else "")
		_ok(lv.valley_gear.gear.ledger.list_items(lv.local_slot).any(func(i: ItemModel) -> bool: return i.item_id == thing.item_id), "and can be taken up again")
	var m := ValleyMounts.of(lv)
	m.grant_horse(lv.local_slot)
	m.saddle_horse(lv.local_slot)
	m.body(lv.local_slot).place(on.call(-1.5, 1.6), 0.0)
	lv.player_actor.global_position = on.call(6.0, 0.0) + Vector3.UP * 0.2
	lv.action_toggle_dungeon()               # the village's place by the grindstone did no more than this
	for _i in 5:
		await physics_frame
	var below := lv._in_dungeon and bool(lv.action_quick_save(true).get("ok", false))
	await Lib.close(self, lv)
	lv = await Lib.open(self, tmp, {"seed": 7, "save_path": tmp.path_join("home_land.rlmsav")})
	w = lv.world
	var hb := ValleyMounts.of(lv).body(lv.local_slot)
	var hd := hb.global_position - w.barrow_pos
	_ok(hd.dot(out) > 2.0 and hd.length() < 6.0 and absf(hb.global_position.y - w.ground_y_at(hb.global_position.x, hb.global_position.z)) < 0.1, "a horse left in the passage stands before the arch (%.2f m out)" % hd.dot(out))
	var inside := lv._in_dungeon
	lv.action_context_interact()
	for _i in 30:
		await physics_frame
	var up := lv.player_actor.global_position.distance_to(w.barrow_way_up()["pos"])
	_ok(below and inside and not lv._in_dungeon and up < 0.5, "an old journey saved inside the barrow (%s, %s) comes up at the arch, %.2f m from its sill" % [below, inside, up])
	await _on_moved_ground(tmp, lv)


## Saved where the ground has been repaired since (ValleySitePlan.MOVED_GROUND): the hero, the horse beside him and a thing at
## his feet, once in what is earth now and once in what is air. Each stands on the ground of today, two metres off at most.
func _on_moved_ground(tmp: String, lv: LivingValley) -> void:
	var plant := OS.get_cmdline_user_args().has("plant=stay")
	var m := ValleyMounts.of(lv)
	if lv._in_dungeon:
		lv.action_toggle_dungeon()
	# [place, name, heights over today's ground]: where each repair changed the height most, at the height it had, and a few more.
	for place: Array in [[Vector2(-76.375, 10.875), "the watering place, dug down 2.75 m", [2.75]], [Vector2(-81.4, 9.8), "the path to it", [-1.0, 1.25]],
			[Vector2(-90.375, 15.625), "the levelled bend, 1.5 m up", [-1.5]], [Vector2(-91.875, 17.125), "the moved bank, 4 m up", [-4.0]],
			[Vector2(-15.875, 121.875), "the switchback, 1.5 m down", [1.5]], [Vector2(-8.0, 120.0), "the switchback", [-1.0]]]:
		for off: float in place[2]:
			var w := lv.world
			var c: Vector2 = place[0]
			var was := Vector3(c.x, w.terrain_y_at(c.x, c.y) + off, c.y)
			var wet: bool = off < 0.0 and w.terrain_y_at(c.x, c.y) < w.water_level
			lv.player_actor.global_position = was
			lv.valley_gear.sync(true)
			var thing: ItemModel = lv.valley_gear.gear.ledger.list_items(lv.local_slot)[0]
			var laid := bool(lv.valley_gear.gear.drop(thing.item_id, lv.valley_gear._place(was)).get("ok", false))
			var beside := was + Vector3(-0.5, 0.0, -0.5)       # away from the water
			beside.y = w.terrain_y_at(beside.x, beside.z) + off
			m = ValleyMounts.of(lv)
			m.saddle_horse(lv.local_slot)
			m.body(lv.local_slot).place(beside, 0.0)
			m.mount(lv.local_slot)
			m.dismount(lv.local_slot)
			m.body(lv.local_slot).place(beside, 0.0)
			lv.player_actor.global_position = was
			lv.session.ground_rev = 0
			var saved := bool(lv.action_quick_save(true).get("ok", false))
			await Lib.close(self, lv)
			lv = await Lib.open(self, tmp, {"seed": 7, "save_path": tmp.path_join("home_land.rlmsav")})
			w = lv.world
			if plant:
				lv.player_actor.global_position = was
			var a := lv.player_actor.global_position
			var hb := ValleyMounts.of(lv).body(lv.local_slot).global_position
			var heaps := lv.valley_gear.gear.heaps().filter(func(h: Dictionary) -> bool: return (h["items"] as Array).any(func(i: ItemModel) -> bool: return i.item_id == thing.item_id))
			var lies := ValleyGear._heap_at(heaps[0]) if heaps.size() == 1 else Vector3.INF
			var bad := ""
			var said := ""
			for one: Array in [["the hero", a, was, 0.35], ["the horse", hb, beside, 0.35], ["the thing", lies, was, 0.3]]:
				var at: Vector3 = one[1]
				var over := at.y - w.terrain_y_at(at.x, at.z) if at.is_finite() else INF
				var aside := Vector2(at.x - (one[2] as Vector3).x, at.z - (one[2] as Vector3).z).length()
				var off_it := _way_off(w, at) if at.is_finite() else 0.0
				if one[0] != "the thing":
					said += "; %s %.2f m aside, %.2f m over the river, walks %.0f m from there" % [one[0], aside, at.y - w.water_level, off_it]
				if absf(over) > float(one[3]) or aside > 2.2 or off_it < 10.0:
					bad += " %s %.2f m over it, %.2f m off;" % [one[0], over, aside]
			_ok(laid and saved and not wet and bad == "", "%s, saved %.2f m over today's ground: all stand on it%s%s%s" % [place[1], off, said, " BUT" if bad != "" else "", bad])
			lv.valley_gear.take_heap(String(heaps[0]["id"]) if heaps.size() == 1 else "")
	# Loaded, saved, loaded again: the number is today's now, and a place in the air is his own affair.
	var u := lv.world
	var high := Vector3(-8.0, u.terrain_y_at(-8.0, 120.0) + 1.5, 120.0)
	_ok(u.from_older_ground() and u.settled(high) != high, "from the ground before, who hangs in the air is set down")
	var again := bool(lv.action_quick_save(true).get("ok", false))
	await Lib.close(self, lv)
	lv = await Lib.open(self, tmp, {"seed": 7, "save_path": tmp.path_join("home_land.rlmsav")})
	u = lv.world
	_ok(again and lv.session.saved_ground_rev == ValleySession.GROUND_REV and u.settled(high) == high, "saved again it carries today's number (%d), and nothing is moved any more" % lv.session.saved_ground_rev)
	var adapter: Object = lv.session._valley_adapter
	var rec: Dictionary = adapter.call(&"save_shared_dict")
	rec["a_field_of_a_later_build"] = {"x": 1}
	_ok(String(adapter.call(&"_validate_shared", rec)) == "", "a field the game does not know does not stop a load")
	rec["ground_rev"] = "one"
	_ok(String(adapter.call(&"_validate_shared", rec)) != "", "a number that is none does")
	lv.session.saved_ground_rev = 0
	var fits := 0
	var tried := 0
	var newest: int = ValleySitePlanT.MOVED_GROUND.keys().max()
	_ok(newest == ValleySession.GROUND_REV, "the list of moved ground ends with the number a save gets (%d)" % newest)
	_ok(ValleySitePlanT.ground_moved(-8.0, 120.0, 0) and not ValleySitePlanT.ground_moved(-8.0, 120.0, 1), "a journey looks only at what moved after it")
	for sq: Vector2i in ValleySitePlanT.MOVED_GROUND[1]:      # where the ground fits nobody is moved; nor is a swimmer, nor who stands on the bridge
		for i in 256:
			var q := Vector3(sq.x + (i % 16) + 0.5, 0.0, sq.y + (i / 16) + 0.5)
			q.y = u.terrain_y_at(q.x, q.z) + 0.02
			tried += 1
			fits += 1 if u.settled(q) == q or (absf(q.x + 14.0) < 3.0 and q.z > 135.0) else 0
	_ok(fits == tried, "who stands on the ground of today is left there (%d of %d places)" % [fits, tried])
	var swims := Vector3(-70.0, u.water_level - 0.4, 8.0)
	_ok(u.terrain_y_at(swims.x, swims.z) < swims.y - 0.5 and u.settled(swims) == swims, "a swimmer swims on")
	var deck := Vector3(-72.0, u.ground_y_at(-72.0, 6.0), 6.0)
	_ok(deck.y > u.terrain_y_at(deck.x, deck.z) + 0.5 and u.settled(deck) == deck, "who stands on the bridge stays on it (%.2f m over the ground)" % (deck.y - u.terrain_y_at(deck.x, deck.z)))
	await Lib.close(self, lv)
	await _from_the_published_build(tmp)
	_done()


## The same with saves the published build of 2026-12-21 made itself (tools/save_audit/released/gen_barrow_fixtures.gd): he stands
## on the floor of the old passage, his horse beside him; and he is inside the barrow.
func _from_the_published_build(tmp: String) -> void:
	for name: String in ["passage", "below"]:
		var p := tmp.path_join("published.rlmsav")
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes("res://tests/saves/fixtures/released/playtest-2026-12-21_barrow_%s_f3.rlmsav.gz" % name).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
		f.close()
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": 4242, "save_path": p})
		var w := lv.world
		var a := lv.player_actor
		var out := w.barrow_out()
		var hb := ValleyMounts.of(lv).body(lv.local_slot).global_position
		_ok(lv.session.saved_ground_rev == 0 and lv.session.home_land_seed == 4242, "published, %s: loads, with no number and its own ground" % name)
		_ok((hb - w.barrow_pos).dot(out) > 2.0 and hb.distance_to(w.barrow_pos) < 6.0, "published, %s: the horse stands before the arch (%s)" % [name, str(hb - w.barrow_pos)])
		if name == "passage":
			var d := a.global_position - w.barrow_pos
			_ok(not lv._in_dungeon and a.is_on_floor() and absf(a.global_position.y - ValleyWorld.barrow_tread_y(d.dot(out))) < 0.15 and Vector2(d.x, d.z).distance_to(Vector2(0.0, 1.5)) < 1.0,
				"published: the hero stands on the stair where he stood on the floor (%s from the arch)" % str(d))
		else:
			_ok(lv._in_dungeon and a.is_on_floor() and w.dungeon_stand_ok(a.global_position), "published: the hero stands inside the barrow (%s)" % str(a.global_position))
			lv.action_context_interact()
			for _i in 30:
				await physics_frame
			_ok(not lv._in_dungeon and a.global_position.distance_to(w.barrow_way_up()["pos"]) < 0.5, "published: and comes up at the arch")
		await Lib.close(self, lv)


## How far (m, to 12) one can walk from `at` over dry ground: half a metre up at most, a metre down.
static func _way_off(w: ValleyWorld, at: Vector3) -> float:
	var from := Vector2i(floori(at.x * 2.0), floori(at.z * 2.0))
	var seen := {from: true}
	var q: Array[Vector2i] = [from]
	var far := 0.0
	var h := 0
	while h < q.size() and far < 12.0:
		var c := q[h]
		h += 1
		far = maxf(far, Vector2(c - from).length() * 0.5)
		var y := w.terrain_y_at(c.x * 0.5 + 0.25, c.y * 0.5 + 0.25)
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + o
			var ny := w.terrain_y_at(n.x * 0.5 + 0.25, n.y * 0.5 + 0.25)
			if not seen.has(n) and ny - y <= 0.5 and y - ny <= 1.0 and ny > w.water_level - 0.3:
				seen[n] = true
				q.append(n)
	return far


func _done() -> void:
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
