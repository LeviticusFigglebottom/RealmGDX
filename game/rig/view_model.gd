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
##
## Framing (VOXEL_GEAR_SPEC 5.9): both forearms rise from the bottom corners of the screen, the fists sit
## in the lower third, and what they hold is what the body holds: the weapon in the right hand, a strapped
## shield on the left forearm (its back to the player), the bow in the left hand with the right on the
## string. The kit (`fp_kit`) is read from the weapon itself: one_hand, shield, two_hand, polearm, bow,
## staff, dagger. KIT_POSES holds each kit's rest, guard and driven-back poses; the swing keys (POSES) are
## shared. The visible area is measured by coverage() (gate G-9: at most 15 % at rest).

const S := 1.0 / 16.0
const VM_LAYER := 1 << 11          # legacy render layer bitmask (masked out of main_cam by PlayerController)
const VM_RENDER_LAYER := 1         # main camera pass render layer (drawn directly by main Camera3D)
const VM_FOV := 62.0
const SLEEVE_LONG := 5.0           # how many times its length the sculpted upper sleeve is drawn in first person
const VM_SCALE := 0.42             # the arm and weapon at 0.42 scale = the same picture at 1/0.42 the distance
const DEFAULT_DEPTH_SCALE := 0.12  # Reverse-Z front slice [0.88, 1.0] (strictly ahead of nearby walls)
const VIEWMODEL_SHADER_PATH := "res://shaders/viewmodel_depth.gdshader"
const SHOULDER_R := Vector3(0.80, -1.30, -0.10)   # where the right arm comes from (off-screen, low right)
const DRAW_ARM := Vector3(0.42, -0.35, 1.0)        # the string hand's forearm runs back beside the arrow, so only its fingers are in view
const SHOULDER_L := Vector3(-0.80, -1.30, -0.10)
## The fist is rigid round what it holds; the sleeve turns about the wrist toward the shoulder, this far at most.
const WRIST_MAX := 1.31             # radians (75 degrees): how far the sleeve leaves the hand's line
const FP_KITS: Array[StringName] = [&"one_hand", &"shield", &"two_hand", &"polearm", &"bow", &"staff", &"dagger"]

## Viewmodel poses (anchor space). Blade family; the heavy family uses the same keys moved down (HEAVY_OFF).
## Cuts cross the middle of the screen only around their mid key (the hit); the follow-through ends with the
## fist on the lower edge (combat-anim r2: it used to leave the view for 0.2 s, an empty, flat beat).
const POSES := {
	&"ready": {grip = Vector3(0.74, -0.70, -1.05), blade = Vector3(0.02, 0.80, -0.60)},
	&"block": {grip = Vector3(0.38, -0.30, -1.0), blade = Vector3(-0.98, 0.12, -0.15)},
	&"lowered": {grip = Vector3(0.7, -0.95, -0.9), blade = Vector3(-0.2, 0.5, -0.85)},
	&"right_wind": {grip = Vector3(0.72, -0.05, -1.05), blade = Vector3(0.35, 0.55, -0.75)},
	&"right_mid": {grip = Vector3(0.15, -0.40, -1.15), blade = Vector3(-0.80, 0.05, -0.60)},
	&"right_end": {grip = Vector3(-0.68, -0.44, -0.90), blade = Vector3(-0.75, -0.30, 0.55)},
	&"left_wind": {grip = Vector3(-0.40, -0.05, -1.05), blade = Vector3(-0.35, 0.55, -0.75)},
	&"left_mid": {grip = Vector3(0.20, -0.40, -1.15), blade = Vector3(0.80, 0.05, -0.60)},
	&"left_end": {grip = Vector3(0.86, -0.46, -0.88), blade = Vector3(0.80, -0.30, 0.50)},
	&"overhead_wind": {grip = Vector3(0.45, 0.18, -1.05), blade = Vector3(-0.10, 0.60, -0.80)},
	&"overhead_mid": {grip = Vector3(0.20, -0.05, -1.15), blade = Vector3(-0.08, 0.30, -0.95)},
	&"overhead_end": {grip = Vector3(0.15, -0.50, -0.95), blade = Vector3(-0.10, -0.85, -0.50)},
	# The point drives along its own line (test_weapon_fit "thrust"): the blade is laid on the fist's travel.
	&"thrust_wind": {grip = Vector3(0.75, -0.62, -0.55), blade = Vector3(-0.40, 0.22, -0.89)},
	&"thrust_mid": {grip = Vector3(0.30, -0.35, -1.25), blade = Vector3(-0.40, 0.21, -0.89)},
	&"thrust_end": {grip = Vector3(0.18, -0.30, -1.55), blade = Vector3(-0.34, 0.16, -0.93)},
	&"shove_wind": {grip = Vector3(0.75, -0.75, -0.7), blade = Vector3(-0.1, 0.7, -0.7)},
	&"shove_hit": {grip = Vector3(0.55, -0.55, -1.4), blade = Vector3(-0.1, 0.8, -0.6)},
}
const HEAVY_OFF := Vector3(0.0, -0.22, 0.1)
## The staff's held casting coils (combat-anim r2): the charge is held here while the glow fills, so the staff
## stays in sight, upright before the right side of the view (the shared keys moved down by HEAVY_OFF left the
## view for the whole charge: 0.6 s of an empty screen).
const STAFF_WIND := {
	&"thrust_wind": {grip = Vector3(0.55, -0.50, -0.70), blade = Vector3(-0.38, 0.30, -0.87)},
	&"right_wind": {grip = Vector3(0.72, -0.30, -1.0), blade = Vector3(0.30, 0.85, -0.40)},
	&"left_wind": {grip = Vector3(-0.20, -0.30, -1.0), blade = Vector3(-0.30, 0.85, -0.40)},
	&"overhead_wind": {grip = Vector3(0.45, 0.02, -1.0), blade = Vector3(-0.05, 0.85, -0.50)},
}

