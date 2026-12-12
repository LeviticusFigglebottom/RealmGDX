class_name WaterRipples
extends Node
## Interactive water around the camera: a GPU ripple simulation on a voxel-sized grid that follows the
## camera, so wakes, bow waves, splash rings and churned foam work anywhere in an endless world.
## Water materials read it through bind_material(); things that move through water register as
## disturbers, one-off splashes call splash().

const SIZE := 512                 # texels per side
const TEXEL := 0.0625             # metres per texel: one voxel, so wakes stay voxel-crisp
const STEP_HZ := 60.0             # fixed simulation rate (wave speed doesn't depend on frame rate)
const DAMPING := 0.86            # waves die within a hand's width: no rings crossing the lake
const FOAM_DECAY := 0.993         # per step: a wake's foam trail lingers ~3 s, fizzling
const MAX_STAMPS := 32

## Returns the water surface height at a world (x, z), or -INF where there is no water.
var water_height: Callable
var texture := Texture2DRD.new()

var _rd: RenderingDevice
var _shader: RID
var _pipeline: RID
var _ubo: RID
var _tex: Array[RID] = []
var _sets: Array[RID] = []
var _owned: Array[RID] = []
var _ready_gpu := false
var _origin := Vector2i.ZERO      # grid origin in texels (world = texel * TEXEL)
var _accum := 0.0
var _disturbers: Array[Dictionary] = []
var _splashes: Array[Array] = []
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	RenderingServer.call_on_render_thread(_init_gpu)


## Something that moves through water: pushes it down where it is, makes wakes as it moves.
func add_disturber(node: Node3D, radius: float, push := 0.02) -> void:
	_disturbers.append({node = node, radius = radius, push = push, last = node.global_position})


## One-off splash at a world position (stones, rain, a jumping fish).
func splash(pos: Vector3, radius: float, strength: float, foam := 0.8) -> void:
	_splashes.append([Vector2(pos.x, pos.z), radius, strength, foam])


func bind_material(m: ShaderMaterial) -> void:
	_materials.append(m)
	m.set_shader_parameter(&"wake_size", SIZE * TEXEL)
	if _ready_gpu:
		m.set_shader_parameter(&"wake_tex", texture)
	_update_materials()


func _attach_texture() -> void:  # once the GPU texture exists (deferred from the render thread)
	for m in _materials:
		m.set_shader_parameter(&"wake_tex", texture)


func _process(delta: float) -> void:
	if not _ready_gpu:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# Recentre on the camera (snapped to whole texels, so the field never swims).
	var c := cam.global_position
	var new_origin := Vector2i(floori(c.x / TEXEL) - SIZE / 2, floori(c.z / TEXEL) - SIZE / 2)
	var shift := new_origin - _origin
	if absi(shift.x) >= SIZE or absi(shift.y) >= SIZE:
		shift = Vector2i(SIZE, SIZE)  # jumped far: everything old is out of range
	_origin = new_origin
	_update_materials()

	_accum = minf(_accum + delta, 4.0 / STEP_HZ)
	var dt := 1.0 / STEP_HZ
	var first := true
	while _accum >= dt:
		_accum -= dt
		var stamps := _gather_stamps(dt)
		RenderingServer.call_on_render_thread(_step.bind(_params(shift if first else Vector2i.ZERO, stamps)))
		first = false
		_splashes.clear()
	if first and shift != Vector2i.ZERO:
		RenderingServer.call_on_render_thread(_step.bind(_params(shift, [])))


func _gather_stamps(dt: float) -> Array:
	var out := []
	for d in _disturbers:
		var n: Node3D = d.node
		if not is_instance_valid(n):
			continue
		var p := n.global_position
		if not p.is_finite():
			continue
		var v: Vector3 = (p - d.last) / dt
		d.last = p
		if not v.is_finite():
			continue
		if out.size() >= MAX_STAMPS or not water_height.is_valid():
			continue
		var h: float = water_height.call(p.x, p.z)
		if not is_finite(h) or absf(p.y - h) > d.radius:
			continue  # not touching the water
		var speed := Vector2(v.x, v.z).length()
		# Waves come from moving; a still float makes none.
		out.append([Vector2(p.x, p.z), d.radius, d.push * clampf(speed, 0.0, 3.0), speed, 0.0])
	for s in _splashes:
		if out.size() < MAX_STAMPS and (s[0] as Vector2).is_finite():
			out.append([s[0], s[1], s[2], 0.0, s[3]])
	return out


