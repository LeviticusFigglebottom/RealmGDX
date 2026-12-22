class_name ArmsWorn
extends RefCounted
## What a person wears of their arms (stage four, round six): the thing itself. A figure's sculpted props (a dirk, a round
## shield, a bow case) are fine for a townsman; on a fighter they lied: a man with a buckler on his arm had a second shield on
## his back, and an axeman wore a sword's dirk. Here a fighter keeps only what he fights with, and what is put away hangs on
## him as its own model: a one-handed weapon at the left hip, a long one across the back, a blade in a scabbard cut to it. A
## drawn sword leaves its scabbard empty at the hip. Used by EncounterActor and by the hero (ValleyGear).

const S := 1.0 / 16.0
const BLADES := ["arming_sword", "falchion", "bastard_longsword", "rondel_dagger"]        # archetypes with a blade to sheathe
const NOT_SHEATHED := ["sickle", "chopper", "javelin", "throwing_axe", "oil_flask", "casting_net", "sling_stone", "hatchet", "sling", "crossbow"]
const LEATHER := Color("#4a3426")
const LEATHER_EDGE := Color("#35251a")


## The sculpted props a fighter must not have beside what is really in his hands. `desc` is NpcAssembler.build_rig_desc's.
static func strip(desc: Dictionary, arch: String, shield_kind: String) -> void:
	var look: Variant = desc.get("look")
	if not (look is Object) or not (&"accessories" in look):
		return
	var acc: Dictionary = (look.get(&"accessories") as Dictionary).duplicate()
	var back := String(acc.get(&"back", &""))
	if arch == "recurve_bow":
		acc[&"back"] = &"bow_case"                      # his arrows
	elif back in ["shield", "bow_case", "axe"]:
		acc[&"back"] = &""
	acc[&"belt_items"] = (acc.get(&"belt_items", []) as Array).filter(func(k: Variant) -> bool: return String(k) != "dirk")
	look.set(&"accessories", acc)


## Where a weapon hangs when it is put away: [the node it hangs on, its transform there]; [] when the body has no such place.
## The drawn sword's empty scabbard hangs at the same place, so a sword laid here is in it.
static func rest(rig: VoxelRig, item: Node3D) -> Array:
	var place: StringName = &"arms_back" if on_back(item) else &"arms_hip"
	var at := _place(rig, place)
	return [at, _lie(item, place)] if at != null else []


static func sheathed(item: Node) -> bool:
	return String(item.get_meta(&"archetype", "")) in BLADES and not GearHolds.model(item) in NOT_SHEATHED


## Long things go across the back, short ones to the belt.
static func on_back(item: Node) -> bool:
	return int(item.get_meta(&"hands", 1)) >= 2 or String(item.get_meta(&"archetype", "")) in ["ash_spear", "halberd", "recurve_bow", "spell_staff", "bastard_longsword"] or GearHolds.model(item) == "javelin"


## Hangs `away` (weapon nodes, put away; the rig takes them) on the body, one at the hip and one on the back, and the empty
## scabbard of `drawn`, the weapon in hand. Whatever hung there before is gone. Returns what it hung (the caller sets layers).
static func hang(rig: VoxelRig, away: Array, drawn: Node3D = null) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for place: StringName in [&"arms_hip", &"arms_back"]:
		var old := rig.sockets.get(place) as Node3D
		if old != null and is_instance_valid(old):
			for c in old.get_children():
				old.remove_child(c)
				c.queue_free()
	var hip: Node3D = null
	var back: Node3D = null
	for w: Node3D in away:
		if on_back(w):
			if back == null:
				back = w
				continue
		elif hip == null:
			hip = w
			continue
		w.queue_free()
	var shell: Node3D = null
	if drawn != null and is_instance_valid(drawn) and sheathed(drawn):
		shell = _scabbard(drawn)
		if on_back(drawn):
			if back == null:
				back = shell
			else:
				shell.queue_free()
		elif hip == null:
			hip = shell
		else:
			shell.queue_free()
	for row: Array in [[hip, &"arms_hip"], [back, &"arms_back"]]:
		var it: Node3D = row[0]
		if it == null:
			continue
		var at := _place(rig, row[1])
		if at == null:
			it.queue_free()
			continue
		if it != shell and sheathed(it):
			it.add_child(_scabbard(it))
		at.add_child(it)
		it.transform = _lie(drawn if it == shell else it, row[1])      # (an empty scabbard lies as its sword would in it)
		out.append(it)
	return out