## The weapon hand at rest (`ready`), on guard (`block`), driven back (`lowered`) and carried out of a fight
## (`relaxed`: lower and nearer, on the right, never over the middle of the view; CombatReadiness), per kit. Screen: the
## view is 0.60 * depth high and 1.07 * depth wide each side of the centre, so a grip at (0.53, -0.37, -1.0)
## stands half-way out to the right and 62 % of the way down.
const KIT_POSES := {
	&"one_hand": {
		ready = {grip = Vector3(0.534, -0.372, -1.0), blade = Vector3(-0.35, 0.45, -0.82)},
		block = {grip = Vector3(0.38, -0.30, -1.0), blade = Vector3(-0.98, 0.12, -0.15)},
		lowered = {grip = Vector3(0.62, -0.50, -0.9), blade = Vector3(-0.25, 0.20, -0.95)},
		relaxed = {grip = Vector3(0.60, -0.62, -0.80), blade = Vector3(-0.12, 0.10, -0.99)},
	},
	&"shield": {
		ready = {grip = Vector3(0.534, -0.372, -1.0), blade = Vector3(-0.35, 0.45, -0.82)},
		# Behind the board the sword waits cocked, point up.
		block = {grip = Vector3(0.60, -0.40, -0.95), blade = Vector3(-0.12, 0.62, -0.77)},
		lowered = {grip = Vector3(0.62, -0.50, -0.9), blade = Vector3(-0.25, 0.20, -0.95)},
		relaxed = {grip = Vector3(0.60, -0.62, -0.80), blade = Vector3(-0.12, 0.10, -0.99)},
	},
	&"two_hand": {
		ready = {grip = Vector3(0.52, -0.46, -0.85), blade = Vector3(-0.10, 0.62, -0.78)},
		block = {grip = Vector3(0.40, -0.44, -1.02), blade = Vector3(-0.95, 0.28, -0.12)},
		lowered = {grip = Vector3(0.56, -0.56, -0.85), blade = Vector3(-0.15, 0.40, -0.90)},
		relaxed = {grip = Vector3(0.56, -0.66, -0.78), blade = Vector3(-0.18, 0.40, -0.90)},
	},
	&"polearm": {
		ready = {grip = Vector3(0.385, -0.346, -0.8), blade = Vector3(-0.22, 0.16, -0.96)},
		block = {grip = Vector3(0.42, -0.46, -1.08), blade = Vector3(-0.93, 0.33, -0.15)},
		lowered = {grip = Vector3(0.44, -0.48, -0.8), blade = Vector3(-0.25, 0.02, -0.97)},
		relaxed = {grip = Vector3(0.64, -0.52, -0.82), blade = Vector3(-0.06, 0.96, -0.27)},
	},
	&"staff": {
		ready = {grip = Vector3(0.62, -0.36, -1.0), blade = Vector3(-0.10, 0.96, -0.26)},
		block = {grip = Vector3(0.40, -0.34, -1.0), blade = Vector3(-0.55, 0.80, -0.22)},
		lowered = {grip = Vector3(0.66, -0.46, -0.9), blade = Vector3(-0.05, 0.90, -0.43)},
		relaxed = {grip = Vector3(0.66, -0.46, -0.95), blade = Vector3(-0.08, 0.96, -0.26)},
	},
	&"dagger": {
		# short, so it lies across the view: pointed away from the eye it was a fist with a stub
		ready = {grip = Vector3(0.36, -0.30, -0.82), blade = Vector3(-0.56, 0.64, -0.52)},
		block = {grip = Vector3(0.30, -0.28, -0.95), blade = Vector3(-0.90, 0.40, -0.15)},
		lowered = {grip = Vector3(0.50, -0.44, -0.85), blade = Vector3(-0.2, 0.1, -0.97)},
		relaxed = {grip = Vector3(0.54, -0.60, -0.78), blade = Vector3(-0.15, 0.05, -0.99)},
	},
	# The bow is in the LEFT hand (OFF_POSES); this is the string hand, waiting low until it draws.
	&"bow": {
		ready = {grip = Vector3(0.50, -0.56, -0.85), blade = Vector3(-0.25, 0.25, -0.94)},
		block = {grip = Vector3(0.50, -0.56, -0.85), blade = Vector3(-0.25, 0.25, -0.94)},
		lowered = {grip = Vector3(0.55, -0.62, -0.8), blade = Vector3(-0.2, 0.1, -0.97)},
		relaxed = {grip = Vector3(0.55, -0.62, -0.8), blade = Vector3(-0.2, 0.1, -0.97)},
	},
}

## Heads that have a shape of their own are carried upright before the right side of the view with the flat toward the
## eye: along the view a Dane axe showed its edge only and passed for a sword. `edge`: where the fist rolls the edge to
## (its length: how far), instead of where the shoulder would have it.
const ITEM_POSES := {
	&"bastard_longsword": {ready = {grip = Vector3(0.50, -0.46, -0.88), blade = Vector3(-0.34, 0.58, -0.74), edge = Vector3(-0.80, 0.0, 0.0)}},
	&"ash_spear": {ready = {grip = Vector3(0.40, -0.40, -0.85), blade = Vector3(-0.32, 0.30, -0.90), edge = Vector3(-0.70, 0.0, 0.0)}},
	&"great_dane_axe": {ready = {grip = Vector3(0.44, -0.50, -0.95), blade = Vector3(-0.30, 0.68, -0.67), edge = Vector3(-0.85, 0.0, 0.0)}},
	&"halberd": {ready = {grip = Vector3(0.44, -0.52, -0.95), blade = Vector3(-0.30, 0.62, -0.72), edge = Vector3(-0.85, 0.0, 0.0)}},
	&"lucerne_warhammer": {ready = {grip = Vector3(0.44, -0.50, -0.95), blade = Vector3(-0.30, 0.68, -0.67), edge = Vector3(-0.85, 0.0, 0.0)}},
}

## The off hand: `grip` the fist, `up` the hand's +z (a shield's top edge, a bow's upper limb), `elbow` the
## way the forearm leaves the fist. A strapped shield hangs low at rest, its top edge inside the lower third
## and its back to the player; on guard it rises to cover the lower left of the view, below the crosshair.
const OFF_POSES := {
	&"shield": {
		ready = {grip = Vector3(-0.43, -0.54, -0.95), up = Vector3(-0.05, 0.93, -0.36), elbow = Vector3(-0.90, -0.15, 0.40)},
		block = {grip = Vector3(-0.24, -0.50, -0.90), up = Vector3(0.0, 0.97, -0.25), elbow = Vector3(-0.93, -0.20, 0.30)},
		lowered = {grip = Vector3(-0.50, -0.62, -0.9), up = Vector3(-0.10, 0.85, -0.50), elbow = Vector3(-0.85, -0.20, 0.50)},
	},
	# A buckler is in the fist, its face out over the knuckles: `aim` is where the face looks (forward, toward
	# the threat on guard), the wrist turned so (weapons lane 12-17).
	&"buckler": {
		ready = {grip = Vector3(-0.44, -0.40, -0.95), up = Vector3(0.0, 0.95, -0.30), elbow = Vector3(-0.50, -0.60, 0.62), aim = Vector3(0.25, 0.10, -0.96)},
		block = {grip = Vector3(-0.16, -0.26, -1.0), up = Vector3(0.0, 0.97, -0.24), elbow = Vector3(-0.55, -0.60, 0.58), aim = Vector3(0.05, 0.05, -1.0)},
		lowered = {grip = Vector3(-0.50, -0.50, -0.9), up = Vector3(0.0, 0.90, -0.44), elbow = Vector3(-0.50, -0.60, 0.62), aim = Vector3(0.35, 0.10, -0.93)},
	},
	# Half closed and low, its knuckles just inside the view; it comes up to ward, to balance a swing (`swing`) and, beside
	# a staff, to cast (`cast`). Held up open it said "stop" beside every weapon.
	&"empty": {
		ready = {grip = Vector3(-0.50, -0.62, -0.98), up = Vector3(0.45, 0.85, -0.25), elbow = Vector3(-0.35, -0.42, 0.84)},
		block = {grip = Vector3(-0.44, -0.47, -0.98), up = Vector3(0.45, 0.85, -0.25), elbow = Vector3(-0.35, -0.52, 0.78)},
		swing = {grip = Vector3(-0.48, -0.50, -0.95), up = Vector3(0.40, 0.88, -0.25), elbow = Vector3(-0.38, -0.50, 0.78)},
		cast = {grip = Vector3(-0.40, -0.36, -0.95), up = Vector3(0.25, 0.45, -0.86), elbow = Vector3(-0.30, -0.75, 0.60)},
		lowered = {grip = Vector3(-0.55, -0.68, -0.90), up = Vector3(0.45, 0.85, -0.25), elbow = Vector3(-0.35, -0.42, 0.84)},
	},
	# The bow is canted across the view at rest, so its curve and the string read; drawn, it comes up beside the
	# sight line with the arrow on the aim. `aim` is where the bow shoots; the wrist bends between it and the
	# forearm, so the string runs beside the forearm and not through it (weapons lane).
	&"bow": {
		ready = {grip = Vector3(-0.40, -0.36, -0.98), up = Vector3(0.42, 0.84, -0.34), elbow = Vector3(-0.42, -0.62, 0.66), aim = Vector3(0.74, 0.30, -0.60)},
		# drawn: the arrow lies under the right eye and runs away to the middle of the view; the string hand is at the
		# right cheek, so the bow stands right of the middle and leans off the aim
		drawn = {grip = Vector3(0.13, -0.25, -1.12), up = Vector3(0.30, 0.95, 0.02), elbow = Vector3(-0.62, -0.52, 0.59), aim = Vector3(-0.02, 0.06, -1.0)},
		lowered = {grip = Vector3(-0.48, -0.50, -0.9), up = Vector3(0.60, 0.65, -0.47), elbow = Vector3(-0.35, -0.66, 0.66), aim = Vector3(0.60, 0.30, -0.74)},
	},
}

