class_name DropWarning
extends Node3D
## What shows that a spider is about to let go: her shadow on the floor where she will land, growing, and dust that sifts
## down out of the web over it. It goes with him while she only stirs and stays where he stood once she has let go
## (DungeonBestiary: DROP_WARN_S, DROP_FALL_S). Only a picture; the place and the time are the bestiary's.

const VOXEL := 1.0 / 16.0
const SHADOW_M := 1.5                 # across, full grown: as broad as her legs
const DARK := 0.62
const MOTES := 14
const FROM_M := 2.5                   # the dust starts this high over the floor (or under a lower ceiling)
const FALL_MPS := 1.7
const MOTE := Color(0.62, 0.59, 0.53)

var _shadow: MeshInstance3D
var _dust: MultiMeshInstance3D
var _mat: StandardMaterial3D
var _t := 0.0
static var _tex: ImageTexture = null


func _init() -> void:
	_shadow = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_texture = _blot()
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pm.material = _mat
	_shadow.mesh = pm
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL * 0.35
	var cm := StandardMaterial3D.new()
	cm.albedo_color = MOTE
	cm.roughness = 1.0
	cube.material = cm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cube
	mm.instance_count = MOTES
	_dust = MultiMeshInstance3D.new()
	_dust.multimesh = mm
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.custom_aabb = AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, FROM_M, 2.0))
	add_child(_dust)
	visible = false


## A round blot of the world's own grain: dark in the middle, broken at the rim, with eight legs.
static func _blot() -> ImageTexture:
	if _tex != null:
		return _tex
	var n := 24
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5) / (n * 0.5)
			var r := p.length()
			var leg := absf(sin(p.angle() * 4.0)) > 0.86 and r < 0.95
			var a := 1.0 if r < 0.42 else (0.75 if r < 0.56 else (0.5 if leg else 0.0))
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
	_tex = ImageTexture.create_from_image(img)
	return _tex


## `at` the floor where she lands, `grown` 0..1, `yaw` the way her body lies.
func show_at(at: Vector3, grown: float, yaw: float, dt: float) -> void:
	visible = true
	_t += dt
	position = at
	var g := clampf(grown, 0.0, 1.0)
	_shadow.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * SHADOW_M * lerpf(0.35, 1.0, g)), Vector3(0.0, 0.03, 0.0))
	_mat.albedo_color = Color(1.0, 1.0, 1.0, DARK * lerpf(0.35, 1.0, g))
	for i in MOTES:
		var down := fposmod(_t * FALL_MPS * (0.8 + 0.05 * float((i * 5) % 9)) + FROM_M * float(i) / MOTES, FROM_M)
		var ang := 2.399963 * float(i)
		var out := 0.12 + 0.42 * sqrt(float(i) / MOTES)
		_dust.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, ang), Vector3(cos(ang) * out, FROM_M - down, sin(ang) * out)))


func away() -> void:
	visible = false
	_t = 0.0
