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
const YIELD_HOLD := 1.0
const BOB_FREQ_WALK := 9.0
const BOB_FREQ_SPRINT := 12.5
const BOB_AMP_Y := 0.032
const BOB_AMP_X := 0.018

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
var tp_distance := 2.6
var tp_shoulder := 0.38
var tp_height := 1.35
var cam_hit_distance := 0.0       # 3rd person: how far the camera actually is (after collision)
var mouse_sensitivity := 1.0      # ClientPrefsStore input.mouse_sensitivity (0.2..4.0)
var invert_y := false             # ClientPrefsStore input.invert_y
var fov_deg := FP_FOV             # ClientPrefsStore camera.fov_deg (55..110)
var head_bob := 0.5               # effective head bob scale (0 when motion_reduction is true)
var motion_reduction := false     # ClientPrefsStore accessibility.motion_reduction
var head_bob_offset := Vector3.ZERO
var spell_radial_active := false  # per-slot hold-or-toggle state for spell_radial
var input_enabled := true
var camera_override := false      # tools place the camera themselves
var cameras := true               # false: a headless input source (no camera / viewmodel)
var hosted := false               # a host calls poll() in its fixed order; else _physics_process does
var vm: ViewModel                 # the 1st-person arm and weapon (its own camera and FOV)
var _cam_root: Node3D
var _prev := {}
var _raw_hold_prev := {}
var _sent := {}
var _yield_t := 0.0
var _heavy_hold_t := 0.0
var _bob_phase := 0.0
var _weapon_seen: Node3D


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
	if head_bob <= 0.0:
		head_bob_offset = Vector3.ZERO
	if cam != null:
		cam.fov = fov_deg if view == &"fp" else (fov_deg + TP_FOV_OFFSET)
	if input_binder != null:
		for aid: String in input_binder.toggleable_hold_actions:
			var want_toggle := bool(prefs_store.get_pref(slot, "input.toggle_" + aid))
			if input_binder.is_toggle_mode(slot, aid) != want_toggle:
				input_binder.set_hold_toggle_mode(slot, aid, want_toggle)
		if sync_input_map:
			input_binder.sync_from_client_prefs(slot, prefs_store)


func _setup_cameras() -> void:
	vm = ViewModel.new(actor, actor.rig.desc, actor._mat, actor._glow)
	add_child(vm)
	vm.set_family(actor.family)
	actor.rig.set_part_layers(FP_HIDE_PARTS, FP_HIDE_LAYER)
	_cam_root = Node3D.new()
	_cam_root.name = "PlayerCamera"
	_cam_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam_root)
	cam = Camera3D.new()
	cam.fov = fov_deg
	cam.near = 0.03
	cam.far = 400.0
	_cam_root.add_child(cam)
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
	cam.fov = fov_deg if v == &"fp" else (fov_deg + TP_FOV_OFFSET)
	cam.cull_mask = (0xFFFFF & ~FP_HIDE_LAYER if v == &"fp" else 0xFFFFF) & ~ViewModel.VM_LAYER
	update_camera()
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


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion:
		var rel: Vector2 = event.relative
		var eff_sens := SENS * clampf(mouse_sensitivity, 0.2, 4.0)
		var y_sign := -1.0 if invert_y else 1.0
		cam_yaw -= rel.x * eff_sens
		cam_pitch = clampf(cam_pitch - rel.y * eff_sens * y_sign, -1.45, 1.45)
		if combat != null:
			combat.mouse(rel)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed(&"camera_zoom_in"):
		tp_distance = clampf(tp_distance * 0.9, 1.2, 6.0)
	elif event.is_action_pressed(&"camera_zoom_out"):
		tp_distance = clampf(tp_distance * 1.1, 1.2, 6.0)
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


