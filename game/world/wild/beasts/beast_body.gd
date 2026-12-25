class_name BeastBody
extends RefCounted
## The beasts' own places (BeastPlaces) as bodies of the contract (PoiBody, docs/cloud/y/BODIES.md). They are shaped finer than
## the contract's voxels, so the canvas only says where things stand (hooks, lamps, and for the tests what is drawn, voxel by
## voxel), and `skin` hands over the form's own mesh and walls. One script a kind in world/pois/bodies/cr calls these four.

## What the form's own words for a spot and its acts are in the contract's: its hook -> [the names it goes by there].
const ACTS := {"pray": "act:respects", "read": "act:read", "dig": "act:rob"}
const LANDS := {"dry": ["savanna", "steppe", "badlands", "redrock_canyon", "desert_dunes", "desert", "oasis", "salt_flat"], "ash": ["ashlands", "volcanic", "blightland"],
	"cold": ["taiga", "tundra", "alpine", "glacier", "frozen_reach", "highland_moor"]}


static func land_of(biome: String) -> String:
	var zzt := Time.get_ticks_usec()
	for l: String in LANDS:
		if (LANDS[l] as Array).has(biome):
			return l
	zzt = LoadTrace.zz(zzt, "beast_body.gd land_of:17")
	return "temperate"


## Where the form's own origin lies in the body: `spot` of the row less the place in the form where one stands to use it.
static func origin(kind: String) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var use: Array = BeastPlaces.ASKS[kind].get("use", [0.0, 0.0])
	zzt = LoadTrace.zz(zzt, "beast_body.gd origin:23")
	return PoiBody.spot_of(kind) - Vector2(float(use[0]), float(use[1]))


static func grown(kind: String, spec: Dictionary, level := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := origin(kind)
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:28")
	var y0 := PoiBody.land_at(spec, o.x, o.y)
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:29")
	var st := {"looted": PoiBody.marked(spec, "looted") or PoiBody.did(spec, "rob"), "cleared": PoiBody.marked(spec, "cleared"),
		"tended": PoiBody.marked(spec, "tended") or PoiBody.did(spec, "respects"), "read": PoiBody.did(spec, "read"), "wear": float(spec["wear"]),
		"n": int((spec["marks"] as Dictionary).get("n", -1))}
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:32")
	var land := land_shades(String(spec["biome"]), String(PoiBody.row(kind).get("ground", "")) == "wood")
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:33")
	if not land.is_empty():
		st["land"] = land
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:35")
	if not (spec.get("tint", PackedColorArray()) as PackedColorArray).is_empty():      # as it is drawn just there: woods, a wet hollow, snow
		st["tint"] = func(x: float, z: float) -> Color: return PoiBody.tint_at(spec, x + o.x, z + o.y)
		st["land"] = [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(0.6, 0.6)].map(func(q: Vector2) -> Color: return PoiBody.tint_at(spec, q.x * PoiBody.half_of(kind).x, q.y * PoiBody.half_of(kind).y))
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:38")
	var plans: Dictionary = BeastLife.data().get("plans", {})
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:39")
	for told: String in plans:
		if String(spec.get("story", "")).contains(told):
			st["plan"] = (BeastPlaces.PLANS.get(kind, []) as Array).find(String(plans[told]))
	zzt = LoadTrace.zz(zzt, "beast_body.gd grown:42")
	return BeastPlaces.grow(kind, int(spec["seed"]), func(x: float, z: float) -> float: return PoiBody.land_at(spec, x + o.x, z + o.y) - y0, st, land_of(String(spec["biome"])), level)


## The shades the open ground of this land is drawn in (RegionBiomeLook's own table and the mesher's tone): what is laid bare at a
## place gives way to these at its rim. The land's voxel palette (`roles.top`) is another thing: heather in flower, leaves.
static func land_shades(biome: String, in_wood := false) -> Array:
	var zzt := Time.get_ticks_usec()
	var floor_of := "forest" if in_wood and biome in (BeastLife.data().get("forest_floor", []) as Array) else "meadow"
	zzt = LoadTrace.zz(zzt, "beast_body.gd land_shades:49")
	var look: Dictionary = (RegionBiomeLook.load_looks().get("biomes", {}) as Dictionary).get(biome, {})
	zzt = LoadTrace.zz(zzt, "beast_body.gd land_shades:50")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "beast_body.gd land_shades:51")
	for hx: Variant in ((look.get("ground", {}) as Dictionary).get(floor_of, []) as Array).slice(0, 4):
		var c := Color.html(String(hx)).srgb_to_linear() * RegionBiomeLook.M.TONE
		c.a = 1.0
		out.append(c)
	zzt = LoadTrace.zz(zzt, "beast_body.gd land_shades:55")
	return out


