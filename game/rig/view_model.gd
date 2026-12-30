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
## Framing (the owner, 2026-12-17: handled like Skyrim): near and large, in from the edges. The weapon is in the right
## hand (the upper one on a haft, the left below it), a strapped shield on the left forearm, its back to the player, the
## bow in the left hand with the right on the string. The kit (`fp_kit`) is read from the weapon itself: one_hand, shield,
## two_hand, polearm, bow, staff, dagger. Every hold and swing key is in ViewStances; here they are sampled on the body's
## own clock, smoothed, swayed and put on the two arms.

const S := 1.0 / 16.0
const VM_LAYER := 1 << 11          # legacy render layer bitmask (masked out of main_cam by PlayerController)
const VM_RENDER_LAYER := 1         # main camera pass render layer (drawn directly by main Camera3D)
const VM_FOV := 62.0
const VM_SCALE := 0.42             # the arm and weapon at 0.42 scale = the same picture at 1/0.42 the distance
const DEFAULT_DEPTH_SCALE := 0.12  # Reverse-Z front slice [0.88, 1.0] (strictly ahead of nearby walls)
const VIEWMODEL_SHADER_PATH := "res://shaders/viewmodel_depth.gdshader"
const DRAW_ARM := Vector3(0.42, -0.35, 1.0)        # the string hand's forearm runs back beside the arrow, so only its fingers are in view
## The fist is rigid round what it holds; the sleeve turns about the wrist toward the shoulder, this far at most.
const WRIST_MAX := 1.30             # radians (75 degrees): how far the sleeve leaves the hand's line
const OFF_NEAR := 0.40              # m: the nearest the butt hand on a haft may come to the eye before it slides up the haft
const BUTT_NEAR := 0.30             # m: the nearest a haft's butt may come to the eye before the haft slides on through the fists
const FP_KITS: Array[StringName] = [&"one_hand", &"shield", &"two_hand", &"polearm", &"bow", &"staff", &"dagger"]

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
var fp_kit := &"one_hand"          # which ViewStances.HOLDS row the hands use (kit_for)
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
var _hook := {}              # bare hands: the left hook now being thrown (a right hand's pose, played mirrored)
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
## How far the hands are set back from the eye, 0..1 of data/combat/view_framing.json's offset (the setting
## camera.fp_weapon_distance; a pack may change the offset). Only where they are drawn.
var distance := float(CombatData.combat("view_framing").get("default_distance", 0.0))
const SHEATHE_T := 0.22
## Share of the recovery the arm stays at the end of its arc before it comes home. The eye's own: the body's
## (RigCombatMotion.HOLD_*) is shorter, and at that the follow-through is gone from the view before it is seen.
const HOLD_LIGHT := 0.16
const HOLD_HEAVY := 0.30
var _next: Node3D = null            # the weapon that waits while the one in hand is put away
var _next_family := &""
var _has_next := false
var _away_t := 0.0
var _out_t := 1.0                  # drawing the weapon: 0 at the hip or on the back .. 1 in the hold
var _drew := 0.0                   # bow: the draw as it was last frame
var _laid := 1.0                   # bow: the next arrow on the string (0 none .. 1 there)
var _board := {}                   # the shield's smoothed place (ViewStances.board)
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
	set_distance(distance)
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
	for side: String in ["_r", "_l"]:
		var arm := arm_r if side == "_r" else arm_l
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
		var sleeve := MeshInstance3D.new()                # from the wrist to out of the view
		sleeve.name = "Sleeve"
		sleeve.mesh = job.meshes[StringName("lower_arm" + side)]
		sleeve.set_surface_override_material(0, _vm_mat)
		fore.add_child(sleeve)
		apply_viewmodel_shader(arm)
	_mark_arms()


## The marks on his own hands and forearms (VoxelRig.set_marks: the same numbers).
var marks := Vector4.ZERO


func set_marks(to: Vector4) -> void:
	if to != marks:
		marks = to
		_mark_arms()


func _mark_arms() -> void:
	for arm: Node3D in [arm_r, arm_l]:
		if arm == null:
			continue
		for n: Node in arm.get_children() + arm.get_node("Fore").get_children():
			if n is MeshInstance3D:
				(n as MeshInstance3D).set_instance_shader_parameter(&"body_marks", marks)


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
	if _has_next and _next != null and is_instance_valid(_next) and _next != custom_weapon:
		_next.queue_free()
	_has_next = false
	_next = null
	# Another weapon in a live hand: the one held goes back to where it is drawn from first (update_pose), and only then
	# is the new one taken. It waits unseen in the hand's socket, so that it leaves with the view if the view goes.
	var other := weapon != null and custom_weapon != weapon and (custom_weapon == null \
		or GearHolds.model(custom_weapon) != GearHolds.model(weapon))
	if other and enabled and player != null and is_inside_tree() and fp_kit != &"bow":
		_next = custom_weapon
		_next_family = family_name
		_has_next = true
		_away_t = 0.0
		if _next != null:
			if _next.get_parent() != null:
				_next.get_parent().remove_child(_next)
			(arm_r.get_node("Socket") as Node3D).add_child(_next)
			_next.visible = false
		return
	_take(custom_weapon, family_name)


func _take(custom_weapon: Node3D, family_name: StringName) -> void:
	if custom_weapon != null and custom_weapon != weapon and player != null:
		_out_t = 0.0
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
		weapon.visible = true
		apply_viewmodel_shader(weapon)
	_rekit()


