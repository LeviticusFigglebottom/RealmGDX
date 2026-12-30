extends SceneTree
## The snow that is drawn knows the weather (RegionBiomeLook.set_weather -> palette column C_WEATHER, lk_snow_much and _snow_much).
##   SW1  a hard winter whitens a moor whose own snow lies high above, and a fen that has none; thawed, both are green
##   SW2  a warm summer takes the snow off a cold land down to its true line, and leaves the heights white
##   SW3  it comes by degrees, and on the heights first
##   SW4  trodden ways are the last to whiten
##   SW5  a land of ice and a home in deep winter keep their own through any summer; untold, each look stands as it was
##   SW6  the shader and its mirror reckon by the same line
##   SW7  what stands on the ground is told when the first snow falls
##   SW9  a light snow shows and is no full winter; and Belorgard in its own climate has its snow from the default row, and its ground
##        is drawn by the looks only while it lies there
##   SW8  planted: a look that hears nothing (green under the snow, white in summer) is caught
## Pure: no world, no picture. godot --headless --path game --script res://world/region/tests/test_snow_weather.gd

const Mat := VoxelTerrainField.Mat
const LAW := "((r - 0.03 + 0.3 * smoothstep(line - 160.0, line, y) * smoothstep(0.0, 0.15, r)) / 0.72, 0.0, 1.0), 0.7)"

var fails := 0
var checks := 0


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail])


func _initialize() -> void:
	_run.call_deferred()


## The share of level ground at height y that is white, 0..1.
func _white(lk: RegionBiomeLook, y: float, mat := Mat.MEADOW) -> float:
	var sum := 0.0
	for i in 40:
		for j in 40:
			sum += lk.snow_at(-240.0 + 12.1 * i, y, -240.0 + 12.1 * j, mat * 4 + 1)
	return sum / 1600.0


func _tell(lk: RegionBiomeLook, snow: float) -> void:
	lk.set_weather({0: Color(snow, 0.0, 0.0, 1.0)}, 0)


