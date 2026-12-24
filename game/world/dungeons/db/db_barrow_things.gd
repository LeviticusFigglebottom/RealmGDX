class_name DbBarrowThings
extends Node3D
## Cloud DB (docs/cloud/db/HOME_SITE.md): what is laid out and drawn in dungeon slot 0 beside what its grammar built: the
## boss's high seat (stone, one walks round it) and the bundle that teaches his weakness. Plain shapes in the theme's
## tints. [NEEDS PC GPU REVIEW] their look.

const S := 1.0 / 16.0

var site: DbBarrow = null
var _tints := {}
var _mats := {}


func setup(p_site: DbBarrow, root: Node3D, visuals: bool) -> void:
	site = p_site
	name = "BarrowThings"
	_tints = DbBarrow.text().get("tints", {})
	root.add_child(self)
	var seat: Dictionary = site.found.seat
	if bool(seat.get("chair", false)):
		_chair(seat, visuals)
	var bl := site.boss_live()
	if visuals and bl != null and bl.points.has("record"):
		_bundle(site._stand_world(DbBarrow.HERE, bl.points["record"].cell as Vector3i))


func _mat(tint: String) -> StandardMaterial3D:
	if not _mats.has(tint):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.html(String(_tints.get(tint, "808080")))
		m.roughness = 0.95
		_mats[tint] = m
	return _mats[tint]


## All the boxes laid under `n` become one mesh, a surface a tint: a thing is one node, not a node a box (the scene's budget, P4-06).
## Called when the thing is whole; it is moved, turned and hidden by `n` afterwards.
static func joined(n: Node3D) -> MeshInstance3D:
	var by := {}                                  # material -> SurfaceTool
	for c: Node in n.get_children():
		var m := c as MeshInstance3D
		if m == null or not (m.mesh is BoxMesh):
			continue
		var mat: Material = m.material_override if m.material_override != null else (m.mesh as BoxMesh).material
		if not by.has(mat):
			by[mat] = SurfaceTool.new()
		(by[mat] as SurfaceTool).append_from(m.mesh, 0, m.transform)
		n.remove_child(m)
		m.queue_free()
	if by.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for mat: Material in by:
		(by[mat] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	var out := MeshInstance3D.new()
	out.name = "Joined"
	out.mesh = mesh
	out.layers |= InteriorView.BODY_LAYER
	n.add_child(out)
	return out


## A box of `size` voxels whose foot stands at `at` (voxels, under `under`).
func box(under: Node3D, at: Vector3, size: Vector3, tint: String, turn := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size * S
	b.material = _mat(tint)
	mi.mesh = b
	mi.position = (at + Vector3(0.0, size.y * 0.5, 0.0)) * S
	mi.rotation.y = turn
	mi.layers |= InteriorView.BODY_LAYER
	under.add_child(mi)
	return mi


## The high seat behind the place he waits at: its foot half a metre behind him, its back to the wall side.
func _chair(seat: Dictionary, visuals: bool) -> void:
	var body := StaticBody3D.new()
	body.name = "HighSeat"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var yaw := float(seat.yaw)
	body.global_position = site._stand_world(DbBarrow.HERE, seat.cell as Vector3i) - Vector3(sin(yaw), 0.0, cos(yaw)) * 0.95 - Vector3(0.0, 0.3 * S, 0.0)
	body.rotation.y = yaw
	for part: Array in [[Vector3(0.0, 0.0, 0.0), Vector3(15.0, 7.0, 11.0), "seat"], [Vector3(0.0, 0.0, -6.5), Vector3(17.0, 27.0, 3.0), "seat"],
			[Vector3(-7.0, 7.0, 0.0), Vector3(2.0, 5.0, 10.0), "seat_dark"], [Vector3(7.0, 7.0, 0.0), Vector3(2.0, 5.0, 10.0), "seat_dark"]]:
		var size: Vector3 = part[1]
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size * S
		cs.shape = sh
		cs.position = ((part[0] as Vector3) + Vector3(0.0, size.y * 0.5, 0.0)) * S
		body.add_child(cs)
		if visuals:
			box(body, part[0], size, part[2])


## The oilcloth bundle on the floor of the room before the hall.
func _bundle(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Record"
	add_child(n)
	n.global_position = at - Vector3(0.0, 0.3 * S, 0.0)
	n.rotation.y = 0.6
	box(n, Vector3.ZERO, Vector3(8.0, 2.5, 5.0), "bundle")
	box(n, Vector3(1.5, 0.0, 0.0), Vector3(0.7, 2.8, 5.3), "bundle_cord")
