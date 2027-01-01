extends SceneTree
## The stones of a field wall (FieldWall, by VoxelCraft.boundary_piece).
##   FW1 every kind and variant: its faces look outwards (the renderer's winding and the normal agree with it), within 260 triangles
##   FW2 it stands as high as the body that stops a man there (0.9 m, VoxelOverworld.boundary_pick) and no more than 0.35 m over it, its
##       foot is in the ground, and it stands round its cell's middle, as its
##       body does, and reaches both ends of the cell in x and in z: the run may go either way
##   FW3 no two variants are the same wall, and the same variant is the same wall again
##   planted: a wall turned inside out is caught by FW1
## godot --headless --path game --script res://world/grammar/tests/test_field_wall.gd

const Craft := preload("res://world/grammar/voxel_craft.gd")

var _pass := 0
var _fail := 0


func _ok(ok: bool, label: String, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", label, "" if detail == "" else "  [%s]" % detail])
	_pass += int(ok)
	_fail += int(not ok)


func _initialize() -> void:
	_run.call_deferred()


## Triangles whose winding and normal do not agree.
static func _inside_out(a: Array) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bad := 0
	for t in range(0, ix.size(), 3):
		var c := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]])      # the front is wound clockwise
		bad += int(c.dot(n[ix[t]]) > -0.0)
	return bad


func _run() -> void:
	var craft := Craft.new()
	var seen := {}
	var turned := 0
	var most := 0
	var tall := Vector2(INF, -INF)
	var bad: Array[String] = []
	for kind: String in ["wall", "wall_cap", "dry_wall", "dry_wall_cap"]:
		for i in 6:
			var a := craft.boundary_piece(kind, i)
			turned += _inside_out(a)
			most = maxi(most, (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var box := AABB(v[0], Vector3.ZERO)
			for p in v:
				box = box.expand(p)
			tall = Vector2(minf(tall.x, box.end.y), maxf(tall.y, box.end.y))
			if box.position.y > -0.05 or box.position.x > -0.25 or box.position.z > -0.25 or box.end.x < 0.25 or box.end.z < 0.25 or Vector2(box.get_center().x, box.get_center().z).length() > 0.03 or (v.size() != (a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size()):
				bad.append("%s %d %s" % [kind, i, box])
			seen[hash([v, a[Mesh.ARRAY_COLOR]])] = true
	_ok(turned == 0 and most <= 260, "FW1 every stone looks outwards", "%d turned, %d triangles at most" % [turned, most])
	_ok(bad.is_empty() and tall.x >= 0.9 and tall.y <= 1.25, "FW2 as high as what stops a man, its foot in the ground, from end to end of its cell", "%.2f to %.2f m %s" % [tall.x, tall.y, bad])
	_ok(seen.size() == 24 and hash(Craft.new().boundary_piece("wall", 2)[Mesh.ARRAY_VERTEX]) == hash(craft.boundary_piece("wall", 2)[Mesh.ARRAY_VERTEX]), "FW3 each its own wall, and the same again", "%d walls" % seen.size())
	var out: Array = craft.boundary_piece("wall", 1).duplicate(true)
	var back: PackedInt32Array = out[Mesh.ARRAY_INDEX]
	back.reverse()
	out[Mesh.ARRAY_INDEX] = back
	_ok(_inside_out(out) > 0, "FW1 planted: a wall turned inside out is caught")
	print("SUMMARY: %d/%d PASS" % [_pass, _pass + _fail])
	quit(0 if _fail == 0 else 1)
