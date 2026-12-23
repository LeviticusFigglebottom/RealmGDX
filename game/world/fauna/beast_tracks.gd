class_name BeastTracks
extends Node3D
## The prints beasts leave in snow, mud and sand, and the blood of one that is hurt: one pool of flat quads in one MultiMesh,
## a few millimetres over the ground. The oldest goes when the pool is full. A print is put down only within NEAR_M of a
## viewer; the pool's buffer is written only when a print is added; fading is the shader's (age and distance), so prints
## that lie there cost one draw call and no script.
##
## The shapes are a creature file's own `track` (tools/creatures/make_wild.py); the older species have theirs in PLAIN.

const MAX := 224
const NEAR_M := 32.0
const LAST_S := 420.0                    # a print is gone after this
const CELL := 16                         # of the atlas, a side
const UP_M := 0.006
const STEP_M := 0.06                     # over a step in the ground there is no print
enum On { NONE, SNOW, MUD, SAND }

const PLAIN := {
	"cloven": {"prints": {"hind": [".##.##.", ".##.##.", "###.###", "###.###", "###.###", "###.###", ".##.##."]}, "cell_m": 0.0095, "stride_m": 0.62, "gauge_m": 0.16},
	"cow": {"prints": {"hind": ["..##.##..", ".###.###.", "####.####", "####.####", "####.####", "####.####", ".###.###.", "..##.##.."]}, "cell_m": 0.0145, "stride_m": 0.8, "gauge_m": 0.3},
	"hoof": {"prints": {"hind": ["..#####..", ".#######.", "####.####", "###...###", "###.#.###", "##..#..##", "##.###.##", ".#.###.#."]}, "cell_m": 0.0145, "stride_m": 0.95, "gauge_m": 0.26},
	"paw": {"prints": {"hind": ["..#...#..", "..#...#..", "#.##.##.#", "#.......#", "...###...", "..#####..", ".#######.", ".##...##."]}, "cell_m": 0.0068, "stride_m": 0.36, "gauge_m": 0.07},
	"hare": {"prints": {"hind": [".#.", "###", "###", "###", "###", ".#."]}, "cell_m": 0.011, "stride_m": 0.4, "gauge_m": 0.09},
	"claw": {"prints": {"hind": ["...#...", "#..#..#", "##.#.##", ".#####.", "..###..", "...#...", "...#..."]}, "cell_m": 0.0095, "stride_m": 0.2, "gauge_m": 0.07},
}
const WHOSE := {"deer": "cloven", "stag": "cloven", "goat": "cloven", "wild_antelope": "cloven", "boar": "cloven", "cow": "cow", "horse": "hoof",
	"fox": "paw", "wolf": "paw", "rabbit": "hare", "hen": "claw", "wild_heron": "claw"}