## The reins in first person (anchor space): both fists low and close before the body, the weapon carried low.
## (On the lower edge of the view: the view is 0.60 * depth high, so y -0.42 at depth 0.85 is 82 % of the way down.)
const RIDE_R := {grip = Vector3(0.24, -0.42, -0.85), blade = Vector3(0.45, -0.50, -0.74)}
const RIDE_L := {grip = Vector3(-0.24, -0.42, -0.85), up = Vector3(-0.30, 0.30, -0.90), elbow = Vector3(-0.35, -0.70, 0.62)}
## The view's share of a swing per direction (degrees: pitch, yaw, roll) for [coil, drive, follow-through].
const VIEW_SWAY := {
	&"right": [Vector3(0.8, -2.6, -1.4), Vector3(-1.4, 3.4, 2.0), Vector3(-0.8, 1.2, 0.8)],
	&"left": [Vector3(0.8, 2.6, 1.4), Vector3(-1.4, -3.4, -2.0), Vector3(-0.8, -1.2, -0.8)],
	&"overhead": [Vector3(1.8, 0.0, 0.4), Vector3(-2.8, 0.0, -0.4), Vector3(-1.0, 0.0, 0.0)],
	&"thrust": [Vector3(0.8, -1.0, 0.0), Vector3(-1.8, 0.8, 0.0), Vector3(-0.6, 0.2, 0.0)],
}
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
var _hand_shape := {}              # what each hand shows, or will when its meshes are in
var _hand_meshes := {}             # "_r" / "_l" -> {shape: ArrayMesh}
var weapon: Node3D
var shield: Node3D                 # the off-hand shield (set_shield), on the left forearm or fist
var family := &""
var fp_kit := &"one_hand"          # which KIT_POSES row the hands use (kit_for)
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
var _cur_l := {}                   # current (smoothed) off-hand pose
var _shield_mount: Node3D          # on the left forearm, where VoxelRig puts its shield_l socket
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
## combat-anim round two: the view itself takes part in the blow (view_sway: the camera turns into the cut,
## dips with an overhead, a kick on contact, a parry or a hit taken), and the hands react to the body's beats.
var cam_sway_enabled := true
var _cam_kick := Vector3.ZERO      # radians, a spring kicked by the beats (contact, block, parry, flinch, loose)
var _cam_kick_v := Vector3.ZERO
var _events_bound := false
var _ride_cur := 0.0               # 0..1 the hands on the reins (smoothed)
var _edge_w := 0.0                 # 0..1 how much the fist rolls the edge onto the blade's travel (live swing)
var _edge_dir := Vector3.ZERO      # anchor space: where the tip is travelling
var _rest_edge := Vector3.ZERO     # the pose's own `edge`, smoothed
var _tip_prev := Vector3.ZERO
var _tip_ok := false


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
	_sculpt_arms()
	_cur = _kit_pose(&"ready")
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


## The same sculpted fists and sleeves the body has, in place of the coarse arms as soon as they are ready.
func _sculpt_arms() -> void:
	if not FigureModel.usable() or not _desc.has("physique"):
		return
	var job := FigureModel.ArmJob.new()
	job.rd = _desc
	job.ready.connect(_arms_ready.bind(job), CONNECT_ONE_SHOT)
	if FigureModel.start(job):
		FigureModel.abandon(job)                       # it ends by itself, also when this view is gone before it
	else:
		job.run()                                      # every place is taken: these are the player's own hands


func _arms_ready(job: FigureModel.ArmJob) -> void:
	FigureModel.finished(job)
	var joints: Dictionary = _desc.joints
	for side: String in ["_r", "_l"]:
		var arm := arm_r if side == "_r" else arm_l
		var hand_j: Vector3 = joints[StringName("hand" + side)]
		if not job.meshes.has(StringName("lower_arm" + side)):
			continue
		var fore := arm.get_node("Fore") as Node3D
		for c: Node in arm.get_children() + fore.get_children():
			if c is MeshInstance3D:
				c.free()
		var shapes := {}
		for shape: StringName in HandMesh.SHAPES.keys() + HandMesh.VIEW_SHAPES:
			shapes[shape] = job.meshes.get(StringName("hand%s_%s" % [side, shape]))
		_hand_meshes[side] = shapes
		var hand := MeshInstance3D.new()
		hand.name = "Hand"
		arm.add_child(hand)
		_set_hand(side, _hand_shape.get(side, &"open"))
		if job.meshes.has(StringName("hand%s_cuff" % side)):
			var cuff := MeshInstance3D.new()
			cuff.mesh = job.meshes[StringName("hand%s_cuff" % side)]
			cuff.set_surface_override_material(0, _vm_mat)
			fore.add_child(cuff)
		for b: String in ["lower_arm", "upper_arm"]:
			var key := StringName(b + side)
			if job.meshes.has(key):
				var mi := MeshInstance3D.new()
				mi.mesh = job.meshes[key]
				mi.set_surface_override_material(0, _vm_mat)
				mi.position = ((joints[key] as Vector3) - hand_j) * S
				if b == "upper_arm":
					# Drawn out from the elbow, so the sleeve runs off the screen and its closed end is never seen.
					var elbow := ((joints[StringName("lower_arm" + side)] as Vector3) - hand_j).y * S
					mi.scale.y = SLEEVE_LONG
					mi.position.y = elbow + (mi.position.y - elbow) * SLEEVE_LONG
				fore.add_child(mi)
		apply_viewmodel_shader(arm)


