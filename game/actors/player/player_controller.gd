class_name PlayerController
extends Node
## A local player's INPUT SOURCE and cameras. It reads keyboard and mouse and produces GameCommands for one
## actor id in one PlayerSlot (MULTIPLAYER_READY rule 2); the RigActor (shared with NPCs) executes them. It
## never writes the actor's state. There is no player singleton: a split-screen or networked build makes
## one controller per local slot, and remote players have no controller at all (their commands arrive
## from the network into the same bus).
##
## Cameras (owner decision 2): 1st person by default (eye inside the hidden head, the ViewModel arm and
## weapon on their own layer), V toggles a 3rd-person over-the-shoulder orbit pulled in by the world and
## by other actors' capsules. Camera, FOV and view mode are presentation (per-player prefs), not commands.
##
## Controls: WASD move, mouse look, Shift sprint, C / Ctrl crouch, Space jump, V 1st/3rd person,
## LMB attack (tap light, hold heavy), RMB block, Alt dodge, F shove, Q swap blade / two-handed axe,
## B combat.style simple <-> directional, R cycle stance (1 / 2 / 3 = guard / flow / press), hold Y to
## yield, X sit down / stand up, Esc frees the mouse, wheel = 3rd-person distance.
##
## Inputs go through canonical InputMap actions registered via InputBinder (data/input/actions.json),
## honoring per-slot remaps, per-slot hold-vs-toggle modes, and per-slot ClientPrefsStore settings
## (mouse sensitivity, invert Y, FOV, head bob / motion reduction). Tests drive the player with
## Input.action_press() and pushed mouse-motion events, the same path as a real player.

const ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"sprint", &"crouch", &"jump", &"toggle_view",
	&"dodge", &"shove", &"swap_weapon", &"toggle_style", &"sit",
	&"stance_cycle", &"stance_guard", &"stance_flow", &"stance_press",
	&"yield", &"attack", &"heavy_attack", &"block", &"spell_radial",
	&"camera_zoom_in", &"camera_zoom_out",
	&"look_up", &"look_down", &"look_left", &"look_right",
	&"pause",
]
const FP_HIDE_LAYER := 1 << 10   # render layer 11: the player's own head, chest, arms and weapon, hidden in 1st person
const FP_HIDE_PARTS := [&"head", &"torso", &"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l"]
const SENS := 0.0028
const LOOK_ACTION_SPEED := 2.4   # rad/s for gamepad right-stick / keyboard look actions
const FP_EYE := Vector3(0.0, 3.5, -2.5) / 16.0  # head-bone space: behind the neck (see update_camera)
const FP_FOV := 68.0
const TP_FOV := 72.0
const TP_FOV_OFFSET := TP_FOV - FP_FOV
const TP_PITCH_MIN := -1.15
const TP_PITCH_MAX := 0.75
const TP_INITIAL_PITCH := -0.09
const TP_ZOOM_MIN := 1.6
const TP_ZOOM_MAX := 5.0
const YIELD_HOLD := 1.0
const BOB_AMP_Y := 0.032
const BOB_AMP_X := 0.018
const FOOT_PLANT_DIP_Y := 0.008
const STRAFE_TILT_MAX_DEG := 1.5
const SPRINT_FOV_BOOST_DEG := 4.0
const TP_FOLLOW_HORIZ_RATE := 16.0
const TP_FOLLOW_VERT_RATE := 10.5
const TP_RECOVER_RATE := 6.5
const TP_SHOULDER_AIM_MULT := 1.15