func _update_head_bob(dt: float) -> void:
	var eff := effective_head_bob()
	if eff <= 0.0001 or actor == null or not actor.is_on_floor() or actor.sitting != &"" or actor.is_down():
		head_bob_offset = Vector3.ZERO
		return
	var horiz := Vector2(actor.velocity.x, actor.velocity.z).length()
	if horiz < 0.15:
		head_bob_offset = head_bob_offset.move_toward(Vector3.ZERO, dt * 0.25)
		if head_bob_offset.length() < 0.0005:
			head_bob_offset = Vector3.ZERO
		return
	var sprint_ratio := clampf((horiz - 2.6) / 2.2, 0.0, 1.0)
	var freq := lerpf(BOB_FREQ_WALK, BOB_FREQ_SPRINT, sprint_ratio)
	_bob_phase = fmod(_bob_phase + dt * freq, TAU)
	var amp := clampf(horiz / 3.0, 0.0, 1.25) * eff
	head_bob_offset = Vector3(
		cos(_bob_phase) * BOB_AMP_X * amp,
		absf(sin(_bob_phase)) * BOB_AMP_Y * amp,
		0.0
	)


## Reads this frame's input and sends the commands (hosts call this before flushing the bus).
func poll(dt: float) -> void:
	if actor == null:
		return
	# Analog/keyboard look axes (gamepad right stick or remapped look_* actions)
	var lx := _strength(&"look_right") - _strength(&"look_left")
	var ly := _strength(&"look_down") - _strength(&"look_up")
	if absf(lx) > 0.001 or absf(ly) > 0.001:
		var look_scale := LOOK_ACTION_SPEED * clampf(mouse_sensitivity, 0.2, 4.0) * dt
		var y_sign := -1.0 if invert_y else 1.0
		cam_yaw -= lx * look_scale
		cam_pitch = clampf(cam_pitch - ly * look_scale * y_sign, -1.45, 1.45)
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
	_update_head_bob(dt)


func _process(delta: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	update_camera()
	_update_vm(delta)


## Places the camera: the eye (1st person), or an orbit behind the shoulder pulled in by walls (3rd).
func update_camera() -> void:
	if cam == null or not actor.is_inside_tree() or camera_override:
		return
	var cb := Basis.from_euler(Vector3(cam_pitch, cam_yaw, 0))
	var body := actor.get_global_transform_interpolated() if Engine.is_in_physics_frame() == false else actor.global_transform
	if view == &"fp":
		# The 1st-person eye sits inside the (hidden) head, 2.5 voxels behind the neck rather than at the
		# face: Barony-proportioned arms are short (shoulder to fist 6 voxels), so from the face the guard
		# and every swing would pass a hand's width from the lens and fill the screen.
		var head: Node3D = actor.rig.bones[&"head"]
		var eye := head.global_transform * FP_EYE
		if head_bob_offset != Vector3.ZERO:
			eye += cb.x * head_bob_offset.x + cb.y * head_bob_offset.y
		_cam_root.global_transform = Transform3D(cb, eye)
		cam.position = Vector3.ZERO
		cam_hit_distance = 0.0
		return
	var pivot := body.origin + Vector3(0, tp_height + actor.step_smooth, 0) + cb.x * tp_shoulder
	var want := cb.z * tp_distance
	var dist := tp_distance
	var space := actor.get_world_3d().direct_space_state
	var sp := SphereShape3D.new()
	sp.radius = 0.14
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sp
	q.transform = Transform3D(Basis(), pivot)
	q.motion = want
	# The world and other actors' bodies (capsules head to toe) both stop the orbit camera, so it never ends
	# up inside an NPC's head; our own body is excluded.
	q.collision_mask = 1 | RigActor.ACTOR_LAYER
	q.exclude = [actor.get_rid()]
	var r := space.cast_motion(q)
	if r.size() == 2 and r[0] < 1.0:
		dist = maxf(0.25, tp_distance * float(r[0]))
	cam_hit_distance = dist
	_cam_root.global_transform = Transform3D(cb, pivot)
	cam.position = Vector3(0, 0, dist)
