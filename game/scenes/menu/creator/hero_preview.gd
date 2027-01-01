class_name HeroPreview
extends SubViewportContainer
## The creator's live, turnable 3D preview: the real voxel rig (HeroLook.rig_desc -> VoxelRig, the same body the
## valley spawns) breathing on a small flagstone plinth under a warm key light, in its own World3D. Drag with the
## mouse to turn it; `turn(step)` and the page's buttons turn it by keyboard or pad. `set_framing(&"face")`
## pulls in to the head and shoulders, `&"body"` shows the whole figure. Several figures can stand in one
## preview (`set_lineup`), for the side-by-side evidence frame.

const S := 1.0 / 16.0
const TURN_STEP := PI / 8.0

var appearance: Dictionary = {}
var dress := ""
var yaw := 0.35                  # the figure's turn (radians); 0 faces the camera
var lineup_turn := 0.0           # a lineup's common turn (PI: every figure from behind, as third person sees them)
var framing := &"body"
var auto_turn := false

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _rigs: Array[VoxelRig] = []
var _anims: Array[RigAnimator] = []
var _dragging := false
var _style: RigStyle
var _cam_t := 1.0                # eases framing changes
var _cam_from := Transform3D.IDENTITY
var _cam_to := Transform3D.IDENTITY
var _figure_h := 1.6


## The planted fault of test_doll_rests.
static var planted_always := false
var posed_frames := 0             # how often he has been posed (tests)


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_vp = SubViewport.new()
	_vp.name = "PreviewViewport"
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	_build_stage()
	_style = RigWorld.style(&"default")
	if not appearance.is_empty():
		_rebuild()


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#191512")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8a7d70")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.name = "Key"
	key.light_color = Color("#ffe2bc")
	key.light_energy = 1.25
	key.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(28.0), 0.0)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 8.0
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.name = "Rim"
	rim.light_color = Color("#9fb4d6")
	rim.light_energy = 0.55
	rim.rotation = Vector3(deg_to_rad(-20.0), deg_to_rad(200.0), 0.0)
	_vp.add_child(rim)
	# A soft neutral light from the camera's side: every skin tone gets the same light on the face plane, so the
	# darkest reads as well as the lightest (the warm key alone left deep skins in murk).
	var front := DirectionalLight3D.new()
	front.name = "Front"
	front.light_color = Color("#fff4e6")
	front.light_energy = 0.65
	front.rotation = Vector3(deg_to_rad(-12.0), deg_to_rad(-10.0), 0.0)   # a little from the side: the nose and brow cast
	_vp.add_child(front)
	var fill := OmniLight3D.new()
	fill.name = "Hearth"
	fill.light_color = Color("#ff9a52")
	fill.light_energy = 0.55
	fill.omni_range = 4.0
	fill.position = Vector3(-1.4, 0.6, 1.2)
	_vp.add_child(fill)
	# A flagstone plinth, voxel-built (1/16 m), so the figure stands on something of the world.
	var plinth := MeshInstance3D.new()
	plinth.name = "Plinth"
	var vol := VoxelVolume.new()
	var pal := VoxelPalette.new(&"overworld")
	var n := 24
	vol.create(Vector3i(n, 3, n))
	pal.apply_to(vol)
	var stone: Array = pal.groups[&"stone"]
	var dstone: Array = pal.groups[&"dstone"]
	for z in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, z + 0.5 - n * 0.5).length()
			if d > n * 0.5 - 0.3:
				continue
			var seam := (x % 6 == 0) or (z % 6 == 0)
			vol.set_voxel(x, 1, z, int(dstone[0]) if seam else int(stone[(x * 7 + z * 3) % stone.size()]))
			if d < n * 0.5 - 1.2:
				vol.set_voxel(x, 2, z, int(dstone[1]) if seam else int(stone[(x * 5 + z * 11) % stone.size()]))
	plinth.mesh = vol.build_mesh(Vector2i.ZERO, Vector2i(n, n), S, Vector3(-n * 0.5, -3.0, -n * 0.5))
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.roughness = 0.95
	plinth.material_override = pm
	_vp.add_child(plinth)
	_stage = Node3D.new()
	_stage.name = "Stage"
	_vp.add_child(_stage)
	_cam = Camera3D.new()
	_cam.name = "PreviewCamera"
	_cam.fov = 30.0
	_cam.near = 0.05
	_vp.add_child(_cam)
	_cam.current = true
	_cam.add_child(_backdrop())
	_cam_to = _framing_transform()
	_cam.transform = _cam_to


