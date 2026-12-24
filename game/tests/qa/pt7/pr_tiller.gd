extends SceneTree
## Which way does a crossbow point in its own axes? The boxes of its drawn meshes, in the weapon's space, and its marks.
func _initialize() -> void:
	for m: String in ["crossbow", "longbow", "arming_sword"]:
		var n := GearHolds.make(m, "steel")
		root.add_child(n)
		print("[tiller] %s: Tip %s, children %s" % [m, str((n.get_node_or_null("Tip") as Node3D).position) if n.get_node_or_null("Tip") != null else "-", str(n.get_children().map(func(c: Node) -> String: return "%s %s" % [c.name, str((c as Node3D).position) if c is Node3D else ""]))])
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var t := n.global_transform.affine_inverse() * mi.global_transform
			var b := t * mi.get_aabb()
			print("[tiller]    %s from %s to %s" % [mi.name, str(b.position.snappedf(0.01)), str(b.end.snappedf(0.01))])
	quit(0)
