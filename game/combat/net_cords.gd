class_name NetCords
extends MultiMeshInstance3D
## A thrown net, cord by cord: a round net of diamond meshes with a leaded hem, posed knot by knot (one draw call).
##   fly(metres)     gathered in a bundle as it leaves the hand, open as a cast net is after OPEN_M: the leads fly out and lead
##   drape(h, r, t)  over a body `h` tall and `r` broad, its feet at the origin; `t` runs and it is tugged from inside
##   lie(seed)       spread on the ground as it fell
## In flight +Z is the way it goes (RangedArrowProjectile); draped and lying +Y is up.

const RINGS := 5
const SPOKES := 12
const NET_R := 1.2                    # laid out flat
const OPEN_M := 4.0
const SHUT_M := 0.5
const CORD := 0.014
const LEAD := 0.05
const CORD_COL := Color(0.50, 0.42, 0.29)
const LEAD_COL := Color(0.24, 0.25, 0.28)

var knots := PackedVector3Array()     # the middle, then ring by ring outward
static var _cords := PackedInt32Array()


static func _at(ring: int, spoke: int) -> int:
	return 0 if ring <= 0 else 1 + (ring - 1) * SPOKES + posmod(spoke, SPOKES)


## Which knots a cord ties: from the middle to the first ring, then each to the two beside it further out, then the hem.
static func cords() -> PackedInt32Array:
	if _cords.is_empty():
		var c := PackedInt32Array()
		for j in SPOKES:
			c.append_array([0, _at(1, j)])
			for k in range(1, RINGS):
				var side := -1 if k % 2 == 1 else 1       # every other ring stands half a mesh round
				c.append_array([_at(k, j), _at(k + 1, j), _at(k, j), _at(k + 1, j + side)])
			c.append_array([_at(RINGS, j), _at(RINGS, j + 1)])
		_cords = c
	return _cords


static func _round(ring: int, spoke: int) -> float:
	return (float(spoke) + (0.5 if ring % 2 == 0 else 0.0)) / SPOKES * TAU


func _init() -> void:
	name = "NetCords"
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	box.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = box
	var n := cords().size() / 2
	multimesh.instance_count = n + SPOKES
	for i in multimesh.instance_count:
		var shade := 0.88 + 0.12 * float((i * 7) % 5) / 4.0
		multimesh.set_instance_color(i, (CORD_COL if i < n else LEAD_COL) * Color(shade, shade, shade))
	fly(0.0)


static func openness(metres: float) -> float:
	return smoothstep(SHUT_M, OPEN_M, metres)


func fly(metres: float) -> void:
	var o := openness(metres)
	var p := PackedVector3Array([Vector3(0.0, 0.0, -0.24)])
	for k in range(1, RINGS + 1):
		var u := float(k) / RINGS
		for j in SPOKES:
			var a := _round(k, j) + metres * 0.9
			var r := lerpf(0.03 + 0.05 * u, NET_R * u * 0.95, o) * (1.0 + 0.06 * sin(a * 3.0 + metres * 2.0) * u)
			# gathered, the leads hang behind the fist's end of it; opening, they swing out and fly ahead of the middle
			p.append(Vector3(cos(a) * r, sin(a) * r, lerpf(-0.24 + 0.5 * u, -0.24 + 0.42 * u * u, o)))
	pose(p)


func drape(h: float, r: float, t: float) -> void:
	var top := maxf(r * 0.75, 0.12)
	var p := PackedVector3Array([Vector3(0.0, h + 0.05 + 0.02 * sin(t * 9.0), 0.0)])
	for k in range(1, RINGS + 1):
		var s := NET_R * float(k) / RINGS
		for j in SPOKES:
			var a := _round(k, j)
			var tug := 0.5 + 0.5 * sin(t * 8.0 + float(j) * 1.9 + float(k) * 0.7)       # an arm, a shoulder, pushing at it
			var out := top
			var y := h + 0.04
			if s <= top:
				out = s
			else:
				out = maxf(r, top) + 0.05 + 0.10 * tug * tug
				y = h - (s - top)
				if y < 0.03:
					out += 0.03 - y                  # what is over lies on the ground round him
					y = 0.03
			p.append(Vector3(cos(a) * out, y, sin(a) * out))
	pose(p)


func lie(seed_v: int) -> void:
	var p := PackedVector3Array([Vector3(0.0, 0.05, 0.0)])
	for k in range(1, RINGS + 1):
		for j in SPOKES:
			var a := _round(k, j)
			var fold := 0.80 + 0.17 * sin(a * 2.0 + float(seed_v % 97)) + 0.07 * sin(a * 5.0 + float(k) + float(seed_v % 31))
			p.append(Vector3(cos(a) * NET_R * fold * k / RINGS, 0.015 + 0.03 * absf(sin(a * 4.0 + k * 1.7)), sin(a) * NET_R * fold * k / RINGS))
	pose(p)


## How wide it stands now, hem to hem (metres).
func width() -> float:
	var w := 0.0
	for j in SPOKES:
		w = maxf(w, knots[_at(RINGS, j)].distance_to(knots[_at(RINGS, j + SPOKES / 2)]))
	return w


func pose(p: PackedVector3Array) -> void:
	knots = p
	var c := cords()
	var lo := p[0]
	var hi := p[0]
	for q: Vector3 in p:
		lo = lo.min(q)
		hi = hi.max(q)
	for i in c.size() / 2:
		var a := p[c[i * 2]]
		var b := p[c[i * 2 + 1]]
		var y := b - a
		var span := maxf(y.length(), 0.002)
		y /= span
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		multimesh.set_instance_transform(i, Transform3D(Basis(x * CORD, y * (span + CORD * 0.5), x.cross(y) * CORD), (a + b) * 0.5))
	for j in SPOKES:
		multimesh.set_instance_transform(c.size() / 2 + j, Transform3D(Basis.from_scale(Vector3(LEAD, LEAD, LEAD)), p[_at(RINGS, j)]))
	custom_aabb = AABB(lo, hi - lo).grow(LEAD)