const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform float cells = 16.0;
uniform float now = 0.0;
uniform float last_s = 420.0;
varying flat float left;
varying flat float rough;
void vertex() {
	left = clamp(1.0 - (now - INSTANCE_CUSTOM.y) / last_s, 0.0, 1.0);
	rough = INSTANCE_CUSTOM.z;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	left *= 1.0 - smoothstep(12.0, 16.0, distance(at, CAMERA_POSITION_WORLD));
	float k = INSTANCE_CUSTOM.x;
	UV = (vec2(mod(k, cells), floor(k / cells)) + UV) / cells;
}
void fragment() {
	vec4 t = texture(atlas, UV);
	if (t.a < 0.5 || left <= 0.02) discard;
	ALBEDO = COLOR.rgb * t.r * 2.0;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	ALPHA = min(1.0, left * 1.6);
}
"""

## (x, z) -> [On, Color (linear, as the ground is drawn)]
var soil_fn := Callable()
var ground_fn := Callable()
var laid := 0                            # how many ever (tests)
var writes := 0                          # of the pool's buffer (tests)
var _mm: MultiMesh = null
var _mat: ShaderMaterial = null
var _buf := PackedFloat32Array()
var _at := 0
var _n := 0
var _dirty := false
var _now := 0.0
var _feet := {}                          # creature -> [{i, m}, ...] hind, fore
var _rule := {}                          # creature -> its track row
var _img: Image = null
var _next := 1                           # atlas cell 0 is drops of blood
var _tex: ImageTexture = null


func setup(p_ground: Callable, p_soil: Callable) -> void:
	name = "BeastTracks"
	ground_fn = p_ground
	soil_fn = p_soil
	_buf.resize(MAX * 20)
	_img = Image.create_empty(CELL * 16, CELL * 16, false, Image.FORMAT_RGBA8)
	for d: Vector2i in [Vector2i(7, 7), Vector2i(8, 7), Vector2i(7, 8), Vector2i(8, 8), Vector2i(6, 7), Vector2i(8, 9), Vector2i(9, 6), Vector2i(4, 10), Vector2i(11, 11)]:
		_img.set_pixel(d.x, d.y, Color(0.5, 0.5, 0.5, 1.0))
	_tex = ImageTexture.create_from_image(_img)
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.render_priority = 1
	_mat.set_shader_parameter("atlas", _tex)
	_mat.set_shader_parameter("last_s", LAST_S)
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	q.material = _mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = q
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func tick(dt: float) -> void:
	if _n == 0:
		return
	_now += dt
	_mat.set_shader_parameter("now", _now)
	if _dirty:
		_dirty = false
		writes += 1
		_mm.buffer = _buf
		_mm.visible_instance_count = _n


## A creature's track row: its own, or that of its sort; {} for one that leaves none.
func rule(creature: String) -> Dictionary:
	if not _rule.has(creature):
		var own: Variant = CreatureLibrary.spec_of(creature).get("track") if CreatureLibrary.has(creature) else null
		_rule[creature] = own if own is Dictionary else PLAIN.get(String(WHOSE.get(creature, "")), {})
	return _rule[creature]


func _foot(creature: String, fore: bool) -> Dictionary:
	if not _feet.has(creature):
		var r := rule(creature)
		var got: Array = []
		for k: String in ["hind", "fore"]:
			var rows: Array = (r.get("prints", {}) as Dictionary).get(k, [])
			if rows.is_empty() or _next >= 256:
				continue
			var o := Vector2i((_next % 16) * CELL, (_next / 16) * CELL)
			var h := mini(rows.size(), CELL)
			var w := mini(String(rows[0]).length(), CELL)
			var x0 := (CELL - w) / 2
			var y0 := (CELL - h) / 2
			for y in h:
				var line := String(rows[y])
				var over := String(rows[y - 1]) if y > 0 else ""
				for x in mini(line.length(), CELL):
					if line[x] == "#":
						# the wall of the print towards the toes catches a little light
						var rim := x >= over.length() or over[x] != "#"
						_img.set_pixel(o.x + x0 + x, o.y + y0 + y, Color(0.56 if rim else 0.48, 0.5, 0.5, 1.0))
			got.append({"i": _next, "m": float(r.get("cell_m", 0.01)) * CELL})
			_next += 1
		_tex.update(_img)
		_feet[creature] = got
	var f: Array = _feet[creature]
	return {} if f.is_empty() else f[1 if fore and f.size() > 1 else 0]


## Puts one print down; false where the ground takes none.
func put(creature: String, fore: bool, p: Vector2, yaw: float, size := 1.0, age := 0.0) -> bool:
	var f := _foot(creature, fore)
	return false if f.is_empty() else _lay(int(f.i), float(f.m) * size, p, yaw, age, false)


func blood(p: Vector2, yaw: float, size := 0.3) -> bool:
	return _lay(0, size, p, yaw, 0.0, true)


func _lay(i: int, m: float, p: Vector2, yaw: float, age: float, red: bool) -> bool:
	var soil: Array = [On.NONE, Color.WHITE] if red else soil_fn.call(p.x, p.y)
	if int(soil[0]) == On.NONE and not red:
		return false
	var y := float(ground_fn.call(p.x, p.y))
	var yx := float(ground_fn.call(p.x + 0.15, p.y))
	var yz := float(ground_fn.call(p.x, p.y + 0.15))
	if absf(yx - y) > STEP_M or absf(yz - y) > STEP_M:
		return false
	var up := Vector3(y - yx, 0.15, y - yz).normalized()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	fwd = (fwd - up * up.dot(fwd)).normalized()
	var side := up.cross(fwd)
	var c: Color = soil[1]
	var rough := 0.95
	if red:
		c = Color(0.115, 0.012, 0.009)
		rough = 0.4
	else:
		match int(soil[0]):
			On.SNOW:
				c = Color(c.r * 0.768, c.g * 0.784, c.b * 0.832)
			On.MUD:
				c = Color(c.r * 0.62, c.g * 0.62, c.b * 0.62)
				rough = 0.55
			On.SAND:
				c = Color(c.r * 0.82, c.g * 0.80, c.b * 0.77)
	var bx := -side * m                      # seen from above, the print's right is the beast's right
	var bz := -fwd * m                       # the first row of the shape is the toes
	var row := PackedFloat32Array([bx.x, up.x, bz.x, p.x, bx.y, up.y, bz.y, y + UP_M, bx.z, up.z, bz.z, p.y, c.r, c.g, c.b, 1.0, float(i), _now - age, rough, 0.0])
	for j in 20:
		_buf[_at * 20 + j] = row[j]
	_at = (_at + 1) % MAX
	_n = mini(_n + 1, MAX)
	laid += 1
	_dirty = true
	return true


## One beast walks from where it last set its foot to `p`: prints left and right as far as it has come. `mem` is the
## member's own store. Returns how many were put.
func walk(creature: String, mem: Dictionary, p: Vector2, size: float, bleeds := false) -> int:
	var r := rule(creature)
	if r.is_empty():
		return 0
	var last: Vector2 = mem.get("foot", Vector2.INF)
	if last == Vector2.INF or last.distance_to(p) > 6.0:
		mem["foot"] = p
		return 0
	var step := float(r.get("stride_m", 0.6)) * size * 0.5
	if last.distance_to(p) < step:
		return 0
	var n := 0
	var dir := (p - last).normalized()
	var yaw := atan2(dir.x, dir.y)
	var across := Vector2(dir.y, -dir.x)
	while last.distance_to(p) >= step and n < 4:
		last += dir * step
		var left := not bool(mem.get("left", false))
		mem["left"] = left
		n += 1
		put(creature, false, last + across * float(r.get("gauge_m", 0.12)) * size * (0.5 if left else -0.5), yaw, size)
		if bleeds and left:
			blood(last - across * 0.05, yaw + float(n), 0.22)
	mem["foot"] = last
	return n


## The way a beast came by before anybody saw it: `n` prints up to `p`, older the further off. Returns how many took.
func trail(creature: String, p: Vector2, yaw: float, n: int, size: float, wander: float) -> int:
	var r := rule(creature)
	if r.is_empty():
		return 0
	var step := float(r.get("stride_m", 0.6)) * size * 0.5
	var took := 0
	var at := p
	for i in n:
		var a := yaw + sin(float(i) * 0.21 + wander * 9.0) * 0.5
		var dir := Vector2(sin(a), cos(a))
		var across := Vector2(dir.y, -dir.x)
		took += int(put(creature, false, at + across * float(r.get("gauge_m", 0.12)) * size * (0.5 if i % 2 == 0 else -0.5), a, size, 20.0 + float(i) * 4.0))
		at -= dir * step
	return took
