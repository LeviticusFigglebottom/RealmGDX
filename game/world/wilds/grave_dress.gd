class_name GraveDress
extends MultiMeshInstance3D
## The grave of a dead man who walks (WildArts `grave`): the earth thrown up from below round a man's length of dark ground, the lid broken in
## two and lying where it was pushed, the stone at its head leaning. By night it is empty, by day he lies in it. One draw call; all of it is
## low enough to step over, so it has no body of its own. The same at every visit.

const CLODS := 230
const HALF := Vector2(0.62, 1.22)      # of the dark ground he lies on, m

const EARTH := [Color("#5b4632"), Color("#6b5239"), Color("#4a3a2b"), Color("#7a6146"), Color("#58503f")]
const BURNT := [Color("#17130f"), Color("#211a14"), Color("#2b241c")]
const WOOD := Color("#5c4730")
const STONE := [Color("#a59f90"), Color("#97917f"), Color("#b1ab9b")]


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
	return g


## Every piece as [Transform3D from the middle, Color]: from the seed and the ground alone.
static func lay_out(world: Object, at: Vector3, yaw: float, p_seed: int) -> Array:
	var out: Array = []
	var cur := RealmRng.Cursor.new(p_seed, 0x67726176, RealmRng.STREAM_MON_SPAWN, 9200)
	var turned := Basis(Vector3.UP, yaw + PI)      # on his back his head is behind him: there stands the stone, and he climbs out at his feet
	var ground := func(q: Vector3) -> Vector3:
		var p := turned * q
		return Vector3(p.x, float(world.call(&"ground_y_at", at.x + p.x, at.z + p.z)) - at.y, p.z)
	for i in 60:                               # the bottom: dark, damp, close
		var q := Vector3(cur.next_range(-1.0, 1.0) * HALF.x, 0.0, cur.next_range(-1.0, 1.0) * HALF.y)
		var s := cur.next_range(0.2, 0.36)
		out.append([Transform3D(turned * Basis(Vector3.UP, cur.next_range(-0.5, 0.5)) * Basis.from_scale(Vector3(s, 0.03, s * 1.2)), (ground.call(q) as Vector3) + Vector3(0.0, 0.004 + 0.0002 * i, 0.0)), (EARTH[2] as Color).darkened(cur.next_range(0.25, 0.5))])
	for i in CLODS:                            # the bank: steep to the inside, thrown out thin to the other
		var a := cur.next_range(0.0, TAU)
		var f := cur.next_f01()
		var out_k := 1.02 + 0.75 * f * f
		var low := 0.45 if sin(a) < -0.86 else 1.0       # where he climbs out it is trodden down
		var h := 0.27 * low * (1.0 - smoothstep(1.0, 1.75, out_k)) * cur.next_f01()
		var s := cur.next_range(0.07, 0.2) * lerpf(1.0, 0.6, f)
		var q := Vector3(cos(a) * HALF.x, 0.0, sin(a) * HALF.y) * out_k
		var b := Basis.from_euler(Vector3(cur.next_range(-0.6, 0.6), cur.next_range(0.0, TAU), cur.next_range(-0.6, 0.6)))
		out.append([Transform3D(b * Basis.from_scale(Vector3(s * 1.3, s * 0.8, s)), (ground.call(q) as Vector3) + Vector3(0.0, h + s * 0.1, 0.0)), (EARTH[i % EARTH.size()] as Color).darkened(cur.next_range(0.0, 0.25))])
	_stood_off(out, turned, ground, cur)
	# the lid, split across: one half slid off the bank, one flat in the grass
	_slab(out, turned, ground.call(Vector3(1.12, 0.0, 0.5)) as Vector3 + Vector3(0.0, 0.2, 0.0), Vector3(0.06, 0.25, -0.42), Vector3(0.74, 0.09, 1.0), cur)
	_slab(out, turned, ground.call(Vector3(1.55, 0.0, -0.75)) as Vector3 + Vector3(0.0, 0.05, 0.0), Vector3(0.03, -0.5, -0.05), Vector3(0.74, 0.09, 0.92), cur)
	# the stone at its head, leaning
	_slab(out, turned, ground.call(Vector3(-0.08, 0.0, HALF.y + 0.42)) as Vector3 + Vector3(0.0, 0.34, 0.0), Vector3(-1.3, 0.0, 0.16), Vector3(0.5, 0.11, 0.9), cur)
	return out


