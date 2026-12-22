class_name MonsterRemains
extends MultiMeshInstance3D
## What lies where a thing without flesh died: ash and embers, a wet place with reeds, a spent lamp. It marks the place, for
## as long as a body would have lain there (its loot is found at it). One for a bestiary, one draw call, all of it on the
## ground. Which kind a species leaves is said in its own figure (`remains`), the kinds in data/monsters/remains.json.

const PIECES := 480                    # five of the largest
const DOWN_S := 0.9                    # how long a piece takes to come down
const SINK_M := 0.35

static var _doc: Dictionary = {}
static var _made: ShaderMaterial = null

var _lots: Dictionary = {}             # uid -> {pieces: [{at, from, basis, tint, glow, cools, wet, late}], age, cool_s, gone, still}
var _dirty := false


## The kinds that are described, by name.
static func kinds() -> Dictionary:
	if _doc.is_empty():
		_doc = DataRoot.load_json("monsters/remains.json") as Dictionary
	return _doc.get("kinds", {}) as Dictionary


static func kind_of(creature: String) -> String:
	return String(CreatureLibrary.spec_of(creature).get("remains", ""))


## What is wrong with a figure's death, or "": one that leaves no body must leave something.
static func fault(spec: Dictionary) -> String:
	var k := String(spec.get("remains", ""))
	if k == "":
		return "leaves no body and nothing in its place" if bool(spec.get("sinks", false)) else ""
	if not kinds().has(k):
		return "leaves '%s', which nothing describes" % k
	return ""


func _init() -> void:
	name = "Remains"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func lots() -> int:
	return _lots.size()


func has(uid: int) -> bool:
	return _lots.has(uid)


func pieces(uid: int) -> Array:
	return (_lots.get(uid, {"pieces": []}) as Dictionary).pieces


## A thing died at `at` (on the ground), `height` metres tall. `ground` is (Vector3) -> float: the floor under a point near
## that height, INF where there is none. `late_s`: how far its fading has gone already.
func leave(uid: int, creature: String, at: Vector3, height: float, seed_value: int, ground: Callable, takes_s: float, late_s := 0.0) -> void:
	var k := kind_of(creature)
	if _lots.has(uid) or not kinds().has(k):
		return
	var kind := kinds()[k] as Dictionary
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, uid, creature])
	var all: Array = []
	var drop := height * float(kind.get("from", 0.7))
	var wide := clampf(height / 1.8, 0.75, 1.7)              # a great one leaves more ground covered
	var turned := rng.randf_range(0.0, TAU)
	for s: Dictionary in kind.get("strew", []):
		var lo := _v(s.lo)
		var hi := _v(s.hi)
		var cols := s.colors as Array
		for i in int(s.n):
			var a := rng.randf_range(0.0, TAU)
			var r := sqrt(rng.randf()) * float(s.out) * wide
			var u := rng.randf()
			var size := Vector3(lerpf(lo.x, hi.x, u), lerpf(lo.y, hi.y, rng.randf()), lerpf(lo.z, hi.z, clampf(u + rng.randf_range(-0.3, 0.3), 0.0, 1.0)))
			var tip := deg_to_rad(float(s.get("tip", 0.0)))
			var turn := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_euler(Vector3(rng.randf_range(-tip, tip), 0.0, rng.randf_range(-tip, tip)))
			var up := size.y * (0.46 if bool(s.get("stand", false)) else 0.4) + sin(minf(tip, 1.0)) * size.x * 0.12
			_put(all, at + Vector3(cos(a) * r, 0.0, sin(a) * r), up, Basis(turn.x * size.x, turn.y * size.y, turn.z * size.z), Color(String(cols[rng.randi() % cols.size()])).darkened(rng.randf() * 0.16), s, drop * rng.randf_range(0.3, 1.0), ground, rng)
	var way := Basis(Vector3.UP, turned)
	for s: Dictionary in kind.get("set", []):
		var p := _v(s.at)
		var b := way * Basis.from_euler(_v(s.turn) * (PI / 180.0))
		var size := _v(s.size)
		_put(all, at + way * Vector3(p.x, 0.0, p.z), p.y, Basis(b.x * size.x, b.y * size.y, b.z * size.z), Color(String(s.color)), s, drop, ground, rng)
	for s: Dictionary in kind.get("rings", []):
		var c := _v(s.at)
		var lean := way * Basis(Vector3.RIGHT, deg_to_rad(float(s.tip)))
		for i in int(s.n):
			var a := TAU * float(i) / float(s.n)
			var o := lean * (Vector3(cos(a), 0.0, sin(a)) * float(s.r))
			var b := lean * Basis(Vector3.UP, -a)
			var arc := TAU * float(s.r) / float(s.n) * 1.12
			_put(all, at + way * Vector3(c.x, 0.0, c.z) + Vector3(o.x, 0.0, o.z), c.y + o.y + float(s.r) * 0.1, Basis(b.x * float(s.thick) * 0.4, b.y * float(s.tall), b.z * arc), Color(String(s.color)), s, drop, ground, rng)
	if kind.has("birds"):
		var s := kind.birds as Dictionary
		for i in int(s.n):
			var a := turned + TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(s.n)
			var c := at + Vector3(cos(a), 0.0, sin(a)) * float(s.out) * wide * rng.randf_range(0.35, 1.0)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
			var l := float(s.long)
			var w := float(s.wing)
			var tint := Color(String(s.color)).lightened(rng.randf() * 0.08)
			var from := drop * rng.randf_range(0.5, 1.0)
			var late := rng.randf_range(0.0, 0.5)
			for part: Array in [[Vector3.ZERO, Vector3(l * 0.42, l * 0.34, l * 0.8), 0.0, tint], [Vector3(0, 0.0, l * 0.5), Vector3(l * 0.26, l * 0.24, l * 0.3), 0.0, tint],
					[Vector3(0, -l * 0.02, l * 0.68), Vector3(l * 0.07, l * 0.07, l * 0.18), 0.0, Color(String(s.beak))], [Vector3(0, 0, -l * 0.55), Vector3(l * 0.26, 0.012, l * 0.4), 0.0, tint],
					[Vector3(w * 0.5, 0.0, 0.0), Vector3(w, 0.012, l * 0.62), 0.5, tint.lightened(0.05)], [Vector3(-w * 0.42, 0.0, -l * 0.12), Vector3(w * 0.8, 0.012, l * 0.55), -0.7, tint.lightened(0.05)]]:
				var o := b * (part[0] as Vector3)
				var t := b * Basis(Vector3.UP, float(part[2]))
				var z := part[1] as Vector3
				_put(all, c + Vector3(o.x, 0.0, o.z), l * 0.16 + o.y * 0.6, Basis(t.x * z.x, t.y * z.y, t.z * z.z), part[3], s, from, ground, rng, late)
	_lots[uid] = {"pieces": all, "age": late_s - takes_s * 0.25, "cool_s": float(kind.get("cool_s", 0.0)), "gone": 0.0, "still": false}
	_dirty = true
	while _count() > PIECES and _lots.size() > 1:
		_lots.erase(_lots.keys()[0])