func _params(shift: Vector2i, stamps: Array) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(48 + 16 * MAX_STAMPS * 2)
	var o := Vector2(_origin) * TEXEL
	var f := [o.x, o.y, TEXEL, DAMPING, FOAM_DECAY, 1.2, 0.0, 0.0]   # no foam from waves
	for i in f.size():
		b.encode_float(i * 4, f[i])
	b.encode_s32(32, shift.x)
	b.encode_s32(36, shift.y)
	b.encode_s32(40, stamps.size())
	b.encode_s32(44, SIZE)
	for i in stamps.size():
		var s: Array = stamps[i]
		var at := 48 + i * 32
		var vals := [s[0].x, s[0].y, s[1], s[2], s[3], s[4], 0.0, 0.0]
		for k in 8:
			b.encode_float(at + k * 4, vals[k])
	return b


func _update_materials() -> void:
	var o := Vector2(_origin) * TEXEL
	for m in _materials:
		m.set_shader_parameter(&"wake_origin", o)


# ---------- GPU (render thread) ----------

func _init_gpu() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return                        # headless / no RenderingDevice (a dummy or GL renderer): no ripples, flat water
	var file: RDShaderFile = load("res://rendering/water/ripple_step.glsl")
	var spirv := file.get_spirv()
	if spirv.compile_error_compute != "":
		push_error("WaterRipples: " + spirv.compile_error_compute)
		return
	_shader = _rd.shader_create_from_spirv(spirv)
	_pipeline = _rd.compute_pipeline_create(_shader)
	var tf := RDTextureFormat.new()
	tf.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	tf.width = SIZE
	tf.height = SIZE
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT \
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT \
		| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	var zero := PackedByteArray()
	zero.resize(SIZE * SIZE * 8)
	for i in 2:
		var t := _rd.texture_create(tf, RDTextureView.new(), [zero])
		_tex.append(t)
		_owned.append(t)
	_ubo = _rd.uniform_buffer_create(48 + 16 * MAX_STAMPS * 2)
	_owned.append(_ubo)
	var u_in := RDUniform.new()
	u_in.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u_in.binding = 0
	u_in.add_id(_tex[0])
	var u_out := RDUniform.new()
	u_out.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u_out.binding = 1
	u_out.add_id(_tex[1])
	var u_b := RDUniform.new()
	u_b.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER
	u_b.binding = 2
	u_b.add_id(_ubo)
	_sets.append(_rd.uniform_set_create([u_in, u_out, u_b], _shader, 0))
	texture.texture_rd_rid = _tex[0]   # the water samples the settled state
	_ready_gpu = true
	_attach_texture.call_deferred()


func _step(params: PackedByteArray) -> void:
	_rd.buffer_update(_ubo, 0, params.size(), params)
	var cl := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(cl, _pipeline)
	_rd.compute_list_bind_uniform_set(cl, _sets[0], 0)
	_rd.compute_list_dispatch(cl, SIZE / 8, SIZE / 8, 1)
	_rd.compute_list_end()
	_rd.texture_copy(_tex[1], _tex[0], Vector3.ZERO, Vector3.ZERO, Vector3(SIZE, SIZE, 1), 0, 0, 0, 0)


func _exit_tree() -> void:
	RenderingServer.call_on_render_thread(_free_gpu)


func _free_gpu() -> void:
	if _rd == null:
		return
	for s in _sets:
		if s.is_valid():
			_rd.free_rid(s)
	for r in _owned:
		_rd.free_rid(r)
	if _shader.is_valid():
		_rd.free_rid(_shader)
	_ready_gpu = false