## What the living have left there: grass burnt black where fire was held against him, and the torches they stood behind, burnt out, some
## yet upright in the ground.
static func _stood_off(out: Array, turned: Basis, ground: Callable, cur: RealmRng.Cursor) -> void:
	for spot: Vector3 in [Vector3(0.5, 0.0, -2.35), Vector3(-1.75, 0.0, -1.2), Vector3(-1.6, 0.0, 1.05)]:
		var wide := cur.next_range(0.42, 0.6)
		for i in 34:
			var a := cur.next_range(0.0, TAU)
			var k := sqrt(cur.next_f01())
			var s := cur.next_range(0.12, 0.24) * lerpf(1.0, 0.55, k)
			var q := spot + Vector3(cos(a), 0.0, sin(a) * 0.8) * k * wide
			out.append([Transform3D(turned * Basis(Vector3.UP, cur.next_range(0.0, TAU)) * Basis.from_scale(Vector3(s, 0.018, s)), (ground.call(q) as Vector3) + Vector3(0.0, 0.008 + 0.0003 * i, 0.0)), (BURNT[i % BURNT.size()] as Color).darkened(cur.next_range(0.0, 0.3))])
		for i in 9:                            # the ends of the grass round it, singed
			var a := cur.next_range(0.0, TAU)
			var q := spot + Vector3(cos(a), 0.0, sin(a) * 0.8) * wide * cur.next_range(0.95, 1.2)
			out.append([Transform3D(Basis.from_euler(Vector3(cur.next_range(-0.4, 0.4), a, cur.next_range(-0.4, 0.4))) * Basis.from_scale(Vector3(0.02, cur.next_range(0.06, 0.14), 0.02)), (ground.call(q) as Vector3) + Vector3(0.0, 0.05, 0.0)), Color("#3b2f22")])
	for t: Array in [[Vector3(0.75, 0.0, -2.5), Vector3(0.24, 0.0, -0.12), true], [Vector3(0.1, 0.0, -2.62), Vector3(-0.1, 0.0, 0.3), true], [Vector3(-1.95, 0.0, -1.35), Vector3(0.12, 0.0, 0.34), true], [Vector3(-1.7, 0.0, 1.0), Vector3(1.53, 0.5, 0.0), false]]:
		var foot: Vector3 = ground.call(t[0])
		var b := turned * Basis.from_euler(t[1] as Vector3)
		var long := cur.next_range(0.42, 0.52)
		if not bool(t[2]):
			foot.y += 0.05                      # one lies where it was dropped
		for part: Array in [[0.5, Vector3(0.045, long, 0.045), WOOD], [1.02, Vector3(0.085, 0.2, 0.085), BURNT[0]], [1.17, Vector3(0.05, 0.08, 0.05), BURNT[1]], [0.84, Vector3(0.07, 0.05, 0.07), Color("#6d5a3c")]]:
			var size: Vector3 = part[1]
			out.append([Transform3D(b * Basis.from_scale(size), foot + b * Vector3(0.0, long * float(part[0]) - 0.05, 0.0)), (part[2] as Color).darkened(cur.next_range(0.0, 0.12))])


## One slab of worn stone: courses a hand wide, each a little off its neighbour, so that its edge is broken.
static func _slab(out: Array, turned: Basis, at: Vector3, lean: Vector3, size: Vector3, cur: RealmRng.Cursor) -> void:
	var b := turned * Basis.from_euler(lean)
	var nx := maxi(3, roundi(size.x / 0.13))
	var nz := maxi(3, roundi(size.z / 0.13))
	for x in nx:
		for z in nz:
			var rim := x == 0 or z == 0 or x == nx - 1 or z == nz - 1
			if rim and cur.next_f01() < 0.22:
				continue                       # chipped
			var c := Vector3((x + 0.5) / nx - 0.5, 0.0, (z + 0.5) / nz - 0.5) * size
			var s := Vector3(size.x / nx, size.y * cur.next_range(0.86, 1.04), size.z / nz) * 1.01
			out.append([Transform3D(b * Basis.from_scale(s), at + b * c), (STONE[(x * 3 + z) % STONE.size()] as Color).darkened(cur.next_range(0.0, 0.16))])
