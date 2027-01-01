extends SceneTree
## The map remembers the whole country, also the large and the huge one (world.size), whose rim lies beyond the frame the
## map's fog was made for.
##   RI1  every corner of the largest country a rule can lay is inside what the map can remember
##   RI2  a walk to the rim is remembered there and on the page's picture, and nothing beside it
##   RI3  it survives the save; a journey that never went out saves as it always did; an old save loads
##   RI4  a save whose rim is cut short is refused whole
##   RI5  a save of batch 9, which kept the rim in a layer of its own, opens with the rim it knew, and saves it as one
##   planted: a map that forgets the walk is found out
##   godot --headless --path game --script res://tests/country/test_map_rim.gd

const U := preload("res://people/tests/t_util.gd")
const Chart := preload("res://ui/map/chart_source.gd")


func _initialize() -> void:
	_go.call_deferred()


static func _px(mk: MapKnowledge, at: Vector2) -> bool:
	var im := (Chart.fog(mk, 0) as ImageTexture).get_image()
	var c := Vector2i(((at - Vector2.ONE * MapKnowledge.ORIGIN_M) / MapKnowledge.CELL_M).floor())
	return im.get_pixel(c.x, c.y).r > 0.5


func _go() -> void:
	var u = U.new("map_rim")
	var half := 0.0
	for size: String in ["medium", "large", "huge"]:
		var plan := RegionDesign.make_plan(3, [], 0, {"world.size": size})
		half = maxf(half, float(plan["bounds"]["half_m"]))
	var rules: Dictionary = DataRoot.load_json("world/region_rules.json")
	half = maxf(half, float(rules["size"]["max_m"]) * 0.5)
	u.check(half > -MapKnowledge.FIRST_ORIGIN_M, "the largest country is wider than the first frame (else this test says nothing)", half)
	u.check([Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)].all(func(c: Vector2) -> bool: return MapKnowledge.in_grid(MapKnowledge.cell_of(c.x * (half - 1.0), c.y * (half - 1.0)))),
		"RI1: its corners lie within what the map can remember", half)

	var home := MapKnowledge.new()
	home.reveal(0, Vector3(40, 0, -60), 36.0)
	var plain := home.to_dict(0)
	u.check(not plain.has("fog_far") and _px(home, Vector2(40, -60)) and not _px(home, Vector2(400, -60)), "RI3: who stays within the frame saves as ever, and the page shows his place")

	var mk := MapKnowledge.new()
	for x in range(900, int(half) - 20, 12):
		mk.reveal(0, Vector3(x, 0, 200), 36.0)
	var there := Vector2(half - 40.0, 200)
	u.check(mk.is_revealed(0, there.x, there.y) and mk.is_revealed(0, 960, 200) and mk.is_revealed(0, 1040, 200), "RI2: the walk to the rim is remembered, on both sides of the frame's edge")
	u.check(not mk.is_revealed(0, there.x, 500) and not mk.is_revealed(0, -there.x, 200), "RI2: nothing where he was not")
	u.check(_px(mk, there) and _px(mk, Vector2(1040, 200)) and not _px(mk, Vector2(there.x, 500)), "RI2: the page's picture shows the same")
	var kept := mk.to_dict(0)
	var again := MapKnowledge.new()
	var r := again.from_dict(0, JSON.parse_string(JSON.stringify(kept)))
	u.check(bool(r["ok"]) and again.is_revealed(0, there.x, there.y) and again.state_hash(0) == mk.state_hash(0) and again.revealed_cells(0) == mk.revealed_cells(0), "RI3: kept in the save", [r, mk.revealed_cells(0), again.revealed_cells(0)])
	u.check(bool(MapKnowledge.new().from_dict(0, plain)["ok"]), "RI3: a save without a rim loads")
	kept["fog_far"] = Marshalls.raw_to_base64(PackedByteArray([1, 2, 3]))
	var bad := again.from_dict(0, kept)
	u.check(not bool(bad["ok"]) and again.is_revealed(0, there.x, there.y), "RI4: a cut rim is refused whole, and what he had stays", bad)

	var out9 := Vector2(minf(there.x, -MapKnowledge.FAR_ORIGIN_M - 40.0), 200)      # as far as its layer reached, 2 km: its countries were no larger
	var nine: Dictionary = plain.duplicate(true)
	var rim := PackedByteArray()
	rim.resize(MapKnowledge.FIRST_GRID * MapKnowledge.FIRST_GRID / 8)
	var rc := Vector2i(((out9 - Vector2.ONE * MapKnowledge.FAR_ORIGIN_M) / MapKnowledge.FAR_CELL_M).floor())
	var ri := rc.y * MapKnowledge.FIRST_GRID + rc.x
	rim[ri >> 3] |= 1 << (ri & 7)
	nine["fog_far"] = Marshalls.raw_to_base64(rim)
	var ours := MapKnowledge.new()
	var got := ours.from_dict(0, nine)
	u.check(bool(got["ok"]) and ours.is_revealed(0, out9.x, out9.y) and ours.is_revealed(0, 40, -60) and ours.revealed_cells(0) == home.revealed_cells(0) + 4 and not ours.to_dict(0).has("fog_far"),
		"RI5: batch 9's rim is laid into the one grid", [got, ours.revealed_cells(0), home.revealed_cells(0)])

	var old := MapKnowledge.new()
	old.fault = "fog_off"
	old.reveal(0, Vector3(there.x, 0, there.y), 36.0)
	u.check(not old.is_revealed(0, there.x, there.y), "planted: a map that forgets the walk is found out")
	quit(u.finish())
