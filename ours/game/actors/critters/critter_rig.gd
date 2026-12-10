class_name CritterRig
extends Node3D
## A rigged critter assembled from CritterModels' parts: one Node3D per part at its pivot, holding
## that part's mesh, parented as the model says. Behaviours pose it through part(name).

var voxel := 1.0 / 32.0
var _nodes: Dictionary = {}
var _rest: Dictionary = {}


func setup(model: Dictionary, mat: Material) -> CritterRig:
	voxel = model.voxel
	var pivots: Dictionary = {}
	for p: Dictionary in model.parts:
		pivots[p.name] = p.pivot
	for p: Dictionary in model.parts:
		var node := Node3D.new()
		node.name = String(p.name)
		var parent_pivot: Vector3 = pivots[p.parent] if p.parent != &"" else Vector3.ZERO
		node.position = (Vector3(p.pivot) - parent_pivot) * voxel
		var size: Vector3i = p.size
		var mesh := (p.vol as VoxelVolume).build_mesh(Vector2i.ZERO, Vector2i(size.x, size.z), voxel, Vector3(p.lo) - Vector3(p.pivot))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, mat)
		node.add_child(mi)
		(_nodes[p.parent] as Node3D if p.parent != &"" else self as Node3D).add_child(node)
		_nodes[p.name] = node
		_rest[p.name] = node.position
	return self


func part(part_name: StringName) -> Node3D:
	return _nodes.get(part_name)


func rest(part_name: StringName) -> Vector3:
	return _rest.get(part_name, Vector3.ZERO)