func _run() -> void:
	var meadow := RegionBiomeLook.of_home("highland_moor", 9.0, 5)
	var fen := RegionBiomeLook.of_home("fen", 9.0, 5)
	var cold := RegionBiomeLook.of_home("tundra", 2.0, 5)      # a cold land that is no home in deep winter
	var glacier := RegionBiomeLook.of_home("glacier", 2.0, 5)
	var frozen := RegionBiomeLook.of_home("taiga", -14.0, 5)
	var own := {}
	for k: String in ["cold", "glacier", "frozen"]:
		own[k] = _white({"cold": cold, "glacier": glacier, "frozen": frozen}[k], 2.0)
	_ok("SW5", own["cold"] > 0.2 and own["glacier"] > 0.2 and own["frozen"] > 0.99, "untold, each look stands as it was", own)
	_ok("SW8", _white(meadow, 2.0) < 0.5, "planted: a look that hears nothing is green in a hard winter", _white(meadow, 2.0))
	_ok("SW8", own["cold"] > 0.05, "planted: ... and white in a warm summer", own["cold"])
	var mats: Array[ShaderMaterial] = [ShaderMaterial.new()]
	mats[0].shader = load("res://shaders/nature_tree.gdshader")
	fen.dress_plants(mats[0])
	_ok("SW7", mats[0].get_shader_parameter(&"snowy") == false, "no snow about: what grows need not ask")
	for lk: RegionBiomeLook in [meadow, fen]:
		_tell(lk, 1.0)
		_ok("SW1", _white(lk, 2.0) > 0.9 and _white(lk, 2.0, Mat.FOREST) > 0.9 and lk.snow_from == -INF, "a hard winter whitens it", _white(lk, 2.0))
	_ok("SW7", mats[0].get_shader_parameter(&"snowy") == true, "the first snow is told to it")
	for lk2: RegionBiomeLook in [meadow, fen]:
		_tell(lk2, 0.0)
		_ok("SW1", _white(lk2, 2.0) == 0.0, "thawed, it is green", _white(lk2, 2.0))
	_ok("SW7", mats[0].get_shader_parameter(&"snowy") == false, "and when the last has gone")
	_tell(cold, 0.0)
	_ok("SW2", _white(cold, 2.0) == 0.0 and _white(cold, 140.0) > 0.9, "summer: bare below the line, white above", [_white(cold, 2.0), _white(cold, 140.0)])
	var was := 0.0
	var jump := 0.0
	var falls := 0.0
	var high_first := 0
	for q in 41:
		_tell(meadow, float(q) / 40.0)
		var low := _white(meadow, 2.0)
		var high := _white(meadow, 200.0)
		jump = maxf(jump, low - was)
		falls = maxf(falls, was - low)
		was = low
		if high > low + 0.05:
			high_first += 1
		if high < low - 0.001:
			high_first = -99
	_ok("SW3", jump < 0.12 and falls <= 0.0001 and was > 0.9, "by degrees", "a fortieth more snow whitens at most %.3f of the ground" % jump)
	_ok("SW3", high_first > 4, "on the heights first", high_first)
	_tell(meadow, 0.5)
	var by: Array[float] = [_white(meadow, 2.0), _white(meadow, 2.0, Mat.VERGE), _white(meadow, 2.0, Mat.DIRT), _white(meadow, 2.0, Mat.RUT)]
	_ok("SW4", by[0] > by[1] and by[1] > by[2] and by[2] >= by[3], "turf, verge, way, rut", by)
	_tell(glacier, 0.0)
	_tell(frozen, 0.0)
	_ok("SW5", is_equal_approx(_white(glacier, 2.0), own["glacier"]) and is_equal_approx(_white(frozen, 2.0), own["frozen"]), "ice and deep winter keep their own", [_white(glacier, 2.0), _white(frozen, 2.0)])
	_tell(meadow, 0.25)
	var light := _white(meadow, 2.0)
	_tell(meadow, 0.5)
	_ok("SW9", light > 0.2 and light < 0.6 and _white(meadow, 2.0) > light + 0.15, "a light snow lies in drifts", [light, _white(meadow, 2.0)])
	var bel := RegionBiomeLook.of_home("temperate_meadow", 9.0, 5)
	bel.worn = ""
	bel._map_bytes = PackedByteArray([0, 0, 0, 255])
	var ground := ShaderMaterial.new()
	ground.shader = load("res://world/grammar/voxel_terrain.gdshader")
	bel.dress_base(ground)
	_ok("SW9", ground.get_shader_parameter(&"region_look") == false and _white(bel, 2.0) == 0.0, "Belorgard without snow is drawn as ever")
	bel.set_weather({1: Color(1.0, 0.0, 0.0, 1.0)}, -1)
	_ok("SW9", ground.get_shader_parameter(&"region_look") == true and _white(bel, 2.0) > 0.9 and bel.snow_from == -INF, "a hard winter whitens it", _white(bel, 2.0))
	bel.set_weather({1: Color(0.0, 0.0, 0.0, 1.0)}, -1)
	_ok("SW9", ground.get_shader_parameter(&"region_look") == false and _white(bel, 2.0) == 0.0, "and it thaws", _white(bel, 2.0))
	var twin := RegionBiomeLook.of_home("highland_moor", 9.0, 5)
	fen.home_twin = twin
	fen.set_weather({0: Color(1.0, 0.0, 0.0, 1.0)}, 0)
	_ok("SW9", _white(twin, 2.0) > 0.9, "a home that wears another land is told with it", _white(twin, 2.0))
	var shader := FileAccess.get_file_as_string("res://shaders/include/region_look.gdshaderinc")
	var mirror := FileAccess.get_file_as_string("res://world/region/region_biome_look.gd")
	_ok("SW6", shader.contains(LAW) and mirror.contains(LAW) and RegionBiomeLook.C_WEATHER == 155 and shader.contains("lk_pal(s, 155)"), "one law in both")
	print("SNOW WEATHER: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