func set_distance(d: float) -> void:
	distance = clampf(d, 0.0, 1.0)
	if anchor == null:
		return
	var far: Array = CombatData.combat("view_framing").get("far_offset_m", [0.015, -0.03, -0.10])
	anchor.position = Vector3(float(far[0]), float(far[1]), float(far[2])) * distance if far.size() == 3 else Vector3.ZERO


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
		if String(weapon_node.get_meta(&"archetype", "")) == "unarmed":      # knuckles
			return &"fists"
		if weapon_node.has_method(&"set_charge_amount"):
			return &"staff"
		if ViewStances.KIT_OF.has(GearHolds.model(weapon_node)):
			return ViewStances.KIT_OF[GearHolds.model(weapon_node)]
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
	elif not has_shield and family_name == &"":
		return &"fists"
	return &"shield" if has_shield else &"one_hand"


func _rekit() -> void:
	if _bare:
		_bare = false
		if weapon != null:
			weapon.visible = true
	fp_kit = kit_for(weapon, family, shield != null)
	if shield != null:
		shield.visible = not _shield_slung()
	if arm_l != null:
		arm_l.visible = weapon != null or shield != null or fp_kit == &"fists"
	_cur_l = {}
	_board = {}
	if weapon != null and fp_kit != &"bow":
		# on a haft the right hand is the upper one: the weapon stands that much lower in it
		weapon.position = Vector3(0.0, -_upper(), 0.0)


## How far up the haft from the butt hand's place the right hand holds it (0 for one hand).
func _upper() -> float:
	if weapon == null:
		return 0.0
	var gl := weapon.get_node_or_null("GripL") as Node3D if fp_kit in [&"two_hand", &"polearm"] else null
	return (gl.position.y if gl != null else 0.0) + ViewStances.choke(weapon)


## A long haft held near its middle has as much behind the fist as before it: where the head points away from the eye,
## the butt end swings up into the lens (round 8 film: a spear's butt shoe filled the view in every return and
## follow-through, the Dane axe's haft end too). The haft slides on forward through the fists instead, as far as needed
## to keep the butt BUTT_NEAR from the eye, never so far that the fist leaves the haft. Called after the right arm is
## placed; the butt hand (below) follows the weapon's new place.
func _slide_haft() -> void:
	# (hafts only: a two-handed sword does not slide through the hands)
	if weapon == null or not (fp_kit == &"polearm" or (fp_kit == &"two_hand" and ViewStances.CHOKE.has(StringName(String(weapon.get_meta(&"archetype", "")))))):
		return
	var up := _upper()
	var base := Vector3(0.0, -up, 0.0)
	weapon.position = base
	var mi := weapon.get_node_or_null("Mesh") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var low := (mi.transform * mi.mesh.get_aabb().position).y     # the butt end, item space
	var to := arm_r.transform * (arm_r.get_node("Socket") as Node3D).transform
	var butt: Vector3 = to * (weapon.transform * Vector3(0.0, low, 0.0))
	var yn := weapon.basis.y.normalized()
	var dz := (to.basis * yn).z                                  # how the butt's depth changes per metre slid up the haft
	var fist := to.origin
	if -butt.z >= BUTT_NEAR or dz > -0.05 or -fist.z <= BUTT_NEAR:
		return
	# Only where the haft is seen there: where it crosses BUTT_NEAR from the eye inside the picture (the hold's haft runs
	# back past the eye below the bottom corner, out of sight, and stays as it is).
	var cross := fist + (butt - fist) * ((-BUTT_NEAR - fist.z) / (butt.z - fist.z))
	if absf(cross.x) > ViewStances.TX * BUTT_NEAR * 1.05 or absf(cross.y) > ViewStances.TY * BUTT_NEAR * 1.05:
		return
	var slide := minf((BUTT_NEAR + butt.z) / -dz, up - low - 0.10)
	if slide > 0.0:
		weapon.position = base + yn * slide


## From the right fist to the weapon's end (m).
func _length() -> float:
	var tip := weapon.get_node_or_null("Tip") as Node3D if weapon != null else null
	return tip.position.y - _upper() if tip != null else 0.7


## Lead's ruling 12-18: a strapped shield goes on the back (out of this view) while the bow is drawn or the staff
## is held for casting; a buckler stays on the left fist for the staff and goes to the belt for the bow (VoxelRig.SLING).
func _shield_slung() -> bool:
	return shield != null and (fp_kit in [&"bow", &"two_hand", &"polearm", &"crossbow"] or (fp_kit == &"staff" and shield.get_meta(&"gear_mount", &"shield_l") == &"shield_l"))


## Which ViewStances.OFF row the left arm uses (&"" = it follows the weapon's GripL).
func _off_kit() -> StringName:
	if fp_kit == &"bow":
		return &"bow"
	if fp_kit == &"crossbow":
		return &""
	if shield != null and not _shield_slung():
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


## The next time it is seen the weapon comes up from where it is carried (after swimming: RigActor.hands_wet).
func draw_again() -> void:
	_out_t = 0.0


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
	_lower_hands(dt)


## A leap in his own eyes: what he holds is a weight on springy arms. It dips as he pushes off, comes up as he falls, is driven down
## by the landing and settles with one small swing past its place (the owner, 23 December: like Skyrim). Metres; under motion reduction none.
const HEAVE_M := 0.115
const HEAVE_K := 150.0
const HEAVE_C := 13.0
static var heaves := true          # a planted fault (test_view_heave): it is nailed to the lens
var _heave := 0.0
var _heave_v := 0.0


func _step_heave(anim: RigAnimator, dt: float) -> void:
	if dt <= 0.0 or not heaves:
		_heave = 0.0
		_heave_v = 0.0
		return
	var n := ceili(dt * 120.0)
	var h := minf(dt, 0.1) / n
	for i in n:
		_heave_v += ((HEAVE_M * anim.air_lag - _heave) * HEAVE_K - _heave_v * HEAVE_C) * h
		_heave += _heave_v * h


