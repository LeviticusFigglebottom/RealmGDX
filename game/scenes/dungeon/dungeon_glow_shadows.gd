extends RefCounted
## Scenes lane: a part drawn with a glowing material (runes, gem sockets, warding glyphs) casts no shadow. Such a
## part is lit by itself and sits on the stone it is set in, so its shadow could not be seen; under the vault's
## shadowed lamps each one was a draw call in every cube face it fell in (the altar's three rune rings were 18).
## Runs after PropBaker.bake_owned (on the merged "BakedShared" meshes and any glowing part left as it is).

const MIN_ENERGY := 0.3


static func off(root: Node) -> int:
	var n := 0
	if root == null:
		return 0
	for c: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		if _glows(mi):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n += 1
	return n


## Every surface draws with an emissive StandardMaterial3D.
static func _glows(mi: MeshInstance3D) -> bool:
	var count := mi.mesh.get_surface_count()
	if count == 0:
		return false
	for i in count:
		var m: Material = mi.material_override
		if m == null:
			m = mi.get_surface_override_material(i)
		if m == null:
			m = mi.mesh.surface_get_material(i)
		var sm := m as StandardMaterial3D
		if sm == null or not sm.emission_enabled or sm.emission_energy_multiplier < MIN_ENERGY:
			return false
	return true
