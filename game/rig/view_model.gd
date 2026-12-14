class_name ViewModel
extends Node3D
## The 1st-person weapon presentation (a "viewmodel"): the player's own arm and weapon drawn in the
## SINGLE main Camera3D pass via `res://shaders/viewmodel_depth.gdshader`, with ZERO SubViewport,
## ZERO CanvasLayer, and ZERO full-screen TextureRect composite overhead.
##
## How it is drawn: the viewmodel root tracks the active main Camera3D (or attaches directly to it),
## renders on main layer 1 (`VM_RENDER_LAYER`) with shadow casting disabled, and uses
## `viewmodel_depth.gdshader` to compress clip-space depth into the front depth slice (Reverse-Z
## `[1 - depth_scale, 1]` on Forward+/Mobile; Standard-Z `[-1, -1 + 2 * depth_scale]` on GL) at
## `VM_FOV` vertical field of view. Thus the weapon never clips into walls while sharing the main
## camera's exact directional/point lights, shadows, environment reflections, and MSAA.
##
## `camera` is retained purely as an INACTIVE (`current = false`) lightweight frustum/projection
## reference node so existing tests and coverage queries (`coverage()`, `is_position_in_frustum()`)
## keep working without creating any second render pass or SubViewport.
##
## Motion: a pose is {grip: Vector3, blade: Vector3} in the anchor's space (camera space scaled by
## VM_SCALE; -z ahead, +x right, +y up). Includes smooth mouse-look inertia lag and damped recoil
## spring hooks for combat impacts, blocks, and Phase 5/6 weapon feel.

const S := 1.0 / 16.0
const VM_LAYER := 1 << 11          # legacy render layer bitmask (masked out of main_cam by PlayerController)
const VM_RENDER_LAYER := 1         # main camera pass render layer (drawn directly by main Camera3D)
const VM_FOV := 62.0
const VM_SCALE := 0.42             # the arm and weapon at 0.42 scale = the same picture at 1/0.42 the distance
const DEFAULT_DEPTH_SCALE := 0.12  # Reverse-Z front slice [0.88, 1.0] (strictly ahead of nearby walls)
const VIEWMODEL_SHADER_PATH := "res://shaders/viewmodel_depth.gdshader"
const SHOULDER_R := Vector3(0.95, -1.1, 0.25)   # where the right arm comes from (off-screen, low right)
const SHOULDER_L := Vector3(-0.95, -1.1, 0.25)

## Viewmodel poses (anchor space). Blade family; the heavy family uses the same keys moved down (HEAVY_OFF).
## Cuts cross the middle of the screen only around their mid key (the hit), then leave it.
const POSES := {
	&"ready": {grip = Vector3(0.74, -0.70, -1.05), blade = Vector3(0.02, 0.80, -0.60)},
	&"block": {grip = Vector3(0.38, -0.30, -1.0), blade = Vector3(-0.98, 0.12, -0.15)},
	&"lowered": {grip = Vector3(0.7, -0.95, -0.9), blade = Vector3(-0.2, 0.5, -0.85)},
	&"right_wind": {grip = Vector3(0.95, -0.10, -1.0), blade = Vector3(0.50, 0.80, 0.25)},
	&"right_mid": {grip = Vector3(0.15, -0.40, -1.15), blade = Vector3(-0.80, 0.05, -0.60)},
	&"right_end": {grip = Vector3(-0.80, -0.70, -0.85), blade = Vector3(-0.75, -0.30, 0.55)},
	&"left_wind": {grip = Vector3(-0.35, -0.10, -1.0), blade = Vector3(-0.55, 0.80, 0.20)},
	&"left_mid": {grip = Vector3(0.20, -0.40, -1.15), blade = Vector3(0.80, 0.05, -0.60)},
	&"left_end": {grip = Vector3(1.05, -0.75, -0.80), blade = Vector3(0.80, -0.30, 0.50)},
	&"overhead_wind": {grip = Vector3(0.55, 0.30, -0.55), blade = Vector3(-0.05, 0.55, 0.85)},
	&"overhead_mid": {grip = Vector3(0.20, -0.05, -1.15), blade = Vector3(-0.08, 0.30, -0.95)},
	&"overhead_end": {grip = Vector3(0.15, -0.85, -0.95), blade = Vector3(-0.10, -0.85, -0.50)},
	&"thrust_wind": {grip = Vector3(0.75, -0.62, -0.55), blade = Vector3(-0.20, 0.12, -0.97)},
	&"thrust_mid": {grip = Vector3(0.30, -0.35, -1.25), blade = Vector3(-0.22, 0.10, -0.97)},
	&"thrust_end": {grip = Vector3(0.18, -0.30, -1.55), blade = Vector3(-0.15, 0.08, -0.98)},
	&"shove_wind": {grip = Vector3(0.75, -0.75, -0.7), blade = Vector3(-0.1, 0.7, -0.7)},
	&"shove_hit": {grip = Vector3(0.55, -0.55, -1.4), blade = Vector3(-0.1, 0.8, -0.6)},
}
const HEAVY_OFF := Vector3(0.0, -0.22, 0.1)