## Shows one shape of hand (HandMesh.SHAPES); nothing to do until the sculpted arms are in.
func _set_hand(side: String, shape: StringName) -> void:
	_hand_shape[side] = shape
	var arm := arm_r if side == "_r" else arm_l
	var hand := arm.get_node_or_null("Hand") as MeshInstance3D
	if hand == null or not _hand_meshes.has(side):
		return
	var m: ArrayMesh = _hand_meshes[side].get(shape)
	if hand.mesh != m:
		hand.mesh = m
		if m != null:
			hand.set_surface_override_material(0, _vm_mat)


func _make_arm(side: StringName) -> Node3D:
	var arm := Node3D.new()
	arm.name = "Arm" + String(side)
	anchor.add_child(arm)
	var fore := Node3D.new()                         # the sleeve: it turns about the wrist toward the shoulder
	fore.name = "Fore"
	arm.add_child(fore)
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
			var mi := MeshInstance3D.new()
			mi.mesh = RigPhysique.part_mesh(part)
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, _vm_glow_mat if mi.mesh.surface_get_name(i) == "glow" else _vm_mat)
			mi.position = ((joints[b] as Vector3) - hand_j + Vector3(0, float(e[1]), 0)) * S
			(arm if e[0] == &"hand" else fore).add_child(mi)
	var sock := Node3D.new()
	sock.name = "Socket"
	sock.basis = VoxelGear.GRIP_FRAME
	sock.position = Vector3(0.0, -VoxelRig.FIST_DROP * S, 0.0)      # the centre of the fist, as on the body
	if side == &"_r":
		_sock_local = sock.position
	arm.add_child(sock)
	if side == &"_l":
		_shield_mount = Node3D.new()
		_shield_mount.name = "ShieldMount"
		var fore_j: Vector3 = joints.get(&"lower_arm_l", hand_j + Vector3(0, 2, 0))
		_shield_mount.position = ((fore_j - hand_j) + VoxelRig.SHIELD_MOUNT) * S
		_shield_mount.basis = VoxelGear.FOREARM_FRAME
		fore.add_child(_shield_mount)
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
	_rekit()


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
		# A bow is carried in the left hand, everything else in the right.
		var sock := (arm_l if weapon.has_method(&"set_draw_amount") else arm_r).get_node("Socket") as Node3D
		if weapon.get_parent() != sock:
			if weapon.get_parent() != null:
				weapon.get_parent().remove_child(weapon)
			sock.add_child(weapon)
		apply_viewmodel_shader(weapon)
	_rekit()


## Attaches the off-hand shield (a VoxelGear shield node, or null for none): a strapped shield rides the
## left forearm where the body's shield_l socket is, a buckler the left fist.
func set_shield(shield_node: Node3D) -> void:
	_ensure_built()
	if shield != null and shield != shield_node:
		if shield.get_parent() != null:
			shield.get_parent().remove_child(shield)
		shield.queue_free()
	shield = shield_node
	if shield != null:
		var mount: Node3D = _shield_mount if shield.get_meta(&"gear_mount", &"shield_l") == &"shield_l" else (arm_l.get_node("Socket") as Node3D)
		if shield.get_parent() != mount:
			if shield.get_parent() != null:
				shield.get_parent().remove_child(shield)
			mount.add_child(shield)
		apply_viewmodel_shader(shield)
	_rekit()


## The first-person kit a weapon (and shield) is held in.
static func kit_for(weapon_node: Node3D, family_name: StringName, has_shield := false) -> StringName:
	if weapon_node != null:
		if weapon_node.has_method(&"set_draw_amount"):
			return &"bow"
		if weapon_node.has_method(&"set_charge_amount"):
			return &"staff"
		var fam: StringName = weapon_node.get_meta(&"family", family_name)
		var hands := int(weapon_node.get_meta(&"hands", 2 if family_name == &"heavy" else 1))
		if fam == &"polearm":
			return &"polearm"
		if fam == &"short":
			return &"dagger"
		if hands >= 2 or (family_name == &"heavy" and weapon_node.get_node_or_null("GripL") != null):
			return &"two_hand"
	elif family_name == &"heavy":
		return &"two_hand"
	return &"shield" if has_shield else &"one_hand"


func _rekit() -> void:
	fp_kit = kit_for(weapon, family, shield != null)
	if arm_l != null:
		arm_l.visible = weapon != null or shield != null
	_cur_l = {}


## Which OFF_POSES row the left arm uses (&"" = it follows the weapon's GripL).
func _off_kit() -> StringName:
	if fp_kit == &"bow":
		return &"bow"
	if shield != null:
		return &"shield" if shield.get_parent() == _shield_mount else &"buckler"
	if fp_kit in [&"two_hand", &"polearm"] and weapon != null and weapon.get_node_or_null("GripL") != null and _ride_cur < 0.5:
		return &""
	return &"empty"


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
	_cam_kick = Vector3.ZERO
	_cam_kick_v = Vector3.ZERO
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

	# The view's kick: a stiff spring that overshoots once (omega 26, zeta 0.5).
	# Stepped in pieces of at most 1/120 s, like the animator's springs (SOAK-07).
	var n := RigAnimator._spring_steps(safe_dt)
	var h := safe_dt / n
	for i in n:
		var cacc := -_cam_kick * 676.0 - _cam_kick_v * 26.0
		_cam_kick_v += cacc * h
		_cam_kick += _cam_kick_v * h
	if _cam_kick.length_squared() < 1e-9 and _cam_kick_v.length_squared() < 1e-8:
		_cam_kick = Vector3.ZERO
		_cam_kick_v = Vector3.ZERO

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
	_bind_events()
	_step_springs(main_cam, dt)
	update_pose(dt)


