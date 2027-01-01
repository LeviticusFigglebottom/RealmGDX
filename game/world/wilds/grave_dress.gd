class_name GraveDress
extends MultiMeshInstance3D
## The grave of a dead man who walks (WildArts `grave`): the earth thrown up from below round a man's length of dark ground, the lid broken in
## two and lying where it was pushed, the stone at its head leaning. By night it is empty, by day he lies in it. One draw call; all of it is
## low enough to step over, so it has no body of its own. The same at every visit.

const CLODS := 230
const HALF := Vector2(0.62, 1.22)      # of the dark ground he lies on, m

const LOOK_REL := "structures/wild_dress.json"      # the theme's colours


static func _tints(what: String) -> Array:
	var v: Variant = (ThemeData.table(LOOK_REL).get("grave", {}) as Dictionary).get(what, [])
	return (v if v is Array else [v]).map(func(h: Variant) -> Color: return Color(String(h)))


static func make(world: Object, at: Vector3, yaw: float, p_seed: int) -> GraveDress:
	var g := GraveDress.new()
	g.name = "Grave"
	g.top_level = true
	g.position = at
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.97
	box.material = m
	var laid := lay_out(world, at, yaw, p_seed)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = laid.size()
	for i in laid.size():
		mm.set_instance_transform(i, laid[i][0] as Transform3D)
		mm.set_instance_color(i, laid[i][1] as Color)
	g.multimesh = mm
	g.custom_aabb = AABB(Vector3(-3.0, -1.5, -3.0), Vector3(6.0, 3.5, 6.0))
	g.visibility_range_end = WildBestiary.DRAW_M
	g._cols = columns(at, yaw)
	g._carpet = func() -> Variant: return world.get(&"ground_carpet") if is_instance_valid(world) else null
	var black := MeshInstance3D.new()
	black.mesh = soot(world, at, yaw)
	black.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	black.visibility_range_end = WildBestiary.DRAW_M
	g.add_child(black)
	return g


## Every piece as [Transform3D from the middle, Color]: from the seed and the ground alone.
static func lay_out(world: Object, at: Vector3, yaw: float, p_seed: int) -> Array:
	var out: Array = []
	var cur := RealmRng.Cursor.new(p_seed, 0x67726176, RealmRng.STREAM_MON_SPAWN, 9200)
	var earth := _tints("earth")
	var turned := Basis(Vector3.UP, yaw + PI)      # on his back his head is behind him: there stands the stone, and he climbs out at his feet
	var ground := func(q: Vector3) -> Vector3:
		var p := turned * q
		return Vector3(p.x, float(world.call(&"ground_y_at", at.x + p.x, at.z + p.z)) - at.y, p.z)
	for i in 60:                               # the bottom: dark, damp, close
		var q := Vector3(cur.next_range(-1.0, 1.0) * HALF.x, 0.0, cur.next_range(-1.0, 1.0) * HALF.y)
		var s := cur.next_range(0.2, 0.36)
		out.append([Transform3D(turned * Basis(Vector3.UP, cur.next_range(-0.5, 0.5)) * Basis.from_scale(Vector3(s, 0.03, s * 1.2)), (ground.call(q) as Vector3) + Vector3(0.0, 0.004 + 0.0002 * i, 0.0)), (earth[2] as Color).darkened(cur.next_range(0.25, 0.5))])
	for i in CLODS:                            # the bank: steep to the inside, thrown out thin to the other
		var a := cur.next_range(0.0, TAU)
		var f := cur.next_f01()
		var out_k := 1.02 + 0.75 * f * f
		var low := 0.45 if sin(a) < -0.86 else 1.0       # where he climbs out it is trodden down
		var h := 0.27 * low * (1.0 - smoothstep(1.0, 1.75, out_k)) * cur.next_f01()
		var s := cur.next_range(0.07, 0.2) * lerpf(1.0, 0.6, f)
		var q := Vector3(cos(a) * HALF.x, 0.0, sin(a) * HALF.y) * out_k
		var b := Basis.from_euler(Vector3(cur.next_range(-0.6, 0.6), cur.next_range(0.0, TAU), cur.next_range(-0.6, 0.6)))
		out.append([Transform3D(b * Basis.from_scale(Vector3(s * 1.3, s * 0.8, s)), (ground.call(q) as Vector3) + Vector3(0.0, h + s * 0.1, 0.0)), (earth[i % earth.size()] as Color).darkened(cur.next_range(0.0, 0.25))])
	_stood_off(out, turned, ground, cur)
	# the lid, split across: one half slid off the bank, one flat in the grass
	_slab(out, turned, ground.call(Vector3(1.12, 0.0, 0.5)) as Vector3 + Vector3(0.0, 0.2, 0.0), Vector3(0.06, 0.25, -0.42), Vector3(0.74, 0.09, 1.0), cur)
	_slab(out, turned, ground.call(Vector3(1.55, 0.0, -0.75)) as Vector3 + Vector3(0.0, 0.05, 0.0), Vector3(0.03, -0.5, -0.05), Vector3(0.74, 0.09, 0.92), cur)
	# the stone at its head, leaning
	_slab(out, turned, ground.call(Vector3(-0.08, 0.0, HALF.y + 0.42)) as Vector3 + Vector3(0.0, 0.34, 0.0), Vector3(-1.3, 0.0, 0.16), Vector3(0.5, 0.11, 0.9), cur)
	return out


## Where fire was held against him: [the middle, metres from it to where the meadow is green again].
const SINGED := [[Vector3(0.45, 0.0, -2.2), 1.35], [Vector3(-1.9, 0.0, -1.2), 1.15], [Vector3(-1.75, 0.0, 1.0), 1.0]]