const SWAY_MAX_POS := Vector3(0.055, 0.045, 0.03)
const SWAY_MAX_ROT := Vector3(0.06, 0.08, 0.07)
const RECOIL_MAX_POS := Vector3(0.16, 0.16, 0.24)
const RECOIL_MAX_ROT := Vector3(0.35, 0.25, 0.25)

var player: Node                   # the RigActor (optional in standalone camera-attached mode)
var camera: Camera3D               # INACTIVE (current=false) frustum reference node (0 SubViewports!)
var attached_camera: Camera3D      # main Camera3D currently driving this viewmodel
var anchor: Node3D
var arm_r: Node3D                  # origin = the right fist's wrist joint; -y along the forearm to the fist
var arm_l: Node3D
var weapon: Node3D
var family := &""
var enabled := true

## Phase 5 / Phase 6 feel hooks: mouse-look inertia lag & damped impact recoil spring.
var look_sway_enabled := true
var sway_strength := 1.0
var sway_offset := Vector3.ZERO
var sway_rot := Vector3.ZERO
var recoil_offset := Vector3.ZERO
var recoil_rot := Vector3.ZERO
var depth_scale := DEFAULT_DEPTH_SCALE

var _sock_local := Vector3.ZERO    # weapon socket in hand-bone space
var _cur := {}                     # current (smoothed) pose
var _desc: Dictionary
var _mat: Material
var _glow: Material
var _vm_mat: ShaderMaterial
var _vm_glow_mat: ShaderMaterial
var _sway_target := Vector3.ZERO
var _sway_rot_target := Vector3.ZERO
var _recoil_vel := Vector3.ZERO
var _recoil_rot_vel := Vector3.ZERO
var _prev_cam_basis := Basis.IDENTITY
var _has_prev_cam := false
var _built := false


func _init(p: Node = null, desc: Dictionary = {}, mat: Material = null, glow: Material = null) -> void:
	player = p
	_desc = desc
	_mat = mat
	_glow = glow
	name = "ViewModel"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


static func get_viewmodel_shader() -> Shader:
	if ResourceLoader.exists(VIEWMODEL_SHADER_PATH):
		return ResourceLoader.load(VIEWMODEL_SHADER_PATH) as Shader
	return null


