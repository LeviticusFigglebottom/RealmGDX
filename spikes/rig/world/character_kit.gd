class_name CharacterKit
extends RefCounted
## Shared tools for building voxel characters in parts (body, head, hands): shaded ellipsoids and
## capsules with Barony-style form shading (lit from above, front and left; shades light -> dark).
## A builder fills `body`, `head` and optionally `hands`, then hands its parts() to a VoxelNpc.
##
## Every builder draws from an NpcLook. Group arguments below are *roles*: the look's `slots` map a
## role to a palette group (a missing role is the group of that name), so a look can recolour a figure
## along curated ramps without touching the sculpting code. Each builder's reference look
## (`_reference_look()`) is the identity on the original groups, so the reference figures are unchanged.

const LIGHT := Vector3(-0.35, 0.75, 0.55)

var pal: VoxelPalette
var look: NpcLook


func _init(palette: VoxelPalette, npc_look: NpcLook = null) -> void:
	pal = palette
	look = npc_look if npc_look != null else _reference_look()


## The look this builder reproduces when none is given. Override in each character.
func _reference_look() -> NpcLook:
	return NpcLook.new()


## The palette group a role resolves to.
func _r(role: StringName) -> StringName:
	return look.slots.get(role, role)


## Everything a VoxelNpc needs. Override in each character.
func parts() -> Dictionary:
	return {}


func new_volume(size: Vector3i) -> VoxelVolume:
	var v := VoxelVolume.new()
	v.create(size)
	pal.apply_to(v)
	return v


func _shade(n: Vector3, group: StringName) -> int:
	var d := n.normalized().dot(LIGHT.normalized())
	var s := 0 if d > 0.5 else (1 if d > 0.1 else (2 if d > -0.3 else 3))
	return mini(s, (pal.groups[_r(group)] as Array).size() - 1)


func _px(v: VoxelVolume, x: int, y: int, z: int, group: StringName, shade: int) -> void:
	var g: Array = pal.groups[_r(group)]
	v.set_voxel(x, y, z, g[clampi(shade, 0, g.size() - 1)])


func _is(v: VoxelVolume, x: int, y: int, z: int, group: StringName) -> bool:
	return (pal.groups[_r(group)] as Array).has(v.get_voxel(x, y, z))


## Shaded ellipsoid; `keep` (optional) decides per voxel: keep.call(x, y, z, n) -> bool.
func _ell(v: VoxelVolume, c: Vector3, r: Vector3, group: StringName, keep := Callable()) -> void:
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		for z in range(floori(c.z - r.z), ceili(c.z + r.z) + 1):
			for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
				var n := Vector3((x + 0.5 - c.x) / r.x, (y + 0.5 - c.y) / r.y, (z + 0.5 - c.z) / r.z)
				if n.length() > 1.0:
					continue
				if keep.is_valid() and not keep.call(x, y, z, n):
					continue
				_px(v, x, y, z, group, _shade(n, group))


## Shaded capsule from a to b (radius ra at a, rb at b).
func _limb(v: VoxelVolume, a: Vector3, b: Vector3, ra: float, rb: float, group: StringName) -> void:
	var r := maxf(ra, rb) + 1.0
	var ab := b - a
	for y in range(floori(minf(a.y, b.y) - r), ceili(maxf(a.y, b.y) + r)):
		for z in range(floori(minf(a.z, b.z) - r), ceili(maxf(a.z, b.z) + r)):
			for x in range(floori(minf(a.x, b.x) - r), ceili(maxf(a.x, b.x) + r)):
				var p := Vector3(x + 0.5, y + 0.5, z + 0.5)
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
				var q := a + ab * t
				if p.distance_to(q) <= lerpf(ra, rb, t):
					_px(v, x, y, z, group, _shade(p - q, group))
