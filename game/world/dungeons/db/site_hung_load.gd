class_name SiteHungLoad
extends Node3D
## A bale of stones hung over a place where foes walk (a hand-laid place's mission.posts.loads): its rope runs along the roof
## to where he can let it go. It falls once, on whoever is under it when it lands (SitePostsLive judges that), rolls and lies
## where it comes to rest. Nobody learns who let it go.
##   {id, level, room, at: [x, z] the rope's end, by: the room he stands in, over: [x, z], hang: voxels over the floor, roof: voxels over the floor,
##    r_m, share, roll: [[x, y, z], ...] where it goes after the floor (the level's own voxels), words: {far, under, hit, miss, done}}

const S := 0.0625
const R := 9.0                         # voxels from its middle to its skin
const G := 9.8

var row: Dictionary = {}
var _stone: Node3D
var _ropes: Array[Node3D] = []
var _body: CollisionShape3D
var _way: Array[Vector3] = []          # world: hanging, on the floor, then along `roll`
var _t := -1.0


## Seconds from the rope let go to the stone on the floor.
static func fall_s(p: Dictionary) -> float:
	return sqrt(2.0 * maxf(0.0, float(p.hang) - R) * S / G)


static func make(p: Dictionary, to_world: Callable, floor_y: int, rope_y: int, pal: VoxelPalette, view: Variant, down: bool) -> SiteHungLoad:
	var n := SiteHungLoad.new()
	n.row = p
	var ov: Array = p.over
	var over := func(y: float) -> Vector3: return to_world.call(Vector3(float(ov[0]), floor_y + y, float(ov[1]))) as Vector3
	n._way.append(over.call(float(p.hang)))
	n._way.append(over.call(R))
	for q: Array in p.get("roll", []):
		n._way.append(to_world.call(Vector3(float(q[0]), float(q[1]), float(q[2]))) as Vector3)
	n.ready.connect(n._build.bind(over.call(float(p.roof)), to_world.call(Vector3(float((p.at as Array)[0]), floor_y + float(p.roof), float((p.at as Array)[1]))),
		to_world.call(Vector3(float((p.at as Array)[0]), rope_y + 14.0, float((p.at as Array)[1]))), pal, view, down), CONNECT_ONE_SHOT)
	return n


func _build(up: Vector3, along: Vector3, end: Vector3, pal: VoxelPalette, view: Variant, down: bool) -> void:
	_stone = Node3D.new()
	add_child(_stone)
	var mesh := SitePuzzleShapes._cut("bale", pal) as ArrayMesh
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		ValleySiteDungeons._dress_mesh(mi, view)
		_stone.add_child(mi)
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	_body = CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = R * S
	_body.shape = sp
	_body.disabled = not down
	b.add_child(_body)
	_stone.add_child(b)
	_stone.global_position = _way[-1 if down else 0]
	if not down:
		_ropes.append(_rope(_way[0] + Vector3(0, R * S, 0), up))
		_ropes.append(_rope(up, along))
	_rope(along, end)                                    # what is tied off by him stays


func _rope(a: Vector3, b: Vector3) -> Node3D:
	var m := BoxMesh.new()
	m.size = Vector3(1.6 * S, 1.6 * S, a.distance_to(b))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.33, 0.21)      # theme-lint: ok (rope and wood of the load)
	mat.roughness = 1.0
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)
	mi.look_at_from_position(a.lerp(b, 0.5), b, Vector3.RIGHT if absf((b - a).normalized().y) > 0.9 else Vector3.UP)
	return mi


func let_go() -> void:
	if _t < 0.0 and _stone != null:
		_t = 0.0
		for r: Node3D in _ropes:
			r.queue_free()
		_ropes.clear()


## Where its middle is `t` seconds after the rope was let go.
func at(t: float) -> Vector3:
	var f := fall_s(row)
	if t <= f:
		return _way[0] - Vector3(0, 0.5 * G * t * t, 0) if t < f else _way[1]
	var left := t - f
	for i in range(1, _way.size() - 1):
		var a := _way[i]
		var b := _way[i + 1]
		var drop := a.y - b.y
		var s := sqrt(2.0 * drop / G) if drop > 0.3 else a.distance_to(b) / 2.2
		if left < s:
			var k := left / s
			var p := a.lerp(b, k)
			if drop > 0.3:
				p.y = a.y - drop * k * k
			return p
		left -= s
	return _way[-1]


func _process(dt: float) -> void:
	if _t < 0.0:
		return
	var was := _stone.global_position
	_t += dt
	_stone.global_position = at(_t)
	var d := _stone.global_position - was
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() > 0.0001:
		_stone.global_rotate(Vector3.UP.cross(flat.normalized()), flat.length() / (R * S))
	if _t > fall_s(row) and _stone.global_position.is_equal_approx(_way[-1]):
		_t = -1.0
		_body.disabled = false
