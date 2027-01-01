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
	return [at, seated(rig, item, place)] if at != null else []


static func sheathed(item: Node) -> bool:
	return String(item.get_meta(&"archetype", "")) in BLADES and not GearHolds.model(item) in NOT_SHEATHED


## Long things go across the back, short ones to the belt.
static func on_back(item: Node) -> bool:
	return int(item.get_meta(&"hands", 1)) >= 2 or String(item.get_meta(&"archetype", "")) in ["ash_spear", "halberd", "recurve_bow", "spell_staff", "bastard_longsword"] or GearHolds.model(item) == "javelin"


const PLACES: Array[StringName] = [&"arms_hip", &"arms_back", &"arms_hip_r", &"arms_back_l"]


## Hangs `away` (weapon nodes, put away; the rig takes them) on the body, one at the hip and one on the back, and the empty
## scabbard of `drawn`, the weapon in hand. Whatever hung there before is gone. Returns what it hung (the caller sets layers).
## What is in hand keeps its own place free, for when it is put away (VoxelRig._stow_step): another short weapon hangs at
## the right hip then, another long one crosses it on the back.
static func hang(rig: VoxelRig, away: Array, drawn: Node3D = null) -> Array[Node3D]:
	var out := _hang(rig, away, drawn)
	TickSmooth.carries_anew(rig.get_parent())
	rig.seat_board()                # what lay under it may be gone, or come
	return out


