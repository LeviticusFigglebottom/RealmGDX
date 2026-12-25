class_name RainFX
extends Node3D
## Voxel rain around the camera: falling drops, splash crowns where they land, and drips off eaves and
## crowns. Everything lands on the voxel landing map (VoxelVolume.build_height_image), recentred on
## the camera as it moves and refreshed now and then, so it follows edits and any streamed chunk.
## Driven by `intensity` (0..1 rain) and `drip` (0..1, lingers after rain); `wind` is world m/s on xz.

const LAND_SIZE := 512           # columns per side (32 m at 1/16 m voxels)
const RECENTRE := 96             # move the map once the camera is this many columns off centre
const REFRESH := 3.0             # seconds; picks up edits (a dug hole fills with rain)
const DROPS := 6500
const SPLASHES := 700
const DRIPS := 3500

var landing_source: Callable     # (from: Vector2i, size: Vector2i) -> Image (RGF), in voxel columns
var voxel_scale := 0.0625
var voxel_offset := Vector3.ZERO # voxel -> world: (v + offset) * scale
var intensity := 0.0
var drip := 0.0
var wind := Vector2.ZERO

var _drops: GPUParticles3D
var _splashes: GPUParticles3D
var _drips: GPUParticles3D
var _procs: Array[ShaderMaterial] = []
var _tex: ImageTexture
var _img: Image
var _from := Vector2i(-1000000, 0)
var _age := 0.0


func _ready() -> void:
	var drop_mat := ShaderMaterial.new()
	drop_mat.shader = load("res://shaders/weather/raindrop.gdshader")
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(voxel_scale, voxel_scale * 4.0, voxel_scale)
	drop_mesh.material = drop_mat
	_drops = _system("rain_drops", DROPS, 2.4, drop_mesh)
	var drip_mesh := BoxMesh.new()
	drip_mesh.size = Vector3(voxel_scale, voxel_scale * 2.0, voxel_scale)
	drip_mesh.material = drop_mat
	_drips = _system("rain_drips", DRIPS, 1.8, drip_mesh)
	var splash_mat := ShaderMaterial.new()
	splash_mat.shader = load("res://shaders/weather/splash.gdshader")
	var crown := _crown_mesh()
	crown.surface_set_material(0, splash_mat)
	_splashes = _system("rain_splash", SPLASHES, 0.22, crown)


func _system(shader: String, amount: int, life: float, mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/weather/%s.gdshader" % shader)
	p.process_material = m
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	p.amount_ratio = 0.0
	p.emitting = false
	add_child(p)
	_procs.append(m)
	return p


## A ring of six voxels; COLOR.rg = outward direction (0..1 encoded), COLOR.b = jump height.
func _crown_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	var v := voxel_scale
	box.size = Vector3(v, v, v)
	var arrays := box.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for k in 6:
		var a := TAU * k / 6.0 + (0.3 if k % 2 else 0.0)
		var d := Vector2(cos(a), sin(a))
		var c := Vector3(d.x * v, v * 0.5, d.y * v)
		var col := Color(d.x * 0.5 + 0.5, d.y * 0.5 + 0.5, 0.6 + 0.4 * float(k % 3) / 2.0)
		for i in idx:
			st.set_color(col)
			st.set_normal(norms[i])
			st.add_vertex(verts[i] + c)
	return st.commit()


## The highest landing point within `radius` m of a world xz spot (lightning picks its target with
## this): INF if the spot is off the current landing map or over water.
func highest_near(xz: Vector2, radius: float) -> Vector3:
	if _img == null:
		return Vector3.INF
	var c := Vector2i(floori(xz.x / voxel_scale - voxel_offset.x), floori(xz.y / voxel_scale - voxel_offset.z)) - _from
	var r := int(radius / voxel_scale)
	var best := -1.0
	var at := Vector2i(-1, -1)
	for j in range(-r, r + 1, 2):
		for i in range(-r, r + 1, 2):
			var q := c + Vector2i(i, j)
			if q.x < 0 or q.y < 0 or q.x >= LAND_SIZE or q.y >= LAND_SIZE or i * i + j * j > r * r:
				continue
			var px := _img.get_pixel(q.x, q.y)
			if px.r > best and px.g < 0.5:
				best = px.r
				at = q
	if at.x < 0:
		return Vector3.INF
	var v := Vector2(at + _from)
	return Vector3((v.x + 0.5 + voxel_offset.x) * voxel_scale, best * voxel_scale, (v.y + 0.5 + voxel_offset.z) * voxel_scale)


func bind_wetness(texture: Texture3D, origin: Vector3, extent: Vector3) -> void:
	var m := _procs[1]
	m.set_shader_parameter(&"wetness_grid", texture)
	m.set_shader_parameter(&"grid_origin", origin)
	m.set_shader_parameter(&"grid_extent", extent)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not landing_source.is_valid():
		return
	var p := cam.global_position
	var col := Vector2i(floori(p.x / voxel_scale - voxel_offset.x), floori(p.z / voxel_scale - voxel_offset.z))
	_age += delta
	var centre := _from + Vector2i(LAND_SIZE / 2, LAND_SIZE / 2)
	if absi(col.x - centre.x) > RECENTRE or absi(col.y - centre.y) > RECENTRE or _age > REFRESH:
		_refresh(col - Vector2i(LAND_SIZE / 2, LAND_SIZE / 2))
	for m in _procs:
		m.set_shader_parameter(&"center", p)
		m.set_shader_parameter(&"wind_push", wind)
	_procs[1].set_shader_parameter(&"drip", drip)
	_drive(_drops, intensity)
	_drive(_splashes, intensity)
	_drive(_drips, 1.0 if drip > 0.02 else 0.0)


func _drive(p: GPUParticles3D, ratio: float) -> void:
	p.amount_ratio = clampf(ratio, 0.0, 1.0)
	p.emitting = ratio > 0.005
	p.global_position = get_viewport().get_camera_3d().global_position


func _refresh(from: Vector2i) -> void:
	_from = from
	_age = 0.0
	var img: Image = landing_source.call(from, Vector2i(LAND_SIZE, LAND_SIZE))
	_img = img
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
	var origin := Vector2((from.x + voxel_offset.x) * voxel_scale, (from.y + voxel_offset.z) * voxel_scale)
	for m in _procs:
		m.set_shader_parameter(&"landing", _tex)
		m.set_shader_parameter(&"land_origin", origin)
		m.set_shader_parameter(&"land_texel", voxel_scale)
		m.set_shader_parameter(&"land_size", float(LAND_SIZE))
		m.set_shader_parameter(&"voxel_scale", voxel_scale)
