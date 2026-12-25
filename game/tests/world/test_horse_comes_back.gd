extends SceneTree
## Wherever a rider gets his horse to in Belorgard's valley, he gets her back to a road (the lead's order, 12-24: under the stone bridge
## she went down to the watering place and never came up). horse_ways.gd looks at every metre she can come to; what its eight headings
## leave without a way home is ridden by her real body on sixteen.
##   HB1  nobody is held anywhere in the valley
##   HB2  planted: on ground 3 the ride of HB3 up from the watering place is refused (she got out only by a turning way no rider finds)
##   HB3  on today's ground she is ridden from the road down to the water and up again along it
##   HB5  planted: at places where only the ledge she went down lets her out again, without that rule (HorseBody.up_again off) she is held
##   HB6  planted: without the rule that she can go back the way she came (HorseBody.way_back off) somewhere she is held
##   HB4  planted: set down inside a bridge's stone is no way in (the parapet's squares are no road)
##   godot --headless --path game --script res://tests/world/test_horse_comes_back.gd

const Ways := preload("res://tests/world/horse_ways.gd")
const BANK := Rect2i(-104, -12, 44, 48)
const WATERSIDE := Vector2(-75.2, 11.0)
const HALFWAY := Vector2(-79.4, 12.6)
const ROAD := Vector2(-85.5, 8.5)
const LEDGES: Array[Vector2i] = [Vector2i(-14, 139), Vector2i(-28, -23), Vector2i(-49, -24), Vector2i(31, -26), Vector2i(-50, 134), Vector2i(-15, -35), Vector2i(-45, -6), Vector2i(-40, 9)]
const UP: Array[Vector2] = [WATERSIDE, HALFWAY, Vector2(-84.0, 10.6), ROAD]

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
		if not h.rides_out(one) and not h.rides_back(one):
			out.append(one)
	return out


func _run() -> void:
	var old := await _valley(VoxelTerrainField.HORSE_REV - 1)
	var h: Ways = old[1]
	h.look(BANK)
	_ok("HB2", not _along(h, UP), "planted: on ground %d the same ride from the water to the road is refused" % (VoxelTerrainField.HORSE_REV - 1))
	var stone := h.fwd.keys().filter(func(c: Vector2i) -> bool: return c.y == 9 and c.x > -80 and c.x < -61)
	_ok("HB4", stone.is_empty(), "planted: no square inside the parapet counts as reached (%d)" % stone.size())
	(old[0] as Node).free()
	await process_frame
	var new := await _valley(VoxelTerrainField.NEWEST_REV)
	h = new[1]
	var t0 := Time.get_ticks_msec()
	var down := _along(h, [ROAD, Vector2(-84.0, 10.6), HALFWAY, WATERSIDE])
	var up := _along(h, UP)
	_ok("HB3", down and up, "down from the road to the water %s, up again %s" % [down, up])
	var caught: Array = []
	HorseBody.up_again = false
	for c in LEDGES:
		h.look(Rect2i(c - Vector2i(30, 30), Vector2i(60, 60)), true)
		caught.append(_held(h).map(func(one: Array) -> String: return "%s x%d" % [one[0], one.size()]))
	HorseBody.up_again = true
	_ok("HB5", caught.any(func(a: Array) -> bool: return not a.is_empty()), "planted: down a ledge and never up again, she is held at %s" % [caught])
	h.look(Rect2i(-250, -250, 500, 500))
	var held := _held(h)
	_ok("HB1", held.is_empty() and h.fwd.size() > 200000, "%d squares she can come to, %d the search left without a way home, %d places hold her (%.0f s)" % [h.fwd.size(), h.traps.size(), held.size(),
		(Time.get_ticks_msec() - t0) / 1000.0])
	HorseBody.way_back = false
	var tight := h.pieces().filter(func(one: Array) -> bool: return not h.rides_out(one) and not h.rides_back(one))
	HorseBody.way_back = true
	_ok("HB6", tight.size() > held.size(), "planted: without going back the way she came %d places hold her: %s" % [tight.size(), tight.map(func(one: Array) -> Vector2i: return one[0])])
	for one in held.slice(0, 40):
		h.rides_back(one)
		print("       held: %d squares at %s, %.2f m over the water: %s; %s" % [one.size(), one[0], (new[0] as ValleyWorld).ground_y_at(one[0].x, one[0].y) - (new[0] as ValleyWorld).water_level, one.slice(0, 6), h.stuck])
	print("HORSE_COMES_BACK: %s" % ("PASS" if fails == 0 else "FAIL %d" % fails))
	quit(mini(fails, 1))