## Builds a ShaderMaterial backed by `viewmodel_depth.gdshader`, optionally transferring PBR
## properties from an existing StandardMaterial3D (for Phase 6 detailed multi-material weapons).
static func create_viewmodel_material(
		source_mat: Material = null,
		is_glow: bool = false,
		p_depth_scale: float = DEFAULT_DEPTH_SCALE,
		vm_fov: float = VM_FOV
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = get_viewmodel_shader()
	sm.set_shader_parameter(&"depth_scale", clampf(p_depth_scale, 0.02, 1.0))
	sm.set_shader_parameter(&"viewmodel_fov", clampf(vm_fov, 0.0, 110.0))
	if source_mat is StandardMaterial3D:
		var std := source_mat as StandardMaterial3D
		sm.set_shader_parameter(&"albedo_color", std.albedo_color)
		sm.set_shader_parameter(&"use_vertex_color", std.vertex_color_use_as_albedo)
		sm.set_shader_parameter(&"use_voxel_surface_pbr", false)
		if std.albedo_texture != null:
			sm.set_shader_parameter(&"albedo_texture", std.albedo_texture)
			sm.set_shader_parameter(&"use_albedo_texture", true)
		else:
			sm.set_shader_parameter(&"use_albedo_texture", false)
		sm.set_shader_parameter(&"roughness", std.roughness)
		sm.set_shader_parameter(&"metallic", std.metallic)
		sm.set_shader_parameter(&"specular", std.metallic_specular)
		if std.emission_enabled or is_glow:
			sm.set_shader_parameter(&"emission_color", Vector3(std.emission.r, std.emission.g, std.emission.b) if std.emission_enabled else Vector3.ONE)
			sm.set_shader_parameter(&"emission_energy", std.emission_energy_multiplier if std.emission_enabled else 1.5)
	else:
		sm.set_shader_parameter(&"albedo_color", Color.WHITE)
		sm.set_shader_parameter(&"use_vertex_color", true)
		sm.set_shader_parameter(&"use_albedo_texture", false)
		sm.set_shader_parameter(&"use_voxel_surface_pbr", not is_glow)
		sm.set_shader_parameter(&"roughness", 0.35 if is_glow else 0.84)
		sm.set_shader_parameter(&"metallic", 0.0)
		sm.set_shader_parameter(&"specular", 0.34)
		if is_glow:
			sm.set_shader_parameter(&"emission_color", Vector3.ONE)
			sm.set_shader_parameter(&"emission_energy", 1.6)
	return sm


func _ensure_vm_materials() -> void:
	if _vm_mat == null:
		_vm_mat = create_viewmodel_material(_mat if _mat is StandardMaterial3D else null, false, depth_scale, VM_FOV)
	if _vm_glow_mat == null:
		_vm_glow_mat = create_viewmodel_material(_glow if _glow is StandardMaterial3D else null, true, depth_scale, VM_FOV)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_ensure_vm_materials()

	# Inactive reference Camera3D: NEVER renders and NEVER owns a SubViewport; kept solely for
	# frustum/projection math parity (`coverage()`, `is_position_in_frustum()`).
	camera = Camera3D.new()
	camera.name = "VMCameraRef"
	camera.fov = VM_FOV
	camera.near = 0.02
	camera.far = 4.0
	camera.cull_mask = VM_LAYER
	camera.current = false
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	if camera.current:
		camera.clear_current(false)

	anchor = Node3D.new()
	anchor.name = "Anchor"
	anchor.scale = Vector3.ONE * VM_SCALE
	camera.add_child(anchor)

	arm_r = _make_arm(&"_r")
	arm_l = _make_arm(&"_l")
	arm_l.visible = false
	_cur = (POSES[&"ready"] as Dictionary).duplicate()
	anchor.visible = enabled
	visible = enabled


func _ready() -> void:
	_ensure_built()
	if camera != null and camera.current:
		camera.clear_current(false)
	if get_parent() is Camera3D:
		attached_camera = get_parent() as Camera3D
		transform = Transform3D.IDENTITY
		_has_prev_cam = false


func _make_arm(side: StringName) -> Node3D:
	var arm := Node3D.new()
	arm.name = "Arm" + String(side)
	anchor.add_child(arm)
	var joints: Dictionary = _desc.get("joints", {}) as Dictionary
	var parts_dict: Dictionary = _desc.get("parts", {}) as Dictionary
	var hand_key := StringName("hand" + String(side))
	var has_rig_desc := joints.has(hand_key) and not parts_dict.is_empty()
	var hand_j: Vector3 = joints.get(hand_key, Vector3.ZERO)
	if has_rig_desc:
		# The arm is one straight stick: hand, forearm and upper arm at their joints above the wrist, plus a
		# second upper-arm sleeve so the arm runs off the edge of the screen.
		var parts := [[&"hand", 0.0], [&"lower_arm", 0.0], [&"upper_arm", 0.0], [&"upper_arm", 3.0]]
		for e: Array in parts:
			var b := StringName(String(e[0]) + String(side))
			var part: Dictionary = parts_dict.get(b, {})
			if part.is_empty():
				continue
			var v: VoxelVolume = part.volume
			var sz := v.get_size()
			var mi := MeshInstance3D.new()
			mi.mesh = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, part.offset)
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, _vm_glow_mat if mi.mesh.surface_get_name(i) == "glow" else _vm_mat)
			mi.position = ((joints[b] as Vector3) - hand_j + Vector3(0, float(e[1]), 0)) * S
			arm.add_child(mi)
	var sock := Node3D.new()
	sock.name = "Socket"
	var sockets: Dictionary = _desc.get("sockets", {}) as Dictionary
	var sock_key := StringName("weapon" + String(side))
	if sockets.has(sock_key):
		var sd: Array = sockets[sock_key]
		sock.position = ((sd[1] as Vector3) - hand_j) * S
	else:
		sock.position = Vector3.ZERO
	if side == &"_r":
		_sock_local = sock.position
	arm.add_child(sock)
	apply_viewmodel_shader(arm)
	return arm


