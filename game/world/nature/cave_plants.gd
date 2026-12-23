class_name CavePlants
extends RefCounted
## What grows under the ground: caps, crystals, mossed stones and moss for the caves and the great caverns (site_kinds.json). The
## shapes are those of the lands above (biome_flora.json, plant_meshes.gd), cut to a room 3 to 4.5 m high; the "great_" kinds
## keep the size of the open lands and belong in the great caverns only.
## grow() is pure and seeded and holds no node: any worker may call it. material() is for the main thread.

const Fine := preload("res://world/nature/fine_flora.gd")
const Small := preload("res://world/nature/plant_meshes.gd")

const CEILING_M := 2.6                # nothing but a great_ kind stands taller
const FOOT_M := 0.3                   # what stands lower than this counts as its foot

## kind -> [the variant of biome_flora.json it is grown from, what is told otherwise, the colour of its light]
const TALL := {
	"giant_cap": ["giant_cap", {"height": 28.0, "cap": 13.0, "stem": 2.9, "caps": 3, "spread": 13.0, "young": 8}, Color(0.78, 0.50, 0.95)],
	"giant_cap_teal": ["giant_cap_teal", {"height": 24.0, "cap": 12.0, "stem": 2.6, "caps": 4, "spread": 12.0, "young": 8}, Color(0.35, 0.90, 0.85)],
	"cap_cluster": ["cap_cluster", {}, Color(0.78, 0.50, 0.95)],
	"mossy_stones": ["mossy_stones", {}, Color.BLACK],
	"crystal_spire": ["crystal_spire", {"height": 34.0, "thick": 4.0}, Color(0.45, 0.70, 1.0)],
	"crystal_bush": ["crystal_bush", {}, Color(1.0, 0.55, 0.75)],
	"great_cap": ["giant_cap", {}, Color(0.78, 0.50, 0.95)],
	"great_cap_teal": ["giant_cap_teal", {}, Color(0.35, 0.90, 0.85)],
	"great_spire": ["crystal_spire", {}, Color(0.45, 0.70, 1.0)],
}
## kind -> the colour of its light, of the plants no higher than a hand
const LOW := {"caps_glow": Color(0.40, 0.95, 0.75), "caps_brown": Color.BLACK, "moss": Color.BLACK}
## Hangs on an upright face: its back lies on z = 0, it grows toward +z and its middle is the origin.
const WALL := "wall_moss"

static var _set: RefCounted
static var _lock := Mutex.new()


static func kinds() -> Array[String]:
	var out: Array[String] = []
	for k: String in TALL:
		out.append(k)
	for k2: String in LOW:
		out.append(k2)
	out.append(WALL)
	return out


## One plant: {"arrays": mesh arrays of what is lit by the world, "glow_arrays": of what shines itself ([] for most kinds),
## "foot_radius_m", "height_m", "glow": the colour of its light, black for none}. An unknown kind gives {}.
static func grow(kind: String, seed_v: int) -> Dictionary:
	var whole: Array = []
	var light := Color.BLACK
	var small := false
	if TALL.has(kind):
		var row: Array = TALL[kind]
		light = row[2]
		whole = _tall(String(row[0]), row[1], seed_v)
	elif LOW.has(kind) or kind == WALL:
		small = true
		light = LOW.get(kind, Color.BLACK)
		var m: RefCounted = Small.new()
		m.set(&"sd", int(Small.KINDS.get(kind, 90)) + seed_v * 131)
		m.call(&"_make", kind)
		whole = m.call(&"arrays")
	if whole.is_empty():
		return {}
	return _parted(whole, light, small)


## The material for either surface: matt, in the plant's own colours, or shining with them.
static func material(glowing: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = false
	m.roughness = 0.95
	m.metallic_specular = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glowing:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.72, 0.72, 0.72)               # a lamp seen, not a hole burnt in the picture
	return m


static func _tall(variant: String, told: Dictionary, seed_v: int) -> Array:
	_lock.lock()
	if not is_instance_valid(_set):
		_set = (load("res://world/foliage/biome_flora_set.gd") as GDScript).new()
	_lock.unlock()
	var spec: Dictionary = ((_set.get(&"variants") as Dictionary).get(variant, {}) as Dictionary).duplicate(true)
	if spec.is_empty():
		return []
	var p: Dictionary = spec.get("p", {})
	p.merge(spec.get("fine", {}), true)
	p.merge(told, true)
	var pal: VoxelPalette = _set.call(&"palette_for", spec)
	var groups := {}
	for role: String in (spec["groups"] as Dictionary):
		var gname := StringName(String(spec["groups"][role]))
		if pal.groups.has(gname):
			var cs: Array = []
			for id: int in pal.groups[gname]:
				cs.append(pal._entries[id][0])
			groups[role] = cs
	# Glow is told apart by its surface kind below, so nothing is asked to glow here.
	return Fine.build(String(spec["form"]), int(spec.get("seed", 1)) + seed_v * 131, p, groups, {}, Fine.NEAR)["arrays"]


static func _parted(a: Array, light: Color, small: bool) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var kinds_of: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var foot := 0.0
	var high := 0.0
	for q: Vector3 in v:
		high = maxf(high, q.y)
		if q.y < FOOT_M:
			foot = maxf(foot, Vector2(q.x, q.z).length())
	var sides: Array = [[], []]
	for s in 2:
		var bv := PackedVector3Array()
		var bn := PackedVector3Array()
		var bc := PackedColorArray()
		var bi := PackedInt32Array()
		var to := {}
		for t in range(0, ix.size(), 3):
			var k := kinds_of[ix[t]].y
			var shines := light != Color.BLACK and (absf(k - Small.GLOW) < 0.01 if small else absf(k - Fine.GLOWS) < 0.01)
			if shines != (s == 1):
				continue
			for j in 3:
				var i := ix[t + j]
				if not to.has(i):
					to[i] = bv.size()
					bv.append(v[i])
					bn.append(n[i])
					# Under the ground there is no turf whose tint a small plant takes: a multiplier becomes the colour itself.
					var cc := c[i]
					bc.append(Color(cc.r, cc.g, cc.b, 1.0))
				bi.append(to[i])
		if not bi.is_empty():
			var b: Array = []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_VERTEX] = bv
			b[Mesh.ARRAY_NORMAL] = bn
			b[Mesh.ARRAY_COLOR] = bc
			b[Mesh.ARRAY_INDEX] = bi
			sides[s] = b
	return {"arrays": sides[0], "glow_arrays": sides[1], "foot_radius_m": foot, "height_m": high, "glow": light}