static func _v(a: Variant) -> Vector3:
	var l := a as Array
	return Vector3(float(l[0]), float(l[1]), float(l[2]))


func _count() -> int:
	var n := 0
	for uid: int in _lots:
		n += ((_lots[uid] as Dictionary).pieces as Array).size()
	return n


func _put(all: Array, p: Vector3, up: float, b: Basis, tint: Color, s: Dictionary, from: float, ground: Callable, rng: RandomNumberGenerator, late := -1.0) -> void:
	var y := float(ground.call(p))
	if not is_finite(y):
		return                             # over an edge, or in a wall: that piece is not there
	all.append({"at": Vector3(p.x, y + up, p.z), "from": from, "basis": b, "tint": tint.srgb_to_linear(), "glow": float(s.get("glow", 0.0)), "cools": float(s.get("cools", 0.0)),
		"wet": float(s.get("wet", 0.0)), "late": late if late >= 0.0 else rng.randf_range(0.0, 0.8)})


## Once a frame. `gone` says how far a lot has sunk away, 0..1 (1: it is dropped); one that is not in it is dropped too.
func settle(dt: float, gone: Dictionary) -> void:
	for uid: int in _lots.keys():
		if not gone.has(uid) or float(gone[uid]) >= 1.0:
			_lots.erase(uid)
			_dirty = true
			continue
		var lot := _lots[uid] as Dictionary
		if float(lot.gone) != float(gone[uid]):
			lot.gone = float(gone[uid])
			lot.still = false
		if bool(lot.still):
			continue
		lot.age = float(lot.age) + dt
		lot.still = float(lot.age) > maxf(DOWN_S + 0.8, float(lot.cool_s))
		_dirty = true
	if _dirty:
		_draw_all()


func _draw_all() -> void:
	_dirty = false
	visible = not _lots.is_empty()
	if not visible:
		if multimesh != null:
			multimesh.visible_instance_count = 0
		return
	if multimesh == null:
		_make()
	var n := 0
	var box := AABB()
	for uid: int in _lots:
		var lot := _lots[uid] as Dictionary
		var age := float(lot.age)
		var cold := 0.0 if float(lot.cool_s) <= 0.0 else pow(clampf(1.0 - age / float(lot.cool_s), 0.0, 1.0), 1.6)
		for q: Dictionary in lot.pieces:
			if n >= PIECES:
				break
			var u := clampf((age - float(q.late)) / DOWN_S, 0.0, 1.0)
			if u <= 0.0:
				continue
			var at := (q.at as Vector3) + Vector3(0.0, float(q.from) * (1.0 - u * u) - SINK_M * float(lot.gone), 0.0)
			var b := (q.basis as Basis).scaled(Vector3.ONE * smoothstep(0.0, 0.35, u))
			multimesh.set_instance_transform(n, Transform3D(b, at - global_position))
			multimesh.set_instance_color(n, q.tint)
			multimesh.set_instance_custom_data(n, Color(lerpf(float(q.cools), float(q.glow), cold) if float(q.glow) > 0.0 else 0.0, float(q.wet), 0.0, 0.0))
			box = AABB(at - global_position, Vector3.ZERO) if n == 0 else box.expand(at - global_position)
			n += 1
	multimesh.visible_instance_count = n
	custom_aabb = box.grow(1.0)


func _make() -> void:
	if _made == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
varying flat vec2 own;
varying flat vec3 tint;
void vertex() { own = INSTANCE_CUSTOM.xy; tint = COLOR.rgb; }
void fragment() {
	ALBEDO = tint * (1.0 - 0.35 * own.y);
	ROUGHNESS = mix(0.95, 0.12, own.y);
	SPECULAR = mix(0.3, 0.6, own.y);
	EMISSION = tint * own.x;
}"""
		_made = ShaderMaterial.new()
		_made.shader = sh
	var body := CylinderMesh.new()
	body.top_radius = 0.4
	body.bottom_radius = 0.5
	body.height = 1.0
	body.radial_segments = 6
	body.rings = 0
	body.material = _made
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = body
	mm.instance_count = PIECES
	mm.visible_instance_count = 0
	multimesh = mm