## Recursively configures every GeometryInstance3D / MeshInstance3D under `node` for single-pass
## main-camera ViewModel rendering: main render layer 1, no shadow casting, generous cull margin,
## and `viewmodel_depth.gdshader` applied to every surface (preserving PBR StandardMaterial3D params).
func apply_viewmodel_shader(node: Node, p_depth_scale: float = -1.0, p_vm_fov: float = -1.0) -> int:
	if node == null:
		return 0
	_ensure_vm_materials()
	var eff_depth := depth_scale if p_depth_scale < 0.0 else clampf(p_depth_scale, 0.02, 1.0)
	var eff_fov := VM_FOV if p_vm_fov < 0.0 else clampf(p_vm_fov, 0.0, 110.0)
	var shader := get_viewmodel_shader()
	var updated := 0
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is GeometryInstance3D:
			var gi := cur as GeometryInstance3D
			gi.layers = VM_RENDER_LAYER
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gi.extra_cull_margin = maxf(gi.extra_cull_margin, 4.0)
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var surf_count := mi.mesh.get_surface_count()
				for i in surf_count:
					var existing := mi.get_surface_override_material(i)
					if existing == null:
						existing = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(i)
					if existing is ShaderMaterial and (existing as ShaderMaterial).shader == shader and shader != null:
						(existing as ShaderMaterial).set_shader_parameter(&"depth_scale", eff_depth)
						(existing as ShaderMaterial).set_shader_parameter(&"viewmodel_fov", eff_fov)
						updated += 1
						continue
					var surf_name: String = (mi.mesh as ArrayMesh).surface_get_name(i) if mi.mesh is ArrayMesh else ""
					var is_glow: bool = surf_name == "glow" or (existing != null and existing == _glow)
					var target_mat: ShaderMaterial
					if existing is StandardMaterial3D:
						target_mat = create_viewmodel_material(existing, is_glow, eff_depth, eff_fov)
					elif is_glow:
						target_mat = _vm_glow_mat
						if target_mat != null:
							target_mat.set_shader_parameter(&"depth_scale", eff_depth)
							target_mat.set_shader_parameter(&"viewmodel_fov", eff_fov)
					else:
						target_mat = _vm_mat
						if target_mat != null:
							target_mat.set_shader_parameter(&"depth_scale", eff_depth)
							target_mat.set_shader_parameter(&"viewmodel_fov", eff_fov)
					mi.set_surface_override_material(i, target_mat)
					updated += 1
		for ch in cur.get_children():
			stack.append(ch)
	return updated


## Attaches or binds this ViewModel directly to `main_cam` (single-pass main camera).
## When `reparent_node` is true and `main_cam` is in the tree, reparents this ViewModel directly
## as a child of `main_cam` so its local transform stays at Transform3D.IDENTITY.
func attach_to_camera(main_cam: Camera3D, reparent_node: bool = false) -> void:
	_ensure_built()
	attached_camera = main_cam
	_has_prev_cam = false
	if main_cam == null:
		return
	if reparent_node and get_parent() != main_cam:
		if get_parent() != null:
			reparent(main_cam, false)
		else:
			main_cam.add_child(self)
		transform = Transform3D.IDENTITY
	elif get_parent() == main_cam:
		transform = Transform3D.IDENTITY
	elif is_inside_tree() and main_cam.is_inside_tree():
		global_transform = main_cam.global_transform
	if camera != null:
		camera.transform = Transform3D.IDENTITY
		if camera.current:
			camera.clear_current(false)


func set_family(f: StringName) -> void:
	_ensure_built()
	family = f
	if weapon:
		weapon.queue_free()
		weapon = null
	if f != &"":
		weapon = WeaponKit.make(f, _vm_mat, _vm_glow_mat)
		arm_r.get_node("Socket").add_child(weapon)
		apply_viewmodel_shader(weapon)
	arm_l.visible = f == &"heavy"


