extends SceneTree
## godot --headless --fixed-fps 60 --path game --script res://world/nature/tests/test_probe_mats.gd
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Rock := preload("res://world/nature/falls_rock.gd")
func _initialize() -> void:
	var b := ValleyLandscapeBuilder.new()
	b.prepare(1)
	var f: VoxelTerrainField = b.voxel_field
	var nodes := f.collision_heights()
	var a: Array = Rock.build(nodes)["arrays"]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c: Variant = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	print("FAIL-LIST ROCK colour %s; triangles near" % MeshCol(f))
	var told := 0
	var cells := {}
	for t in range(0, ix.size(), 3):
		var p := [v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]]
		var mid: Vector3 = (p[0] + p[1] + p[2]) / 3.0
		if mid.x < -74.0 or mid.x > -62.0 or mid.z < -170.0 or mid.z > -161.0:
			continue
		for j in 28:
			for i in 48:
				var q := Vector2(-73.875 + 0.25 * i, -168.875 + 0.25 * j)
				var A := Vector2(p[0].x, p[0].z)
				var B := Vector2(p[1].x, p[1].z)
				var C := Vector2(p[2].x, p[2].z)
				var d := (B - A).cross(C - A)
				if absf(d) < 1e-6:
					continue
				var s := (q - A).cross(C - A) / d
				var u := (B - A).cross(q - A) / d
				if s < 0.0 or u < 0.0 or s + u > 1.0:
					continue
				var y: float = p[0].y + s * (p[1].y - p[0].y) + u * (p[2].y - p[0].y)
				var k := j * 48 + i
				if not cells.has(k) or y > float(cells[k][0]):
					cells[k] = [y, n[ix[t]].y, uv[ix[t]], c[ix[t]] if c != null else null, t]
	for j in 28:
		var row := ""
		for i in 48:
			var q := Vector2(-73.875 + 0.25 * i, -168.875 + 0.25 * j)
			var g := Rock._at(nodes, q.x, q.y)
			var k := j * 48 + i
			row += "    ." if not cells.has(k) else " %+.1f" % (float(cells[k][0]) - g)
		print("FAIL-LIST z%.2f rock over ground:%s" % [-168.875 + 0.25 * j, row])
	for q: Vector2 in [Vector2(-69.875, -166.375), Vector2(-68.875, -166.375), Vector2(-67.875, -165.875), Vector2(-66.875, -165.875), Vector2(-68.375, -165.375), Vector2(-67.125, -165.125)]:
		var k := int(round((q.y + 168.875) * 4.0)) * 48 + int(round((q.x + 73.875) * 4.0))
		var ci := int(floor((q.x - f.x0) * 4.0)); var cj := int(floor((q.y - f.z0) * 4.0))
		print("FAIL-LIST at %s ground %.2f as drawn %.2f mat %d, rock %s" % [q, Rock._at(nodes, q.x, q.y), f.surface_at(q.x, q.y), f.cell_m(ci, cj), cells.get(k)])
	quit(1)
func MeshCol(_f: Variant) -> String:
	return ""