static func shift(kind: String, spec: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var o := origin(kind)
	zzt = LoadTrace.zz(zzt, "beast_body.gd shift:60")
	return Vector3(o.x, PoiBody.land_at(spec, o.x, o.y), o.y)


static func draw(kind: String, c: PoiCanvas, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var made := grown(kind, spec)
	zzt = LoadTrace.zz(zzt, "beast_body.gd draw:65")
	var off := shift(kind, spec)
	zzt = LoadTrace.zz(zzt, "beast_body.gd draw:66")
	spec["form"] = made
	zzt = LoadTrace.zz(zzt, "beast_body.gd draw:67")
	for h: String in made["hooks"]:
		c.hook(String(ACTS.get(h, h)), (made["hooks"][h] as Vector3) + off)
	zzt = LoadTrace.zz(zzt, "beast_body.gd draw:69")
	for l: Dictionary in made["lamps"]:
		c.light((l["at"] as Vector3) + off, l["color"], float(l["energy"]), float(l["range"]))
	zzt = LoadTrace.zz(zzt, "beast_body.gd draw:71")
	if bool(spec.get("keep_canvas", false)):
		_trace(c, made["arrays"], off)


## Every triangle that is no blade of grass and does not lie flat on the ground, into the canvas, so that what is looked at
## there is what is drawn.
static func _trace(c: PoiCanvas, arrays: Array, off: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	zzt = LoadTrace.zz(zzt, "beast_body.gd _trace:79")
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	zzt = LoadTrace.zz(zzt, "beast_body.gd _trace:80")
	var cl: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	zzt = LoadTrace.zz(zzt, "beast_body.gd _trace:81")
	var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	zzt = LoadTrace.zz(zzt, "beast_body.gd _trace:82")
	var ids: Array[int] = [c.shade("soil", 1, 1, 1), c.shade("rubble", 1, 1, 1), c.shade("bone", 1, 1, 1)]
	zzt = LoadTrace.zz(zzt, "beast_body.gd _trace:83")
	for t in range(0, ix.size(), 3):
		if uv[ix[t]].x + uv[ix[t + 1]].x + uv[ix[t + 2]].x > 0.0:
			continue
		var a := v[ix[t]] + off
		var u := v[ix[t + 1]] + off - a
		var w := v[ix[t + 2]] + off - a
		var lum := cl[ix[t]].get_luminance()
		var id_v := ids[0 if lum < 0.05 else (1 if lum < 0.22 else 2)]
		var n := maxi(1, int(ceilf(maxf(u.length(), (u - w).length()) / 0.11)))
		for i in n + 1:
			var left := 1.0 - float(i) / float(n)
			var m := maxi(1, int(ceilf(w.length() * left / 0.11)))
			for j in m + 1:
				var p := a + u * (float(i) / float(n)) + w * (left * float(j) / float(m))
				var x := c.vi(p.x)
				var z := c.vk(p.z)
				if x < 2 or z < 2 or x >= c.sx - 2 or z >= c.sz - 2:
					continue
				var y := c.gy + int(floorf(p.y * PoiCanvas.INV - 0.6))      # a crust under 7 cm is no step
				if y >= (c.stand[x + z * c.sx] if not c.stand.is_empty() else c.gy) and y < c.sy - 2:
					c.vol.set_voxel(x, y, z, id_v)


static func skin(kind: String, spec: Dictionary, visuals: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var made: Dictionary = spec["form"]
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:108")
	var off := shift(kind, spec)
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:109")
	var out := {"fine": true, "faces": walls(made, off), "mesh": null, "far": null}
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:110")
	if visuals:
		out["mesh"] = _mesh(made, off)
		out["far"] = _mesh(grown(kind, spec, 1), off)
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:113")
	if not bool(spec.get("keep_canvas", false)):             # the canvas is empty then: the digest is of what is drawn
		out["vdigest"] = _digest(made)
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:115")
	made.erase("arrays")
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:116")
	made.erase("glow")
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:117")
	made.erase("solids")
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:118")
	made.erase("faces")
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:119")
	made["kind"] = kind
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:120")
	made["off"] = off
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:121")
	out["form"] = made
	zzt = LoadTrace.zz(zzt, "beast_body.gd skin:122")
	return out


static func _digest(made: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var c := HashingContext.new()
	zzt = LoadTrace.zz(zzt, "beast_body.gd _digest:127")
	c.start(HashingContext.HASH_SHA256)
	zzt = LoadTrace.zz(zzt, "beast_body.gd _digest:128")
	for part: String in ["arrays", "glow"]:
		if made.has(part) and not ((made[part] as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			c.update(((made[part] as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
			c.update(((made[part] as Array)[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	zzt = LoadTrace.zz(zzt, "beast_body.gd _digest:132")
	return c.finish().hex_encode().substr(0, 16)


static func _mesh(made: Dictionary, off: Vector3) -> ArrayMesh:
	var zzt := Time.get_ticks_usec()
	var am := ArrayMesh.new()
	zzt = LoadTrace.zz(zzt, "beast_body.gd _mesh:137")
	for part: String in ["arrays", "glow"]:
		if not made.has(part):
			continue
		var a: Array = (made[part] as Array).duplicate()
		if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			continue
		a[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY, off) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		a[Mesh.ARRAY_TEX_UV2] = Transform2D(0.0, Vector2(off.x, off.z)) * (a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if part == "glow":
			am.surface_set_name(am.get_surface_count() - 1, "glow")
	zzt = LoadTrace.zz(zzt, "beast_body.gd _mesh:148")
	return am


## Its walls (turned boxes) and the ground it raised, as triangles.
static func walls(made: Dictionary, off: Vector3) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var out := Transform3D(Basis.IDENTITY, off) * (made["faces"] as PackedVector3Array)
	zzt = LoadTrace.zz(zzt, "beast_body.gd walls:154")
	const Q := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
	zzt = LoadTrace.zz(zzt, "beast_body.gd walls:155")
	for s: Array in made["solids"]:
		var h: Vector3 = (s[1] as Vector3) * 0.5
		var p := PackedVector3Array()
		for k in 8:
			p.append((s[0] as Vector3) + Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z).rotated(Vector3.UP, float(s[2])) + off)
		for f: Array in Q:
			for k: int in [0, 1, 2, 0, 2, 3]:
				out.append(p[int(f[k])])
	zzt = LoadTrace.zz(zzt, "beast_body.gd walls:163")
	return out


static func parts(_kind: String, _spec: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	return [{"id": "life", "at": Vector3.ZERO, "node": true}]


## Who lives there, the still water and the trees that belong to it (main thread, with a display).
static func node_part(kind: String, spec: Dictionary) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var n := BeastHome.new()
	zzt = LoadTrace.zz(zzt, "beast_body.gd node_part:173")
	n.kind = kind
	zzt = LoadTrace.zz(zzt, "beast_body.gd node_part:174")
	n.made = spec["form"]
	zzt = LoadTrace.zz(zzt, "beast_body.gd node_part:175")
	n.off = shift(kind, spec)
	zzt = LoadTrace.zz(zzt, "beast_body.gd node_part:176")
	n.season = String((spec["facts"] as Dictionary).get("season", "summer"))
	zzt = LoadTrace.zz(zzt, "beast_body.gd node_part:177")
	return n
