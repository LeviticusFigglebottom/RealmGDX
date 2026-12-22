class_name ValleyCampLife
extends Node3D
## Cloud W looks (INBOX_W 2026-12-21: "voxels are the base, not a limit"): the living parts of W's places, shared by
## the siege camp (ValleySiegeProps), the sellswords' camp and the muster field (their banners), and the craft
## stations (the yard kitchen's hearth fire, the wise-woman's still).
##   banner(...)   a pole and a cloth that streams downwind and ripples (valley_cloth.gdshader on one shared mesh and
##                 material: every banner in the valley draws instanced; field, charge and device per instance)
##   fire(...)     a fire's light: a warm omni light that flickers, dim by day and full at night (the atmosphere
##                 rig's night factor), no shadows, faded with distance; one per fire
##   smoke(...)    a fire's smoke (the chimneys' voxel_smoke.gdshader, one MultiMesh, one draw) or a still's faint steam
## A ValleyCampLife node ticks what moves under it (lights at 15 Hz, swingers each frame) and sleeps when the camera
## is far (SLEEP_M). Engines' moving parts register with add_swinger(node, fn) where fn(node, t) poses them.
## Per player slot nothing here is held: it is scenery every slot sees alike.

const SLEEP_M := 140.0
const LIGHT_HZ := 15.0
const BANNER_W := 1.4
const BANNER_H := 0.95

static var _cloth_mesh: ArrayMesh = null
static var _cloth_mat: ShaderMaterial = null
static var _pole_mesh: CylinderMesh = null
static var _pole_mat: StandardMaterial3D = null
static var _steam_mat: ShaderMaterial = null
static var _smoke_mat: ShaderMaterial = null

var host: Node = null
var _lights: Array[OmniLight3D] = []
var _swingers: Array = []            # [[Node3D, Callable]]
var _t := 0.0
var _light_acc := 0.0
var _night := 0.0
var _night_acc := 1.0


## The ticker under `parent` (made once per parent).
static func under(parent: Node3D, p_host: Node = null) -> ValleyCampLife:
	var n := parent.get_node_or_null(^"CampLife")
	if n is ValleyCampLife:
		return n as ValleyCampLife
	var cl := ValleyCampLife.new()
	cl.name = "CampLife"
	cl.host = p_host
	parent.add_child(cl)
	return cl


# ------------------------------------------------------------------ banners

static func cloth_mesh() -> ArrayMesh:
	if _cloth_mesh != null:
		return _cloth_mesh
	const NX := 10
	const NY := 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NY + 1:
		for i in NX + 1:
			var u := float(i) / float(NX)
			var v := float(j) / float(NY)
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.add_vertex(Vector3(u * BANNER_W, -v * BANNER_H, 0.0))
	for j in NY:
		for i in NX:
			var a := j * (NX + 1) + i
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + NX + 1)
			st.add_index(a + 1)
			st.add_index(a + NX + 2)
			st.add_index(a + NX + 1)
	_cloth_mesh = st.commit()
	_cloth_mat = ShaderMaterial.new()
	_cloth_mat.shader = load("res://scenes/valley/valley_cloth.gdshader")
	_cloth_mesh.surface_set_material(0, _cloth_mat)
	return _cloth_mesh


static func _pole() -> CylinderMesh:
	if _pole_mesh == null:
		_pole_mesh = CylinderMesh.new()
		_pole_mesh.top_radius = 0.045
		_pole_mesh.bottom_radius = 0.07
		_pole_mesh.height = 4.4
		_pole_mesh.radial_segments = 6
		_pole_mesh.rings = 1
		_pole_mat = StandardMaterial3D.new()
		_pole_mat.albedo_color = Color(0.36, 0.25, 0.15)
		_pole_mat.roughness = 0.9
		_pole_mesh.material = _pole_mat
	return _pole_mesh


## A banner at `at` (ground level): the pole, a finial, and the cloth from its top. `device` 0..4 (see the shader),
## `seed` gives the moment in the gusts. Returns the holder (named `nm`).
static func banner(parent: Node3D, at: Vector3, yaw: float, field: Color, nm: String = "Banner", charge: Color = Color(0.72, 0.6, 0.3),
		device: int = 0, seed: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = nm
	parent.add_child(root)
	root.position = at
	root.rotation.y = yaw
	var pole := MeshInstance3D.new()
	pole.name = "Pole"
	pole.mesh = _pole()
	pole.position = Vector3(0.0, 2.2, 0.0)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pole)
	var cloth := MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = cloth_mesh()
	cloth.position = Vector3(0.0, 4.25, 0.0)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.extra_cull_margin = 1.6   # the cloth swings beyond its rest box
	cloth.set_instance_shader_parameter(&"field_color", field)
	cloth.set_instance_shader_parameter(&"charge_color", charge)
	cloth.set_instance_shader_parameter(&"device", float(device))
	cloth.set_instance_shader_parameter(&"phase", float(posmod(seed * 7919, 1000)) / 1000.0 * TAU)
	root.add_child(cloth)
	return root


