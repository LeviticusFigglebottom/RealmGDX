class_name WeaponKit
extends RefCounted
## Weapons and shields bridge: family numbers, and builders that hand out the voxel gear (VoxelGear).
##
## A weapon is a Node3D held in a hand socket: the grip at its origin, the blade or haft along +z
## (the fist's thumb side), and the striking edge toward -y.
## Markers:
##   - "Base" / "Tip" (legacy HitSweeper / RigActor / ViewModel sweep segment)
##   - "BaseSocket" / "TipSocket" (Phase 6A WeaponTrailVfx & melee sweep sockets)
##   - "GripL" (off-hand left grip point on two-handed / 1.5-handed weapons)
##   - "Mesh" (the single-surface voxel MeshInstance3D)

const S := 1.0 / 16.0

## Per family: spike damage (light, heavy; live numbers come from CombatRules over data/combat),
## knockback m/s (light, heavy), sweep radius (m), and whether a heavy breaks a weapon block.
## Knockback is sized to the voxel weapons' reach (data/combat/profiles.json knockback_doc): a blow moves a
## standing target about 0.19 m per m/s, and a heavy landed from 80% of reach must leave the target inside
## reach of the next swing from the same spot (moved <= 0.2 x reach + 0.15 m). Measured by
## combat/tests/measure_weapon_reach.gd.
const FAMILY := {
	&"blade": {light = 18.0, heavy = 32.0, knock = [1.0, 2.0], radius = 0.05, guard_break = false},
	&"heavy": {light = 26.0, heavy = 45.0, knock = [1.4, 2.2], radius = 0.08, guard_break = true},
	&"fist": {light = 6.0, heavy = 10.0, knock = [0.8, 1.6], radius = 0.07, guard_break = false},
	&"short": {light = 11.0, heavy = 20.0, knock = [0.7, 1.5], radius = 0.04, guard_break = false},
	&"blunt": {light = 19.0, heavy = 36.0, knock = [1.3, 2.2], radius = 0.07, guard_break = true},
	&"polearm": {light = 20.0, heavy = 36.0, knock = [1.2, 2.0], radius = 0.06, guard_break = false},
	&"ranged": {light = 14.0, heavy = 26.0, knock = [0.9, 1.8], radius = 0.05, guard_break = false},
	&"magic": {light = 16.0, heavy = 30.0, knock = [1.4, 2.8], radius = 0.06, guard_break = false},
	&"shield": {light = 8.0, heavy = 14.0, knock = [2.2, 3.6], radius = 0.12, guard_break = false},
}
const SHOVE := {damage = 2.0, knock = 3.4, reach = 0.55, radius = 0.28}

const FAMILY_DEFAULT_ARCHETYPE := {
	&"blade": "arming_sword",
	&"heavy": "great_dane_axe",
	&"short": "rondel_dagger",
	&"blunt": "flanged_mace",
	&"polearm": "ash_spear",
	&"ranged": "recurve_bow",
	&"magic": "spell_staff",
}


## Backward-compatible weapon builder used by RigActor, ViewModel, and legacy combat tests.
## Delegates to WeaponMeshFactory (voxel gear); the socket names ("Base", "Tip", "BaseSocket", "TipSocket",
## "GripL", "Mesh") are kept. The materials are ignored: gear uses the one shared rig material.
static func make(family: StringName, _mat: Material = null, _glow: Material = null) -> Node3D:
	var fam_str := String(family).strip_edges().to_lower()
	var arch: String
	if WeaponMeshFactory.is_valid_archetype(fam_str):
		arch = fam_str
	elif FAMILY_DEFAULT_ARCHETYPE.has(family):
		arch = String(FAMILY_DEFAULT_ARCHETYPE[family])
	else:
		arch = "great_dane_axe" if family == &"heavy" else "arming_sword"

	var root := WeaponMeshFactory.build_weapon(arch, "steel")
	root.name = "Weapon_" + String(family)
	root.set_meta(&"family", family)
	return root


## Builds any of the 12 weapon archetypes in the chosen material tier
## ("iron", "steel", "bronze", "silvered", "masterwork_gilt").
static func make_archetype(archetype: String, material_tier: String = "steel") -> Node3D:
	return WeaponMeshFactory.build_weapon(archetype, material_tier)


## Builds any of the 3 off-hand shields ("buckler", "kite_shield", "heater_shield").
static func make_shield(shield_kind: String, material_tier: String = "steel") -> Node3D:
	return WeaponMeshFactory.build_shield(shield_kind, material_tier)


## Lists all 12 playable weapon archetype identifiers.
static func list_archetypes() -> Array[String]:
	return WeaponMeshFactory.list_archetypes()


## Lists all 3 off-hand shield identifiers.
static func list_shields() -> Array[String]:
	return WeaponMeshFactory.list_shields()


## Lists all 5 smithing material finish tiers.
static func list_material_tiers() -> Array[String]:
	return WeaponMeshFactory.list_material_tiers()