## His weapons are put away (RigActor._put_away): in his own view the hands go down out of the picture with them, and come up
## with them again; for a blow or a guard they are there on the same frame. A rider's are on the reins.
const LOWER_S := 0.45
const RAISE_S := 0.22
const LOWER_M := 0.75
var _lowered := 0.0
static var left_catches := true    # a planted fault (test_view_heave VH6): only his right hand comes up
var _catch := 0.0                  # 0..1: his bare hands come into the picture (a fall, a landing)


var _bare := false                 # his empty hands are shown though he has a weapon on him
var down_now := 1.0                # 0: his hands are where they are in a fight, 1: out of the picture


func _lower_hands(dt: float) -> void:
	var body := player as RigActor
	var away := body != null and body.rig != null and body.rig.stowed and not body.is_riding()
	if body != null and body.fsm != null and (body.fsm.is_attack() or body.fsm.state != ActionFSM.State.IDLE and not away):
		_lowered = 0.0
	else:
		_lowered = move_toward(_lowered, 1.0 if away else 0.0, dt / (LOWER_S if away else RAISE_S))
	var down := _lowered * _lowered
	if body != null and body.anim != null and (body.weapon == null or away and _lowered >= 1.0 or _bare):
		# Bare hands come up for his balance as he falls, and catch him at the landing.
		var a: RigAnimator = body.anim
		var lands := a.land_k * smoothstep(0.0, 0.25, a.land_t / a.style.t(&"land_time", 0.3)) if a.on_floor and a.land_t > 0.0 else 0.0
		_catch = move_toward(_catch, maxf(minf(1.0, 1.7 * lands), 0.85 * clampf(a.air_lag, 0.0, 1.0) * a.air_w) if heaves else 0.0, dt / (0.10 if lands > _catch else 0.28))
		if body.weapon != null:
			_bare_hands(away and _catch > 0.0)
		if body.weapon == null or _bare:
			down *= 1.0 - smoothstep(0.0, 1.0, _catch)
	down_now = down
	if down > 0.0 and is_inside_tree():
		global_position -= global_basis.y.normalized() * LOWER_M * down


## What he carries hangs at his side or on his back: it is his empty hands that come up. (Taken off and on again out of the picture.)
func _bare_hands(on: bool) -> void:
	if on == _bare:
		return
	if on:
		_bare = true
		fp_kit = &"fists"
		if weapon != null:
			weapon.visible = false
		if shield != null:
			shield.visible = false
		if arm_l != null:
			arm_l.visible = true
		_cur_l = {}
	else:
		_rekit()