var actor: RigActor
var source: CommandSource
var slot := 0
var view := &"fp"                 # &"fp" | &"tp"
var combat: CombatInput
var input_binder: InputBinder
var prefs_store: ClientPrefsStore
var cam: Camera3D
var cam_yaw := 0.0                # camera yaw (the camera looks along -z rotated by this)
var cam_pitch := 0.0
var tp_distance := 2.75
var tp_shoulder := 0.48
var tp_height := 1.52
var tp_fov_offset: float = TP_FOV_OFFSET
var can_recapture_mouse: Callable = Callable()
var force_captured_input_for_test: bool = false
var cam_hit_distance := 0.0       # 3rd person: actual camera distance after collision + smooth recovery
var tp_target_distance := 2.75    # 3rd person: raw target distance before spring recovery
var mouse_sensitivity := 1.0      # ClientPrefsStore input.mouse_sensitivity (0.2..4.0)
var invert_y := false             # ClientPrefsStore input.invert_y
var fov_deg := FP_FOV             # ClientPrefsStore camera.fov_deg (55..110)
var head_bob := 0.5               # effective head bob scale (0 when motion_reduction is true)
var motion_reduction := false     # ClientPrefsStore accessibility.motion_reduction
var head_bob_offset := Vector3.ZERO
var cam_roll_rad := 0.0           # damped strafe camera roll tilt (±1.5 deg, 0 under motion_reduction)
var current_fov_offset := 0.0     # damped sprint FOV breathe (+4.0 deg on sprint, 0 under motion_reduction)
var landing_dip_offset := 0.0     # damped landing camera dip driven by RigActor.landing_dip
var last_footstep_seen := 0       # last RigAnimator.footstep_seq coupled to camera sway
var spell_radial_active := false  # per-slot hold-or-toggle state for spell_radial
var input_enabled := true
var camera_override := false      # tools place the camera themselves
var cameras := true               # false: a headless input source (no camera / viewmodel)
var hosted := false               # a host calls poll() in its fixed order; else _physics_process does
var vm: ViewModel                 # the 1st-person arm and weapon (single-pass ViewModel)
var _cam_root: Node3D
var _prev := {}
var _raw_hold_prev := {}
var _sent := {}
var _yield_t := 0.0
var _heavy_hold_t := 0.0
var _weapon_seen: Node3D
var _tp_pivot_pos := Vector3.ZERO
var _tp_pivot_init := false
var _tp_smooth_dist := 2.75
var _tp_shoulder_cur := 0.48
var _tp_probe_shape: SphereShape3D
var _tp_probe_query: PhysicsShapeQueryParameters3D
var _last_swing_id_seen := 0
var _block_stun_prev := 0.0


## Binds this controller to an actor: `bus` = null executes commands directly on the actor (single
## player tools); otherwise commands go through the bus, validated against `p_slot`.
func attach(a: RigActor, bus: CommandBus = null, p_slot := 0, prefs := {}) -> void:
	actor = a
	slot = p_slot
	a.step_over = true                      # the player's step (RigActor._step_up)
	if prefs.get("input_binder", null) is InputBinder:
		input_binder = prefs["input_binder"]
	elif input_binder == null:
		input_binder = InputBinder.new(true)
	if prefs.get("prefs_store", null) is ClientPrefsStore:
		prefs_store = prefs["prefs_store"]
	elif prefs_store == null:
		prefs_store = ClientPrefsStore.new(true)
	_ensure_actions(input_binder, slot, false)
	name = "PlayerController%d" % slot
	process_physics_priority = -10          # input before the actors tick (standalone mode)
	if bus != null:
		source = CommandSource.new(bus, a.actor_id, p_slot)
	var knobs := CombatData.knob_defaults()
	var default_style := String(prefs_store.get_pref(slot, "gameplay.combat_style")) if prefs.has("prefs_store") else String(knobs.get("combat.style", "simple"))
	combat = CombatInput.new(StringName(prefs.get("combat.style", default_style)))
	_send(&"prefs", {"style": combat.style})
	apply_client_prefs(false)
	if cameras:
		_setup_cameras()
	cam_yaw = a.rotation.y + PI


## Attaches external per-slot ClientPrefsStore and/or InputBinder instances and applies them live.
func bind_prefs(p_store: ClientPrefsStore, p_binder: InputBinder = null, sync_input_map: bool = false) -> void:
	if p_store != null:
		prefs_store = p_store
	if p_binder != null:
		input_binder = p_binder
	apply_client_prefs(sync_input_map)


## Effective 1st-person stride head-bob intensity (forced to 0.0 whenever motion_reduction is enabled).
func effective_head_bob() -> float:
	if prefs_store != null:
		return prefs_store.effective_head_bob(slot)
	return 0.0 if motion_reduction else clampf(head_bob, 0.0, 1.0)