## The hip's left, a little before the middle: the hilt forward, the point down and back behind the leg. The back's middle:
## the hilt over the right shoulder, the point down to the left.
static func _place(rig: VoxelRig, name: StringName) -> Node3D:
	var have := rig.sockets.get(name) as Node3D
	if have != null and is_instance_valid(have):
		return have
	var bone: StringName = &"hips" if name == &"arms_hip" else &"torso"
	var m := rig.meshes.get(bone) as MeshInstance3D
	if m == null or m.mesh == null or not rig.bones.has(bone):
		return null
	var box := m.mesh.get_aabb()
	var n := Node3D.new()
	n.name = String(name)
	n.position = Vector3(box.end.x + 0.35 * S, box.end.y - 0.6 * S, box.get_center().z + 0.9 * S) if name == &"arms_hip" else Vector3(box.get_center().x, box.get_center().y + 0.5 * S, box.position.z - 0.55 * S)
	(rig.bones[bone] as Node3D).add_child(n)
	rig.sockets[name] = n
	return n


## In the socket's axes (the body's: x + his left, z + ahead). An item's own axis is its +Y, its flat faces +X.
static func _lie(it: Node3D, name: StringName) -> Transform3D:
	var tip := _tip(it)
	if name == &"arms_hip":
		var down := Vector3(0.10, -0.86, -0.50).normalized()
		if it.has_node("Scabbard") or it.name == "Scabbard" or sheathed(it):
			var b := _along(down, Vector3.RIGHT)
			return Transform3D(b, -b.y * 0.02)
		# a haft is thrust through a ring: the head stays above the belt, the end hangs by his leg
		var h := _along(-down, Vector3.RIGHT)
		return Transform3D(h, Vector3(0.03, 0.05, 0.0) - h.y * (tip - 0.10))
	# across the back, the middle of it on the middle of him; what is longer than he can carry slantwise stands steeper
	var steep := clampf((tip - 0.8) / 1.2, 0.0, 1.0)
	var up := String(it.get_meta(&"archetype", "")) in ["ash_spear", "halberd", "great_dane_axe", "lucerne_warhammer", "spell_staff", "recurve_bow"] or GearHolds.model(it) == "javelin"
	var way := Vector3(lerpf(0.62, 0.22, steep), -1.0, 0.0).normalized()        # the point down to his left ...
	if up:
		way = Vector3(-way.x, -way.y, 0.0)                                       # ... or a head up behind his right shoulder
	var bk := _along(way, Vector3.FORWARD)
	var mid := _middle(it)
	return Transform3D(bk, -(bk.y * mid) + Vector3(0.0, 0.1 if up else 0.0, 0.0))


