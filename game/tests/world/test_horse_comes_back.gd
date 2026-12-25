extends SceneTree
## Wherever a rider gets his horse to in Belorgard's valley, he gets her back to a road (the lead's order, 12-24: under the stone bridge
## she went down to the watering place and never came up). horse_ways.gd looks at every metre she can come to; what its eight headings
## leave without a way home is ridden by her real body on sixteen.
##   HB1  nobody is held anywhere in the valley
##   HB2  planted: on ground 3 the watering place holds her, by the search and by the real ride
##   HB3  on today's ground she is ridden from the road down to the water and up again along it
##   HB4  planted: set down inside a bridge's stone is no way in (the parapet's squares are no road)
##   godot --headless --path game --script res://tests/world/test_horse_comes_back.gd

const Ways := preload("res://tests/world/horse_ways.gd")
const BANK := Rect2i(-104, -12, 44, 48)
const WATERSIDE := Vector2(-75.2, 11.0)
const HALFWAY := Vector2(-79.4, 12.6)
const ROAD := Vector2(-85.5, 8.5)

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	fails += 0 if c else 1


func _valley(land_rev: int) -> Array:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false, "seed": 1, "land_rev": land_rev})
	for _i in 4:
		await physics_frame
	var hb := HorseBody.new()
	hb.setup("probe", HorseTerrain.new(vw), false)
	vw.add_child(hb)
	return [vw, Ways.new(vw, hb)]


func _along(h: Ways, way: Array) -> bool:
	for k in way.size() - 1:
		if not h.ride(way[k], way[k + 1], 8.0):
			print("       she stood at %s on the way from %s to %s: %s" % [h.hb.global_position.snappedf(0.1), way[k], way[k + 1], h.hb.refusal])
			return false
	return true


func _held(h: Ways) -> Array[Array]:
	var out: Array[Array] = []
	for one in h.pieces():
		if not h.rides_out(one):
			out.append(one)
	return out


func _run() -> void:
	var old := await _valley(VoxelTerrainField.HORSE_REV - 1)
	var h: Ways = old[1]
	h.look(BANK)
	var held := _held(h)
	_ok("HB2", held.any(func(one: Array) -> bool: return one.has(Vector2i(-76, 12))) and not h.ride(Vector2(-76, 12), Vector2(-83.6, 8.1)),
		"planted: ground %d holds her at the watering place, %d places by the bridge" % [VoxelTerrainField.HORSE_REV - 1, held.size()])
	var stone := h.fwd.keys().filter(func(c: Vector2i) -> bool: return c.y == 9 and c.x > -80 and c.x < -61)
	_ok("HB4", stone.is_empty(), "planted: no square inside the parapet counts as reached (%d)" % stone.size())
	(old[0] as Node).free()
	await process_frame
	var new := await _valley(VoxelTerrainField.NEWEST_REV)
	h = new[1]
	var t0 := Time.get_ticks_msec()
	var down := _along(h, [ROAD, Vector2(-84.0, 10.6), HALFWAY, WATERSIDE])
	var up := _along(h, [WATERSIDE, HALFWAY, Vector2(-84.0, 10.6), ROAD])
	_ok("HB3", down and up, "down from the road to the water %s, up again %s" % [down, up])
	h.look(Rect2i(-250, -250, 500, 500))
	held = _held(h)
	_ok("HB1", held.is_empty() and h.fwd.size() > 200000, "%d squares she can come to, %d the search left without a way home, %d places hold her (%.0f s)" % [h.fwd.size(), h.traps.size(), held.size(),
		(Time.get_ticks_msec() - t0) / 1000.0])
	for one in held.slice(0, 40):
		print("       held: %d squares at %s, %.2f m over the water: %s" % [one.size(), one[0], (new[0] as ValleyWorld).ground_y_at(one[0].x, one[0].y) - (new[0] as ValleyWorld).water_level, one.slice(0, 6)])
	print("HORSE_COMES_BACK: %s" % ("PASS" if fails == 0 else "FAIL %d" % fails))
	quit(mini(fails, 1))