## Attaches any custom weapon/shield Node3D (e.g., Phase 6 multi-material PBR weapons) to the
## right-hand socket and automatically applies `viewmodel_depth.gdshader` recursively.
func set_weapon(custom_weapon: Node3D, family_name: StringName = &"custom") -> void:
	_ensure_built()
	if weapon != null and weapon != custom_weapon:
		weapon.queue_free()
		weapon = null
	family = family_name if custom_weapon != null else &""
	weapon = custom_weapon
	if weapon != null:
		var sock := arm_r.get_node("Socket") as Node3D
		if weapon.get_parent() != sock:
			if weapon.get_parent() != null:
				weapon.get_parent().remove_child(weapon)
			sock.add_child(weapon)
		apply_viewmodel_shader(weapon)
	arm_l.visible = family == &"heavy" and weapon != null and weapon.get_node_or_null("GripL") != null


## Unified equip helper accepting either a weapon family StringName/String or a custom Node3D mesh.
func equip(weapon_or_family: Variant, family_name: StringName = &"") -> void:
	if weapon_or_family == null:
		set_family(&"")
	elif weapon_or_family is Node3D:
		set_weapon(weapon_or_family as Node3D, family_name if family_name != &"" else &"custom")
	else:
		set_family(StringName(String(weapon_or_family)))


func set_shown(on: bool) -> void:
	enabled = on
	visible = on
	if anchor != null:
		anchor.visible = on


func set_visible_mode(on: bool) -> void:
	set_shown(on)


## Adds mouse/stick look inertia lag impulse (pixels/radians delta, x=yaw, y=pitch).
func add_look_impulse(look_delta: Vector2) -> void:
	if not look_sway_enabled or sway_strength <= 0.0001:
		return
	var s := sway_strength
	_sway_target.x = clampf(_sway_target.x - look_delta.x * 0.0018 * s, -SWAY_MAX_POS.x, SWAY_MAX_POS.x)
	_sway_target.y = clampf(_sway_target.y + look_delta.y * 0.0015 * s, -SWAY_MAX_POS.y, SWAY_MAX_POS.y)
	_sway_rot_target.y = clampf(_sway_rot_target.y - look_delta.x * 0.0022 * s, -SWAY_MAX_ROT.y, SWAY_MAX_ROT.y)
	_sway_rot_target.x = clampf(_sway_rot_target.x - look_delta.y * 0.0018 * s, -SWAY_MAX_ROT.x, SWAY_MAX_ROT.x)
	_sway_rot_target.z = clampf(_sway_rot_target.z + look_delta.x * 0.0020 * s, -SWAY_MAX_ROT.z, SWAY_MAX_ROT.z)


## Injects a damped spring recoil kick in anchor space (position + optional euler rotation).
func add_recoil(kick_pos: Vector3, kick_rot: Vector3 = Vector3.ZERO) -> void:
	_recoil_vel += kick_pos * 10.0
	_recoil_rot_vel += kick_rot * 10.0


## Convenience combat feel impulse for weapon swings (Phase 5/6).
func trigger_swing_impulse(dir: StringName = &"right", heavy: bool = false) -> void:
	var mag := 1.45 if heavy else 0.85
	match dir:
		&"left":
			add_recoil(Vector3(0.04, -0.02, 0.06) * mag, Vector3(-0.04, 0.08, -0.06) * mag)
		&"overhead":
			add_recoil(Vector3(0.0, -0.08, 0.07) * mag, Vector3(-0.12, 0.0, 0.0) * mag)
		&"thrust":
			add_recoil(Vector3(0.0, 0.01, -0.09) * mag, Vector3(0.03, 0.0, 0.0) * mag)
		_:
			add_recoil(Vector3(-0.04, -0.02, 0.06) * mag, Vector3(-0.04, -0.08, 0.06) * mag)


## Convenience combat feel impulse when blocking/parrying an incoming strike.
func trigger_block_impact(strength: float = 1.0) -> void:
	var k := clampf(strength, 0.2, 2.5)
	add_recoil(Vector3(0.02, -0.03, 0.11) * k, Vector3(0.10, -0.05, 0.08) * k)


func reset_springs() -> void:
	sway_offset = Vector3.ZERO
	sway_rot = Vector3.ZERO
	_sway_target = Vector3.ZERO
	_sway_rot_target = Vector3.ZERO
	recoil_offset = Vector3.ZERO
	recoil_rot = Vector3.ZERO
	_recoil_vel = Vector3.ZERO
	_recoil_rot_vel = Vector3.ZERO
	_has_prev_cam = false