## How far out of the burnt ground a point of the country lies: 0 a middle, 1 the edge, ragged. INF: nothing burnt there.
static func singed_at(at: Vector3, yaw: float, x: float, z: float) -> float:
	var best := INF
	for s: Array in SINGED:
		var mid := at + Basis(Vector3.UP, yaw + PI) * (s[0] as Vector3)
		var q := Vector2(x - mid.x, z - mid.z)
		var a := q.angle()
		best = minf(best, q.length() / (float(s[1]) * (1.0 + 0.13 * sin(a * 3.0 + mid.x) + 0.08 * sin(a * 7.0 + mid.z))))
	return best if best <= 1.0 else INF


## The columns of the carpet's plants in it (GroundCarpet.singe).
static func columns(at: Vector3, yaw: float) -> Dictionary:
	var out := {}
	for cx in range(floori((at.x - 4.0) * 4.0), ceili((at.x + 4.0) * 4.0)):
		for cz in range(floori((at.z - 4.0) * 4.0), ceili((at.z + 4.0) * 4.0)):
			var d := singed_at(at, yaw, (cx + 0.5) * 0.25, (cz + 0.5) * 0.25)
			if d <= 1.0:
				out[Vector2i(cx, cz)] = d
	return out


## The soot on the turf itself: a skin upon the ground, black in the middle and gone at the edge.
static func soot(world: Object, at: Vector3, yaw: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	const CELL_M := 0.2
	var black := _tints("soot")[0] as Color
	for iz in N + 1:
		for ix in N + 1:
			var x := at.x + (ix - N * 0.5) * CELL_M
			var z := at.z + (iz - N * 0.5) * CELL_M
			var d := singed_at(at, yaw, x, z)
			var mottled := 0.8 + 0.2 * sin(x * 9.1 + sin(z * 6.3) * 2.0)
			st.set_color(Color(black, 0.93 * (1.0 - smoothstep(0.35, 1.0, d)) * mottled if d <= 1.0 else 0.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x - at.x, float(world.call(&"ground_y_at", x, z)) - at.y + 0.015, z - at.z))
	for iz in N:
		for ix in N:
			var i := iz * (N + 1) + ix
			for k: int in [i, i + 1, i + N + 1, i + 1, i + N + 2, i + N + 1]:
				st.add_index(k)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	st.set_material(m)
	return st.commit()


var _cols := {}
var _carpet: Callable                     # () -> the ground's plants, or null

func _enter_tree() -> void:
	_singe(true)


func _exit_tree() -> void:
	_singe(false)


func _singe(on: bool) -> void:
	var c: Variant = _carpet.call() if _carpet.is_valid() else null
	if c is GroundCarpet and is_instance_valid(c):
		(c as GroundCarpet).singe(_cols, on)
	elif not _cols.is_empty():
		for k: Vector2i in _cols:            # (no plants yet: they come up so)
			if on:
				GroundCarpet.singed[k] = _cols[k]
			else:
				GroundCarpet.singed.erase(k)


## What the living have left there, besides the burnt grass: the torches they stood behind, burnt out, some yet upright in the ground.
static func _stood_off(out: Array, turned: Basis, ground: Callable, cur: RealmRng.Cursor) -> void:
	var wood := _tints("wood")[0] as Color
	var burnt := _tints("burnt")
	for t: Array in [[Vector3(0.75, 0.0, -2.5), Vector3(0.24, 0.0, -0.12), true], [Vector3(0.1, 0.0, -2.62), Vector3(-0.1, 0.0, 0.3), true], [Vector3(-1.95, 0.0, -1.35), Vector3(0.12, 0.0, 0.34), true], [Vector3(-1.7, 0.0, 1.0), Vector3(1.53, 0.5, 0.0), false]]:
		var foot: Vector3 = ground.call(t[0])
		var b := turned * Basis.from_euler(t[1] as Vector3)
		var long := cur.next_range(0.42, 0.52)
		if not bool(t[2]):
			foot.y += 0.05                      # one lies where it was dropped
		for part: Array in [[0.5, Vector3(0.045, long, 0.045), wood], [1.02, Vector3(0.085, 0.2, 0.085), burnt[0]], [1.17, Vector3(0.05, 0.08, 0.05), burnt[1]], [0.84, Vector3(0.07, 0.05, 0.07), _tints("cord")[0]]]:
			var size: Vector3 = part[1]
			out.append([Transform3D(b * Basis.from_scale(size), foot + b * Vector3(0.0, long * float(part[0]) - 0.05, 0.0)), (part[2] as Color).darkened(cur.next_range(0.0, 0.12))])


## One slab of worn stone: courses a hand wide, each a little off its neighbour, so that its edge is broken.
static func _slab(out: Array, turned: Basis, at: Vector3, lean: Vector3, size: Vector3, cur: RealmRng.Cursor) -> void:
	var b := turned * Basis.from_euler(lean)
	var stone := _tints("stone")
	var nx := maxi(3, roundi(size.x / 0.13))
	var nz := maxi(3, roundi(size.z / 0.13))
	for x in nx:
		for z in nz:
			var rim := x == 0 or z == 0 or x == nx - 1 or z == nz - 1
			if rim and cur.next_f01() < 0.22:
				continue                       # chipped
			var c := Vector3((x + 0.5) / nx - 0.5, 0.0, (z + 0.5) / nz - 0.5) * size
			var s := Vector3(size.x / nx, size.y * cur.next_range(0.86, 1.04), size.z / nz) * 1.01
			out.append([Transform3D(b * Basis.from_scale(s), at + b * c), (stone[(x * 3 + z) % stone.size()] as Color).darkened(cur.next_range(0.0, 0.16))])
