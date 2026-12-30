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
var lean := 0.38                 # a locked fight: how far from the hero to the foe the lens is centred
var yaw_rate := 3.0              # rad/s at most while locked
var cut := 0.0
var _own := 0.0                  # how far the view is his own (own_view): nothing stands between him and what he looks at then

## Bodies on this render layer (the hero's rig, the foes' meshes) are lit by two small lights that go with the view:
## a cold one behind the fight for the rim, a faint warm one from the lens. The room itself stays dark.
const BODY_LAYER := 1 << 12
const HERO_LAYER := 1 << 13        # the hero alone: his own light from the lens, so dark clothes still read

var rooms: Array[AABB] = []      # world boxes of the rooms; empty: nothing beyond is dimmed

## Whole things that can stand in the way (a board, a pillar): owner -> [{box: AABB (world), host: Node3D or null (what
## moves or hangs on it), gone: 0..1}]. One that comes between the lens and him, or fills the lens beside it, goes whole.
var blocks := {}
const BLOCKS := 8                # so many at once (interior_cut.gdshader)
const BLOCK_NEAR_M := 1.1        # nearer to the lens than this it fills the picture, on his line or not
const TUBE_M := 0.78             # as wide as the shader's tube from the lens to him
const BLOCK_HOLD_M := 0.3        # what has begun to go stays gone until it is this much further out of the way: at the very
                                 # limit it wavered with every breath of the lens, and stood there half dissolved
static var planted_no_hold := false      # tests only
const BLOCK_SHORT_M := 0.35      # what begins this near to him, or behind him, is what he works at: it stays

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _rim: OmniLight3D
var _fill: OmniLight3D
var _key: OmniLight3D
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
	_near = _body_light(host, "InteriorOwnView", Color(1.0, 0.74, 0.50), 0.0, OWN_VIEW_REACH_M)
	_near.light_cull_mask = 0xFFFFF
	_near.omni_attenuation = 1.0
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


## His own view, pushed there by a wall at his back, often faces another wall a metre off in a room with no torch:
## a black frame. Eyes that close to stone make it out, so a small light rides the lens while the view is his own.
const OWN_VIEW_REACH_M := 4.0
const OWN_VIEW_ENERGY := 0.7         # from 0.9 m behind his eye: a wall 0.8 m ahead reads as lit stone, a pillar a hand off is not burned white
var _near: OmniLight3D


func own_view(lens: Vector3, amount: float) -> void:
	_own = amount
	if _near == null or not is_instance_valid(_near):
		return
	_near.visible = amount > 0.01
	if _near.visible:
		_near.global_position = lens
		_near.light_energy = OWN_VIEW_ENERGY * amount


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


const FAR_M := 9.0               # a big foe that is awake to him is kept beside him, not behind him, from this far
const GROUP_M := 4.8             # foes this near the hero are part of the picture


## How much bigger than a man a foe is, for the lens: 0 (a man, or less) to 1 (a head taller, or as broad as a bear).
static func bigness(row: Dictionary) -> float:
	return clampf(maxf((float(row.get("height", 1.7)) - 1.95) / 0.25, (float(row.get("radius", 0.35)) - 0.5) / 0.4), 0.0, 1.0)


## The nearest foe within arm's length before him, from him, flat; ZERO: none.
static func foe_before(hero: Vector3, rows: Array, face_yaw: float) -> Vector3:
	var r := foe_row_before(hero, rows, face_yaw)
	if r.is_empty():
		return Vector3.ZERO
	var p: Vector3 = r.get("feet", r.get("point", hero))
	return Vector3(p.x - hero.x, 0.0, p.z - hero.z)


## His row ({} = nobody). A big one strikes from further off, and is before him from further off.
static func foe_row_before(hero: Vector3, rows: Array, face_yaw: float) -> Dictionary:
	var best := {}
	var near := INF
	for r: Dictionary in rows:
		if not bool(r.get("valid", true)):
			continue
		var p: Vector3 = r.get("feet", r.get("point", hero))
		var to := Vector3(p.x - hero.x, 0.0, p.z - hero.z)
		# (one that is at him with a whole hall between them stood hidden behind his head as well)
		var reach := FAR_M if bigness(r) >= 0.35 and bool(r.get("aggro", false)) else 2.4 + clampf(float(r.get("radius", 0.35)) - 0.35, 0.0, 1.5) + bigness(r) * 0.8
		if to.length() > reach or to.length() <= 0.2 or absf(p.y - hero.y) > 2.0:
			continue
		if absf(angle_difference(face_yaw, atan2(to.x, to.z))) < 0.7 and to.length() < near:
			best = r
			near = to.length()
	return best


## Where the lens centres for the foes about the hero (lock-on candidate rows) and how far back it stands. The foe he
## is locked on counts double. {shift: Vector3 (from the hero), back: metres}
func frame_group(hero: Vector3, rows: Array, locked_id: String, face_yaw := INF) -> Dictionary:
	var facing := foe_before(hero, rows, face_yaw) if is_finite(face_yaw) else Vector3.ZERO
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
func follow(hero_feet: Vector3, on: bool, dt: float, look_yaw: float = 0.0, foe: Vector3 = Vector3.INF) -> void:
	for n: Node3D in [_rim, _fill, _key, _under]:
		if is_instance_valid(n):
			n.visible = on
	if on and is_instance_valid(_rim):
		var away := Vector3(-sin(look_yaw), 0.0, -cos(look_yaw))
		_rim.global_position = hero_feet + away * 3.6 + Vector3(0.0, 3.4, 0.0)
		_fill.global_position = hero_feet - away * 4.0 + Vector3(0.0, 4.0, 0.0)
		_key.global_position = _fill.global_position
	var want := 1.0 if on and _own <= 0.0 else 0.0     # (cut, the wall before his eyes let him see into the next hall)
	cut = move_toward(cut, want, RATE * dt) if dt > 0.0 else want
	for m: ShaderMaterial in [_mat, _glow]:
		if m != null:
			m.set_shader_parameter(&"cut", cut)
			m.set_shader_parameter(&"hero", hero_feet)
			m.set_shader_parameter(&"foe", foe if foe.is_finite() else hero_feet + Vector3(0.0, 1.0, 0.0))
	var cam := _rim.get_viewport().get_camera_3d() if is_instance_valid(_rim) and _rim.is_inside_tree() else null
	near_things(cam.global_position if cam != null else Vector3.INF, hero_feet, on and _own <= 0.0 and cam != null, dt)