## Evaluates and applies the viewmodel arm/weapon pose (can also be driven standalone with an
## optional `pose_override` dictionary `{grip: Vector3, blade: Vector3}`).
func update_pose(dt: float, pose_override: Dictionary = {}, state_override: StringName = &"") -> void:
	_ensure_built()
	if anchor == null or arm_r == null:
		return
	_step = dt
	if _has_next:
		# no time for it in a blow, and none in a still picture
		var hurry := dt <= 0.0 or state_override != &"" or (player != null and player.get("fsm") != null and (player.fsm as ActionFSM).is_attack())
		_away_t = 1.0 if hurry else _away_t + dt / SHEATHE_T
		if _away_t >= 1.0:
			var n := _next
			_has_next = false
			_next = null
			_take(n, _next_family)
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
		exact = (fsm.is_attack() and not ViewStances.SHOOTERS.has(fp_kit)) or fsm.state == ActionFSM.State.SHOVE
		if fsm.state == ActionFSM.State.BLOCK:
			state = &"block"
		elif fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
			state = &"lowered"
		elif _relaxed():
			state = &"relaxed"
	else:
		target = _kit_pose(&"ready")

	_hook = {}
	if fp_kit == &"fists" and exact and _swing_dir(player.fsm) == &"left":
		_hook = target                   # the hook is the left hand's; the right stays home
		target = _kit_pose(&"ready")
	var draw := 0.0
	var loosed := -1.0                   # bow: seconds since the arrow left (-1 none)
	if fp_kit == &"bow" and weapon != null:
		draw = clampf(float(weapon.get(&"draw_amount")), 0.0, 1.0)
		loosed = float(player.anim._bow_rel_t) if player != null and player.get("anim") != null else -1.0
		if loosed < 0.0 and _drew > 0.5 and draw < _drew - 0.5:
			loosed = 0.0                 # the animator hears of it a frame later; the next arrow must not flash up
		_drew = draw
		if loosed >= 0.0:
			draw = 0.0                   # what is left on the string is its ringing, set below
		exact = false                    # the bow is aimed and drawn, never swung

	var tipped := 0.0                    # sprinting: lowered and tipped (a hold of its own), pumping below
	if player != null and player.get("anim") != null and not exact and state in [&"ready", &"relaxed"] and fp_kit != &"bow":
		tipped = smoothstep(0.5, 1.0, float(player.anim.run_w)) * float(player.anim.gait_w)
		target = _between(target, _kit_pose(&"sprint"), tipped)
	if fp_kit == &"fists" and state == &"relaxed" and _catch > 0.0:
		target = _between(target, _kit_pose(&"ready"), smoothstep(0.0, 1.0, _catch))      # (at rest they are under the picture)
	var k := 1.0 if (exact or dt <= 0.0) else (1.0 - exp(-16.0 * dt))
	_out_t = 1.0 if exact or dt <= 0.0 or state_override != &"" else minf(_out_t + dt / ViewStances.DRAW_T, 1.0)
	if _out_t < 1.0 and fp_kit != &"bow":
		target = _between(ViewStances.drawn_from(fp_kit), target, smoothstep(0.0, 1.0, _out_t))
		k = 1.0
	if _has_next and fp_kit != &"bow":
		var away := _away_t * _away_t                 # it leaves slowly and is gone fast
		target = _between(target, ViewStances.drawn_from(fp_kit), away)
		k = maxf(k, away)
	for key in [&"grip", &"blade", &"fore"]:
		var b: Vector3 = target.get(key, ViewStances.FORE)
		var a: Vector3 = _cur.get(key, b)
		_cur[key] = b if k >= 1.0 else (a.lerp(b, k) if key == &"grip" else a.slerp(b.normalized(), k).normalized())

	var grip: Vector3 = _cur.grip
	var riding := player != null and player.has_method(&"is_riding") and bool(player.call(&"is_riding"))
	var seat: SaddleFight = player.get("saddle") as SaddleFight if player != null else null
	if seat != null and (seat.hands_busy() or draw > 0.02 or loosed >= 0.0):
		riding = false                    # the hands are off the reins and at work, as on foot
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
		var held: Dictionary = ViewStances.RIDE_HAFT if weapon != null and float(weapon.get_meta(&"butt_m", 0.0)) > ViewStances.RIDE_TAIL_M else ViewStances.RIDE_R
		grip = grip.lerp((held.grip as Vector3) + rein_nod, _ride_cur)
		_cur.blade = (_cur.blade as Vector3).normalized().slerp((held.blade as Vector3).normalized(), _ride_cur)
	if seat != null and seat.lance_down > 0.0:
		# The lance comes down from the right and lies along her neck, the point on the man; a blow drives it back at him.
		var ln := ViewStances.lay(ViewStances.LANCE, _length())
		var lw := smoothstep(0.0, 1.0, seat.lance_down)
		var led := Basis(Vector3.UP, seat.lance_aim.x - wrapf(seat.look_yaw - seat.hb.heading, -PI, PI)) if seat.hb != null else Basis.IDENTITY
		grip = grip.lerp((ln.grip as Vector3) + rein_nod * 0.5 + Vector3(0.02, 0.0, 0.20) * seat.shock * seat.shock, lw)
		_cur.blade = (_cur.blade as Vector3).normalized().slerp((led * (ln.blade as Vector3)).normalized(), lw)
	# Standing: breath. Walking: a figure of eight in time with the steps. Sprinting: lowered, tipped and pumping.
	var bob_off := Vector3.ZERO
	var bob_rot := Vector3.ZERO
	if player != null and player.get("anim") != null:
		var anim: RigAnimator = player.anim
		var bob := anim.gait_w * (0.75 + 0.25 * anim.run_w) * sway_strength      # the head-bob setting, 0 under motion reduction
		bob_off = Vector3(sin(anim.phase) * 0.034, -absf(cos(anim.phase)) * 0.040, 0.0) * bob
		bob_off += Vector3(sin(anim.t * 0.8) * 0.004, sin(anim.t * 1.6) * 0.007, 0.0) * (1.0 - 0.6 * anim.gait_w)
		if tipped > 0.0:
			bob_off += Vector3(0.016 * sin(anim.phase), 0.050 * sin(anim.phase * 2.0), 0.070 * sin(anim.phase)) * tipped * sway_strength
		_step_heave(anim, dt)
		bob_off += Vector3(0.0, _heave, 0.25 * absf(_heave)) * sway_strength
		bob_rot = Vector3(1.5 * _heave * sway_strength + 0.022 * cos(anim.phase * 2.0) * bob, 0.018 * sin(anim.phase) * bob, 0.045 * sin(anim.phase) * bob)
	grip += bob_off

	# Apply damped mouse-look inertia lag and recoil kick
	grip += sway_offset + recoil_offset
	var blade_dir: Vector3 = (_cur.blade as Vector3).normalized()
	var total_rot := sway_rot + recoil_rot + bob_rot
	if total_rot.length_squared() > 1e-8:
		blade_dir = (Basis.from_euler(total_rot) * blade_dir).normalized()

	# The off hand first (a bow in it decides where the string hand goes).
	var off := _off_kit()
	var main_shape := HandMesh.shape_for(weapon)
	var busy := player != null and player.get("fsm") != null and off == &"empty" and (player.fsm as ActionFSM).is_attack()
	var casts := busy and fp_kit == &"staff"
	if fp_kit == &"fists" or (weapon == null and shield != null):
		main_shape = &"easy" if fp_kit == &"fists" and _catch > 0.05 else &"thin"             # open to catch himself; else a closed fist (beside a shield too: it struck with an open palm)
	_set_hand("_l", &"bow" if off == &"bow" else main_shape if off == &"" else HandMesh.shape_for(shield) if shield != null
		else &"thin" if _ride_cur > 0.5 else &"cast" if casts else main_shape if fp_kit == &"fists" else &"easy")
	_set_hand("_r", (&"draw" if draw > 0.02 else &"easy") if fp_kit == &"bow" else main_shape)
	if off != &"" and arm_l.visible:
		var row := off if off == &"bow" else &"empty"
		var lt := ViewStances.off(row, &"cast" if casts else state)
		if fp_kit == &"fists":
			var bare := _kit_pose(state)
			if state == &"relaxed" and _catch > 0.0 and left_catches:
				bare = _between(bare, _kit_pose(&"ready"), smoothstep(0.0, 1.0, _catch))
			lt = _left_fist(_hook if not _hook.is_empty() else bare)
		if off == &"bow" and loosed >= 0.0 and draw <= 0.0:
			# the arm stays out for a moment after the arrow, then the bow sinks
			lt = _mix_off(lt, ViewStances.off(&"bow", &"drawn"), 1.0 - smoothstep(0.34, 0.68, loosed))
		elif off == &"bow" and draw > 0.0:
			lt = _mix_off(lt, ViewStances.off(&"bow", &"drawn"), smoothstep(0.0, 0.35, draw))
		var kl := 1.0 if dt <= 0.0 or _cur_l.is_empty() or not _hook.is_empty() else (1.0 - exp(-14.0 * dt))
		_cur_l = lt.duplicate() if _cur_l.is_empty() else _mix_off(_cur_l, lt, kl)
		var lgrip: Vector3 = (_cur_l.grip as Vector3) + bob_off * Vector3(-1.0, 1.0, 1.0) + (sway_offset + recoil_offset) * (1.0 if off == &"bow" else 0.6)
		lgrip += _off_counter(off)
		if _ride_cur > 0.001:
			lgrip = lgrip.lerp((ViewStances.RIDE_L.grip as Vector3) + rein_nod, _ride_cur)
			_cur_l.up = (_cur_l.up as Vector3).normalized().slerp((ViewStances.RIDE_L.up as Vector3).normalized(), _ride_cur)
			_cur_l.elbow = (_cur_l.elbow as Vector3).normalized().slerp((ViewStances.RIDE_L.elbow as Vector3).normalized(), _ride_cur)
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
		hand = _hand_turns(hand)
		arm_l.transform = Transform3D(hand, lgrip - hand * (arm_l.get_node("Socket") as Node3D).position)
		_point_sleeve(arm_l, arm_l.position + ly)
		if shield != null:
			_place_board(&"swing" if exact else state, bob_off * Vector3(-1.0, 1.0, 1.0) + sway_offset * 0.6 + recoil_offset + _off_counter(off) + Vector3(0.0, -0.6 * (1.0 - smoothstep(0.0, 1.0, _out_t)), 0.0), dt)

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
	if fp_kit == &"bow" and weapon != null:
		var gone := loosed >= 0.0
		_laid = (1.0 if player == null else _laid) if dt <= 0.0 else move_toward(_laid, 0.0 if gone else 1.0, dt * (30.0 if gone else 3.5))
		weapon.set(&"laid", smoothstep(0.0, 1.0, _laid))
		weapon.set(&"empty", gone and draw <= 0.0)
		# the string and the limbs ring out
		weapon.call(&"set_draw_amount", draw if loosed < 0.0 else 0.16 * exp(-loosed * 9.0) * (0.5 + 0.5 * cos(loosed * 95.0)))
	var shake := _bow_fp(grip) if fp_kit == &"bow" and weapon != null else Vector3.ZERO

	_rest_edge = _rest_edge.lerp((target.get("edge", Vector3.ZERO) as Vector3) * (1.0 - _ride_cur), 1.0 - exp(-12.0 * dt) if dt > 0.0 else 1.0)
	var lead := _edge_lead(grip, blade_dir, dt)
	_place(arm_r, grip + shake, blade_dir, grip + shake + (_cur.fore as Vector3), lead, _rest_edge * (1.0 - minf(lead.length(), 1.0)))
	_slide_haft()
	if string_w > 0.0:
		on_string.origin += shake
		arm_r.transform = arm_r.transform.interpolate_with(on_string, string_w)
		var hand := arm_r.get_node_or_null("Hand") as Node3D
		if hand != null:
			hand.transform = Transform3D.IDENTITY
		_point_sleeve(arm_r, arm_r.position + (_cur.fore as Vector3).lerp(DRAW_ARM, string_w))
	if fp_kit == &"sling" and weapon != null and player != null and player.get("anim") != null:
		var an: RigAnimator = player.anim
		GearHolds.stream(weapon, anchor.global_basis.orthonormalized() if anchor.is_inside_tree() else Basis.IDENTITY, an.sling_out(), an.whirl)
	if fp_kit == &"crossbow" and arm_l.visible and weapon != null:
		# under the tiller, a hand's length before the trigger
		var bow := arm_r.transform * (arm_r.get_node("Socket") as Node3D).transform * weapon.transform
		var along := bow.basis.z.normalized()
		var at := bow * Vector3(0.0, 0.035, 0.24)
		if player != null and player.get("anim") != null and player.anim.wind_w > 0.0:
			at = bow * Vector3(0.0, 0.10, lerpf(0.34, 0.06, smoothstep(0.3, 0.8, player.anim.wind_w)))     # hauling the string to the nut
		_place(arm_l, at, along, at + Vector3(-0.40, -0.80, 0.44))
	elif off == &"" and weapon != null and arm_l.visible:
		var gl := weapon.get_node_or_null("GripL") as Node3D
		if gl != null:
			var below: Vector3 = arm_r.transform * (arm_r.get_node("Socket") as Node3D).transform * weapon.position
			# The butt hand is far down the haft; where the head points away it would come into the lens (a whole fist
			# filling the view in the returns and follow-throughs). It slides up the haft instead, as on a long axe.
			var bd := blade_dir.normalized()
			if -below.z < OFF_NEAR and bd.z < -0.05:
				var slide := minf((OFF_NEAR + below.z) / -bd.z, _upper() * 0.8)
				below += bd * slide
			elif hands_seen and (fp_kit == &"two_hand" or ViewStances.HOLD_AS.has(StringName(String(weapon.get_meta(&"archetype", ""))))):
				# On guard and at rest both his fists are seen on it: the left takes the haft as high as the picture needs.
				var fist := arm_r.transform * (arm_r.get_node("Socket") as Node3D).position
				var way := below - fist
				var share := 1.0
				while share > LEFT_NEAR and _screen_y(fist + way * share) > LEFT_SEEN:
					share -= 0.05
				_left_up = share if dt <= 0.0 else lerpf(_left_up, 1.0 if exact else share, 1.0 - exp(-12.0 * dt))
				below = fist + way * _left_up
			_place(arm_l, below, blade_dir, below + ViewStances.FORE_L)


