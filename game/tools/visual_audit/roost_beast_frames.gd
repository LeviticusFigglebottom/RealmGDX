extends "res://tools/visual_audit/dungeon_kind_frames.gd"
## The beast of a roost as a player meets it: asleep on its ledge from the way in and from under it, its marks, its head
## lifted, five moments of the leap, landed, and what it says to him there.
##   godot --path game --script res://tools/visual_audit/roost_beast_frames.gd -- out=<dir> kinds=lair tier=4 biome=badlands [beast=river_drake]


func _kind(kind: String) -> void:
	((SiteDungeonPlanner.theme_kinds().kinds as Dictionary)[kind] as Dictionary)["last_style"] = "roost"
	await super._kind(kind)


func _level(_k: String, lv: int, nl: int, _want: Array, _seen: Dictionary) -> void:
	if lv < nl - 1:
		return
	var st := _lv.world.site_dungeons.state(SLOT)
	var b: Dictionary = st.built
	var best: DungeonBestiary = st.bestiary
	var rec: Dictionary = {}
	for r: Dictionary in best.occupants:
		if r.has("bed"):
			rec = r
	print("ROOST: %d there, abed %s" % [best.occupants.size(), rec.get("species", "none")])
	if rec.is_empty():
		return
	var ledge := best._ledge
	var to := ledge.out as Vector3
	var over := Vector3(to.z, 0.0, -to.x)
	var c := ledge.crater as Vector3
	var fy := Vector3(rec.home).y
	var at := func(ahead: float, side: float, up: float) -> Vector3:
		var v := c + to * ahead * 16.0 + over * side * 16.0
		v.y = fy + up * 16.0
		return best.cell_to_world(v)
	var bed := best.cell_to_world(rec.bed)
	best.hold_still = true
	var a := _lv.player_actor
	_lv.world.teleport_player(a, at.call(-13.0, 0.0, 0.2))
	await _shoot(at.call(-13.0, 0.0, 1.7), bed + Vector3(0, 0.5, 0), "rb_1_from_the_way_in")
	await _shoot(at.call(3.0, 0.0, 1.7), bed + Vector3(0, 1.0, 0), "rb_2_from_the_floor")
	await _shoot(bed - to * 9.0 + Vector3(0, 4.0, 0) + over * 4.0, bed, "rb_3_asleep")
	await _shoot(best.cell_to_world(rec.home) - to * 5.0 + Vector3(0, 2.6, 0), best.cell_to_world(rec.home), "rb_4_marks")
	_lv.world.teleport_player(a, at.call(-4.5, 1.0, 0.2))
	await _frames(3)
	var eye: Vector3 = at.call(-7.0, 2.5, 2.2)
	var row := {"slot": 0, "actor": a, "untouchable": false}
	var shots := {"notice": [0.5], "fly": [0.12, 0.35, 0.62, 0.88], "signature": [0.15, 0.6]}
	_args["hero"] = "1"
	for i in 400:
		best.hold_still = false
		best.tick_combat(0.02, [row])
		best.hold_still = true
		var clip := String(rec.get("clip", ""))
		if not shots.has(clip) or (shots[clip] as Array).is_empty():
			continue
		var ph := float(rec.leap_t) / RoostBeast.LEAP_S if clip == "fly" else float(rec.seen_t) / maxf(0.01, float(rec.seen_s))
		if ph >= float((shots[clip] as Array)[0]):
			var n := "%s_%02d" % [clip, roundi(ph * 100.0)]
			(shots[clip] as Array).pop_front()
			await _shoot(eye, best._body_pos(rec) + Vector3(0.0, 2.5, 0.0), "rb_5_" + n if clip == "notice" else ("rb_6_" + n if clip == "fly" else "rb_7_" + n))
	print("ROOST: done, %s" % str(shots))