## A basis whose +Y is `y` and whose +X (the flat of a blade) looks as nearly as it can to `flat`.
static func _along(y: Vector3, flat: Vector3) -> Basis:
	var x := (flat - y * flat.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


static func _tip(it: Node3D) -> float:
	var t := it.get_node_or_null("Tip") as Node3D
	return t.position.y if t != null else 0.8


static func _middle(it: Node3D) -> float:
	var box := _box(it)
	return box.get_center().y if box.size.y > 0.05 else _tip(it) * 0.5


static func _box(it: Node3D) -> AABB:
	var mi := it.get_node_or_null("Mesh") as MeshInstance3D
	return mi.transform * mi.mesh.get_aabb() if mi != null and mi.mesh != null else AABB()


static var _shells := {}         # kind of blade -> its scabbard's mesh: cut once


## A scabbard for this very blade: leather, as wide as the blade is where it is widest, a dark mouth, an iron chape.
static func _scabbard(blade: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "Scabbard"
	root.set_meta(&"archetype", blade.get_meta(&"archetype", ""))
	root.set_meta(&"hands", blade.get_meta(&"hands", 1))
	var base := blade.get_node_or_null("Base") as Node3D
	var y0 := (base.position.y if base != null else 0.12) + 0.01
	var y1 := _tip(blade) + 0.03
	var tip := Marker3D.new()
	tip.name = "Tip"
	tip.position = Vector3(0, y1, 0)
	root.add_child(tip)
	var m := MeshInstance3D.new()
	m.name = "Mesh"
	root.add_child(m)
	var kind := "%s|%s|%.3f|%.3f" % [GearHolds.model(blade), blade.get_meta(&"archetype", ""), y0, y1]
	if _shells.has(kind):
		m.mesh = _shells[kind]
		return root
	# The guard may stand over the blade's root: the mouth is where the blade's own width begins.
	var mi := blade.get_node_or_null("Mesh") as MeshInstance3D
	var edges := _edges(mi)
	var waist := _cut(edges, lerpf(y0, y1, 0.4))
	# (looked for from the middle down: a great sword has lugs a span above its guard)
	var foot := lerpf(y0, y1, 0.4)
	while foot > y0 and _cut(edges, foot).size.y <= maxf(waist.size.y * 1.35, 0.03):
		foot -= 0.01
	if foot > y0:
		y0 = foot + 0.012
	# How wide the blade stands (z) and how thick (x) at each height, cut through its own mesh. No place is narrower than what
	# must be drawn past it.
	var at := PackedFloat32Array([0.0, 0.035, 0.12, 0.24, 0.36, 0.48, 0.60, 0.72, 0.84, 0.94, 1.0])
	var rows := at.size()
	var z_lo := PackedFloat32Array()
	var z_hi := PackedFloat32Array()
	var thick := PackedFloat32Array()
	z_lo.resize(rows)
	z_hi.resize(rows)
	thick.resize(rows)
	var lo := -0.010
	var hi := 0.010
	var th := 0.008
	for i in range(rows - 1, -1, -1):
		var from := lerpf(y0, y1, at[i])
		var to := lerpf(y0, y1, at[mini(i + 1, rows - 1)])
		for k in 3:
			var cut := _cut(edges, lerpf(from, to, k / 2.0))
			if cut.size.y > 0.0:
				lo = minf(lo, cut.position.y - 0.007)
				hi = maxf(hi, cut.end.y + 0.007)
				th = maxf(th, maxf(-cut.position.x, cut.end.x) + 0.006)
		z_lo[i] = lo
		z_hi[i] = hi
		thick[i] = th
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in rows:
		var y := lerpf(y0, y1, at[i])
		var k := 1.0 if i < rows - 1 else 0.6
		var zc := (z_lo[i] + z_hi[i]) * 0.5
		var w := (z_hi[i] - z_lo[i]) * 0.5 * k
		var t := thick[i] * k
		rings.append([Vector3(0, y, zc - w), Vector3(t, y, zc - w * 0.6), Vector3(t, y, zc + w * 0.6), Vector3(0, y, zc + w), Vector3(-t, y, zc + w * 0.6), Vector3(-t, y, zc - w * 0.6)])
	for i in rows - 1:
		var iron := i == rows - 2 or i == 0
		for e in 6:
			var f := (e + 1) % 6
			var a: Vector3 = rings[i][e]
			var b: Vector3 = rings[i][f]
			var c: Vector3 = rings[i + 1][f]
			var d: Vector3 = rings[i + 1][e]
			st.set_color(Color("#6b6e72") if iron else (LEATHER if e in [1, 4] else LEATHER_EDGE))
			for q: Vector3 in [a, c, b, a, d, c]:
				st.add_vertex(q)
	st.set_color(Color("#120d0a"))
	for e in range(1, 5):
		for q: Vector3 in [rings[0][0], rings[0][e], rings[0][e + 1]]:
			st.add_vertex(q - Vector3(0, -0.002, 0))
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	m.mesh = st.commit()
	_shells[kind] = m.mesh
	return root


## The cut through a weapon's mesh at height `y`: x its thickness, y (of the Rect2) its width along z. Empty: nothing there.
static func section(mi: MeshInstance3D, y: float) -> Rect2:
	return _cut(_edges(mi), y)


## The mesh's edges that go up, two points each (in a closed mesh every edge is met once each way).
static func _edges(mi: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mi == null or mi.mesh == null:
		return out
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = mi.transform * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for t in range(0, ix.size() - 2, 3):
			for e in 3:
				var a := v[ix[t + e]]
				var b := v[ix[t + (e + 1) % 3]]
				if a.y < b.y:
					out.append(a)
					out.append(b)
	return out


static func _cut(edges: PackedVector3Array, y: float) -> Rect2:
	var out := Rect2()
	var any := false
	for k in range(0, edges.size(), 2):
		var a := edges[k]
		if a.y >= y:
			continue
		var b := edges[k + 1]
		if b.y < y:
			continue
		var c := a.lerp(b, (y - a.y) / (b.y - a.y))
		if any:
			out = out.expand(Vector2(c.x, c.z))
		else:
			out = Rect2(c.x, c.z, 0.0, 0.0)
			any = true
	return out