const LEFT_NEAR := 0.42            # of the way to its own place on the haft: no nearer to the right fist ...
const LEFT_SEEN := 0.93            # ... than it takes to bring it so high into the picture (0 top, 1 bottom)
static var hands_seen := true      # a planted fault (test_view_heave TV): it stays where the haft has it, under the picture
var _left_up := 1.0


static func _screen_y(p: Vector3) -> float:
	return 0.5 - p.y / maxf(-p.z, 0.02) / ViewStances.TY * 0.5


## Which working side of the weapon goes first in a blow: the war hammer's hammer (the item's +Z, its form's striking
## edge) in a light one, its beak (-1, the item's -Z) in a heavy one; 1 for everything else.
func _face() -> float:
	if not GearHolds.turns(weapon) or player == null or player.get("fsm") == null:
		return 1.0
	return -1.0 if (player.fsm as ActionFSM).heavy else 1.0


## The tip's travel (anchor space) scaled by how much the fist should roll the edge onto it: full through a
## swing's live frames, easing out after. A two-edged blade leads with whichever edge is nearer.
func _edge_lead(grip: Vector3, blade: Vector3, dt: float) -> Vector3:
	var tip := grip + blade.normalized() * 0.8
	var v := (tip - _tip_prev) / dt if (_tip_ok and dt > 0.0) else Vector3.ZERO
	_tip_prev = tip
	_tip_ok = true
	var edge := GearHolds.edge(weapon)
	var live := player != null and player.get("fsm") != null and (player.fsm as ActionFSM).state == ActionFSM.State.ACTIVE \
		and (player.fsm as ActionFSM).dir != &"thrust" \
		and weapon != null and edge != &"none" and fp_kit != &"bow"
	var k := (1.0 - exp(-(150.0 if live else 10.0) * dt)) if dt > 0.0 else 1.0
	_edge_w = lerpf(_edge_w, 1.0 if live else 0.0, k)
	if v.length() > 0.5:
		_edge_dir = v.normalized()
	if _edge_w < 0.01 or _edge_dir == Vector3.ZERO:
		return Vector3.ZERO
	var e := _edge_dir
	if GearHolds.turns(weapon):
		e *= _face()
	elif edge != &"one":
		# Either edge: the one nearer where the fist's roll already has it (-y of the unrolled hold).
		var z := blade.normalized()
		var back := (_cur.fore as Vector3).normalized()
		var cur := -(back - z * back.dot(z))
		if cur.dot(e) < 0.0:
			e = -e
	return e * _edge_w


