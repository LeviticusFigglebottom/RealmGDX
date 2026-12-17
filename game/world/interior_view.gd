class_name InteriorView
extends RefCounted
## The third-person camera's way of looking into a built interior (P3 combat-feel round five; written for the
## Hollowbone Barrow, usable by any merged voxel interior whose material comes from here).
##
## A host that owns an interior makes one, draws the interior's mesh with `material()` / `glow_material()`, and sets
## PlayerController.interior to it while the hero is inside (null again when he leaves). The controller then keeps its
## usual third-person camera on this view's shorter boom and calls `follow` every frame; the materials drop the post or
## beam that stands between the lens and the fight. Where a narrow place leaves no room behind him the controller raises
## the lens, and only then are the near walls cut away. First person and aiming are as everywhere.
## One view per material: two third-person heroes in one interior would need a material each.

const SHADER := preload("res://world/interior_cut.gdshader")
const RATE := 8.0

var boom := 3.3                  # metres behind the hero (a scale-1.0 body)
var raised_boom := 5.6           # the last resort in a narrow passage: above him, looking down
var raised_pitch := -0.88        # radians
var side_angle := 0.85           # the raised view in a locked fight: radians off the hero-foe line
var lean := 0.38                 # a locked fight: how far from the hero to the foe the lens is centred
var yaw_rate := 3.0              # rad/s at most while locked
var cut := 0.0
var high := 0.0                  # 0 the usual view .. 1 raised: how much of the near walls is cut away

## Bodies on this render layer (the hero's rig, the foes' meshes) are lit by two small lights that go with the view:
## a cold one behind the fight for the rim, a faint warm one from the lens. The room itself stays dark.
const BODY_LAYER := 1 << 12
const HERO_LAYER := 1 << 13        # the hero alone: his own light from the lens, so dark clothes still read

var rooms: Array[AABB] = []      # world boxes of the rooms; empty: nothing beyond is dimmed

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _rim: OmniLight3D
var _fill: OmniLight3D
var _key: OmniLight3D
var _room := AABB()
var _under: MeshInstance3D


func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


func glow_material() -> ShaderMaterial:
	if _glow == null:
		_glow = ShaderMaterial.new()
		_glow.shader = SHADER
		_glow.set_shader_parameter(&"glow", 1.0)
	return _glow


## The view's lights, and the dark the room stands in (a black floor `floor_y` under it, so nothing shines through
## where walls are cut away). `host` owns them.
func furnish(host: Node3D, floor_y: float, centre: Vector3, half: float) -> void:
	_rim = _body_light(host, "InteriorRim", Color(0.66, 0.78, 1.0), 5.0, 9.0)
	_fill = _body_light(host, "InteriorFill", Color(1.0, 0.84, 0.68), 2.0, 12.0)
	_key = _body_light(host, "InteriorHeroKey", Color(1.0, 0.90, 0.78), 2.2, 12.0)
	_key.light_cull_mask = HERO_LAYER
	var pm := PlaneMesh.new()
	pm.size = Vector2(half, half) * 2.0
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, shadows_disabled;\nvoid fragment() { ALBEDO = vec3(0.0025, 0.003, 0.0045); }\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	pm.material = m
	_under = MeshInstance3D.new()
	_under.name = "InteriorDark"
	_under.mesh = pm
	_under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_under.visible = false
	host.add_child(_under)
	_under.position = Vector3(centre.x, floor_y, centre.z)


