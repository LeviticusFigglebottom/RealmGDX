class_name HoofDust
extends Node3D
## Dust kicked up by hooves (lane prod-mount-b, docs/prod/mount-b/README.md): small puffs of crumbs, the largest an
## eighth of a hoof across, pooled in ONE MultiMesh (one draw call, no shadow), the way CombatFeedbackVfx pools its bursts. Kept
## apart from the combat pool so a gallop never eats the cubes a fight needs.
##
## A puff is a spray of crumbs thrown low and back from a hoof, slowing in the air (drag), drifting up a little and
## then settling; each shrinks away to nothing in about half a second, so none is ever seen lying on the road. Their
## colours are the ground's own palette at the overworld's gain (VoxelOverworld.ALBEDO_GAIN), a little paler. Lit like the world (it is earth, not light), so it is pale in sun and dark at dusk. No RNG: directions
## come from a fixed golden-angle fan by puff count, so a replay kicks the same dust.
## One node per LivingValley's mounts (ValleyMounts owns it); `puff()` is called by HorseVoice on a footfall.

const VOXEL := 1.0 / 16.0
const MAX_CUBES := 256
const PUFF_MAX := 26
const GOLDEN_ANGLE := 2.39996323
const GRID := VOXEL * 0.25
## The overworld draws its voxels at half their palette's light, with their own shade; loose crumbs have no shade of
## their own, so they take a little less, and lose some of their colour to the air.
const GAIN := 0.42
const PALE := 0.45
## Per ground kind: [colours (hex), crumbs per puff, size in voxels, speed m/s, life s, lift m/s].
const KINDS := {
	&"dirt": [["#8a6a44", "#7d5f3c", "#96774f", "#8c8478"], 20, 0.65, 1.5, 0.55, 0.8],
	&"stone": [["#6e6a62", "#7e7a70", "#8e887c"], 14, 0.5, 1.3, 0.42, 0.65],
	&"turf": [["#4a3420", "#56402a", "#4f6e26"], 12, 0.7, 1.6, 0.5, 1.2],
}

var puffs := 0
var _cubes: Array[Dictionary] = []
var _mmi: MultiMeshInstance3D = null


func _init() -> void:
	name = "HoofDust"
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	box.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = MAX_CUBES
	mm.visible_instance_count = 0
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "DustCubes"
	_mmi.multimesh = mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.top_level = true
	_mmi.custom_aabb = AABB(Vector3(-4096, -512, -4096), Vector3(8192, 1024, 8192))
	_mmi.visible = false
	add_child(_mmi)


## A puff of `kind` dust at `at` (the hoof on the ground), thrown back along `back` (flat, unit) at `strength` (1 at
## a gallop). Returns how many cubes were spawned (0 for a kind that raises none).
func puff(at: Vector3, back: Vector3, kind: StringName, strength := 1.0) -> int:
	var spec: Variant = KINDS.get(kind)
	if not (spec is Array):
		return 0
	var s := spec as Array
	var cols: Array = s[0]
	var count := clampi(roundi(float(s[1]) * clampf(strength, 0.4, 1.3)), 1, PUFF_MAX)
	var side := Vector3(back.z, 0.0, -back.x)
	var made := 0
	puffs += 1
	for i in count:
		if _cubes.size() >= MAX_CUBES:
			_cubes.pop_front()
		var ang := GOLDEN_ANGLE * float(i + puffs * 3)
		var spread := 0.35 + 0.65 * float((i * 5 + puffs) % 7) / 6.0
		var dir := (back * (0.6 + 0.4 * cos(ang)) + side * sin(ang) * spread).normalized()
		var spd := float(s[3]) * strength * (0.7 + 0.3 * spread)
		var life := float(s[4]) * (0.8 + 0.4 * float((i * 3 + puffs) % 5) / 4.0)
		_cubes.append({"pos": at + Vector3(0.0, VOXEL * (0.6 + 0.5 * float(i % 4)), 0.0) + dir * (0.04 + 0.12 * spread),
			"vel": dir * spd + Vector3(0.0, float(s[5]) * strength * (0.6 + 0.4 * spread), 0.0),
			"life": life, "max_life": life, "size": float(s[2]) * (0.5 + 0.5 * float((i * 5 + puffs) % 6) / 5.0) * VOXEL,
			"color": _tone(Color.html(String(cols[i % cols.size()]))), "grav": 2.2 if kind == &"turf" else 0.7})
		made += 1
	return made


static func _tone(c: Color) -> Color:
	var l := c.srgb_to_linear()
	var grey := l.get_luminance()
	return Color(lerpf(l.r, grey, PALE) * GAIN, lerpf(l.g, grey, PALE) * GAIN, lerpf(l.b, grey, PALE) * GAIN).linear_to_srgb()


func live_cubes() -> int:
	return _cubes.size()


func _process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	if _cubes.is_empty() and not _mmi.visible:
		return
	var kept: Array[Dictionary] = []
	for c: Dictionary in _cubes:
		c["life"] = float(c["life"]) - dt
		if float(c["life"]) <= 0.0:
			continue
		var v: Vector3 = c["vel"]
		v *= 1.0 - minf(1.0, 3.2 * dt)
		v.y -= float(c["grav"]) * dt
		c["vel"] = v
		c["pos"] = (c["pos"] as Vector3) + v * dt
		kept.append(c)
	_cubes = kept
	var mm := _mmi.multimesh
	for i in _cubes.size():
		var c: Dictionary = _cubes[i]
		var frac := float(c["life"]) / maxf(float(c["max_life"]), 0.001)
		var edge := float(c["size"]) * smoothstep(0.0, 0.55, frac)
		var p: Vector3 = ((c["pos"] as Vector3) / GRID).round() * GRID
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(edge, 0.001)), p))
		mm.set_instance_color(i, c["color"] as Color)
	mm.visible_instance_count = _cubes.size()
	_mmi.visible = not _cubes.is_empty()


func clear() -> void:
	_cubes.clear()
	_mmi.multimesh.visible_instance_count = 0
	_mmi.visible = false