## The off hand's share of a one-handed swing: it reaches out as the coil winds (balance), is pulled back hard
## to the chest as the blade drives (the counter-turn that puts the weight into the cut), then settles; a
## strapped shield swings out of the cut's way. Anchor space, like the poses.
func _off_counter(off: StringName) -> Vector3:
	if player == null or player.get("fsm") == null or off == &"bow" or fp_kit == &"fists":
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
	if off in [&"shield", &"buckler"]:
		# a little only: the board's top rim stays in the lower left corner through the cut (lead, 12-17)
		pull *= 0.25
		reach *= 0.5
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
		var row: Array = ViewStances.VIEW_SWAY.get(_swing_dir(fsm), ViewStances.VIEW_SWAY[&"right"])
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
					add_recoil(Vector3(0.0, -0.12, 0.70) * hk, Vector3(0.36, 0.0, 0.08) * hk)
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


## A bare fist's place written for the right hand, for the left one.
static func _left_fist(p: Dictionary) -> Dictionary:
	var m := Vector3(-1.0, 1.0, 1.0)
	return {grip = (p.grip as Vector3) * m, up = (p.blade as Vector3) * m, elbow = (p.fore as Vector3) * m}


## Between two directions. Nearly the same one: the axis slerp would turn about is too short to be a unit, an error a frame.
static func _swing_to(a: Vector3, b: Vector3, t: float) -> Vector3:
	var p := a.normalized()
	var q := b.normalized()
	return p.lerp(q, t).normalized() if p.dot(q) > 0.9999 else p.slerp(q, t)