func _body_light(host: Node3D, n: String, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = n
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 0.8
	l.light_cull_mask = BODY_LAYER
	l.light_specular = 0.2
	l.shadow_enabled = false
	l.visible = false
	host.add_child(l)
	return l


## Puts everything drawn under the hero `n` on the lit bodies' layers (and takes it off again).
static func light_body(n: Node, on: bool) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		g.layers = (g.layers | BODY_LAYER | HERO_LAYER) if on else (g.layers & ~(BODY_LAYER | HERO_LAYER))
	for c in n.get_children(true):           # (a rig's merged skin is an internal child)
		light_body(c, on)


const GROUP_M := 4.8             # foes this near the hero are part of the picture


## Where the lens centres for the foes about the hero (lock-on candidate rows) and how far back it stands. The foe he
## is locked on counts double. {shift: Vector3 (from the hero), back: metres}
func frame_group(hero: Vector3, rows: Array, locked_id: String, face_yaw := INF) -> Dictionary:
	var facing := Vector3.ZERO               # the nearest foe within arm's length before him
	var sum := Vector3.ZERO
	var w := 0.0
	var far := 0.0
	for r: Dictionary in rows:
		if not bool(r.get("valid", true)):
			continue
		var p: Vector3 = r.get("feet", r.get("point", hero))
		var to := Vector3(p.x - hero.x, 0.0, p.z - hero.z)
		if to.length() > GROUP_M or absf(p.y - hero.y) > 2.0:
			continue
		if is_finite(face_yaw) and to.length() < 2.4 and absf(angle_difference(face_yaw, atan2(to.x, to.z))) < 0.7 \
				and (facing == Vector3.ZERO or to.length() < facing.length()):
			facing = to
		var k := 2.0 if String(r.get("id", "")) == locked_id else 1.0
		sum += to * k
		w += k
		far = maxf(far, to.length())
	if w <= 0.0:
		return {"shift": Vector3.ZERO, "back": 0.0}
	var out := {"shift": (sum / w * lean).limit_length(1.3), "back": clampf(far - 2.0, 0.0, 2.5) * 0.6}
	if facing.length() > 0.2:
		out["facing"] = facing
	return out


## `on`: the lens is in this view now. The walls fade out and in over about 0.2 s (dt <= 0: at once).
func follow(hero_feet: Vector3, on: bool, dt: float, look_yaw: float = 0.0, foe: Vector3 = Vector3.INF, raised := false) -> void:
	for n: Node3D in [_rim, _fill, _key, _under]:
		if is_instance_valid(n):
			n.visible = on
	if on and is_instance_valid(_rim):
		var away := Vector3(-sin(look_yaw), 0.0, -cos(look_yaw))
		_rim.global_position = hero_feet + away * 3.6 + Vector3(0.0, 3.4, 0.0)
		_fill.global_position = hero_feet - away * 4.0 + Vector3(0.0, 4.0, 0.0)
		_key.global_position = _fill.global_position
	_track_room(hero_feet, dt)
	var want := 1.0 if on else 0.0
	cut = move_toward(cut, want, RATE * dt) if dt > 0.0 else want
	var up := 1.0 if raised else 0.0
	high = move_toward(high, up, 4.0 * dt) if dt > 0.0 else up
	for m: ShaderMaterial in [_mat, _glow]:
		if m != null:
			m.set_shader_parameter(&"cut", cut)
			m.set_shader_parameter(&"high", high)
			if not rooms.is_empty():
				m.set_shader_parameter(&"room_lo", Vector2(_room.position.x, _room.position.z))
				m.set_shader_parameter(&"room_hi", Vector2(_room.end.x, _room.end.z))
			m.set_shader_parameter(&"hero", hero_feet)
			m.set_shader_parameter(&"foe", foe if foe.is_finite() else hero_feet + Vector3(0.0, 1.0, 0.0))


## True when the hero at `feet` stands in an open room (false in a passage or a burrow's mouth).
func in_room(feet: Vector3) -> bool:
	for r: AABB in rooms:
		if r.grow(0.1).has_point(feet + Vector3(0.0, 0.5, 0.0)):
			return true
	return false


## True when `p` stands in the open room the hero at `feet` is in (never in a passage, never in the next room).
func same_room(feet: Vector3, p: Vector3) -> bool:
	for r: AABB in rooms:
		if r.grow(0.1).has_point(feet + Vector3(0.0, 0.5, 0.0)):
			return r.grow(-0.15).has_point(p)
	return false


## The lit box glides from room to room as he walks; in a passage it is the passage about him and the rooms it joins
## stay half seen.
func _track_room(p: Vector3, dt: float) -> void:
	if rooms.is_empty():
		return
	var want := AABB(p - Vector3(3.5, 1.0, 3.5), Vector3(7.0, 4.0, 7.0))
	for r: AABB in rooms:
		if r.grow(0.1).has_point(p + Vector3(0.0, 0.5, 0.0)):
			want = r
			break
	var k := 1.0 - exp(-6.0 * dt) if dt > 0.0 and _room.size != Vector3.ZERO else 1.0
	_room = AABB(_room.position.lerp(want.position, k), _room.size.lerp(want.size, k))