## Pulls live per-slot client preferences (sensitivity, invert Y, FOV, head bob, motion reduction,
## hold-vs-toggle modes, and optionally InputMap deadzone/bindings) into this controller.
func apply_client_prefs(sync_input_map: bool = false) -> void:
	if prefs_store == null:
		return
	mouse_sensitivity = clampf(float(prefs_store.get_pref(slot, "input.mouse_sensitivity")), 0.2, 4.0)
	invert_y = bool(prefs_store.get_pref(slot, "input.invert_y"))
	fov_deg = clampf(float(prefs_store.get_pref(slot, "camera.fov_deg")), 55.0, 110.0)
	motion_reduction = bool(prefs_store.get_pref(slot, "accessibility.motion_reduction"))
	head_bob = prefs_store.effective_head_bob(slot)
	if motion_reduction or head_bob <= 0.0:
		head_bob_offset = Vector3.ZERO
		cam_roll_rad = 0.0
		landing_dip_offset = 0.0
	if motion_reduction:
		current_fov_offset = 0.0
	if vm != null:
		vm.look_sway_enabled = not motion_reduction
		vm.sway_strength = 0.0 if motion_reduction else clampf(0.4 + 0.6 * head_bob, 0.0, 1.2)
		if motion_reduction:
			vm.reset_springs()
	if cam != null:
		cam.fov = _effective_cam_fov()
	if input_binder != null:
		for aid: String in input_binder.toggleable_hold_actions:
			var want_toggle := bool(prefs_store.get_pref(slot, "input.toggle_" + aid))
			if input_binder.is_toggle_mode(slot, aid) != want_toggle:
				input_binder.set_hold_toggle_mode(slot, aid, want_toggle)
		if sync_input_map:
			input_binder.sync_from_client_prefs(slot, prefs_store)


func _effective_cam_fov() -> float:
	var base := fov_deg if view == &"fp" else (fov_deg + tp_fov_offset)
	return clampf(base + current_fov_offset, 50.0, 120.0)


func _setup_cameras() -> void:
	vm = ViewModel.new(actor, actor.rig.desc, actor._mat, actor._glow)
	add_child(vm)
	vm.set_family(actor.family)
	vm.look_sway_enabled = not motion_reduction
	vm.sway_strength = 0.0 if motion_reduction else clampf(0.4 + 0.6 * effective_head_bob(), 0.0, 1.2)
	actor.rig.set_part_layers(FP_HIDE_PARTS, FP_HIDE_LAYER)
	RigParts.set_craft_layers(actor.rig, FP_HIDE_PARTS, FP_HIDE_LAYER)
	_tp_probe_shape = SphereShape3D.new()
	_tp_probe_shape.radius = 0.16
	_tp_probe_query = PhysicsShapeQueryParameters3D.new()
	_tp_probe_query.shape = _tp_probe_shape
	_tp_probe_query.collision_mask = 1 | RigActor.ACTOR_LAYER
	_tp_smooth_dist = tp_distance
	tp_target_distance = tp_distance
	_tp_shoulder_cur = tp_shoulder
	_tp_pivot_init = false
	_cam_root = Node3D.new()
	_cam_root.name = "PlayerCamera"
	_cam_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam_root)
	cam = Camera3D.new()
	cam.fov = _effective_cam_fov()
	cam.near = 0.03
	cam.far = 400.0
	_cam_root.add_child(cam)
	if cam.is_inside_tree():
		cam.make_current()
	set_view(&"fp")


## Ensures all 79 canonical actions from data/input/actions.json exist in Godot's InputMap (idempotent, fast).
## Does not clobber already-registered custom bindings unless `force_apply` is true.
static func _ensure_actions(binder: InputBinder = null, p_slot: int = -1, force_apply: bool = false) -> void:
	if not force_apply:
		if (InputMap.has_action(&"move_forward") and InputMap.has_action(&"camera_zoom_in")
				and InputMap.has_action(&"pause") and InputMap.has_action(&"menu_back")
				and InputMap.has_action(&"dialogue_close") and InputMap.has_action(&"debug_time_step_forward")):
			return
	var ib: InputBinder = binder if binder != null else InputBinder.new(true)
	if ib.action_count() == 0:
		ib.load_actions()
	if force_apply:
		if p_slot >= 0 and InputBinder.is_valid_slot(p_slot):
			ib.apply_slot_to_input_map(p_slot)
		else:
			ib.register_defaults_to_input_map()
		return
	var missing_any := false
	var has_any := false
	for rec: Dictionary in ib.actions_ordered:
		if InputMap.has_action(StringName(String(rec["id"]))):
			has_any = true
		else:
			missing_any = true
	if not missing_any:
		return
	if not has_any:
		if p_slot >= 0 and InputBinder.is_valid_slot(p_slot):
			ib.apply_slot_to_input_map(p_slot)
		else:
			ib.register_defaults_to_input_map()
		return
	var dz := InputBinder.DEFAULT_DEADZONE
	for rec: Dictionary in ib.actions_ordered:
		var aid := String(rec["id"])
		var aname := StringName(aid)
		if InputMap.has_action(aname):
			continue
		InputMap.add_action(aname, dz)
		var eff: Dictionary = ib.get_effective_binding(p_slot, aid) if (p_slot >= 0 and InputBinder.is_valid_slot(p_slot)) else {
			"keys": rec["default_keys"],
			"gamepad": rec["gamepad"],
		}
		for kt_v in (eff.get("keys", []) as Array):
			var ev := InputBinder.key_token_to_event(String(kt_v))
			if ev != null:
				InputMap.action_add_event(aname, ev)
		var gp_ev := InputBinder.gamepad_token_to_event(eff.get("gamepad", null))
		if gp_ev != null:
			InputMap.action_add_event(aname, gp_ev)


