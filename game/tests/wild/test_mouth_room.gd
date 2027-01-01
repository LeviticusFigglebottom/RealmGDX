extends "res://tests/wild/test_place_moments_stage.gd"
## Cloud Y (docs/cloud/y/MOMENTS_5.md): is there room before a dungeon's mouth for what the fifteen set down? Every mouth of whole countries (the
## design alone, no world is built), and at each the rounds the fifteen ask for (MomentRoom.beside).
##   MR1  he can walk there: no metre steeper than 1, and it lies no more than 6 m over or under the mouth: a house's height, so that
##        who comes up the road still sees the one from the other
##   MR2  it is off the road, the walk and the piece, and the key at the mouth stays the mouth's
##   MR3  the ground there is even enough to set a board on
##   MR4  planted: without the height asked some basin stands on a cliff
## Args: seeds=<a,b> (default 1,5,11)
## Run: godot --headless --path game --script res://tests/wild/test_mouth_room.gd

const Room := preload("res://world/wild/moments/moment_room.gd")
const ROUNDS: Array[float] = [3.9, 4.4, 5.4, 6.0, 8.0]      # what they ask for, from the crypt's table to the blight's field


var on_cliffs := 0


class DesignWorld extends StageWorld:
	var d: RegionDesign = null
	func ground_y_at(x: float, z: float) -> float:
		return d.sample_height(x, z)


func _run() -> void:
	_stage()
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for s: String in String(args.get("seeds", "1,5,11")).split(","):
		_country(int(s))
	_gate("MR4", on_cliffs > 0, "planted: without the height asked some of them stand where nobody can walk", str(on_cliffs))
	print("test_mouth_room: %d/%d passed" % [checks - fails, checks])
	lv.queue_free()
	await process_frame
	quit(1 if fails > 0 else 0)


func _country(seed_n: int) -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_n)
	var d := RegionDesign.new()
	d.setup(bel, seed_n, RegionDesign.make_plan(seed_n, [], 0, {}), true)
	var w := DesignWorld.new()
	w.d = d
	lv.world.queue_free()
	lv.world = w
	lv.add_child(w)
	pl.bodies = PoiBodyStand.new()
	lv.add_child(pl.bodies)
	pl.bodies.setup(w, WildCountry.RegionTerrain.new(d, []), seed_n, false)
	var say := func(_x: float, _z: float) -> String: return "hearthfolk"
	var ents: Array = d.entrances.filter(func(e: Dictionary) -> bool: return not e.has("body"))
	pl.moments.built = {}
	pl.moments.set_mouths(ents.map(func(e: Dictionary) -> Dictionary: return e.merged({"poi": "barrow"}, true)), d.sites, seed_n, say, func(_x: float, _z: float) -> String: return "temperate_meadow")      # land: ok, nothing is drawn
	var steep: Array[String] = []
	var near: Array[String] = []
	var rough: Array[String] = []
	var cliffs := 0
	var n := 0
	var t0 := Time.get_ticks_usec()
	for e: Dictionary in ents:
		var id := String(e["id"])
		var m := PlaceMoment.new()
		m.pm = pl.moments
		m.lv = lv
		m.id = id
		pl.moments._lie(m, pl.moments.row_of(id))
		for r in ROUNDS:
			n += 1
			var c := Room.beside(m, r)
			var at_ := "%s %s %.1f m" % [id, String(e["poi"]), r]
			var up := c.y - m.floor_y
			var climb := Room.steep_to(m, c)
			if climb > 1.0 or absf(up) > 6.0:
				steep.append("%s: %.1f m up, %.1f m in a metre" % [at_, up, climb])
			var l := m.local(c)
			if PlaceMoment.flat(c, m.spot()) < Room.KEEP_M + r - 0.1 or (l.y > 0.0 and absf(l.x) < r + 1.0) or pl.bodies.terrain.road_edge(c.x, c.z) < r - 0.5:
				near.append("%s: %.1f m off, %s, road %.1f" % [at_, PlaceMoment.flat(c, m.spot()), l, pl.bodies.terrain.road_edge(c.x, c.z)])
			if Room.uneven(m, c, r) > 1.5:
				rough.append("%s: %.1f" % [at_, Room.uneven(m, c, r)])
			Room.planted_flat = true
			cliffs += int(Room.steep_to(m, Room.beside(m, r)) > 1.0)
			Room.planted_flat = false
	print("  seed %d: %d mouths, %d rounds, %.1f ms each" % [seed_n, ents.size(), n, float(Time.get_ticks_usec() - t0) / 2000.0 / float(maxi(n, 1))])
	_gate("MR1 %d" % seed_n, n > 0 and steep.is_empty(), "he can walk there from the mouth", str(steep))
	_gate("MR2 %d" % seed_n, near.is_empty(), "it is off the road, the walk and the way in", str(near))
	_gate("MR3 %d" % seed_n, rough.size() * 10 <= n, "the ground is even enough, but for one in ten", "%d of %d: %s" % [rough.size(), n, rough])
	print("  MR4 %d: without the height asked %d of %d stand where nobody can walk" % [seed_n, cliffs, n])
	on_cliffs += cliffs
	pl.bodies.free()