## Which of `blocks` are in the way of a lens at `lens`, and how far each is gone by now (dt <= 0: at once).
func near_things(lens: Vector3, feet: Vector3, on: bool, dt: float) -> void:
	var lo := PackedVector4Array()
	var hi := PackedVector4Array()
	var grazed: Array[AABB] = []
	for list: Array in blocks.values():
		for b: Dictionary in list:
			var was := float(b.gone)
			var held := was > 0.0 and not planted_no_hold
			var want := 1.0 if on and (in_the_way(b.box, lens, feet, held) or before_foe(b.box, lens, big_foe, big_foe_tall, held) or big_foe.is_finite() and over_him(b.box, lens, feet, held)) else 0.0
			if want == 0.0 and was == 0.0:
				if on and (b.box as AABB).grow(TUBE_M).intersects_segment(lens, feet + Vector3(0.0, 1.0, 0.0)) != null:
					grazed.append(b.box)
				continue
			var now := move_toward(was, want, RATE * dt) if dt > 0.0 else want
			b.gone = now
			if now != was and is_instance_valid(b.host):
				for g: Node in (b.host as Node).find_children("*", "GeometryInstance3D", true, false):
					(g as GeometryInstance3D).transparency = now
			if now > 0.0 and lo.size() < BLOCKS:
				var box: AABB = b.box
				lo.append(Vector4(box.position.x, box.position.y, box.position.z, now))
				hi.append(Vector4(box.end.x, box.end.y, box.end.z, 0.0))
	for box: AABB in grazed:
		if lo.size() < BLOCKS:
			lo.append(Vector4(box.position.x, box.position.y, box.position.z, 0.0))
			hi.append(Vector4(box.end.x, box.end.y, box.end.z, 0.0))
	var n := lo.size()
	if n == 0 and _blocks_on == 0:
		return
	_blocks_on = n
	lo.resize(BLOCKS)
	hi.resize(BLOCKS)
	for m: ShaderMaterial in [_mat, _glow]:
		if m != null:
			m.set_shader_parameter(&"blocks", n)
			m.set_shader_parameter(&"block_lo", lo)
			m.set_shader_parameter(&"block_hi", hi)


var _blocks_on := 0
var big_foe := Vector3.INF       # the feet of the big foe he is locked on (PlayerController): what hides that one goes as well
var big_foe_tall := 0.0


## Does `box` hide the big foe at `foe` from the lens: crest, breast or a shoulder behind it?
static func before_foe(box: AABB, lens: Vector3, foe: Vector3, tall: float, held := false) -> bool:
	if not foe.is_finite() or tall <= 0.0:
		return false
	var b := box.grow(BLOCK_HOLD_M * 0.5) if held else box
	var side := (foe - lens).cross(Vector3.UP).normalized() * tall * 0.2
	var n := 0
	for p: Vector3 in [foe + Vector3(0.0, tall * 0.95, 0.0), foe + side + Vector3(0.0, tall * 0.75, 0.0), foe - side + Vector3(0.0, tall * 0.75, 0.0), foe + Vector3(0.0, tall * 0.55, 0.0)]:
		n += int(b.intersects_segment(lens, p) != null)
	return n > 0


## ... or the hero before it, though the thing stands close by him or over his head (in_the_way leaves such to him: he may be at work on it).
static func over_him(box: AABB, lens: Vector3, feet: Vector3, held := false) -> bool:
	var b := box.grow(BLOCK_HOLD_M * 0.5) if held else box
	for up: float in [1.35, 1.0, 0.85]:
		if b.intersects_segment(lens, feet + Vector3(0.0, up, 0.0)) != null:
			return true
	return false


static func in_the_way(box: AABB, lens: Vector3, feet: Vector3, held := false) -> bool:
	var more := BLOCK_HOLD_M if held else 0.0
	var chest := feet + Vector3(0.0, 1.0, 0.0)
	var d := chest - lens
	var far := d.length()
	if far < 0.7 or box.get_center().distance_squared_to(chest) > 49.0:
		return false
	d /= far
	var near := lens.clamp(box.position, box.end)
	var from_him := chest.clamp(box.position, box.end)
	if (from_him - lens).dot(d) > far - BLOCK_SHORT_M + more * 0.5 and (box.get_center() - lens).dot(d) > far - BLOCK_SHORT_M + more * 0.5:
		return false
	if near.distance_to(lens) < BLOCK_NEAR_M + more and (box.get_center() - lens).dot(d) > 0.0:
		return true
	var side := d.cross(Vector3.UP).normalized() * 0.5
	for p: Vector3 in [chest, chest + Vector3(0.0, 0.55, 0.0), chest - Vector3(0.0, 0.5, 0.0), chest + side, chest - side]:
		if box.grow(more * 0.5).intersects_segment(lens, p - d * BLOCK_SHORT_M) != null:
			return true
	return false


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