func _send(op: StringName, args := {}) -> void:
	if actor == null:
		return
	if source != null:
		source.send(op, args)
	else:
		actor.command(op, args)


## State ops (move / look / block / crouch) are sent only when their value changes.
func _state(op: StringName, args: Dictionary) -> void:
	if _sent.get(op, null) == args:
		return
	_sent[op] = args
	_send(op, args)


func set_view(v: StringName) -> void:
	view = v
	if cam == null:
		return
	# The world-space body swings the same in both views (hits do not depend on the camera); in 1st person
	# the player sees the ViewModel instead of the body's arms and weapon.
	actor.anim.fp = false
	if v == &"tp":
		if is_zero_approx(cam_pitch):
			cam_pitch = TP_INITIAL_PITCH
		cam_pitch = clampf(cam_pitch, TP_PITCH_MIN, TP_PITCH_MAX)
		_tp_pivot_init = false
		_tp_smooth_dist = tp_distance
		tp_target_distance = tp_distance
		_tp_shoulder_cur = tp_shoulder
		cam_roll_rad = 0.0
	cam.fov = _effective_cam_fov()
	cam.cull_mask = (0xFFFFF & ~FP_HIDE_LAYER if v == &"fp" else 0xFFFFF) & ~ViewModel.VM_LAYER
	if cam.is_inside_tree():
		cam.make_current()
	update_camera(0.0)
	_update_vm(0.0)


func toggle_view() -> void:
	set_view(&"tp" if view == &"fp" else &"fp")


static func _layer_all(n: Node, layers: int) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = layers
		_layer_all(c, layers)


func _update_vm(dt: float) -> void:
	if vm == null or cam == null:
		return
	if actor.weapon != _weapon_seen:
		_weapon_seen = actor.weapon
		if actor.weapon:
			_layer_all(actor.weapon, FP_HIDE_LAYER)
		if vm.family != actor.family:
			vm.set_family(actor.family)
	vm.set_shown(view == &"fp" and not actor.is_down() and actor.sitting == &"" and actor.anim.sit_w < 0.5 and not actor.yielded)
	vm.update(cam, dt)


func _pitch_min() -> float:
	return TP_PITCH_MIN if view == &"tp" else -1.45


func _pitch_max() -> float:
	return TP_PITCH_MAX if view == &"tp" else 1.45


func _apply_mouse_motion(motion: InputEventMouseMotion) -> void:
	var rel: Vector2 = motion.relative
	var sens_scale := clampf(mouse_sensitivity, 0.2, 4.0)
	var eff_sens := SENS * sens_scale
	var y_sign := -1.0 if invert_y else 1.0
	cam_yaw -= rel.x * eff_sens
	cam_pitch = clampf(cam_pitch - rel.y * eff_sens * y_sign, _pitch_min(), _pitch_max())
	if vm != null and view == &"fp" and not motion_reduction:
		vm.add_look_impulse(rel * sens_scale)
	if combat != null:
		combat.mouse(rel)


func _is_mouse_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or force_captured_input_for_test