func _step_springs(main_cam: Camera3D, dt: float) -> void:
	if dt <= 0.0:
		return
	var safe_dt := minf(dt, 0.05)
	if look_sway_enabled and main_cam != null and main_cam.is_inside_tree():
		var cur_basis := main_cam.global_transform.basis.orthonormalized()
		if _has_prev_cam:
			var rel := _prev_cam_basis.inverse() * cur_basis
			var euler := rel.get_euler()
			# Angular velocity derived from camera rotation delta feeds subtle weapon inertia lag.
			var s := sway_strength
			_sway_target.x = clampf(_sway_target.x - euler.y * 0.22 * s, -SWAY_MAX_POS.x, SWAY_MAX_POS.x)
			_sway_target.y = clampf(_sway_target.y + euler.x * 0.18 * s, -SWAY_MAX_POS.y, SWAY_MAX_POS.y)
			_sway_rot_target.y = clampf(_sway_rot_target.y - euler.y * 0.26 * s, -SWAY_MAX_ROT.y, SWAY_MAX_ROT.y)
			_sway_rot_target.x = clampf(_sway_rot_target.x - euler.x * 0.20 * s, -SWAY_MAX_ROT.x, SWAY_MAX_ROT.x)
			_sway_rot_target.z = clampf(_sway_rot_target.z + euler.y * 0.24 * s, -SWAY_MAX_ROT.z, SWAY_MAX_ROT.z)
		_prev_cam_basis = cur_basis
		_has_prev_cam = true

	var decay := exp(-12.0 * safe_dt)
	_sway_target *= decay
	_sway_rot_target *= decay
	var k_sway := 1.0 - exp(-18.0 * safe_dt)
	sway_offset = sway_offset.lerp(_sway_target, k_sway)
	sway_rot = sway_rot.lerp(_sway_rot_target, k_sway)

	# Critically-damped harmonic recoil spring (stiffness=160, damping=22)
	const STIFFNESS := 160.0
	const DAMPING := 22.0
	var acc := -recoil_offset * STIFFNESS - _recoil_vel * DAMPING
	_recoil_vel += acc * safe_dt
	recoil_offset += _recoil_vel * safe_dt
	recoil_offset = recoil_offset.clamp(-RECOIL_MAX_POS, RECOIL_MAX_POS)
	if recoil_offset.length_squared() < 1e-7 and _recoil_vel.length_squared() < 1e-7:
		recoil_offset = Vector3.ZERO
		_recoil_vel = Vector3.ZERO

	var racc := -recoil_rot * STIFFNESS - _recoil_rot_vel * DAMPING
	_recoil_rot_vel += racc * safe_dt
	recoil_rot += _recoil_rot_vel * safe_dt
	recoil_rot = recoil_rot.clamp(-RECOIL_MAX_ROT, RECOIL_MAX_ROT)
	if recoil_rot.length_squared() < 1e-7 and _recoil_rot_vel.length_squared() < 1e-7:
		recoil_rot = Vector3.ZERO
		_recoil_rot_vel = Vector3.ZERO


## Places the viewmodel for this frame: follows `main_cam`, steps inertia/recoil springs, and poses
## the arm from the FSM / animator state.
func update(main_cam: Camera3D, dt: float) -> void:
	_ensure_built()
	if camera == null or not enabled:
		return
	if main_cam != null:
		attached_camera = main_cam
		if camera.current:
			camera.clear_current(false)
			if main_cam.is_inside_tree() and main_cam.get_viewport() != null and main_cam.get_viewport().get_camera_3d() == null:
				main_cam.make_current()
		if get_parent() == main_cam:
			transform = Transform3D.IDENTITY
		elif is_inside_tree() and main_cam.is_inside_tree():
			global_transform = main_cam.global_transform
		camera.transform = Transform3D.IDENTITY
	_step_springs(main_cam, dt)
	update_pose(dt)


