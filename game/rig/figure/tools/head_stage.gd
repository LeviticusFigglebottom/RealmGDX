extends RefCounted
## Mesh arrays as triangles for an offline look: position, normal, linear colour; 9 floats a corner (the stage of heads that
## was here is face_dump.gd now).


static func add_tris(to: PackedFloat32Array, arr: Array, x: Transform3D) -> void:
	if arr.is_empty():
		return
	var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		var v := x * p[i]
		var m := x.basis * n[i]
		to.append_array([v.x, v.y, v.z, m.x, m.y, m.z, c[i].r, c[i].g, c[i].b])