func _input(event: InputEvent) -> void:
	if not input_enabled or camera_override:
		return
	if event is InputEventMouseMotion:
		if _is_mouse_captured():
			_apply_mouse_motion(event as InputEventMouseMotion)
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			var allow_recap := (not can_recapture_mouse.is_valid()) or bool(can_recapture_mouse.call())
			if allow_recap:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _is_mouse_captured():
		if event.is_action_pressed(&"camera_zoom_in"):
			tp_distance = clampf(tp_distance * 0.9, TP_ZOOM_MIN, TP_ZOOM_MAX)
			var vp_in := get_viewport()
			if vp_in != null:
				vp_in.set_input_as_handled()
		elif event.is_action_pressed(&"camera_zoom_out"):
			tp_distance = clampf(tp_distance * 1.1, TP_ZOOM_MIN, TP_ZOOM_MAX)
			var vp_out := get_viewport()
			if vp_out != null:
				vp_out.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or camera_override:
		return
	if event is InputEventMouseMotion:
		if DisplayServer.get_name() == "headless" or not _is_mouse_captured():
			_apply_mouse_motion(event as InputEventMouseMotion)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			var allow_recap := (not can_recapture_mouse.is_valid()) or bool(can_recapture_mouse.call())
			if allow_recap:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed(&"camera_zoom_in"):
		tp_distance = clampf(tp_distance * 0.9, TP_ZOOM_MIN, TP_ZOOM_MAX)
	elif event.is_action_pressed(&"camera_zoom_out"):
		tp_distance = clampf(tp_distance * 1.1, TP_ZOOM_MIN, TP_ZOOM_MAX)
	elif event.is_action_pressed(&"pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _pressed(a: StringName) -> bool:
	return input_enabled and InputMap.has_action(a) and Input.is_action_pressed(a)


func _strength(a: StringName) -> float:
	if not input_enabled or not InputMap.has_action(a):
		return 0.0
	return Input.get_action_strength(a)


## True on the tick an action goes down.
func _edge(a: StringName) -> bool:
	var now := _pressed(a)
	var was: bool = _prev.get(a, false)
	_prev[a] = now
	return now and not was


## Evaluates a toggleable hold action (sprint, crouch, attack, block, yield, spell_radial) via InputBinder
## strictly keyed by this controller's `slot`.
func _hold_action_active(action: StringName) -> bool:
	var raw_now := _pressed(action)
	var raw_was := bool(_raw_hold_prev.get(action, false))
	_raw_hold_prev[action] = raw_now
	var aid := String(action)
	if input_binder == null:
		return raw_now
	if raw_now and not raw_was:
		input_binder.on_action_press(slot, aid)
	elif not raw_now and raw_was:
		input_binder.on_action_release(slot, aid)
	if not input_enabled:
		return false
	if input_binder.is_toggle_mode(slot, aid):
		return input_binder.is_action_active(slot, aid)
	return raw_now


func _physics_process(delta: float) -> void:
	if actor == null or hosted or not is_instance_valid(actor):
		return
	poll(delta)


func _update_camera_feel(dt: float) -> void:
	if actor == null:
		return
	var eff := effective_head_bob()
	var reduced := motion_reduction or eff <= 0.0001
	if reduced:
		head_bob_offset = Vector3.ZERO
		cam_roll_rad = 0.0
		landing_dip_offset = 0.0
	else:
		# 1. Footstep-coupled figure-8 sway driven directly by RigAnimator's live gait phase & foot plants.
		var anim := actor.anim
		var horiz := Vector2(actor.velocity.x, actor.velocity.z).length()
		var gw := anim.gait_w if anim != null else 0.0
		if not actor.is_on_floor() or actor.sitting != &"" or actor.is_down() or horiz < 0.12 or gw < 0.05:
			head_bob_offset = head_bob_offset.lerp(Vector3.ZERO, 1.0 - exp(-12.0 * dt))
			if head_bob_offset.length() < 0.0004:
				head_bob_offset = Vector3.ZERO
		else:
			var gp := anim.get_gait_phase()
			var pulse := anim.foot_plant_pulse
			last_footstep_seen = anim.footstep_seq
			var stride_scale := lerpf(1.0, 1.38, actor.sprint_blend) * clampf(gw, 0.0, 1.0) * eff
			var target_bob := Vector3(
				sin(gp) * BOB_AMP_X * stride_scale,
				(0.5 * (cos(2.0 * gp - 0.35) - 1.0) * BOB_AMP_Y - pulse * FOOT_PLANT_DIP_Y) * stride_scale,
				0.0
			)
			head_bob_offset = head_bob_offset.lerp(target_bob, 1.0 - exp(-18.0 * dt))

		# 2. Subtle damped strafe camera roll tilt (±1.5 deg).
		var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
		var lateral := actor.velocity.dot(right)
		var strafe_norm := clampf(lateral / maxf(RigActor.WALK, 0.1), -1.0, 1.0) if (actor.sitting == &"" and not actor.is_down()) else 0.0
		var tilt_scale := clampf(0.4 + 0.6 * eff, 0.0, 1.0)
		var target_roll := -strafe_norm * deg_to_rad(STRAFE_TILT_MAX_DEG) * tilt_scale
		cam_roll_rad = lerpf(cam_roll_rad, target_roll, 1.0 - exp(-10.0 * dt))
		if absf(cam_roll_rad) < 0.0002 and absf(target_roll) < 0.0002:
			cam_roll_rad = 0.0

		# 3. Landing dip spring driven by RigActor.landing_dip.
		var dip_scale := clampf(0.4 + 0.6 * eff, 0.0, 1.0)
		landing_dip_offset = actor.landing_dip * dip_scale

	# 4. Gentle sprint FOV breathe (+4.0 deg damped shift on sprint, zeroed under motion_reduction).
	var horiz_spd := Vector2(actor.velocity.x, actor.velocity.z).length()
	var sprint_ratio := actor.sprint_blend * clampf((horiz_spd - 2.0) / maxf(RigActor.SPRINT - 2.0, 0.5), 0.0, 1.0)
	var target_fov_off := 0.0 if motion_reduction else (SPRINT_FOV_BOOST_DEG * sprint_ratio)
	current_fov_offset = lerpf(current_fov_offset, target_fov_off, 1.0 - exp(-7.5 * dt))
	if absf(current_fov_offset) < 0.005 and absf(target_fov_off) < 0.005:
		current_fov_offset = 0.0
	if cam != null:
		cam.fov = _effective_cam_fov()

	# 5. ViewModel combat swing & block recoil hooks (1st person, respects motion_reduction).
	if vm != null and actor.fsm != null:
		var fsm := actor.fsm
		if fsm.swing_id != _last_swing_id_seen:
			_last_swing_id_seen = fsm.swing_id
			if view == &"fp" and not motion_reduction and fsm.is_attack():
				vm.trigger_swing_impulse(fsm.dir, fsm.heavy)
		if fsm.block_stun > _block_stun_prev + 0.01 and view == &"fp" and not motion_reduction:
			vm.trigger_block_impact(1.0)
		_block_stun_prev = fsm.block_stun


## Reads this frame's input and sends the commands (hosts call this before flushing the bus).
func poll(dt: float) -> void:
	if actor == null:
		return
	# Analog/keyboard look axes (gamepad right stick or remapped look_* actions)
	var lx := _strength(&"look_right") - _strength(&"look_left")
	var ly := _strength(&"look_down") - _strength(&"look_up")
	if absf(lx) > 0.001 or absf(ly) > 0.001:
		var sens_scale := clampf(mouse_sensitivity, 0.2, 4.0)
		var look_scale := LOOK_ACTION_SPEED * sens_scale * dt
		var y_sign := -1.0 if invert_y else 1.0
		cam_yaw -= lx * look_scale
		cam_pitch = clampf(cam_pitch - ly * look_scale * y_sign, _pitch_min(), _pitch_max())
		if vm != null and view == &"fp" and not motion_reduction:
			vm.add_look_impulse(Vector2(lx, ly) * 18.0 * sens_scale)
		if combat != null:
			combat.mouse(Vector2(lx, ly) * 18.0)

	if _edge(&"toggle_view"):
		toggle_view()
	if _edge(&"swap_weapon") and not actor.fsm.is_busy():
		_send(&"equip", {"family": &"heavy" if actor.family == &"blade" else &"blade"})
	if _edge(&"toggle_style"):
		combat.style = &"directional" if combat.style == &"simple" else &"simple"
		_send(&"prefs", {"style": combat.style})
	if _edge(&"sit") and not actor.is_down():
		_send(&"sit", {"pose": &"sit_ground" if actor.sitting == &"" else &""})
	var stances := CombatData.stance_ids()
	if _edge(&"stance_cycle"):
		_send(&"stance", {"stance": stances[(stances.find(actor.stance) + 1) % stances.size()]})
	for k in 3:
		if _edge(StringName("stance_%s" % stances[k])):
			_send(&"stance", {"stance": stances[k]})

	var yield_active := _hold_action_active(&"yield")
	if yield_active:
		_yield_t += dt
		if _yield_t >= YIELD_HOLD and not actor.yielded:
			_send(&"yield", {})
			_yield_t = -99.0
			if input_binder != null and input_binder.is_toggle_mode(slot, "yield"):
				input_binder.on_action_press(slot, "yield")
	else:
		_yield_t = 0.0

	var sprint_active := _hold_action_active(&"sprint")
	var crouch_active := _hold_action_active(&"crouch")
	var attack_active := _hold_action_active(&"attack")
	var block_active := _hold_action_active(&"block")
	spell_radial_active = _hold_action_active(&"spell_radial")

	if _edge(&"heavy_attack") and _heavy_hold_t <= 0.0:
		_heavy_hold_t = ActionFSM.HOLD_T + 0.04
	if _heavy_hold_t > 0.0:
		_heavy_hold_t = maxf(0.0, _heavy_hold_t - dt)
	var eff_attack := attack_active or _heavy_hold_t > 0.0

	var shove_edge := _edge(&"shove")
	var dodge_edge := _edge(&"dodge")
	var jump_edge := _edge(&"jump")
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var ax := _strength(&"move_right") - _strength(&"move_left")
	var az := _strength(&"move_forward") - _strength(&"move_back")
	var d := fwd * az + right * ax
	var move_dir := d.normalized() if d.length() > 0.01 else Vector3.ZERO
	var sprint := sprint_active and az > 0.0
	var swimming := actor.is_swimming
	_state(&"move", {"dir": move_dir.snapped(Vector3.ONE * 0.0001), "sprint": sprint})
	_state(&"crouch", {"on": false if swimming else crouch_active})
	if actor.swim_controller != null and (swimming or actor.in_water):
		var swim_v := float(_pressed(&"jump")) - float(crouch_active)
		_state(&"swim", {"vertical": swim_v})
	elif actor.swim_controller != null and _sent.has(&"swim") and float((_sent[&"swim"] as Dictionary).get("vertical", 0.0)) != 0.0:
		_state(&"swim", {"vertical": 0.0})
	actor.anim.ready = actor.family != &"" and not sprint      # presentation: the weapon carried low while sprinting
	if jump_edge:
		_send(&"jump")
	if dodge_edge:
		_send(&"dodge", {"dir": move_dir if move_dir != Vector3.ZERO else -fwd})
	if shove_edge:
		_send(&"shove")
	for c: Array in combat.poll(dt, eff_attack, block_active):
		if c[0] == &"block":
			_state(&"block", c[1])
		else:
			_send(c[0], c[1])
	# Facing: 1st person always looks where the camera looks; 3rd person turns toward travel, but squares
	# up to the camera's view while fighting.
	var f := actor.fsm
	var fighting := f.is_attack() or f.state in [ActionFSM.State.BLOCK, ActionFSM.State.SHOVE] or eff_attack or block_active
	var yaw := actor.face_yaw
	var rate := 40.0
	if view == &"fp" or fighting:
		yaw = cam_yaw + PI
		rate = 40.0 if view == &"fp" else 14.0
	elif move_dir != Vector3.ZERO:
		yaw = atan2(move_dir.x, move_dir.z)
		rate = 10.0
	var pitch := cam_pitch if (view == &"fp" or fighting) else 0.0
	_state(&"look", {"yaw": snappedf(yaw, 0.0001), "pitch": snappedf(pitch, 0.0001), "rate": rate})
	_update_camera_feel(dt)


func _process(delta: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	update_camera(delta)
	_update_vm(delta)


## Places the camera: footstep-coupled eye (1st person), or smooth over-the-shoulder orbit with
## anti-popping collision pull-in and damped spring recovery (3rd person).
func update_camera(dt: float = -1.0) -> void:
	if cam == null or not actor.is_inside_tree() or camera_override:
		return
	var eff_dt := dt if dt >= 0.0 else (get_process_delta_time() if is_inside_tree() else (1.0 / 60.0))
	eff_dt = clampf(eff_dt, 0.0, 0.05)
	var body := actor.get_global_transform_interpolated() if Engine.is_in_physics_frame() == false else actor.global_transform
	if view == &"fp":
		# The 1st-person eye sits inside the (hidden) head, 2.5 voxels behind the neck rather than at the
		# face: Barony-proportioned arms are short (shoulder to fist 6 voxels), so from the face the guard
		# and every swing would pass a hand's width from the lens and fill the screen.
		var cb_fp := Basis.from_euler(Vector3(cam_pitch, cam_yaw, cam_roll_rad))
		var head: Node3D = actor.rig.bones[&"head"]
		var eye := head.global_transform * FP_EYE
		if head_bob_offset != Vector3.ZERO or absf(landing_dip_offset) > 0.00001:
			eye += cb_fp.x * head_bob_offset.x + cb_fp.y * (head_bob_offset.y + landing_dip_offset)
		_cam_root.global_transform = Transform3D(cb_fp, eye)
		cam.position = Vector3.ZERO
		cam.fov = _effective_cam_fov()
		cam_hit_distance = 0.0
		return

	var cb := Basis.from_euler(Vector3(cam_pitch, cam_yaw, 0.0))
	var f := actor.fsm
	var aiming := f != null and (f.is_attack() or f.state in [ActionFSM.State.BLOCK, ActionFSM.State.SHOVE])
	var want_shoulder := tp_shoulder * (TP_SHOULDER_AIM_MULT if aiming else 1.0)
	_tp_shoulder_cur = want_shoulder if (not _tp_pivot_init or eff_dt <= 0.0) else lerpf(_tp_shoulder_cur, want_shoulder, 1.0 - exp(-10.0 * eff_dt))

	# Smooth horizontal follow damping + gentle vertical step/slope smoothing (eliminates terrain bump jitter).
	var target_base := body.origin + Vector3(0.0, tp_height + actor.step_smooth + landing_dip_offset * 0.65, 0.0)
	if not _tp_pivot_init or target_base.distance_to(_tp_pivot_pos) > 2.5 or eff_dt <= 0.0:
		_tp_pivot_pos = target_base
		_tp_pivot_init = true
	else:
		var kh := 1.0 - exp(-TP_FOLLOW_HORIZ_RATE * eff_dt)
		var kv := 1.0 - exp(-TP_FOLLOW_VERT_RATE * eff_dt)
		_tp_pivot_pos.x = lerpf(_tp_pivot_pos.x, target_base.x, kh)
		_tp_pivot_pos.z = lerpf(_tp_pivot_pos.z, target_base.z, kh)
		_tp_pivot_pos.y = lerpf(_tp_pivot_pos.y, target_base.y, kv)

	var space := actor.get_world_3d().direct_space_state
	if _tp_probe_shape == null:
		_tp_probe_shape = SphereShape3D.new()
		_tp_probe_shape.radius = 0.16
	if _tp_probe_query == null:
		_tp_probe_query = PhysicsShapeQueryParameters3D.new()
		_tp_probe_query.shape = _tp_probe_shape
		_tp_probe_query.collision_mask = 1 | RigActor.ACTOR_LAYER
	_tp_probe_query.exclude = [actor.get_rid()]

	# Keep the over-the-shoulder right offset clear of side walls.
	var shoulder_vec := cb.x * _tp_shoulder_cur
	var pivot := _tp_pivot_pos + shoulder_vec
	if shoulder_vec.length_squared() > 0.0001:
		_tp_probe_query.transform = Transform3D(Basis.IDENTITY, _tp_pivot_pos)
		_tp_probe_query.motion = shoulder_vec
		var sr := space.cast_motion(_tp_probe_query)
		if sr.size() == 2 and float(sr[0]) < 1.0:
			pivot = _tp_pivot_pos + shoulder_vec * maxf(0.0, float(sr[0]) - 0.05)

	# Sphere-cast behind the shoulder against world geometry & other actors' capsules.
	var want := cb.z * tp_distance
	var raw_dist := tp_distance
	_tp_probe_query.transform = Transform3D(Basis.IDENTITY, pivot)
	_tp_probe_query.motion = want
	var r := space.cast_motion(_tp_probe_query)
	if r.size() == 2 and float(r[0]) < 1.0:
		raw_dist = maxf(0.25, tp_distance * float(r[0]))
	tp_target_distance = raw_dist

	# Anti-popping collision pull-in: immediate clamp inward on contact, smooth damped spring recovery outward.
	if raw_dist <= _tp_smooth_dist or eff_dt <= 0.0:
		_tp_smooth_dist = raw_dist
	else:
		_tp_smooth_dist = lerpf(_tp_smooth_dist, raw_dist, 1.0 - exp(-TP_RECOVER_RATE * eff_dt))
		if absf(raw_dist - _tp_smooth_dist) < 0.002:
			_tp_smooth_dist = raw_dist

	cam_hit_distance = _tp_smooth_dist
	_cam_root.global_transform = Transform3D(cb, pivot)
	cam.position = Vector3(0.0, 0.0, _tp_smooth_dist)
	cam.fov = _effective_cam_fov()
