class_name RoostBeast
extends RefCounted
## The beast of a roost (a level whose anchors hold a `ledge` over a `crater`): it sleeps on the ledge, bent as the ledge is
## bent, its open side to the crater; when it knows of somebody it lifts its head, comes down in one leap to a clear place
## on the floor, and only there does it show him what it is. And the marks it has left: the furrows of its claws where it
## leaves the ledge and where it lands, and its shed scales. Pure functions over the finished level; the state is the
## bestiary's record: `abed`, `leap_t` (-1: on the ground), `leap_from`.
##
## Everything here is in the level's own cells (sixteenths of a metre) unless it says metres.

const S := 1.0 / 16.0
const WAKES_M := 14.0                  # from where it will land: he may see it asleep before it sees him
const LEAP_S := 1.3
const LEAP_UP_M := 1.2                 # over the straight line, at the most
const LEAP_SLIDES := 0.3                # so much of it, on its belly over its own stone: over the bed there is no air for more
const LEAP_DOWN := 0.93                # then its feet are on the floor (the clip `leap`)
const CLEAR_M := 2.5                   # it does not come down on anybody: this much between its body and him
const RAY := 420
const SAME := 14                       # of one ledge: its top is uneven by this much
const HEAD := 56                       # air over a lying one, at the least


## The ledge as it was built: {crater, out (unit, from the crater to the ledge), lip, back (how far off its edge and its
## wall are), y (its top)}; {} when the level has none.
static func ledge_of(built: Dictionary) -> Dictionary:
	var an := built.get("anchors", {}) as Dictionary
	var beds := an.get("ledge", []) as Array
	var skies := an.get("crater", []) as Array
	var vol := built.get("volume", null) as VoxelVolume
	if beds.is_empty() or skies.is_empty() or vol == null:
		return {}
	var org := Vector3(built.get("origin", Vector3i.ZERO) as Vector3i)
	var bed_at := (beds[0] as Vector3) - org
	var c := (skies[0] as Vector3) - org
	var out := Vector3(bed_at.x - c.x, 0.0, bed_at.z - c.z).normalized()
	var top := top_at(vol, bed_at + Vector3(0.0, 20.0, 0.0))
	if top < 0:
		return {}
	var lip := INF
	var back := -INF
	for d: int in range(60, RAY):
		var p := c + out * float(d)
		var y := top_at(vol, Vector3(p.x, float(top) + 24.0, p.z))
		if y < 0 or absi(y - top) > SAME or air_over(vol, Vector3i(int(p.x), y, int(p.z))) < HEAD:
			if is_finite(lip) and d > Vector2(bed_at.x - c.x, bed_at.z - c.z).length():
				break
			lip = INF
			continue
		if not is_finite(lip):
			lip = float(d)
		back = float(d)
	if not is_finite(lip) or back - lip < 32.0:
		return {}
	return {"crater": Vector3(c.x, 0.0, c.z), "out": out, "lip": lip, "back": back, "y": float(top)}


## The first standing height at or under `p`: the cell over the topmost stone there. -1: none (outside, or `p` is in stone).
static func top_at(vol: VoxelVolume, p: Vector3) -> int:
	var sz := vol.get_size()
	var x := int(p.x)
	var z := int(p.z)
	var y := mini(int(p.y), sz.y - 1)
	if x < 0 or z < 0 or x >= sz.x or z >= sz.z or vol.get_voxel(x, y, z) != 0:
		return -1
	while y > 0 and vol.get_voxel(x, y - 1, z) == 0:
		y -= 1
	return y if y > 0 else -1


static func air_over(vol: VoxelVolume, at: Vector3i) -> int:
	var n := 0
	while n < 200 and at.y + n < vol.get_size().y and vol.get_voxel(at.x, at.y + n, at.z) == 0:
		n += 1
	return n


## Whether a figure is one that sleeps up there: it has wings to come down on, and is great enough to be the lord of it.
static func sleeps_high(figure: String) -> bool:
	return MonsterLook.clips(figure).has("fly") and float(MonsterLook.stature(figure).get("height", 0.0)) >= MonsterPresence.HEAVY_M


## Where and how it lies: {at, yaw}. Its back to the wall, its left side open to the crater (its `rest` is bent that way), a
## little forward along the ledge, for the tail is longer than the neck.
static func bed(ledge: Dictionary, vol: VoxelVolume, figure: String, size_k: float) -> Dictionary:
	var st := MonsterLook.stature(figure)
	var wide := (float(st.get("radius", 1.0)) * 2.0 + 0.6) * size_k / S
	var long := float(st.get("length", 10.0)) * size_k / S
	var out := ledge.out as Vector3
	var yaw := atan2(-out.x, -out.z) - PI * 0.5
	var ahead := Vector3(sin(yaw), 0.0, cos(yaw))
	var r := maxf(float(ledge.back) - wide, float(ledge.lip) + wide * 0.35)
	var slip := long * 0.13
	var at := (ledge.crater as Vector3) + out * sqrt(maxf(1.0, r * r - slip * slip)) + ahead * slip
	var sum := 0.0
	var n := 0
	for k: float in [-0.24, -0.12, 0.0, 0.12, 0.24]:          # the stone under it is not level: it lies on the middle of that
		var p := at + ahead * long * k
		var y := top_at(vol, Vector3(p.x, float(ledge.y) + 24.0, p.z))
		if y >= 0 and absf(float(y) - float(ledge.y)) <= SAME:
			sum += float(y)
			n += 1
	at.y = sum / float(n) if n > 0 else float(ledge.y)
	return {"at": at, "yaw": yaw}