static func _mix_off(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {grip = (a.grip as Vector3).lerp(b.grip, t),
		up = _swing_to(a.up, b.up, t),
		elbow = _swing_to(a.elbow, b.elbow, t)}
	if b.has("aim"):
		out["aim"] = _swing_to(a.get("aim", b.aim), b.aim, t)
	return out


## A rest / guard / driven-back pose of the current kit (a copy).
func _kit_pose(kind: StringName) -> Dictionary:
	var item := StringName(String(weapon.get_meta(&"archetype", ""))) if weapon != null else &""
	if weapon != null and ViewStances.GUARDS.has(StringName(GearHolds.model(weapon))):
		item = StringName(GearHolds.model(weapon))
	return ViewStances.hold(fp_kit, item, kind, _length(), _guard_side())


## Directional style: the side the raised guard meets, as the body has it (&"" otherwise).
func _guard_side() -> StringName:
	var a: Variant = player.get("anim") if player != null else null
	return (a as RigAnimator).guard_side if a is RigAnimator else &""


static var holds_on := true        # a planted fault (test_view_heave VT): the weapon alone hangs at the edge of the picture


## The pose the FSM asks for (anchor space).
func _target() -> Dictionary:
	var fsm: ActionFSM = player.fsm
	if ViewStances.SHOOTERS.has(fp_kit):
		return _shooter_pose()
	if fp_kit != &"bow" and fsm.clip != &"" and (fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE):
		return _sample(fsm)
	if fsm.state == ActionFSM.State.BLOCK:
		return _kit_pose(&"block")
	if fsm.state == ActionFSM.State.STAGGER and holds_on and weapon != null and fp_kit != &"bow":
		return ViewStances.lay(ViewStances.THROWN.two if fp_kit in [&"two_hand", &"polearm", &"staff"] else ViewStances.THROWN.one, _length())
	if fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
		return _kit_pose(&"lowered")
	if _relaxed():
		return _kit_pose(&"relaxed")
	return _kit_pose(&"ready")


## The crossbow shouldered, kicked and wound, the sling whirled and thrown out: read from the body's animator, as the bow's beats.
func _shooter_pose() -> Dictionary:
	var fsm: ActionFSM = player.fsm
	var base := _kit_pose(&"block" if fsm.state == ActionFSM.State.BLOCK else &"relaxed" if _relaxed() else &"ready")
	var anim: RigAnimator = player.anim
	var rel := anim._bow_rel_t
	var up := maxf(smoothstep(0.0, 0.45, anim.bow_draw_weight), 1.0 - smoothstep(0.22, 0.62, rel) if rel >= 0.0 else 0.0)
	var out := _between(base, _kit_pose(&"drawn"), up)
	if rel >= 0.0:
		out = _between(out, _kit_pose(&"loosed"), smoothstep(0.0, 0.05, rel) * (1.0 - smoothstep(0.12 if fp_kit == &"crossbow" else 0.3, 0.6, rel)))
	if anim.wind_w > 0.0 and fp_kit == &"crossbow":
		out = _between(out, _kit_pose(&"wind"), smoothstep(0.0, 0.18, anim.wind_w) * (1.0 - smoothstep(0.86, 1.0, anim.wind_w)))
		# each haul on the string shakes it
		out.grip = (out.grip as Vector3) + Vector3(0.0, 0.03 * smoothstep(0.3, 0.8, anim.wind_w) * (1.0 - smoothstep(0.8, 0.9, anim.wind_w)), 0.0)
	return out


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
		# The contact stays where the body has it; before and after it the eye needs longer than the body to read the cut: the
		# arm sets out in the last moment of the wind-up and runs on to the end of its arc through the first of the hold.
		var w := float(c.windup)
		var a1 := float((c.active as Array)[1])
		var live := a1 - w
		# (the moment a first-person blow lands is MeleeContact.fp_contact_t, combat-feel's: one place says when, this draws it there)
		var hit := MeleeContact.fp_contact_t(c, &"right")
		# (long enough that the blade is seen on its way in, also at 30 frames a second; not before half the coil is wound)
		var early := 0.0 if fsm.charging else minf(0.16 if fsm.heavy else 0.12, w * 0.5)
		# Which keys the hand is between is the eye's own count of the clip's time, not the body's curve (key_at only says
		# that this is a five-key swing): the body may spread its sweep over the window as it likes, the blade before the
		# eye still sets out early, is at the middle key when the blow lands, and runs on.
		var i := 3 if ct >= a1 else (2 if ct > hit else (1 if ct > w - early else 0))
		a = _pose_for(keys[i][1], ready)
		b = _pose_for(keys[i + 1][1], ready)
		home = _is_ready_key(keys[i + 1][1]) and not _is_ready_key(keys[i][1])
		if i == 1:
			f = pow(clampf((ct - w + early) / (hit - w + early), 0.0, 1.0), 1.7)
		elif i == 0:
			f = RigCombatMotion.smootherstep(ct / maxf(w - early, 0.0001) / (RigCombatMotion.TOP_AT if fsm.heavy else 1.0))
		else:
			var late := clampf((ct - hit) / (live * 0.63 + (0.16 if fsm.heavy else 0.10)), 0.0, 1.0)
			f = late * (1.6 - 0.6 * late)
			if i == 3:
				a = _between(_pose_for(keys[2][1], ready), a, f)
		if i == 3:
			# Home at leisure: quick while nobody sees it, slow into the hold.
			var hold := HOLD_HEAVY if fsm.heavy else HOLD_LIGHT
			var u := clampf(((ct - a1) / maxf(float(c.length) - a1, 0.0001) - hold) / (1.0 - hold), 0.0, 1.0)
			f = 1.0 - pow(1.0 - u * u * (2.0 - u), 1.5)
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
	var out := _between(a, b, f)
	if home:
		# The way back sinks below the view and the blade rises only at the right (ViewStances.HOMEWARD): the weapon crosses the middle of the screen once (at the hit) and not again on its way home.
		var low := ViewStances.lay(ViewStances.HOMEWARD.two if fp_kit in [&"two_hand", &"polearm", &"staff"] else ViewStances.HOMEWARD.dagger if fp_kit == &"dagger" else ViewStances.HOMEWARD.one, 1.0)
		out = _between(_between(a, low, minf(f * 1.6, 1.0)), _between(low, b, f), f)
	var grip: Vector3 = out.grip
	if fsm.state == ActionFSM.State.WINDUP and fsm.charge() > 0.0:
		var deep := fsm.charge() * 0.15
		grip += (grip - (ready.grip as Vector3)) * deep
	grip += _swing_body(c, fsm)
	out.grip = grip
	return out


## Where the world's camera sees what the view model draws at `p` (a world place on it): its shader has a field of view of
## its own, so an effect of the world that belongs on the blade has to be moved out (or in) by the ratio of the two.
static func seen_at(cam: Camera3D, p: Vector3) -> Vector3:
	var l := cam.global_transform.affine_inverse() * p
	var k := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(VM_FOV) * 0.5)
	return cam.global_transform * Vector3(l.x * k, l.y * k, l.z)


