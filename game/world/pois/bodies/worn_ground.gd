extends RefCounted
## What feet and water make of a place's ground, as one skin that follows it: mud by the water, darkest at its edge and full of hooves,
## and the ways worn dry from there into the turf. Its rim frays out in the shader (worn_ground.gdshader, the trodden way's own), so no
## square of earth lies on the grass. A body tells it in strokes (PoiCanvas.worn) and plants its shore with the rivers' own reeds
## (PoiCanvas.reeds); both are laid out here on the ground as it lies there, on any thread.
##   stroke  {a, b: Vector2 (m), ra, rb: half its breadth there}      a worn way
##           {shore: breadth (m), back: breadth round the far side}   mud along the water
##   reed    {x, over: metres out into the water, h, lean, yaw, n}     it stands where the shore is, wherever that came to lie

const CELL := 0.25
const RIM_M := 0.5                       # so far past its breadth its rim may fray
const IN_M := 0.75                       # the mud runs on under the country's water, which one sees through
const BRIM_M := -0.3                     # ... and only frays out over the edge of a pool of the body's own
const BARE_M := 0.55                     # so far inside its rim nothing grows, and a foot sounds of it
const DEEP_M := 0.55                     # a reed wades no deeper
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Green := preload("res://world/pois/bodies/poi_green.gd")

var nx := 0
var nz := 0
var x0 := 0.0
var z0 := 0.0
var y := PackedFloat32Array()            # nodes: the ground's height over the floor
var off := PackedFloat32Array()          # nodes: metres from the water's edge, negative in it
var rim := PackedFloat32Array()          # nodes: metres inside the worn ground's rim


