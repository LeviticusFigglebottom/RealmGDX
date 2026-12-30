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
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _life := PackedFloat32Array()
var _max_life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _grav := PackedFloat32Array()
var _col := PackedColorArray()
var _count := 0
var _head := 0
var _mmi: MultiMeshInstance3D = null
static var _toned_kinds: Dictionary = {}


static func _ensure_toned() -> void:
	if not _toned_kinds.is_empty():
		return
	for k: StringName in KINDS:
		var cols: Array = (KINDS[k] as Array)[0]
		var out := PackedColorArray()
		for h: Variant in cols:
			out.append(_tone(Color.html(String(h))))
		_toned_kinds[k] = out


func _init() -> void:
	name = "HoofDust"
	_ensure_toned()
	_pos.resize(MAX_CUBES)
	_vel.resize(MAX_CUBES)
	_life.resize(MAX_CUBES)
	_max_life.resize(MAX_CUBES)
	_size.resize(MAX_CUBES)
	_grav.resize(MAX_CUBES)
	_col.resize(MAX_CUBES)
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
	var cols: PackedColorArray = _toned_kinds[kind]
	var n_cols := cols.size()
	var count := clampi(roundi(float(s[1]) * clampf(strength, 0.4, 1.3)), 1, PUFF_MAX)
	var side_x := back.z
	var side_z := -back.x
	var base_size := float(s[2]) * VOXEL
	var base_spd := float(s[3]) * strength
	var base_life := float(s[4])
	var base_lift := float(s[5]) * strength
	var grav := 2.2 if kind == &"turf" else 0.7
	puffs += 1
	var p3 := puffs * 3
	for i in count:
		var idx: int
		if _count < MAX_CUBES:
			idx = (_head + _count) % MAX_CUBES
			_count += 1
		else:
			idx = _head
			_head = (_head + 1) % MAX_CUBES
		var ang := GOLDEN_ANGLE * float(i + p3)
		var spread := 0.35 + 0.65 * float((i * 5 + puffs) % 7) / 6.0
		var fb := 0.6 + 0.4 * cos(ang)
		var fs := sin(ang) * spread
		var dx := back.x * fb + side_x * fs
		var dz := back.z * fb + side_z * fs
		var dl := sqrt(dx * dx + dz * dz)
		if dl > 1e-6:
			dx /= dl
			dz /= dl
		var spd := base_spd * (0.7 + 0.3 * spread)
		var life := base_life * (0.8 + 0.4 * float((i * 3 + puffs) % 5) / 4.0)
		var r_off := 0.04 + 0.12 * spread
		_pos[idx] = Vector3(at.x + dx * r_off, at.y + VOXEL * (0.6 + 0.5 * float(i & 3)), at.z + dz * r_off)
		_vel[idx] = Vector3(dx * spd, base_lift * (0.6 + 0.4 * spread), dz * spd)
		_life[idx] = life
		_max_life[idx] = life
		_size[idx] = base_size * (0.5 + 0.5 * float((i * 5 + puffs) % 6) / 5.0)
		_grav[idx] = grav
		_col[idx] = cols[i % n_cols]
	return count


static func _tone(c: Color) -> Color:
	var l := c.srgb_to_linear()
	var grey := l.get_luminance()
	return Color(lerpf(l.r, grey, PALE) * GAIN, lerpf(l.g, grey, PALE) * GAIN, lerpf(l.b, grey, PALE) * GAIN).linear_to_srgb()


func live_cubes() -> int:
	return _count


func _process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	if _count == 0 and not _mmi.visible:
		return
	var drag := 1.0 - minf(1.0, 3.2 * dt)
	var mm := _mmi.multimesh
	var src_pos := _pos.duplicate() if _head != 0 else _pos
	var src_vel := _vel.duplicate() if _head != 0 else _vel
	var src_life := _life.duplicate() if _head != 0 else _life
	var src_max := _max_life.duplicate() if _head != 0 else _max_life
	var src_size := _size.duplicate() if _head != 0 else _size
	var src_grav := _grav.duplicate() if _head != 0 else _grav
	var src_col := _col.duplicate() if _head != 0 else _col
	var write := 0
	for k in _count:
		var idx := (_head + k) % MAX_CUBES
		var lf := src_life[idx] - dt
		if lf <= 0.0:
			continue
		var v := src_vel[idx] * drag
		v.y -= src_grav[idx] * dt
		var p := src_pos[idx] + v * dt
		_pos[write] = p
		_vel[write] = v
		_life[write] = lf
		_max_life[write] = src_max[idx]
		_size[write] = src_size[idx]
		_grav[write] = src_grav[idx]
		_col[write] = src_col[idx]
		var frac := lf / maxf(_max_life[write], 0.001)
		var edge := maxf(_size[write] * smoothstep(0.0, 0.55, frac), 0.001)
		var rp := (p / GRID).round() * GRID
		mm.set_instance_transform(write, Transform3D(Basis(Vector3(edge, 0.0, 0.0), Vector3(0.0, edge, 0.0), Vector3(0.0, 0.0, edge)), rp))
		mm.set_instance_color(write, _col[write])
		write += 1
	_head = 0
	_count = write
	mm.visible_instance_count = write
	_mmi.visible = write > 0


func clear() -> void:
	_count = 0
	_head = 0
	_mmi.multimesh.visible_instance_count = 0
	_mmi.visible = false