## Evaluates and applies the viewmodel arm/weapon pose (can also be driven standalone with an
## optional `pose_override` dictionary `{grip: Vector3, blade: Vector3}`).
func update_pose(dt: float, pose_override: Dictionary = {}, state_override: StringName = &"") -> void:
	_ensure_built()
	if anchor == null or arm_r == null:
		return
	var target: Dictionary
	var exact := false
	var state := &"ready"
	if state_override != &"":
		# A named frame of the kit with no player behind it (the coverage test, a menu preview).
		state = state_override
		target = _kit_pose(state)
	elif not pose_override.is_empty():
		target = pose_override
	elif player != null and player.get("fsm") != null:
		target = _target()
		var fsm: ActionFSM = player.fsm
		exact = fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE
		if fsm.state == ActionFSM.State.BLOCK:
			state = &"block"
		elif fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
			state = &"lowered"
		elif _relaxed():
			state = &"relaxed"
	else:
		target = _kit_pose(&"ready")

	var draw := 0.0
	if fp_kit == &"bow" and weapon != null:
		draw = clampf(float(weapon.get(&"draw_amount")), 0.0, 1.0)
		exact = false                    # the bow is aimed and drawn, never swung

	var k := 1.0 if (exact or dt <= 0.0) else (1.0 - exp(-16.0 * dt))
	for key in [&"grip", &"blade"]:
		var a: Vector3 = _cur.get(key, target[key])
		var b: Vector3 = target[key]
		_cur[key] = b if k >= 1.0 else (a.lerp(b, k) if key == &"grip" else a.slerp(b.normalized(), k).normalized())

	var grip: Vector3 = _cur.grip
	var riding := player != null and player.has_method(&"is_riding") and bool(player.call(&"is_riding"))
	_ride_cur = (1.0 if riding else 0.0) if dt <= 0.0 else lerpf(_ride_cur, 1.0 if riding else 0.0, 1.0 - exp(-8.0 * dt))
	var rein_nod := Vector3.ZERO
	if _ride_cur > 0.001:
		# In the saddle: both fists low on the reins, giving with her head; what the right hand holds is carried low.
		var an: RigAnimator = player.anim
		var ph: float = an.ride_phase * TAU
		var g: StringName = an.ride_gait
		var amp := {&"walk": 0.025, &"canter": 0.05, &"gallop": 0.065}.get(g, 0.0) as float
		var post := 0.0
		if g == &"trot":
			post = smoothstep(0.0, 0.7, maxf(0.0, sin(ph)))
		rein_nod = Vector3(0.0, -0.05 * post + sin(ph * 2.0) * 0.01 * (1.0 if g == &"trot" else 0.0), -cos(ph) * amp)
		grip = grip.lerp((RIDE_R.grip as Vector3) + rein_nod, _ride_cur)
		_cur.blade = (_cur.blade as Vector3).normalized().slerp((RIDE_R.blade as Vector3).normalized(), _ride_cur)
	# Walking: a small figure-eight bob, like Minecraft's hand.
	var bob_off := Vector3.ZERO
	if player != null and player.get("anim") != null:
		var anim: RigAnimator = player.anim
		var bob := anim.gait_w * (0.5 + 0.5 * anim.run_w)
		bob_off = Vector3(sin(anim.phase) * 0.035, -absf(cos(anim.phase)) * 0.045, 0.0) * bob
		bob_off += Vector3(0, sin(anim.t * 1.6) * 0.006, 0)
	grip += bob_off

	# Apply damped mouse-look inertia lag and recoil kick
	grip += sway_offset + recoil_offset
	var blade_dir: Vector3 = (_cur.blade as Vector3).normalized()
	var total_rot := sway_rot + recoil_rot
	if total_rot.length_squared() > 1e-8:
		blade_dir = (Basis.from_euler(total_rot) * blade_dir).normalized()

	# The off hand first (a bow in it decides where the string hand goes).
	var off := _off_kit()
	var main_shape := HandMesh.shape_for(weapon)
	var busy := player != null and player.get("fsm") != null and off == &"empty" and (player.fsm as ActionFSM).is_attack()
	var casts := busy and fp_kit == &"staff"
	_set_hand("_l", &"bow" if off == &"bow" else main_shape if off == &"" else HandMesh.shape_for(shield) if shield != null
		else &"thin" if _ride_cur > 0.5 else &"cast" if casts else &"easy")
	_set_hand("_r", (&"draw" if draw > 0.02 else &"easy") if fp_kit == &"bow" else main_shape)
	if off != &"" and arm_l.visible:
		var rows: Dictionary = OFF_POSES[off]
		var lt: Dictionary = rows.get(&"cast" if casts else &"swing" if busy else &"lowered" if state == &"relaxed" else state, rows[&"ready"])
		if off == &"bow" and draw > 0.0:
			lt = _mix_off(rows[&"ready"], rows[&"drawn"], smoothstep(0.0, 0.35, draw))
		var kl := 1.0 if dt <= 0.0 or _cur_l.is_empty() else (1.0 - exp(-14.0 * dt))
		_cur_l = lt.duplicate() if _cur_l.is_empty() else _mix_off(_cur_l, lt, kl)
		var lgrip: Vector3 = (_cur_l.grip as Vector3) + bob_off * Vector3(-1.0, 1.0, 1.0) + (sway_offset + recoil_offset) * (1.0 if off == &"bow" else 0.6)
		lgrip += _off_counter(off)
		if _ride_cur > 0.001:
			lgrip = lgrip.lerp((RIDE_L.grip as Vector3) + rein_nod, _ride_cur)
			_cur_l.up = (_cur_l.up as Vector3).normalized().slerp((RIDE_L.up as Vector3).normalized(), _ride_cur)
			_cur_l.elbow = (_cur_l.elbow as Vector3).normalized().slerp((RIDE_L.elbow as Vector3).normalized(), _ride_cur)
		var ly := (_cur_l.elbow as Vector3).normalized()
		var lz := (_cur_l.up as Vector3) - ly * (_cur_l.up as Vector3).dot(ly)
		lz = lz.normalized() if lz.length_squared() > 0.0001 else Vector3.UP
		var lbas := Basis(ly.cross(lz).normalized(), ly, lz)
		# the fist: square to what it holds (a strapped shield's hand just continues the arm)
		var hand := lbas
		if _cur_l.has("aim"):
			var hy := -(_cur_l.aim as Vector3).normalized()
			var hz := (_cur_l.up as Vector3) - hy * (_cur_l.up as Vector3).dot(hy)
			hz = hz.normalized() if hz.length_squared() > 0.0001 else lz
			hand = Basis(hy.cross(hz), hy, hz) * RigPoseKit.UNSLANT
		arm_l.transform = Transform3D(hand, lgrip - hand * (arm_l.get_node("Socket") as Node3D).position)
		_point_sleeve(arm_l, arm_l.position + ly)

	var string_w := 0.0
	var on_string := Transform3D.IDENTITY
	if fp_kit == &"bow" and weapon != null and draw > 0.02:
		# The string hand takes the string where the bow has it, the forearm coming from the right shoulder.
		var nock := weapon.get_node_or_null("StringNock") as Node3D
		if nock != null:
			var bow_at := arm_l.transform * (arm_l.get_node("Socket") as Node3D).transform * weapon.transform
			var np := bow_at * nock.position
			var up := bow_at.basis.y.normalized()
			var y := DRAW_ARM
			y = (y - up * y.dot(up)).normalized()
			var hb := Basis(y.cross(up), y, up)                # the string across the fingers, the thumb up
			on_string = Transform3D(hb, np - hb * HandMesh.string_at(true, _hand_size()))
			string_w = smoothstep(0.0, 0.35, draw)
	var shake := _bow_fp(grip) if fp_kit == &"bow" and weapon != null else Vector3.ZERO

	_rest_edge = _rest_edge.lerp((target.get("edge", Vector3.ZERO) as Vector3) * (1.0 - _ride_cur), 1.0 - exp(-12.0 * dt) if dt > 0.0 else 1.0)
	var lead := _edge_lead(grip, blade_dir, dt)
	_place(arm_r, grip + shake, blade_dir, SHOULDER_R, lead, _rest_edge * (1.0 - minf(lead.length(), 1.0)))
	if string_w > 0.0:
		on_string.origin += shake
		arm_r.transform = arm_r.transform.interpolate_with(on_string, string_w)
		var hand := arm_r.get_node_or_null("Hand") as Node3D
		if hand != null:
			hand.transform = Transform3D.IDENTITY
		_point_sleeve(arm_r, SHOULDER_R.lerp(arm_r.position + DRAW_ARM, string_w))
	if off == &"" and weapon != null and arm_l.visible:
		var gl := weapon.get_node_or_null("GripL") as Node3D
		if gl != null:
			var gl_anchor: Vector3 = arm_r.transform * (arm_r.get_node("Socket") as Node3D).transform * weapon.transform * gl.position
			_place(arm_l, gl_anchor, blade_dir, SHOULDER_L)