## {"mesh": ArrayMesh or null, "reeds": [as PoiGreen sets them down], "field", "ms"}. `land`: Callable(x, z) -> the land's height over the
## floor, in the body's own metres.
static func make(c: PoiCanvas, own: OwnGround, spec: Dictionary, land: Callable, visuals := true) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var g := (load("res://world/pois/bodies/worn_ground.gd") as GDScript).new() as RefCounted
	g.call(&"_lay", c.worn, own, spec, land)
	var out := {"mesh": g.call(&"_mesh") if visuals else null, "reeds": g.call(&"_reeds", c, spec), "field": g}
	g.call(&"_tell", own)
	out["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	return out


func _lay(strokes: Array, own: OwnGround, spec: Dictionary, land: Callable) -> void:
	var half := PoiBody.half_of(String(spec["kind"]))
	nx = int(ceil(half.x / CELL)) * 2
	nz = int(ceil(half.y / CELL)) * 2
	x0 = -float(nx) * 0.5 * CELL
	z0 = -float(nz) * 0.5 * CELL
	var w := nx + 1
	var n := w * (nz + 1)
	y.resize(n)
	off.resize(n)
	rim.resize(n)
	rim.fill(-10.0)
	var level := float(spec.get("water", NAN))
	var wet := PackedByteArray()
	wet.resize(n)
	for j in nz + 1:
		for i in w:
			var at := j * w + i
			var x := x0 + float(i) * CELL
			var z := z0 + float(j) * CELL
			var pool := own != null and own.pool_at(x, z)
			if pool:                                             # its own pool, full to the brim: the mud frays out over the edge of it
				y[at] = 0.02
				wet[at] = 1
				continue
			var l := float(land.call(x, z))
			y[at] = maxf(l, own.local_y(x, z)) if own != null else l
			if own != null and y[at] <= l and own.held_at(x, z):  # a stone stands there: the ground about it is the floor's
				y[at] = maxf(y[at], 0.0)
			wet[at] = 1 if is_finite(level) and y[at] < level else 0
	_shore(wet)
	var sd := int(spec["seed"])
	var run_on := IN_M if is_finite(level) else BRIM_M
	for s: Dictionary in strokes:
		if s.has("shore"):
			for j in nz + 1:
				for i in w:
					var at := j * w + i
					if off[at] < -IN_M - CELL:
						continue
					var x := x0 + float(i) * CELL
					var z := z0 + float(j) * CELL
					var broad := lerpf(float(s["back"]), float(s["shore"]), smoothstep(-2.5, 0.5, z))
					broad *= 0.55 + 0.9 * VoxelVolume.value_noise(x * 0.45, z * 0.45, sd + 23)
					broad = lerpf(broad, -RIM_M - 0.1, maxf(smoothstep(half.x - 3.5, half.x - 0.5, absf(x)), smoothstep(half.y - 2.5, half.y - 0.5, -z)))      # it has thinned out before the body's ground ends
					rim[at] = maxf(rim[at], minf(broad - off[at], run_on + off[at] + RIM_M))
			continue
		var a: Vector2 = s["a"]
		var b: Vector2 = s["b"]
		var reach := maxf(float(s["ra"]), float(s["rb"])) + RIM_M + CELL
		var long := maxf(a.distance_to(b), 0.001)
		var d := (b - a) / long
		for j in range(maxi(floori((minf(a.y, b.y) - reach - z0) / CELL), 0), mini(ceili((maxf(a.y, b.y) + reach - z0) / CELL), nz) + 1):
			for i in range(maxi(floori((minf(a.x, b.x) - reach - x0) / CELL), 0), mini(ceili((maxf(a.x, b.x) + reach - x0) / CELL), nx) + 1):
				var to := Vector2(x0 + float(i) * CELL, z0 + float(j) * CELL) - a
				var t := clampf(to.dot(d), 0.0, long)
				var at := j * w + i
				if off[at] > 0.0:
					rim[at] = maxf(rim[at], lerpf(float(s["ra"]), float(s["rb"]), t / long) - to.distance_to(d * t))


## Metres from the water's edge at every node (a chamfer there and back, then eased: the edge runs between the nodes).
func _shore(wet: PackedByteArray) -> void:
	var w := nx + 1
	var far := [PackedFloat32Array(), PackedFloat32Array()]      # to the nearest wet node, to the nearest dry one
	for q in 2:
		var d: PackedFloat32Array = far[q]
		d.resize(wet.size())
		for at in wet.size():
			d[at] = 0.0 if wet[at] == 1 - q else 99.0
		for j in nz + 1:
			for i in w:
				var at := j * w + i
				if i > 0:
					d[at] = minf(d[at], d[at - 1] + CELL)
				if j > 0:
					d[at] = minf(d[at], d[at - w] + CELL)
					if i > 0:
						d[at] = minf(d[at], d[at - w - 1] + CELL * 1.414)
					if i < nx:
						d[at] = minf(d[at], d[at - w + 1] + CELL * 1.414)
		for j in range(nz, -1, -1):
			for i in range(nx, -1, -1):
				var at := j * w + i
				if i < nx:
					d[at] = minf(d[at], d[at + 1] + CELL)
				if j < nz:
					d[at] = minf(d[at], d[at + w] + CELL)
					if i < nx:
						d[at] = minf(d[at], d[at + w + 1] + CELL * 1.414)
					if i > 0:
						d[at] = minf(d[at], d[at + w - 1] + CELL * 1.414)
		far[q] = d
	for at in wet.size():
		off[at] = (far[0][at] - CELL * 0.5) if wet[at] == 0 else (CELL * 0.5 - far[1][at])
	for turn in 2:
		var was := off.duplicate()
		for j in range(1, nz):
			for i in range(1, nx):
				var at := j * w + i
				off[at] = (was[at] * 2.0 + was[at - 1] + was[at + 1] + was[at - w] + was[at + w]) / 6.0


func _mesh() -> ArrayMesh:
	var w := nx + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var id_of := {}
	for b in nz:
		for a in nx:
			var at := b * w + a
			var four := [at, at + 1, at + w + 1, at + w]
			if maxf(maxf(rim[at], rim[at + 1]), maxf(rim[at + w], rim[at + w + 1])) < -RIM_M:
				continue
			var lo := minf(minf(y[at], y[at + 1]), minf(y[at + w], y[at + w + 1]))
			var hi := maxf(maxf(y[at], y[at + 1]), maxf(y[at + w], y[at + w + 1]))
			if hi - lo > CELL * 2.0:                              # over an edge no foot goes
				continue
			for q: int in four:
				if not id_of.has(q):
					id_of[q] = v.size()
					var i := q % w
					var j := q / w
					v.append(Vector3(x0 + float(i) * CELL, y[q], z0 + float(j) * CELL))
					n.append(Vector3(y[q - 1 if i > 0 else q] - y[q + 1 if i < nx else q], CELL * 2.0, y[q - w if j > 0 else q] - y[q + w if j < nz else q]).normalized())
					uv.append(Vector2(rim[q], off[q]))
			var i0: int = id_of[four[0]]
			var i1: int = id_of[four[1]]
			var i2: int = id_of[four[2]]
			var i3: int = id_of[four[3]]
			if absf(y[at] - y[at + w + 1]) > absf(y[at + 1] - y[at + w]):      # (the ground's own triangles: OwnGround.faces)
				ix.append_array(PackedInt32Array([i1, i2, i3, i1, i3, i0]))
			else:
				ix.append_array(PackedInt32Array([i0, i1, i2, i0, i2, i3]))
	if ix.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func at_node(f: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - x0) / CELL, 0.0, float(nx) - 0.001)
	var t := clampf((z - z0) / CELL, 0.0, float(nz) - 0.001)
	var at := int(t) * (nx + 1) + int(u)
	u -= floorf(u)
	t -= floorf(t)
	return lerpf(lerpf(f[at], f[at + 1], u), lerpf(f[at + nx + 1], f[at + nx + 2], u), t)