## Evaluates and applies the viewmodel arm/weapon pose (can also be driven standalone with an
## optional `pose_override` dictionary `{grip: Vector3, blade: Vector3}`).
func update_pose(dt: float, pose_override: Dictionary = {}) -> void:
	_ensure_built()
	if anchor == null or arm_r == null:
		return
	var target: Dictionary
	var exact := false
	if not pose_override.is_empty():
		target = pose_override
	elif player != null and player.get("fsm") != null:
		target = _target()
		var fsm: ActionFSM = player.fsm
		exact = fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE
	else:
		target = (POSES[&"ready"] as Dictionary).duplicate()
		if family == &"heavy":
			target.grip = (target.grip as Vector3) + HEAVY_OFF

	var k := 1.0 if (exact or dt <= 0.0) else (1.0 - exp(-16.0 * dt))
	for key in [&"grip", &"blade"]:
		var a: Vector3 = _cur.get(key, target[key])
		var b: Vector3 = target[key]
		_cur[key] = b if k >= 1.0 else (a.lerp(b, k) if key == &"grip" else a.slerp(b.normalized(), k).normalized())

	var grip: Vector3 = _cur.grip
	# Walking: a small figure-eight bob, like Minecraft's hand.
	if player != null and player.get("anim") != null:
		var anim: RigAnimator = player.anim
		var bob := anim.gait_w * (0.5 + 0.5 * anim.run_w)
		grip += Vector3(sin(anim.phase) * 0.035, -absf(cos(anim.phase)) * 0.045, 0.0) * bob
		grip += Vector3(0, sin(anim.t * 1.6) * 0.006, 0)

	# Apply damped mouse-look inertia lag and recoil kick
	grip += sway_offset + recoil_offset
	var blade_dir: Vector3 = (_cur.blade as Vector3).normalized()
	var total_rot := sway_rot + recoil_rot
	if total_rot.length_squared() > 1e-8:
		blade_dir = (Basis.from_euler(total_rot) * blade_dir).normalized()

	_place(arm_r, grip, blade_dir, SHOULDER_R)
	if family == &"heavy" and weapon != null:
		var gl := weapon.get_node_or_null("GripL") as Node3D
		if gl != null:
			var gl_anchor := anchor.global_transform.affine_inverse() * gl.global_position if anchor.is_inside_tree() else (arm_r.transform * (arm_r.get_node("Socket") as Node3D).transform * weapon.transform * gl.position)
			_place(arm_l, gl_anchor, blade_dir, SHOULDER_L, false)


## The pose the FSM asks for (anchor space).
func _target() -> Dictionary:
	var fsm: ActionFSM = player.fsm
	var out: Dictionary
	if fsm.clip != &"" and (fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE):
		out = _sample(fsm)
	elif fsm.state == ActionFSM.State.BLOCK:
		out = POSES[&"block"]
	elif fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
		out = POSES[&"lowered"]
	else:
		out = POSES[&"ready"]
	out = out.duplicate()
	if family == &"heavy":
		out.grip = (out.grip as Vector3) + HEAVY_OFF
	return out


## Samples the clip the body is playing on the same keys and clock (smoothstep between keys, as the
## animator does). A charged swing winds a little deeper.
func _sample(fsm: ActionFSM) -> Dictionary:
	var c: Dictionary = player.style.clip(fsm.clip)
	var keys: Array = c.get("keys", [])
	if keys.is_empty():
		return POSES[&"ready"]
	var ct := fsm.clip_t
	var a: Dictionary = _pose_for(keys[0][1])
	var b: Dictionary = a
	var f := 0.0
	if ct > float(keys[0][0]):
		a = _pose_for(keys[-1][1])
		b = a
		for i in range(keys.size() - 1):
			if ct <= float(keys[i + 1][0]):
				a = _pose_for(keys[i][1])
				b = _pose_for(keys[i + 1][1])
				f = (ct - float(keys[i][0])) / maxf(float(keys[i + 1][0]) - float(keys[i][0]), 0.0001)
				f = f * f * (3.0 - 2.0 * f)
				break
	var grip := (a.grip as Vector3).lerp(b.grip, f)
	var fb := f
	if b == POSES[&"ready"] and a != b:
		# The recovery comes back low, under the target, and the blade only rises once the hand is home,
		# so the cut crosses the middle of the screen once (at the hit) and not again on the way back.
		grip.y -= sin(f * PI) * 0.45
		fb = f * f * f
	var blade := (a.blade as Vector3).normalized().slerp((b.blade as Vector3).normalized(), fb).normalized()
	if fsm.state == ActionFSM.State.WINDUP and fsm.charge() > 0.0:
		var deep := fsm.charge() * 0.15
		grip += (grip - (POSES[&"ready"].grip as Vector3)) * deep
	return {grip = grip, blade = blade}


## A key pose name from the style (e.g. &"blade_right_wind") -> a viewmodel pose.
func _pose_for(style_pose: StringName) -> Dictionary:
	var s := String(style_pose)
	var cut := s.find("_")
	var tail := StringName(s.substr(cut + 1)) if cut >= 0 else style_pose
	return POSES.get(tail, POSES[&"ready"])