## Single-edged gear: the edge must lead. The rest of the edged gear may lead with either edge (or face).
const SINGLE_EDGED: Array[StringName] = [&"falchion", &"battle_axe", &"great_dane_axe", &"halberd"]
const NO_EDGE: Array[StringName] = [&"flanged_mace", &"spell_staff", &"recurve_bow"]


## The tip's travel (anchor space) scaled by how much the fist should roll the edge onto it: full through a
## swing's live frames, easing out after. A two-edged blade leads with whichever edge is nearer.
func _edge_lead(grip: Vector3, blade: Vector3, dt: float) -> Vector3:
	var tip := grip + blade.normalized() * 0.8
	var v := (tip - _tip_prev) / dt if (_tip_ok and dt > 0.0) else Vector3.ZERO
	_tip_prev = tip
	_tip_ok = true
	var arch: StringName = StringName(String(weapon.get_meta(&"archetype", ""))) if weapon != null else &""
	var live := player != null and player.get("fsm") != null and (player.fsm as ActionFSM).state == ActionFSM.State.ACTIVE \
		and (player.fsm as ActionFSM).dir != &"thrust" \
		and weapon != null and not (arch in NO_EDGE) and fp_kit != &"bow"
	var k := (1.0 - exp(-(150.0 if live else 10.0) * dt)) if dt > 0.0 else 1.0
	_edge_w = lerpf(_edge_w, 1.0 if live else 0.0, k)
	if v.length() > 0.5:
		_edge_dir = v.normalized()
	if _edge_w < 0.01 or _edge_dir == Vector3.ZERO:
		return Vector3.ZERO
	var e := _edge_dir
	if not (arch in SINGLE_EDGED):
		# Either edge: the one nearer where the fist's roll already has it (-y of the unrolled hold).
		var z := blade.normalized()
		var back := (SHOULDER_R - grip).normalized()
		var cur := -(back - z * back.dot(z))
		if cur.dot(e) < 0.0:
			e = -e
	return e * _edge_w


## The off hand's share of a one-handed swing: it reaches out as the coil winds (balance), is pulled back hard
## to the chest as the blade drives (the counter-turn that puts the weight into the cut), then settles; a
## strapped shield swings out of the cut's way. Anchor space, like the poses.
func _off_counter(off: StringName) -> Vector3:
	if player == null or player.get("fsm") == null or off == &"bow":
		return Vector3.ZERO
	var fsm: ActionFSM = player.fsm
	if fp_kit in [&"two_hand", &"polearm"] or not (fsm.is_attack() and fsm.clip != &""):
		return Vector3.ZERO
	var c: Dictionary = player.style.clip(fsm.clip)
	var e := RigCombatMotion.envelopes(c, fsm.clip_t, fsm.heavy)
	var k := RigCombatMotion.HEAVY_K if fsm.heavy else 1.0
	var dir := _swing_dir(fsm)
	var reach := Vector3(0.05, 0.05, -0.10)
	var pull := Vector3(-0.10, -0.12, 0.16)
	match dir:
		&"left":
			reach = Vector3(-0.04, 0.03, -0.06)
			pull = Vector3(0.08, -0.08, 0.12)
		&"overhead":
			reach = Vector3(0.03, 0.10, -0.06)
			pull = Vector3(-0.04, -0.16, 0.12)
		&"thrust":
			reach = Vector3(-0.02, 0.0, 0.08)
			pull = Vector3(-0.06, -0.06, 0.20)
	if off == &"shield":
		pull *= 0.85
	return (reach * e.x + pull * e.y + pull * 0.35 * e.z) * k


## The view's own share of the blow (radians, added to the camera's rotation by PlayerController in first
## person): the coil turns the eye toward where the blade is drawn back, the drive throws it through the cut, an
## overhead dips the head after the blade, a held heavy strains; plus the kick spring the beats feed.
func view_sway() -> Vector3:
	if not cam_sway_enabled or player == null or player.get("fsm") == null:
		return _cam_kick
	var fsm: ActionFSM = player.fsm
	var out := _cam_kick
	if fsm.is_attack() and fsm.clip != &"" and fp_kit != &"bow":
		var c: Dictionary = player.style.clip(fsm.clip)
		var e := RigCombatMotion.envelopes(c, fsm.clip_t, fsm.heavy)
		var k := (RigCombatMotion.HEAVY_K if fsm.heavy else 1.0) * (0.7 if fp_kit == &"staff" else 1.0)
		var charge := fsm.charge() if fsm.state == ActionFSM.State.WINDUP else 0.0
		var row: Array = VIEW_SWAY.get(_swing_dir(fsm), VIEW_SWAY[&"right"])
		var deg: Vector3 = (row[0] as Vector3) * e.x * (1.0 + 0.5 * charge) + (row[1] as Vector3) * e.y + (row[2] as Vector3) * e.z
		out += deg * (PI / 180.0) * k
		var strain := clampf(charge * 2.0 - 1.0, 0.0, 1.0) * e.x * (0.0025 if fsm.heavy else 0.0012)
		if strain > 0.0:
			var t: float = player.anim.t
			out += Vector3(sin(t * 43.0), sin(t * 37.0 + 0.9), 0.0) * strain
	return out


## A beat kicks the view (radians, a spring that overshoots once and settles).
func kick_view(rot: Vector3) -> void:
	_cam_kick_v += rot * 22.0


func _bind_events() -> void:
	if _events_bound or player == null or not player.has_signal(&"anim_event"):
		return
	_events_bound = true
	player.connect(&"anim_event", _on_anim_event)


## The body's beats in first person: the blade biting (it checks and bounces back a little), a blow on the guard
## (driven back; a parry snaps the blade across and the view with it; a broken guard throws both), a hit taken
## (the view jolts the way the blow came), the bow's loose and the staff's release (a kick up).
func _on_anim_event(kind: StringName, info: Dictionary) -> void:
	if not enabled or not visible:
		return
	var heavy := bool(info.get("heavy", false))
	var hk := 1.5 if heavy else 1.0
	var side := 1.0 if StringName(info.get("dir", &"right")) == &"left" else -1.0
	match kind:
		&"contact":
			if StringName(info.get("result", &"hit")) in [&"hit", &"killed"]:
				add_recoil(Vector3(0.05 * side, 0.08, 0.20) * hk, Vector3(0.25, 0.15 * side, 0.10 * side) * hk)
				kick_view(Vector3(-0.012, 0.008 * side, 0.010 * side) * hk)
		&"block_impact":
			match StringName(info.get("result", &"blocked")):
				&"parried":
					# The guard snaps out into the blow and throws it aside.
					add_recoil(Vector3(-0.25, 0.15, -0.10), Vector3(0.0, 0.6, -0.6))
					kick_view(Vector3(0.012, 0.022, -0.024))
				&"guard_break":
					add_recoil(Vector3(0.15, -0.30, 0.40), Vector3(0.75, 0.0, 0.45))
					kick_view(Vector3(0.030, 0.0, 0.025))
				_:
					# Driven back into the body.
					add_recoil(Vector3(0.0, -0.08, 0.22) * hk, Vector3(0.20, 0.0, 0.05) * hk)
					kick_view(Vector3(0.014, 0.0, 0.006) * hk)
		&"flinch":
			var d: Vector3 = info.get("local_dir", Vector3(0, 0, -1))
			var s := clampf(float(info.get("strength", 0.6)), 0.2, 1.6)
			kick_view(Vector3(0.020 * -d.z, 0.014 * d.x, 0.020 * d.x) * s)
			add_recoil(Vector3(0.0, -0.05, 0.06) * s, Vector3(0.10, 0.0, 0.0) * s)
		&"release":
			kick_view(Vector3(0.010, 0.0, 0.0) if fp_kit == &"bow" else Vector3(-0.012, 0.0, 0.0))
		&"block_raise":
			add_recoil(Vector3(0.0, 0.03, -0.03), Vector3(-0.06, 0.0, 0.0))