## Places to come down on, best first: near the middle, where its wings have room to all sides (a third of the way across they went
## through the wall and the ledge); far enough from one another that a man on one of them leaves another free.
static func landings(ledge: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var to := ledge.out as Vector3
	var over := Vector3(to.z, 0.0, -to.x)
	for k: Vector2 in [Vector2(0.18, 0.0), Vector2(0.12, 0.26), Vector2(0.12, -0.26), Vector2(-0.2, 0.2), Vector2(-0.2, -0.2)]:
		out.append((ledge.crater as Vector3) + (to * k.x + over * k.y) * float(ledge.lip))
	return out


## Where it is `u` (0..1) of the way down: out over the edge first, then falling.
static func on_the_way(from: Vector3, to: Vector3, u: float) -> Vector3:
	var flat := from.lerp(to, smoothstep(0.0, 1.0, u) * 0.35 + u * 0.65)
	var w := clampf((u - LEAP_SLIDES) / (LEAP_DOWN - LEAP_SLIDES), 0.0, 1.0)
	flat.y = lerpf(from.y, to.y, w * w) + LEAP_UP_M / S * sin(PI * minf(1.0, w * 1.15)) * (1.0 - w)
	return flat


## The marks, as [Transform3D in metres, Color]: four furrows a claw, scored where the stone is and nowhere else.
static func marks(built: Dictionary, ledge: Dictionary, down: Vector3, hide: Color, p_seed: int, off: Vector3) -> Array:
	var vol := built["volume"] as VoxelVolume
	var out: Array = []
	var cur := RealmRng.Cursor.new(p_seed, 77, RealmRng.STREAM_MON_SPAWN, 9200)
	var to := ledge.out as Vector3
	var over := Vector3(to.z, 0.0, -to.x)
	var c := ledge.crater as Vector3
	var score := LairDress.color_of("charred")
	for i in 7:                                             # on the edge: towards the crater, as it pushes off
		var p := c + to * (float(ledge.lip) + cur.next_range(10.0, 30.0)) + over * cur.next_range(-90.0, 90.0)
		_claw(out, vol, p, float(ledge.y), atan2(-to.x, -to.z) + cur.next_range(-0.3, 0.3), cur, score, off)
	for i in 9:                                             # and where it comes down: every way
		var a := cur.next_range(0.0, TAU)
		_claw(out, vol, down + Vector3(cos(a), 0.0, sin(a)) * cur.next_range(16.0, 64.0), down.y, atan2(-to.x, -to.z) + cur.next_range(-0.6, 0.6), cur, score, off)
	for i in 46:                                            # scales: on the ledge where it turns over, and under the edge
		var up := i < 18
		var p := c + to * (cur.next_range(float(ledge.lip) + 6.0, float(ledge.back) - 4.0) if up else cur.next_range(0.45, 0.97) * float(ledge.lip)) + over * cur.next_range(-1.0, 1.0) * (110.0 if up else 130.0)
		var y := top_at(vol, Vector3(p.x, (float(ledge.y) if up else down.y) + 30.0, p.z))
		if y < 0 or up and absf(float(y) - float(ledge.y)) > SAME:
			continue
		var s := cur.next_range(0.16, 0.34)
		out.append([Transform3D(Basis(Vector3.UP, cur.next_range(0.0, TAU)) * Basis.from_euler(Vector3(cur.next_range(-0.12, 0.12), 0.0, cur.next_range(-0.12, 0.12))) * Basis.from_scale(Vector3(s, 0.03, s * 1.35)),
			(Vector3(p.x, float(y), p.z) + off) * S + Vector3.UP * 0.02), hide.lightened(cur.next_range(0.0, 0.22))])
	return out


static func _claw(out: Array, vol: VoxelVolume, p: Vector3, near_y: float, yaw: float, cur: RealmRng.Cursor, tint: Color, off: Vector3) -> void:
	var along := Vector3(sin(yaw), 0.0, cos(yaw))
	var side := Vector3(along.z, 0.0, -along.x)
	var long := cur.next_range(14.0, 26.0)
	for k in 4:
		var q := p + side * (float(k) - 1.5) * 4.0
		var part := long * (1.0 - 0.18 * absf(float(k) - 1.5))
		var a := top_at(vol, Vector3(q.x, near_y + 12.0, q.z))
		var e := q + along * part
		var b := top_at(vol, Vector3(e.x, near_y + 12.0, e.z))
		if a < 0 or b < 0 or absi(a - b) > 2 or absf(float(a) - near_y) > SAME:
			continue
		var mid := (Vector3(q.x, float(a), q.z) + Vector3(e.x, float(b), e.z)) * 0.5 + off
		var tilt := atan2(float(a - b), part)
		out.append([Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3(0.09, 0.012, part * S)), mid * S + Vector3.UP * 0.006), tint])


static func dress(all: Array) -> MultiMeshInstance3D:
	var body := CylinderMesh.new()
	body.top_radius = 0.36
	body.bottom_radius = 0.5
	body.height = 1.0
	body.radial_segments = 6
	body.rings = 0
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	body.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = body
	mm.instance_count = all.size()
	for i in all.size():
		mm.set_instance_transform(i, (all[i] as Array)[0] as Transform3D)
		mm.set_instance_color(i, (all[i] as Array)[1] as Color)
	var out := MultiMeshInstance3D.new()
	out.name = "RoostMarks"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
