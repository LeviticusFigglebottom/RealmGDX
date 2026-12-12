class_name WeaponKit
extends RefCounted
## Voxel weapons for the two M2 families and their numbers. A weapon is a Node3D held in a hand socket:
## the grip at its origin, the blade or haft along +z (the fist's thumb side), the striking edge toward -y.
## Markers: "Base" and "Tip" (the hitting segment, swept by HitSweeper), "GripL" (where a two-handed
## weapon's left hand goes).

const S := 1.0 / 16.0

## Per family: the spike's damage (light, heavy; the live numbers come from CombatRules over
## data/combat), knockback m/s (light, heavy), sweep radius (m), whether a heavy breaks a block
## (movesets families.<f>.heavy.guard_break).
const FAMILY := {
	&"blade": {light = 18.0, heavy = 32.0, knock = [1.2, 2.6], radius = 0.05, guard_break = false},
	&"heavy": {light = 26.0, heavy = 45.0, knock = [2.0, 3.8], radius = 0.08, guard_break = true},
	&"fist": {light = 6.0, heavy = 10.0, knock = [1.0, 2.0], radius = 0.07, guard_break = false},
}
const SHOVE := {damage = 2.0, knock = 3.4, reach = 0.55, radius = 0.28}


static func make(family: StringName, mat: Material, glow: Material) -> Node3D:
	var pal := VoxelPalette.new(&"people")
	var root := Node3D.new()
	root.name = "Weapon_" + String(family)
	var v: VoxelVolume
	var grip_z := 0
	var hit_from := 0
	var hit_to := 0
	var grip_l := 0
	if family == &"heavy":
		# A woodsman's great axe: a long ash haft, an iron head with a bright bevelled edge (toward -y).
		v = VoxelVolume.new()
		v.create(Vector3i(5, 12, 28))
		pal.apply_to(v)
		for z in range(0, 27):
			v.set_voxel(2, 6, z, pal.groups[&"wood"][2 if z % 5 == 0 else 0])
			if z < 22:
				v.set_voxel(2, 7, z, pal.groups[&"wood"][1])
		for z in [3, 4, 5]:
			v.set_voxel(2, 6, z, pal.groups[&"leather"][1])       # the grip wrap
			v.set_voxel(2, 7, z, pal.groups[&"leather"][2])
		v.set_voxel(2, 6, 0, pal.groups[&"brass"][1])
		for z in range(20, 27):                                    # the head: socket and blade
			for x in range(1, 4):
				v.set_voxel(x, 7, z, pal.groups[&"iron"][1])
				v.set_voxel(x, 8, z, pal.groups[&"iron"][0])
			var reach := 6 if z >= 21 and z <= 25 else (4 if z >= 20 else 3)
			for y in range(6 - reach + 2, 6):
				v.set_voxel(2, y, z, pal.groups[&"grey"][0 if y > 3 else 1])
				if y < 4:
					v.set_voxel(1, y, z, pal.groups[&"grey"][2])
					v.set_voxel(3, y, z, pal.groups[&"grey"][2])
			v.set_voxel(2, 6 - reach + 1, z, pal.groups[&"beard"][1])  # the bright edge
		grip_z = 4
		hit_from = 18
		hit_to = 27
		grip_l = 8
	else:
		# An arming sword: leather grip, brass guard and pommel, a fullered grey blade with a bright edge.
		v = VoxelVolume.new()
		v.create(Vector3i(7, 4, 21))
		pal.apply_to(v)
		v.set_voxel(3, 1, 0, pal.groups[&"brass"][1])             # pommel
		v.set_voxel(3, 2, 0, pal.groups[&"brass"][2])
		for z in range(1, 4):
			v.set_voxel(3, 1, z, pal.groups[&"leather"][1 + z % 2])
		for x in range(1, 6):
			v.set_voxel(x, 1, 4, pal.groups[&"brass"][1 if x == 3 else 0])
		v.set_voxel(3, 2, 4, pal.groups[&"brass"][2])
		for z in range(5, 20):
			v.set_voxel(3, 1, z, pal.groups[&"grey"][1 if z % 4 else 2])  # fuller
			v.set_voxel(3, 2, z, pal.groups[&"grey"][0])
			v.set_voxel(3, 0, z, pal.groups[&"beard"][1])             # edge catches the light
		v.set_voxel(3, 1, 20, pal.groups[&"beard"][2])
		grip_z = 2
		hit_from = 6
		hit_to = 20
	var sz := v.get_size()
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var axis_y := 7.0 if family == &"heavy" else 1.5
	mi.mesh = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3(-sz.x / 2.0, -axis_y, -grip_z - 0.5))
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, glow if mi.mesh.surface_get_name(i) == "glow" else mat)
	root.add_child(mi)
	if family == &"heavy":
		# The axe cuts with its head, not the haft: the hitting segment runs diagonally across the head from
		# the socket on the haft to the far corner of the bright edge (6 voxels below the haft axis), so a
		# swing registers when the head (not the wood behind it) reaches the target.
		_marker(root, "Base", Vector3(0, 0, (hit_from + 1 - grip_z) * S))
		_marker(root, "Tip", Vector3(0, -5.0 * S, (hit_to - 1 - grip_z) * S))
	else:
		_marker(root, "Base", Vector3(0, 0, (hit_from - grip_z) * S))
		_marker(root, "Tip", Vector3(0, 0, (hit_to - grip_z) * S))
	if grip_l > 0:
		_marker(root, "GripL", Vector3(0, 0, (grip_l - grip_z) * S))
	root.set_meta(&"family", family)
	return root


static func _marker(root: Node3D, n: String, p: Vector3) -> void:
	var m := Node3D.new()
	m.name = n
	m.position = p
	root.add_child(m)