static func _between(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	return {grip = (a.grip as Vector3).lerp(b.grip, f), blade = (a.blade as Vector3).slerp(b.blade, f).normalized(),
		fore = (a.fore as Vector3).slerp(b.fore, f).normalized(), edge = (a.edge as Vector3).lerp(b.edge, f)}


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
	var out := (coil * e.x * (1.0 + 0.45 * charge) + drive * e.y + Vector3(0.0, -0.05, 0.0) * e.z) * k * 0.45    # near the eye a little is much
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
	return not (ViewStances.SWINGS.one as Dictionary).has(_key_tail(style_pose))


## A key pose name from the style (e.g. &"blade_right_wind") -> a viewmodel pose; "<family>_ready" is the kit's own rest.
func _pose_for(style_pose: StringName, ready: Dictionary = {}) -> Dictionary:
	if _is_ready_key(style_pose):
		return ready if not ready.is_empty() else _kit_pose(&"ready")
	var tail := _key_tail(style_pose)
	if fp_kit == &"staff" and player != null and player.get("fsm") != null:
		var gd := _swing_dir(player.fsm)
		var cut := String(tail).rfind("_")
		var other := StringName(String(gd) + String(tail).substr(cut)) if cut > 0 else tail
		if gd != (player.fsm as ActionFSM).dir and (ViewStances.SWINGS.one as Dictionary).has(other):
			tail = other
	var item := StringName(String(weapon.get_meta(&"archetype", ""))) if weapon != null else &""
	var an: RigAnimator = player.get("anim") as RigAnimator if player != null else null
	if an != null and an.throwing != &"":
		item = StringName(Throwing.model(weapon))
	return ViewStances.key(fp_kit, tail, _length(), item, _face())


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
	y += k.cross(z) * -side * 0.25 * clampf(1.0 - y.length() / 0.4, 0.0, 1.0)
	if y.length_squared() < 0.0004:
		y = Vector3.UP - z * z.y
	y = y.normalized()
	# A live cut rolls the fist so the edge (the hand's -y, the item's +Z) leads the blade's travel; `lead`
	# carries the travel direction scaled by how much (weapons lane 12-17: the roll came from the shoulder
	# alone, so single-edged weapons met back first in the left cut).
	y = _roll(y, z, lead)
	# `shown`: the weapon alone is turned so, to show its face; the hand has turned on the haft and keeps its knuckles up
	var held := _fist_turns(arm, y, z)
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


## The hand round what it holds, no faster than a hand turns. The roll asked of it changes sides in one tick where the blade passes the
## line of the forearm or the edge that leads changes: the weapon does so in the fist, the hand comes after (it was seen to flip over).
const FIST_TURN := deg_to_rad(20.0) * 60.0          # radians a second
static var fist_leaps := false                      # (a planted fault, test_arm_ways old=1)
var _fists := {}                                    # arm -> [the hand's +y, the weapon's line], a tick ago
var _step := 0.0                                    # this tick's length; 0 for a still picture


func _fist_turns(arm: Node3D, y: Vector3, z: Vector3) -> Vector3:
	if _step > 0.0 and _fists.has(arm) and not fist_leaps:
		var was: Array = _fists[arm]
		var had: Vector3 = Basis(Quaternion(was[1], z)) * (was[0] as Vector3) if (was[1] as Vector3).dot(z) > -0.99 else was[0]
		had -= z * had.dot(z)
		if had.length_squared() > 1e-4:
			had = had.normalized()
			var by := had.signed_angle_to(y, z)
			y = had.rotated(z, clampf(by, -FIST_TURN * _step, FIST_TURN * _step))
	_fists[arm] = [y, z]
	return y


## The free left hand, the same: into a spell's gesture and out of it it turned by 125 degrees in one tick.
func _hand_turns(lies: Basis) -> Basis:
	var now := lies.get_rotation_quaternion()
	if _step > 0.0 and _fists.has(&"free") and not fist_leaps:
		var was: Quaternion = _fists[&"free"]
		var by := was.angle_to(now)
		if by > FIST_TURN * _step:
			now = was.slerp(now, FIST_TURN * _step / by)
	_fists[&"free"] = now
	return Basis(now)


## Puts the left arm so that the shield stands where ViewStances has it: the board decides, the arm behind it follows.
func _place_board(state: StringName, shake: Vector3, dt: float) -> void:
	var to := ViewStances.board(StringName(String(shield.get_meta(&"model", shield.get_meta(&"shield_kind", "")))), state, _guard_side())
	var k := 1.0 if dt <= 0.0 or _board.is_empty() else 1.0 - exp(-13.0 * dt)
	_board = to if _board.is_empty() else {centre = (_board.centre as Vector3).lerp(to.centre, k), turn = (_board.turn as Vector3).lerp(to.turn, k)}
	var bas := ViewStances.board_basis(_board.turn) * Basis.from_euler(Vector3(-recoil_rot.x, recoil_rot.y, 0.0) * 0.5)
	var mark := shield.get_node_or_null("ShieldCenter") as Node3D
	var want := Transform3D(bas, (_board.centre as Vector3) + shake - bas * (mark.position if mark != null else Vector3.ZERO))
	var fore := arm_l.get_node("Fore") as Node3D
	var strapped := shield.get_parent() == _shield_mount
	if strapped:
		fore.transform = Transform3D.IDENTITY
	var holder := (_shield_mount.transform if strapped else (arm_l.get_node("Socket") as Node3D).transform) * shield.transform
	arm_l.transform = want * holder.affine_inverse()
	if not strapped:
		_point_sleeve(arm_l, arm_l.position + ViewStances.FORE_L)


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
	var lies := turn * arm.transform.basis * on.basis
	if _step > 0.0 and _sleeves.has(arm) and not fist_leaps:
		var was: Quaternion = _sleeves[arm]
		var now := lies.get_rotation_quaternion()
		var by := was.angle_to(now)
		if by > SLEEVE_TURN * _step:
			# (as far as that; and no wrist bends further for it)
			lies = Basis(was.slerp(now, SLEEVE_TURN * _step / by))
			var off := y.cross(lies.y)
			var bend := y.angle_to(lies.y)
			if bend > WRIST_MAX and off.length_squared() > 1e-6:
				lies = Basis(off.normalized(), WRIST_MAX - bend) * lies
	_sleeves[arm] = lies.get_rotation_quaternion()
	(arm.get_node("Fore") as Node3D).transform = Transform3D(arm.transform.basis.inverse() * lies, on.origin)


const SLEEVE_TURN := deg_to_rad(30.0) * 60.0        # radians a second
var _sleeves := {}                                  # arm -> how its sleeve lay a tick ago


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
