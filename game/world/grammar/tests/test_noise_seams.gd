extends SceneTree
## The noise under the ground's colours, the rock and the falls runs on over its own lattice lines.
##   NS1 each shader's lattice noise takes its corners from whole numbers, not from a sine. Planted: the old hash is told
##   NS2 (with a window) drawn by the card on both sides of 16384 lattice lines: it nowhere differs by 0.02. Planted: the old hash; how
##       often that one jumps is the card's and its compiler's affair, and is only told
## godot --path game --script res://world/grammar/tests/test_noise_seams.gd        (--headless: NS1 alone)

const FILES := {"res://shaders/include/crag_stone.gdshaderinc": ["h2", "vnoise"], "res://shaders/include/region_look.gdshaderinc": ["lk_h", "lk_n"],
	"res://world/grammar/falls_mist.gdshader": ["h21", "vnoise"], "res://world/grammar/falls_sheet.gdshader": ["h21", "vnoise"], "res://world/grammar/voxel_water.gdshader": ["h21", "vnoise"],
	"res://world/grammar/voxel_smoke.gdshader": ["h21", "vnoise"], "res://scenes/valley/dungeon_soft.gdshader": ["h2", "vn"], "res://shaders/include/bloom_far.gdshaderinc": ["bloom_h", "bloom_n"]}
const SINE := "	return fract(sin(dot(p - 1024.0 * floor(p / 1024.0), vec2(127.1, 311.7))) * 43758.5453);\n}\n"
const SIDE := 128

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	_run.call_deferred()


## A function of a shader, from its first line to its closing brace.
static func _body(code: String, name: String) -> String:
	var a := code.find("float %s(vec2 p) {" % name)
	return "" if a < 0 else code.substr(a, code.find("\n}\n", a) + 3 - a)


static func _whole(hash_code: String, noise: String) -> bool:
	return hash_code.contains("uvec2(ivec2(round(p") and not hash_code.contains("sin(") and noise != "" and not noise.contains("sin(")


func _run() -> void:
	for f: String in FILES:
		var code := FileAccess.get_file_as_string(f).replace("\r\n", "\n")
		var h := _body(code, FILES[f][0])
		var n := _body(code, FILES[f][1])
		_ok(_whole(h, n), "NS1 %s takes its corners from whole numbers" % f.get_file())
		if f.ends_with("crag_stone.gdshaderinc"):
			_ok(not _whole("float h2(vec2 p) {\n" + SINE, n), "NS1 planted, the sine: told")
	if DisplayServer.get_name() == "headless":
		print("NS2 not drawn: no window")
	else:
		for f: String in FILES:
			var code := FileAccess.get_file_as_string(f).replace("\r\n", "\n")
			var n := _body(code, FILES[f][1])
			var now: Array = await _jumps(_body(code, FILES[f][0]) + n, FILES[f][1])
			var was: Array = await _jumps("float %s(vec2 p) {\n" % FILES[f][0] + SINE + n, FILES[f][1])
			_ok(now[0] == 0 and now[1] > 0.2, "NS2 %s: %d jumps at %d lattice lines, its values %.2f apart; with the sine, as it was: %d" % [f.get_file(), now[0], SIDE * SIDE, now[1], was[0]])
	print("test_noise_seams: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


## [lattice lines the noise jumps at, the spread of its values], as the card draws it: red one side of a line, green the other, near to it
## and not on it, over 1500 m each way.
func _jumps(code: String, name: String) -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIDE, SIDE)
	vp.use_hdr_2d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := ColorRect.new()
	r.size = Vector2(SIDE, SIDE)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;\n" + code + """
void fragment() {
	vec2 k = floor(FRAGCOORD.xy);
	float line = floor((k.x - 64.0) * 23.0 + k.y);
	float other = (k.y - 64.0) * 19.0 + k.x * 0.37 + 0.31;
	bool up = mod(k.x + k.y, 2.0) > 0.5;
	vec2 a = up ? vec2(other, line - 0.002) : vec2(line - 0.002, other);
	vec2 b = up ? vec2(other, line + 0.002) : vec2(line + 0.002, other);
	COLOR = vec4(%s(a), %s(b), 0.0, 1.0);
}
""" % [name, name]
	r.material = m
	vp.add_child(r)
	root.add_child(vp)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	var jumps := 0
	var least := 1.0
	var most := 0.0
	for y in SIDE:
		for x in SIDE:
			var c := im.get_pixel(x, y)
			jumps += int(absf(c.r - c.g) > 0.02)
			least = minf(least, c.r)
			most = maxf(most, c.r)
	vp.free()
	return [jumps, most - least]