## The wall behind the figure: a warm pool of hearth light on dark plaster (the flat near-black field read as a hole
## in the window). It rides on the camera, far behind the figure, and takes no light.
func _backdrop() -> MeshInstance3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color("#6b4a35"), Color("#3a271e"), Color("#160f0d")])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.42)
	gt.fill_to = Vector2(1.0, 0.95)
	gt.width = 256
	gt.height = 256
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = gt
	var q := QuadMesh.new()
	q.size = Vector2(16.0, 9.5)
	q.material = m
	var mi := MeshInstance3D.new()
	mi.name = "Backdrop"
	mi.mesh = q
	mi.position = Vector3(0.0, 0.0, -14.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Shows one figure. Rebuilding costs a few milliseconds (the body is built and baked like any actor's).
func set_appearance(a: Dictionary, dress_id := "") -> void:
	appearance = HeroLook.normalize(a)
	dress = dress_id
	if is_inside_tree():
		_rebuild()


## Shows several figures side by side (each [appearance, dress]), all facing the camera a little turned.
func set_lineup(entries: Array) -> void:
	_clear()
	var count := entries.size()
	var spacing := 0.95
	for i in count:
		var e: Array = entries[i]
		var rd := HeroLook.rig_desc(e[0], String(e[1]) if e.size() > 1 else "")
		var r := _add_rig(rd)
		r.position.x = (float(i) - float(count - 1) * 0.5) * spacing
	framing = &"lineup"
	_cam_t = 1.0
	_cam.transform = _framing_transform()


## Puts a weapon (WeaponMeshFactory archetype) in the right hand and a shield on the left forearm of the single
## figure; "" clears. Rebuilding the figure drops what it held.
func set_held(archetype: String, tier := "steel", shield := "") -> void:
	if _rigs.is_empty() or not is_instance_valid(_rigs[0]):
		return
	var r := _rigs[0]
	var w: Node3D = WeaponMeshFactory.build_weapon(archetype, tier) if archetype != "" else null
	var s: Node3D = WeaponMeshFactory.build_shield(shield, tier) if shield != "" else null
	r.hold(&"weapon_r", w)
	r.hold(&"weapon_l", s)


func set_framing(f: StringName) -> void:
	if f == framing:
		return
	framing = f
	_cam_from = _cam.transform
	_cam_to = _framing_transform()
	_cam_t = 0.0


func turn(step: float) -> void:
	yaw = wrapf(yaw + step, -PI, PI)


func set_yaw(y: float) -> void:
	yaw = y


func _clear() -> void:
	for r in _rigs:
		if is_instance_valid(r):
			r.queue_free()
	_rigs.clear()
	_anims.clear()


func _add_rig(rd: Dictionary) -> VoxelRig:
	var r := VoxelRig.new()
	r.name = "Hero%d" % _rigs.size()
	_stage.add_child(r)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	r.build(rd, mat, null)
	_figure_h = maxf(float(rd.get("height", 1.6)) * S if float(rd.get("height", 1.6)) > 4.0 else float(rd.get("height", 1.6)), 0.8)
	var an := RigAnimator.new(_style if _style != null else RigWorld.style(&"default"), ActionFSM.new(_style if _style != null else RigWorld.style(&"default")))
	an.on_floor = true
	an.family = &""
	_rigs.append(r)
	_anims.append(an)
	r.set_pose(an.evaluate(0.0))
	return r


func _rebuild() -> void:
	_clear()
	if appearance.is_empty():
		return
	_add_rig(HeroLook.rig_desc(appearance, dress))
	_cam_to = _framing_transform()
	if _cam_t >= 1.0:
		_cam.transform = _cam_to


## The place he is in behind him, soft and a little dark, in the wall's stead; null puts the wall back.
func set_ground(tex: Texture2D) -> void:
	var wall := _cam.get_node_or_null(^"Backdrop") as MeshInstance3D if _cam != null else null
	if wall == null:
		return
	var m := (wall.mesh as QuadMesh).material as StandardMaterial3D
	if not m.has_meta(&"wall"):
		m.set_meta(&"wall", m.albedo_texture)
	m.albedo_texture = tex if tex != null else m.get_meta(&"wall") as Texture2D
	m.albedo_color = Color(0.62, 0.6, 0.58) if tex != null else Color.WHITE


func _framing_transform() -> Transform3D:
	var h := _figure_h
	match framing:
		&"face":
			var eye := Vector3(0.0, h - 0.17, 0.0)
			return Transform3D(Basis.IDENTITY, eye + Vector3(0.0, 0.02, 1.55)).looking_at(eye + Vector3(0.0, -0.07, 0.0), Vector3.UP)
		&"lineup":
			var n := maxi(_rigs.size(), 1)
			var dist := 2.6 + 0.85 * float(n)
			var mid := Vector3(0.0, h * 0.52, 0.0)
			return Transform3D(Basis.IDENTITY, mid + Vector3(0.0, 0.18, dist)).looking_at(mid, Vector3.UP)
		_:
			var mid := Vector3(0.0, h * 0.52, 0.0)
			return Transform3D(Basis.IDENTITY, mid + Vector3(0.0, 0.25, 4.2)).looking_at(mid, Vector3.UP)


## His page is opened: before he is drawn he has settled into how he stands now (what he holds may have changed meanwhile).
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready() and is_visible_in_tree():
		for i in 6:
			_process(0.1)


func _process(dt: float) -> void:
	if _cam == null or not (is_visible_in_tree() or planted_always):
		return                           # its page is shut: nobody sees him
	if auto_turn and not _dragging:
		yaw = wrapf(yaw + dt * 0.35, -PI, PI)
	posed_frames += 1
	for i in _rigs.size():
		var r := _rigs[i]
		if not is_instance_valid(r):
			continue
		if framing != &"lineup":
			r.rotation.y = lerp_angle(r.rotation.y, yaw, clampf(dt * 12.0, 0.0, 1.0))
		else:
			r.rotation.y = lineup_turn + 0.18 * (float(i) - float(_rigs.size() - 1) * 0.5) * -1.0
		r.set_pose(_anims[i].evaluate(dt))
	if _cam_t < 1.0:
		_cam_t = minf(_cam_t + dt * 3.5, 1.0)
		var k := _cam_t * _cam_t * (3.0 - 2.0 * _cam_t)
		_cam.transform = _cam_from.interpolate_with(_cam_to, k)


func _gui_input(event: InputEvent) -> void:
	# Bound actions only (data/input/actions.json): the wheel is camera_zoom_in / camera_zoom_out; a drag is any
	# held button while the pointer moves, so no raw button codes live here (input_lint).
	if InputMap.has_action(&"camera_zoom_in") and event.is_action_pressed(&"camera_zoom_in"):
		set_framing(&"face")
		accept_event()
	elif InputMap.has_action(&"camera_zoom_out") and event.is_action_pressed(&"camera_zoom_out"):
		set_framing(&"body")
		accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_dragging = mm.button_mask != 0
		if _dragging:
			yaw = wrapf(yaw + mm.relative.x * 0.012, -PI, PI)
			accept_event()


## The preview's own picture (for captures and tests).
func picture() -> Image:
	return _vp.get_texture().get_image() if _vp != null else null


func rig_count() -> int:
	return _rigs.size()