static func _hang(rig: VoxelRig, away: Array, drawn: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for place in PLACES:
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
	var second: Node3D = null
	var crossed: Node3D = null
	if drawn != null and is_instance_valid(drawn):
		if sheathed(drawn):
			shell = _scabbard(drawn)
		if on_back(drawn):
			crossed = back
			back = shell
		else:
			second = hip
			hip = shell
	for row: Array in [[hip, &"arms_hip"], [back, &"arms_back"], [second, &"arms_hip_r"], [crossed, &"arms_back_l"]]:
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
		if it == shell:
			shell.set_meta(&"lies_as", _lie(drawn, row[1]))
			var steel := drawn.get_node_or_null(^"Mesh") as MeshInstance3D
			if steel != null and steel.mesh != null:
				shell.set_meta(&"seat_with", [steel.mesh, steel.transform])
		it.transform = seated(rig, it, row[1])
		out.append(it)
	return out


static var string_off := 0.0          # radians the string stands off his back. Flat: at 0.30 a shield over the bow leant a foot off him (planted: test_board_air)
const CROSSED_M := 0.045           # what crosses another on the back lies over it


## How it lies at `place`, in the place's axes, against the body as it is drawn (GearSeat).
static func seated(rig: VoxelRig, it: Node3D, place: StringName) -> Transform3D:
	var at := _place(rig, place)
	var lie := _lie(it, place)
	if it.has_meta(&"lies_as"):                       # an empty scabbard lies as its sword would in it
		lie = it.get_meta(&"lies_as")
	if at == null:
		return lie
	if place == &"arms_hip" and _tall_board(rig):     # its point would stand in the lower left edge of the board: it hangs closer to his leg
		lie = Transform3D(Basis(Vector3.RIGHT, -by_board), Vector3.ZERO) * lie
	var here := Transform3D(Basis.IDENTITY, at.get_meta(&"seat", at.position))
	var on_hip := String(place).begins_with("arms_hip")
	var out := Vector3.BACK * -1.0 if not on_hip else Vector3(-1.0 if place == &"arms_hip_r" else 1.0, 0.0, 0.0)
	var between := _board(rig) if lies_flat(it) else []
	var got := GearSeat.against(rig, &"hips" if on_hip else &"torso", it,
		here * lie, out, here.origin, CROSSED_M if place == &"arms_back_l" else 0.0, 0.35, 0.0 if on_hip else 0.35, GearSeat.SINK if on_hip else -0.05, between)      # (at the hip its foot does not swing in behind the thigh: that comes back)
	if not on_hip:
		for i in 3:                       # (moved over it lies on another part of him, and leans otherwise)
			var by := _off_head(rig, it, got)
			if by.length() < 0.004:
				break
			lie.origin += by
			got = GearSeat.against(rig, &"torso", it, here * lie, out, here.origin, CROSSED_M if place == &"arms_back_l" else 0.0, 0.35, 0.35, -0.05, between)
	return here.inverse() * got


## Another body under them (a coat put on, the sculpture come): everything that hangs is laid anew.
static func reseat(rig: VoxelRig, places := PLACES) -> void:
	for place in places:
		var at := rig.sockets.get(place) as Node3D
		if at != null and is_instance_valid(at):
			for it in at.get_children():
				if it is Node3D and not it.is_queued_for_deletion():
					(it as Node3D).transform = seated(rig, it as Node3D, place)
	for pair: Array in [[&"stow_hip", &"arms_hip"], [&"stow_back", &"arms_back"]]:
		var at := rig.sockets.get(pair[0]) as Node3D if pair[1] in places else null
		if at != null and is_instance_valid(at):
			var beside := rig.sockets.get(pair[1]) as Node3D
			var empty := beside.find_child("Scabbard*", false, false) as Node3D if beside != null else null
			for it in at.get_children():
				(it as Node3D).transform = empty.transform if empty != null else seated(rig, it as Node3D, pair[1])


## A crossbow is no long thing: its lath is as wide as its stock is long, and it stands along the way it shoots. It lies flat on
## him, the lath to his back and the grip away from him; and over a board, not under it, where its grip held the board a foot off.
static func lies_flat(it: Node) -> bool:
	return flat_crossbow and GearHolds.model(it) == "crossbow"


static var flat_crossbow := true           # (false: a planted fault, test_gear_on_back)


static var by_board := 0.5236              # radians (0: a planted fault, test_board_air)

static func _tall_board(rig: VoxelRig) -> bool:
	return _board(rig).any(func(row: Array) -> bool: return String(row[0].get_meta(&"shield_kind", "")) in ["kite_shield", "heater_shield", "tower_shield"])


## The board slung on his back, as on_his_back.
static func _board(rig: VoxelRig) -> Array:
	var at := rig.sockets.get(&"shield_back") as Node3D
	var out := []
	if at != null and is_instance_valid(at):
		for it: Node3D in at.get_children():
			out.append([it, Transform3D(at.get_meta(&"turned", Basis(Vector3.UP, PI)), at.get_meta(&"seat", at.position)) * it.transform])
	return out


## What hangs across his back already, each [thing, where in the trunk's space]: a shield is slung over it.
static func on_his_back(rig: VoxelRig) -> Array:
	var out := []
	for place: StringName in [&"arms_back", &"stow_back", &"arms_back_l"]:
		var at := rig.sockets.get(place) as Node3D
		if at != null and is_instance_valid(at):
			for it: Node3D in at.get_children():
				if not it.is_queued_for_deletion() and not lies_flat(it):
					out.append([it, Transform3D(Basis.IDENTITY, at.get_meta(&"seat", at.position)) * it.transform])
	return out


## Nothing on the back stands within a hand of his head and neck: what would is moved over to the side it leans to, and down.
const OFF_HEAD_M := 0.06


static func _off_head(rig: VoxelRig, it: Node3D, lie: Transform3D) -> Vector3:
	var mi := rig.meshes.get(&"head") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return Vector3.ZERO
	var joint: Vector3 = rig.rest[&"head"]
	var box := mi.mesh.get_aabb()
	var room := maxf(box.size.x, box.size.z) * 0.5 + OFF_HEAD_M
	var mid := Vector2(joint.x + box.get_center().x, joint.z + box.get_center().z)
	var high := PackedVector3Array()
	for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null:
			var x := lie * GearSeat._within(it, m)
			for v: Vector3 in m.mesh.get_faces():
				var p := x * v
				if p.y > joint.y - 0.12:
					high.append(p)
	var also: Array = it.get_meta(&"seat_with", [])      # the sword that is out of this scabbard comes back to it
	if not also.is_empty():
		for v: Vector3 in (also[0] as Mesh).get_faces():
			var p := lie * ((also[1] as Transform3D) * v)
			if p.y > joint.y - 0.12:
				high.append(p)
	if high.is_empty():
		return Vector3.ZERO
	# All of it goes over to one side, the one its head leans to; the lower it hangs the less it must, so the two are weighed.
	var top := high[0]
	for p in high:
		if p.y > top.y:
			top = p
	var side := 1.0 if top.x >= mid.x else -1.0
	var by := Vector3.ZERO
	var least := INF
	for i in 13:
		var drop := i * 0.025
		var over := 0.0
		for p in high:
			if p.y - drop > joint.y - 0.04 and absf(p.z - mid.y) < room:
				over = maxf(over, sqrt(room * room - (p.z - mid.y) * (p.z - mid.y)) - side * (p.x - mid.x))
		if over + drop * 0.7 < least:
			least = over + drop * 0.7
			by = Vector3(side * over, -drop, 0.0)
	return by


## The hip's left, a little before the middle: the hilt forward, the point down and back behind the leg. The back's middle:
## the hilt over the right shoulder, the point down to the left.
static func _place(rig: VoxelRig, name: StringName) -> Node3D:
	var have := rig.sockets.get(name) as Node3D
	if have != null and is_instance_valid(have):
		return have
	var on_hip := String(name).begins_with("arms_hip")
	var bone: StringName = &"hips" if on_hip else &"torso"
	var m := rig.meshes.get(bone) as MeshInstance3D
	if m == null or m.mesh == null or not rig.bones.has(bone):
		return null
	var box := m.mesh.get_aabb()
	var n := Node3D.new()
	n.name = String(name)
	n.position = Vector3(box.end.x + 0.35 * S if name == &"arms_hip" else box.position.x - 0.35 * S, maxf(box.end.y - 0.6 * S, BELT * S), box.get_center().z + 0.9 * S) if on_hip else Vector3(box.get_center().x, box.get_center().y + 0.5 * S, box.position.z - 0.55 * S)
	n.set_meta(&"seat", n.position)
	(rig.bones[bone] as Node3D).add_child(n)
	rig.sockets[name] = n
	return n


static var slant_long := 0.7          # the longest arms: so much to the side for each metre down
const BELT := 1.5                  # units over the hips' joint: the lower edge of the belt, where a scabbard's mouth hangs
const HANGS_BACK := 0.7854            # radians
const HANGS := Vector3(0.0, -0.7071, -0.7071)     # the way a scabbard hangs from it: down, the point back (45 degrees: the pommel is under his ribs)


## In the socket's axes (the body's: x + his left, z + ahead). An item's own axis is its +Y, its flat faces +X.
static func _lie(it: Node3D, name: StringName) -> Transform3D:
	var tip := _tip(it)
	if name == &"arms_hip" or name == &"arms_hip_r":
		var down := HANGS
		if it.has_node("Scabbard") or it.name == "Scabbard" or sheathed(it):
			var b := _along(down, Vector3.RIGHT)
			var mouth := it.get_node_or_null(^"Base") as Node3D
			return Transform3D(b, -b.y * ((mouth.position.y if mouth != null else 0.12) - 0.07))      # the guard at the belt
		# a haft is thrust through a ring: the head stays above the belt, the end hangs by his leg
		var h := _along(-down, Vector3.RIGHT)
		return Transform3D(h, Vector3(0.03, 0.05, 0.0) - h.y * (tip - 0.10))
	if lies_flat(it):
		var ahead := Vector3(-CROSSBOW_LEAN, 1.0, 0.0).normalized()          # its nose up behind his right shoulder
		var on := Basis(Vector3.BACK.cross(ahead), Vector3.BACK, ahead)
		var box := _box(it)
		return Transform3D(on, -(on.z * box.get_center().z) - Vector3(0.0, CROSSBOW_LOW, box.end.y))
	# across the back, the middle of it on the middle of him; what is longer than he can carry slantwise stands steeper
	var steep := clampf((tip - 0.8) / 1.2, 0.0, 1.0)
	var up := String(it.get_meta(&"archetype", "")) in ["ash_spear", "halberd", "great_dane_axe", "lucerne_warhammer", "spell_staff", "recurve_bow"] or GearHolds.model(it) == "javelin"
	var way := Vector3(lerpf(0.62, slant_long, steep), -1.0, 0.0).normalized()        # the point down to his left ...
	if up:
		way = Vector3(-way.x, -way.y, 0.0)                                       # ... or a head up behind his right shoulder
	if name == &"arms_back_l":
		way.x = -way.x
	var bk := _along(way, Vector3.FORWARD)
	if String(it.get_meta(&"archetype", "")) == "recurve_bow":      # flat on his back, the stave and its string
		bk = bk * Basis(Vector3.UP, string_off * signf(_box(it).get_center().z))
	var mid := _middle(it)
	return Transform3D(bk, -(bk.y * mid) + Vector3(0.0, 0.1 if up else 0.0, 0.0))


## A basis whose +Y is `y` and whose +X (the flat of a blade) looks as nearly as it can to `flat`.
static func _along(y: Vector3, flat: Vector3) -> Basis:
	var x := (flat - y * flat.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


const CROSSBOW_LEAN := 0.25
const CROSSBOW_LOW := 0.12            # m under the middle of his back: the lath clear of an elbow that draws a bow


static func _tip(it: Node3D) -> float:
	var t := it.get_node_or_null("Tip") as Node3D
	return t.position.y if t != null else 0.8


static func _middle(it: Node3D) -> float:
	var box := _box(it)
	return box.get_center().y if box.size.y > 0.05 else _tip(it) * 0.5


static func _box(it: Node3D) -> AABB:
	var mi := it.get_node_or_null("Mesh") as MeshInstance3D
	return mi.transform * mi.mesh.get_aabb() if mi != null and mi.mesh != null else AABB()


## All of it, straps too, in its own space: measured once.
static func box_of(it: Node3D) -> AABB:
	if not it.has_meta(&"box"):
		var box := AABB()
		var inv := it.global_transform.affine_inverse()
		for mi: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null and mi.is_inside_tree():
				var b := inv * mi.global_transform * mi.mesh.get_aabb()
				box = b if box.size == Vector3.ZERO else box.merge(b)
		it.set_meta(&"box", box)
	return it.get_meta(&"box")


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
		if not on_back(blade):
			root.add_child(_frog(m.mesh.get_meta(&"mouth")))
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
	m.mesh.set_meta(&"mouth", [y0, z_lo[1], z_hi[1], thick[1]])
	_shells[kind] = m.mesh
	if not on_back(blade):
		root.add_child(_frog(m.mesh.get_meta(&"mouth")))
	return root


## What joins a scabbard to the belt: a band round its mouth, and a strap from a hand down it, back and up to the belt (its
## axes: +Y down the blade, +Z back and up, -X to the body).
static func _frog(mouth: Array) -> MeshInstance3D:
	var y0: float = mouth[0]
	var lo: float = mouth[1]
	var hi: float = mouth[2]
	var t: float = mouth[3]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band: Vector2 in [Vector2(0.025, 0.065), Vector2(0.150, 0.180)]:
		var ring: Array[Vector2] = [Vector2(-t, lo) + Vector2(-0.005, -0.005), Vector2(t + 0.005, lo - 0.005), Vector2(t + 0.005, hi + 0.005), Vector2(-t - 0.005, hi + 0.005)]
		for i in 4:
			var a := ring[i]
			var b := ring[(i + 1) % 4]
			_leaf(st, [Vector3(a.x, y0 + band.x, a.y), Vector3(b.x, y0 + band.x, b.y), Vector3(b.x, y0 + band.y, b.y), Vector3(a.x, y0 + band.y, a.y)], LEATHER)
	var on := Vector3(-t - 0.004, y0 + 0.165, hi)
	var belt := on + Vector3(-0.030, -0.080, 0.110)
	var wide := Vector3(0.0, 0.012, 0.012)
	_leaf(st, [on - wide, belt - wide, belt + wide, on + wide], LEATHER)
	_leaf(st, [on - wide + Vector3(0.006, 0, 0), belt - wide + Vector3(0.006, 0, 0), belt + wide + Vector3(0.006, 0, 0), on + wide + Vector3(0.006, 0, 0)], LEATHER)
	# ... and the loop at the mouth, up over the belt
	var up := Vector3(-t - 0.004, y0 + 0.045, (lo + hi) * 0.5)
	_leaf(st, [up + Vector3(0, 0, -0.018), up + Vector3(-0.006, -0.085, -0.018), up + Vector3(-0.006, -0.085, 0.018), up + Vector3(0, 0, 0.018)], LEATHER)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var m := MeshInstance3D.new()
	m.name = "Frog"
	m.mesh = st.commit()
	return m


static func _leaf(st: SurfaceTool, q: Array[Vector3], c: Color) -> void:
	st.set_color(c)
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(q[i])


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