# ------------------------------------------------------------------ fire, smoke, steam

## A fire's light at `at` (local to this ticker's parent): flickers, full at night. `energy` at night.
func fire(at: Vector3, energy: float = 2.6, reach: float = 9.0, nm: String = "FireLight") -> OmniLight3D:
	var ol := OmniLight3D.new()
	ol.name = nm
	ol.light_color = Color(1.0, 0.62, 0.3)
	ol.light_energy = energy
	ol.omni_range = reach
	ol.omni_attenuation = 1.6
	ol.shadow_enabled = false
	ol.distance_fade_enabled = true
	ol.distance_fade_begin = 70.0
	ol.distance_fade_length = 20.0
	ol.position = at
	ol.set_meta(&"night_energy", energy)
	ol.set_meta(&"seed", float(_lights.size()) * 1.7)
	get_parent().add_child(ol)
	_lights.append(ol)
	return ol


## Smoke rising from `points` (local to `parent`): the chimneys' look (voxel_smoke.gdshader), one draw. With
## `steam` the puffs are small, pale and low: a still's breath over its worm tub.
static func smoke(parent: Node3D, points: PackedVector3Array, steam: bool = false, nm: String = "Smoke") -> MultiMeshInstance3D:
	var puffs := 10 if steam else 22
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16) if steam else Vector2(0.8, 0.8)
	if steam:
		if _steam_mat == null:
			_steam_mat = ShaderMaterial.new()
			_steam_mat.shader = load("res://world/grammar/voxel_smoke.gdshader")
			_steam_mat.set_shader_parameter(&"rise", 0.9)
			_steam_mat.set_shader_parameter(&"tint", Color(0.93, 0.94, 0.95))
		quad.material = _steam_mat
	else:
		if _smoke_mat == null:
			_smoke_mat = ShaderMaterial.new()
			_smoke_mat.shader = load("res://world/grammar/voxel_smoke.gdshader")
			_smoke_mat.set_shader_parameter(&"rise", 6.0)
			_smoke_mat.set_shader_parameter(&"tint", Color(0.62, 0.6, 0.6))
		quad.material = _smoke_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = points.size() * puffs
	for ci in points.size():
		for k in puffs:
			var i := ci * puffs + k
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[ci]))
			var h1 := fposmod(sin(float(ci * 31 + k * 7) * 12.9898) * 43758.5453, 1.0)
			var h2 := fposmod(sin(float(ci * 17 + k * 13) * 78.233) * 43758.5453, 1.0)
			mm.set_instance_custom_data(i, Color(float(k) / float(puffs) + h1 * 0.08, 1.0, h1, h2))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 120.0
	mmi.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 12, 12)) if not steam else AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
	parent.add_child(mmi)
	return mmi


## A moving part posed by `fn(node, t)` every frame while the camera is near.
func add_swinger(node: Node3D, fn: Callable) -> void:
	_swingers.append([node, fn])


# ------------------------------------------------------------------ ticking

func _camera_near() -> bool:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null:
		return true
	return cam.global_position.distance_to(global_position) < SLEEP_M


func _process(dt: float) -> void:
	if not _camera_near():
		return
	_t += dt
	for sw: Array in _swingers:
		var n := sw[0] as Node3D
		if n != null and is_instance_valid(n):
			(sw[1] as Callable).call(n, _t)
	_night_acc += dt
	if _night_acc >= 1.0:
		_night_acc = 0.0
		_night = _night_factor()
	_light_acc += dt
	if _light_acc < 1.0 / LIGHT_HZ:
		return
	_light_acc = 0.0
	for ol: OmniLight3D in _lights:
		if not is_instance_valid(ol):
			continue
		var sd := float(ol.get_meta(&"seed", 0.0))
		var f := 0.82 + 0.1 * sin(_t * 9.3 + sd) + 0.06 * sin(_t * 23.0 + sd * 3.0) + 0.04 * sin(_t * 41.0 + sd * 5.0)
		ol.light_energy = float(ol.get_meta(&"night_energy", 2.0)) * f * lerpf(0.35, 1.0, _night)


## 0 by day .. 1 at night, from the host's atmosphere rig (1.0 with none: a test scene, the fire shows).
func _night_factor() -> float:
	var h := host
	if h == null:
		var n: Node = get_parent()
		while n != null and not (&"atmosphere_rig" in n):
			n = n.get_parent()
		h = n
		host = n
	if h == null:
		return 1.0
	var rig: Variant = h.get(&"atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		return (rig as AtmosphereRig).get_night_factor()
	return 1.0
