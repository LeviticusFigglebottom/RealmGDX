extends SceneTree
## Belorgard is one hand-made place in every new journey, and a journey begun before that keeps the ground it was played on
## (ValleySession.home_land_seed). The old save is home_land_seed7_f3 (tools/save_audit/released/gen_home_land_fixture.gd).
##   godot --headless --path game --script res://tests/saves/test_home_land.gd [-- plant=cell | plant=stay]
## Plants: cell = a cell changed a metre outside the stair's cut; stay = the hero and his thing left at the old height.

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
		var same := Lib.same_ground(lv, String(want["ground"]), turn == 0 and OS.get_cmdline_user_args().has("plant=cell"))
		_ok(bool(same["ok"]), "%s: its own ground but for the barrow's stair: %s" % [name, same["words"]])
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
	var on := func(along: float, across: float) -> Vector3:
		var p := w.barrow_pos + out * along + side * across
		return Vector3(p.x, ValleySitePlanT.BARROW_FLOOR_Y, p.z)
	var plant := OS.get_cmdline_user_args().has("plant=stay")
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
		if plant:
			lv.player_actor.global_position = was
			lv.valley_gear.gear.take_up(thing.item_id)
			lv.valley_gear.gear.drop(thing.item_id, lv.valley_gear._place(was))
			await physics_frame
		var a := lv.player_actor
		var at := a.global_position
		var d := at - w.barrow_pos
		_ok(laid and saved and a.is_on_floor() and absf(at.y - w.ground_y_at(at.x, at.z)) < 0.15 and absf(d.dot(side)) <= ValleyWorld.BARROW_WAY_HALF + 0.05 and at.distance_to(was) < 2.5,
			"saved %s: the hero stands on the stair (%.2f m over it, %.2f m from its middle, %.2f m from where he was)" % [spot[2], at.y - w.ground_y_at(at.x, at.z), absf(d.dot(side)), at.distance_to(was)])
		var heaps := lv.valley_gear.gear.heaps().filter(func(h: Dictionary) -> bool: return (h["items"] as Array).any(func(i: ItemModel) -> bool: return i.item_id == thing.item_id))
		var lies := ValleyGear._heap_at(heaps[0]) if heaps.size() == 1 else Vector3.INF
		_ok(heaps.size() == 1 and absf(lies.y - w.ground_y_at(lies.x, lies.z)) < 0.15 and not lv.valley_gear.heap_near(at).is_empty(),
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
	await Lib.close(self, lv)
	_done()


func _done() -> void:
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