## Puts an arm so its fist is at `grip` with the weapon's +z along `blade` and the forearm reaching back
## toward `shoulder`.
func _place(arm: Node3D, grip: Vector3, blade: Vector3, shoulder: Vector3, holds := true) -> void:
	var z := blade.normalized()
	var back := (shoulder - grip).normalized()       # fist -> elbow: the hand's +y
	var y := back - z * back.dot(z)
	if y.length_squared() < 0.01:
		y = Vector3.UP - z * z.y
	y = y.normalized()
	var x := y.cross(z).normalized()
	var bas := Basis(x, y, z)
	if not holds:
		# The off hand only grips: its forearm comes straight from its own shoulder.
		y = back
		z = (bas.z - y * bas.z.dot(y)).normalized()
		x = y.cross(z).normalized()
		bas = Basis(x, y, z)
	arm.transform = Transform3D(bas, grip - bas * _sock_local)


## Screen coverage of the viewmodel (fraction of the screen, 0..1) rasterised on a coarse grid from the
## real mesh triangles: the test of "the weapon at rest does not fill the view".
func coverage(grid := Vector2i(160, 90), aspect := 16.0 / 9.0) -> Dictionary:
	_ensure_built()
	var cells := PackedByteArray()
	cells.resize(grid.x * grid.y)
	var in_tree := camera.is_inside_tree()
	var inv := camera.global_transform.affine_inverse() if in_tree else Transform3D.IDENTITY
	var ty := tan(deg_to_rad(camera.fov) * 0.5)
	var tx := ty * aspect
	var tris := _triangles(anchor, anchor.transform)
	for tri: Array in tris:
		var pts := PackedVector2Array()
		var behind := false
		for wp: Vector3 in tri:
			var c := (inv * wp) if in_tree else wp
			if c.z > -0.001:
				behind = true
				break
			pts.append(Vector2(c.x / -c.z / tx, c.y / -c.z / ty))
		if behind:
			continue
		var lo := Vector2(minf(pts[0].x, minf(pts[1].x, pts[2].x)), minf(pts[0].y, minf(pts[1].y, pts[2].y)))
		var hi := Vector2(maxf(pts[0].x, maxf(pts[1].x, pts[2].x)), maxf(pts[0].y, maxf(pts[1].y, pts[2].y)))
		var x0 := clampi(int(floor((lo.x + 1.0) * 0.5 * grid.x)), 0, grid.x - 1)
		var x1 := clampi(int(ceil((hi.x + 1.0) * 0.5 * grid.x)), 0, grid.x - 1)
		var y0 := clampi(int(floor((lo.y + 1.0) * 0.5 * grid.y)), 0, grid.y - 1)
		var y1 := clampi(int(ceil((hi.y + 1.0) * 0.5 * grid.y)), 0, grid.y - 1)
		for gy in range(y0, y1 + 1):
			for gx in range(x0, x1 + 1):
				var q := Vector2((gx + 0.5) / grid.x * 2.0 - 1.0, (gy + 0.5) / grid.y * 2.0 - 1.0)
				if Geometry2D.point_is_inside_triangle(q, pts[0], pts[1], pts[2]):
					cells[gy * grid.x + gx] = 1
	var n := 0
	for v in cells:
		n += v
	return {fraction = float(n) / cells.size(), cells = cells, grid = grid}


## Whether a screen point (NDC, y up) is covered, given a coverage() result.
static func covered(cov: Dictionary, ndc: Vector2) -> bool:
	var g: Vector2i = cov.grid
	var gx := int((ndc.x + 1.0) * 0.5 * g.x)
	var gy := int((ndc.y + 1.0) * 0.5 * g.y)
	if gx < 0 or gy < 0 or gx >= g.x or gy >= g.y:
		return false
	return (cov.cells as PackedByteArray)[gy * g.x + gx] == 1


func _triangles(n: Node, local_xf := Transform3D.IDENTITY) -> Array:
	var out := []
	var in_tree := camera != null and camera.is_inside_tree()
	for c in n.get_children():
		if not (c is Node3D):
			continue
		var c3 := c as Node3D
		if not c3.visible:
			continue
		var c_xf := local_xf * c3.transform
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var vis := mi.is_visible_in_tree() if in_tree else true
			if vis and mi.mesh != null:
				var f := mi.mesh.get_faces()
				var xf := mi.global_transform if in_tree else c_xf
				for i in range(0, f.size(), 3):
					out.append([xf * f[i], xf * f[i + 1], xf * f[i + 2]])
		out.append_array(_triangles(c, c_xf))
	return out