## The bow's beats in first person (combat-anim), read from the body's animator so the two views agree: the
## nock (the string hand drops back and out to the quiver at the hip, then comes up with the arrow), the hold
## (both hands tremble more the longer the draw is held) and the loose (the string hand flies back past the
## ear and opens, the bow hand kicks forward with the limbs). Moves the bow hand itself; returns the string
## hand's offset.
func _bow_fp(_grip: Vector3) -> Vector3:
	if player == null or player.get("anim") == null:
		return Vector3.ZERO
	var anim: RigAnimator = player.anim
	var out := Vector3.ZERO
	var bow_off := Vector3.ZERO
	var nw := anim._bow_nock_w()
	if nw > 0.0:
		out += Vector3(0.22, -0.30, 0.30) * nw
	if anim._bow_hold_t > 0.0:
		var a := 0.004 + 0.008 * clampf(anim._bow_hold_t / 2.5, 0.0, 1.0)
		var t := anim.t
		var tr := Vector3(sin(t * 41.0), sin(t * 53.0 + 0.7), 0.0) * a
		out += tr
		bow_off += tr * 0.7
	if anim._bow_rel_t >= 0.0:
		var r := anim._bow_rel_t
		var fling := smoothstep(0.0, 0.05, r) * (1.0 - smoothstep(0.3, 0.6, r))
		out += Vector3(0.16, 0.05, 0.26) * fling
		var kick := sin(PI * clampf(r / 0.24, 0.0, 1.0))
		bow_off += Vector3(0.0, 0.03, -0.05) * kick
	if bow_off != Vector3.ZERO and arm_l != null:
		arm_l.position += bow_off
	return out