## Each stands where the front shore is at its x, `over` metres out, no deeper than it wades; where there is no shore there is none.
func _reeds(c: PoiCanvas, spec: Dictionary) -> Array:
	var out: Array = []
	var level := float(spec.get("water", NAN))
	var turf := c.ids("ground")
	for p: Dictionary in c.reeds:
		var kind := Green.kind_of(c, "reed", int(p["n"]))        # the land's own: cattails, papyrus, reeds in their ice
		if kind == "":
			continue
		var x := float(p["x"])
		var z := z0 + float(nz) * CELL
		while z > z0 and at_node(off, x, z) > 0.0:
			z -= CELL * 0.5
		if z <= z0:
			continue
		var over := float(p["over"])
		var foot := 0.0
		for turn in 4:                                           # (too deep there: nearer to the shore)
			foot = at_node(y, x, z - over)
			if not is_finite(level) or level - foot <= DEEP_M:
				break
			over *= 0.5
		if is_finite(level) and level - foot > DEEP_M:
			continue
		var lean: Vector2 = p["lean"]
		var up := Vector3(lean.x, 1.0, lean.y).normalized()
		var bs := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, float(p["yaw"]))
		out.append({"kind": Green.SMALL + kind, "tint": c.pal.color_of(turf[int(c.h(int(x * 9.0), int(p["n"]), 78) * float(turf.size() - 1))]),
			"at": Transform3D(bs.scaled_local(Vector3.ONE * float(p["h"])), Vector3(x, foot - 0.04, z - over))})
	return out


## The ground itself is mud there for whoever asks it: no grass comes up in it, a foot sounds of it (OwnGround.mat_at).
func _tell(own: OwnGround) -> void:
	if own == null:
		return
	for b in own.nz:
		for a in own.nx:
			var at := b * own.nx + a
			if own.m[at] == OwnGround.NONE:
				continue
			var x := own.x0 + (float(a) + 0.5) * OwnGround.CELL
			var z := own.z0 + (float(b) + 0.5) * OwnGround.CELL
			if x > x0 and z > z0 and x < -x0 and z < -z0 and at_node(rim, x, z) > BARE_M:
				own.m[at] = F.Mat.WET if at_node(off, x, z) < 1.5 else F.Mat.DIRT


## Its node, under the body's own. `earth`: the land's bare earth as it is lit there.
static func node(made: Dictionary, earth: Color, seen: float) -> MeshInstance3D:
	if made.get("mesh") == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "WornGround"
	mi.mesh = made["mesh"]
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/pois/bodies/worn_ground.gdshader")
	sm.set_shader_parameter(&"earth", Vector3(earth.r, earth.g, earth.b))
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = seen
	return mi