static func _mix_off(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {grip = (a.grip as Vector3).lerp(b.grip, t),
		up = (a.up as Vector3).normalized().slerp((b.up as Vector3).normalized(), t),
		elbow = (a.elbow as Vector3).normalized().slerp((b.elbow as Vector3).normalized(), t)}
	if b.has("aim"):
		out["aim"] = (a.get("aim", b.aim) as Vector3).normalized().slerp((b.aim as Vector3).normalized(), t)
	return out


## A rest / guard / driven-back pose of the current kit (a copy).
func _kit_pose(kind: StringName) -> Dictionary:
	var rows: Dictionary = KIT_POSES.get(fp_kit, KIT_POSES[&"one_hand"])
	var own: Dictionary = ITEM_POSES.get(StringName(String(weapon.get_meta(&"archetype", ""))), {}) if weapon != null else {}
	if own.has(kind):
		return (own[kind] as Dictionary).duplicate()
	return (rows.get(kind, rows[&"ready"]) as Dictionary).duplicate()


## The pose the FSM asks for (anchor space).
func _target() -> Dictionary:
	var fsm: ActionFSM = player.fsm
	if fp_kit != &"bow" and fsm.clip != &"" and (fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE):
		return _sample(fsm)
	if fsm.state == ActionFSM.State.BLOCK:
		return _kit_pose(&"block")
	if fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
		return _kit_pose(&"lowered")
	if _relaxed():
		return _kit_pose(&"relaxed")
	return _kit_pose(&"ready")


## Out of a fight the body carries its weapon relaxed (RigAnimator.ready false, CombatReadiness): so does the view.
func _relaxed() -> bool:
	var a: Variant = player.get("anim")
	return a is RigAnimator and not (a as RigAnimator).ready and player.fsm.state == ActionFSM.State.IDLE


## Samples the clip the body is playing on the same keys and clock (smoothstep between keys, as the
## animator does). A charged swing winds a little deeper.
func _sample(fsm: ActionFSM) -> Dictionary:
	var c: Dictionary = player.style.clip(fsm.clip)
	var keys: Array = c.get("keys", [])
	var ready := _kit_pose(&"ready")
	if keys.is_empty():
		return ready
	var ct := fsm.clip_t
	var a: Dictionary = _pose_for(keys[0][1], ready)
	var b: Dictionary = a
	var home := false                # the key being approached is the rest pose (the recovery)
	var f := 0.0
	# combat-anim: a five-key swing runs on the body's own curves (RigCombatMotion.key_at): the coil eases in,
	# the strike snaps out through the mid key without a stop, the follow-through holds, then the hand comes home.
	var seg := RigCombatMotion.key_at(c, ct, fsm.heavy)
	if not seg.is_empty():
		var i := int(seg[0])
		a = _pose_for(keys[i][1], ready)
		b = _pose_for(keys[i + 1][1], ready)
		home = _is_ready_key(keys[i + 1][1]) and not _is_ready_key(keys[i][1])
		f = float(seg[1])
	elif ct > float(keys[0][0]):
		a = _pose_for(keys[-1][1], ready)
		b = a
		for i in range(keys.size() - 1):
			if ct <= float(keys[i + 1][0]):
				a = _pose_for(keys[i][1], ready)
				b = _pose_for(keys[i + 1][1], ready)
				home = _is_ready_key(keys[i + 1][1]) and not _is_ready_key(keys[i][1])
				f = (ct - float(keys[i][0])) / maxf(float(keys[i + 1][0]) - float(keys[i][0]), 0.0001)
				f = f * f * (3.0 - 2.0 * f)
				break
	var grip := (a.grip as Vector3).lerp(b.grip, f)
	var fb := f
	if home:
		# The recovery comes back low, under the target, and the blade only rises once the hand is home,
		# so the cut crosses the middle of the screen once (at the hit) and not again on the way back.
		grip.y -= sin(f * PI) * 0.45
		fb = f * f * f
	var blade := (a.blade as Vector3).normalized().slerp((b.blade as Vector3).normalized(), fb).normalized()
	if fsm.state == ActionFSM.State.WINDUP and fsm.charge() > 0.0:
		var deep := fsm.charge() * 0.15
		grip += (grip - (ready.grip as Vector3)) * deep
	grip += _swing_body(c, fsm)
	return {grip = grip, blade = blade}


## What the body's swing does to the first-person hands (combat-anim): the coil draws them back toward the
## shoulder and the eye, the drive throws them out past the key into the target, the follow-through lets them
## sag, and a held heavy coil trembles with the strain. Scaled like the body's envelopes (heavy 1.5x).
func _swing_body(c: Dictionary, fsm: ActionFSM) -> Vector3:
	if not RigCombatMotion.is_swing(c):
		return Vector3.ZERO
	var e := RigCombatMotion.envelopes(c, fsm.clip_t, fsm.heavy)
	var k := RigCombatMotion.HEAVY_K if fsm.heavy else 1.0
	var dir := _swing_dir(fsm)
	var coil := Vector3(0.10, 0.06, 0.16)
	var drive := Vector3(-0.06, -0.04, -0.20)
	match dir:
		&"left":
			coil.x = -0.10
			drive.x = 0.06
		&"overhead":
			coil = Vector3(0.0, 0.12, 0.14)
			drive = Vector3(0.0, -0.12, -0.16)
		&"thrust":
			coil = Vector3(0.04, -0.02, 0.22)
			drive = Vector3(-0.02, 0.0, -0.30)
	var charge := fsm.charge() if fsm.state == ActionFSM.State.WINDUP else 0.0
	var out := (coil * e.x * (1.0 + 0.45 * charge) + drive * e.y + Vector3(0.0, -0.05, 0.0) * e.z) * k
	var strain := clampf(charge * 2.0 - 1.0, 0.0, 1.0) * e.x * (0.012 if fsm.heavy else 0.006)
	if strain > 0.0 and player != null and player.get("anim") != null:
		var t: float = player.anim.t
		out += Vector3(sin(t * 47.0), sin(t * 59.0 + 1.3), 0.0) * strain
	return out


## The swing direction the hands play: a staff's spell picks its gesture (Flame thrust, Tide sweep, Storm raise).
func _swing_dir(fsm: ActionFSM) -> StringName:
	if fp_kit == &"staff" and player != null and player.get("anim") != null:
		var g: StringName = player.anim.spell_gesture
		if RigCombatMotion.GESTURE_DIR.has(g):
			return RigCombatMotion.GESTURE_DIR[g]
	return fsm.dir


static func _key_tail(style_pose: StringName) -> StringName:
	var s := String(style_pose)
	var cut := s.find("_")
	return StringName(s.substr(cut + 1)) if cut >= 0 else style_pose


static func _is_ready_key(style_pose: StringName) -> bool:
	return not POSES.has(_key_tail(style_pose)) or _key_tail(style_pose) == &"ready"


## A key pose name from the style (e.g. &"blade_right_wind") -> a viewmodel pose. Two-handed kits swing
## the shared keys a little lower (HEAVY_OFF); "<family>_ready" is the kit's own rest pose.
func _pose_for(style_pose: StringName, ready: Dictionary = {}) -> Dictionary:
	if _is_ready_key(style_pose):
		return ready if not ready.is_empty() else _kit_pose(&"ready")
	var tail := _key_tail(style_pose)
	if fp_kit == &"staff" and player != null and player.get("fsm") != null:
		var gd := _swing_dir(player.fsm)
		var cut := String(tail).rfind("_")
		if cut > 0 and gd != (player.fsm as ActionFSM).dir and POSES.has(StringName(String(gd) + String(tail).substr(cut))):
			tail = StringName(String(gd) + String(tail).substr(cut))
	var out: Dictionary = (POSES[tail] as Dictionary).duplicate()
	if fp_kit == &"staff" and STAFF_WIND.has(tail):
		return (STAFF_WIND[tail] as Dictionary).duplicate()
	if fp_kit in [&"two_hand", &"polearm", &"staff"]:
		out.grip = (out.grip as Vector3) + HEAVY_OFF
	return out


## Puts an arm so its fist is at `grip` with the weapon (the hand's +z, item +Y) along `blade` and the forearm reaching back
## toward `shoulder`. The weapon lies slanted in the hand (VoxelGear.GRIP_SLANT) and never turns in it; the wrist bends.
func _place(arm: Node3D, grip: Vector3, blade: Vector3, shoulder: Vector3, lead := Vector3.ZERO, shown := Vector3.ZERO) -> void:
	var z := blade.normalized()
	var back := (shoulder - grip).normalized()       # fist -> elbow: the hand's +y
	var y := back - z * back.dot(z)
	# A blade that continues the forearm leaves the fist's roll open: then the back of the hand faces the eye, not the
	# hollow between thumb and fingers.
	var side := -1.0 if arm == arm_r else 1.0
	var k := Vector3(0.0, 0.5, 0.85)
	k = (k - z * k.dot(z)).normalized()
	y += k.cross(z) * -side * 0.22 if k.length_squared() > 0.5 else Vector3.ZERO
	if y.length_squared() < 0.0004:
		y = Vector3.UP - z * z.y
	y = y.normalized()
	# A live cut rolls the fist so the edge (the hand's -y, the item's +Z) leads the blade's travel; `lead`
	# carries the travel direction scaled by how much (weapons lane 12-17: the roll came from the shoulder
	# alone, so single-edged weapons met back first in the left cut).
	y = _roll(y, z, lead)
	# `shown`: the weapon alone is turned so, to show its face; the hand has turned on the haft and keeps its knuckles up
	var held := y
	y = _roll(y, z, shown)
	var x := y.cross(z).normalized()
	var bas := Basis(x, y, z) * RigPoseKit.UNSLANT    # the weapon lies slanted in the rigid fist
	var sock := arm.get_node("Socket") as Node3D
	arm.transform = Transform3D(bas, grip - bas * sock.position)
	var axis := sock.transform.basis.y.normalized()
	var turn := Basis(axis, y.signed_angle_to(held, z))
	var on := Transform3D(turn, sock.position - turn * sock.position)
	var hand := arm.get_node_or_null("Hand") as Node3D
	if hand != null:
		hand.transform = on
	_point_sleeve(arm, shoulder, on)


## Rolls the hand's +y about the blade `z` until the edge (-y) faces `to`, as far as `to` is long.
static func _roll(y: Vector3, z: Vector3, to: Vector3) -> Vector3:
	var w := to.length()
	if w < 0.001:
		return y
	var e := to / w
	e = e - z * e.dot(z)
	if e.length_squared() < 0.01:
		return y
	y = y.slerp(-e.normalized(), minf(w, 1.0)).normalized()
	return (y - z * y.dot(z)).normalized()


## Turns the sleeve about the wrist toward `to` (anchor space), no further than a wrist bends.
## `on`: how the hand has turned in the arm's frame (about the haft it holds).
func _point_sleeve(arm: Node3D, to: Vector3, on := Transform3D.IDENTITY) -> void:
	var y := (arm.transform.basis * on.basis.y).normalized()
	var wrist := arm.transform * on.origin
	var back := (to - wrist).normalized()
	var a := y.cross(back)
	var turn := Basis.IDENTITY
	if a.length_squared() > 1e-6:
		turn = Basis(a.normalized(), minf(y.angle_to(back), WRIST_MAX))
	(arm.get_node("Fore") as Node3D).transform = Transform3D(arm.transform.basis.inverse() * turn * arm.transform.basis * on.basis, on.origin)


func _hand_size() -> float:
	return float((_desc.get("physique", {}) as Dictionary).get("hand", RigPhysique.HAND)) / RigPhysique.HAND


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
