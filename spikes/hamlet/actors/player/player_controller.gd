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
## Inputs go through InputMap actions (registered here if missing), so tests drive the player with
## Input.action_press() and pushed mouse-motion events, the same path as a real player.

const ACTIONS := {
	&"move_forward": [KEY_W], &"move_back": [KEY_S], &"move_left": [KEY_A], &"move_right": [KEY_D],
	&"sprint": [KEY_SHIFT], &"crouch": [KEY_C, KEY_CTRL], &"jump": [KEY_SPACE], &"toggle_view": [KEY_V],
	&"dodge": [KEY_ALT], &"shove": [KEY_F], &"swap_weapon": [KEY_Q], &"toggle_style": [KEY_B], &"sit": [KEY_X],
	&"stance_cycle": [KEY_R], &"stance_guard": [KEY_1], &"stance_flow": [KEY_2], &"stance_press": [KEY_3],
	&"yield": [KEY_Y],
	&"pause": [KEY_ESCAPE], &"debug_cycle_time": [KEY_T], &"debug_toggle_history": [KEY_F5], &"hamlet_toggle_hints": [KEY_H],
	&"attack": [-MOUSE_BUTTON_LEFT], &"block": [-MOUSE_BUTTON_RIGHT],
}
const FP_HIDE_LAYER := 1 << 10   # render layer 11: the player's own head, chest, arms and weapon, hidden in 1st person
const FP_HIDE_PARTS := [&"head", &"torso", &"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l"]
const SENS := 0.0028
const FP_EYE := Vector3(0.0, 3.5, -2.5) / 16.0  # head-bone space: behind the neck (see update_camera)
const FP_FOV := 68.0
const TP_FOV := 72.0
const YIELD_HOLD := 1.0

var actor: RigActor
var source: CommandSource
var slot := 0
var view := &"fp"                 # &"fp" | &"tp"
var combat: CombatInput
var cam: Camera3D
var cam_yaw := 0.0                # camera yaw (the camera looks along -z rotated by this)
var cam_pitch := 0.0
var tp_distance := 2.6
var tp_shoulder := 0.38
var tp_height := 1.35
var cam_hit_distance := 0.0       # 3rd person: how far the camera actually is (after collision)
var input_enabled := true
var camera_override := false      # tools place the camera themselves
var cameras := true               # false: a headless input source (no camera / viewmodel)
var hosted := false               # a host calls poll() in its fixed order; else _physics_process does
var vm: ViewModel                 # the 1st-person arm and weapon (its own camera and FOV)
var _cam_root: Node3D
var _prev := {}
var _sent := {}
var _yield_t := 0.0
var _weapon_seen: Node3D
var _tp_dist_cur := -1.0


## Binds this controller to an actor: `bus` = null executes commands directly on the actor (single
## player tools); otherwise commands go through the bus, validated against `p_slot`.
func attach(a: RigActor, bus: CommandBus = null, p_slot := 0, prefs := {}) -> void:
	actor = a
	slot = p_slot
	a.step_over = true                      # the player's step (RigActor._step_up)
	_ensure_actions()
	name = "PlayerController%d" % slot
	process_physics_priority = -10          # input before the actors tick (standalone mode)
	if bus != null:
		source = CommandSource.new(bus, a.actor_id, p_slot)
	var knobs := CombatData.knob_defaults()
	combat = CombatInput.new(StringName(prefs.get("combat.style", knobs.get("combat.style", "simple"))))
	_send(&"prefs", {"style": combat.style})
	if cameras:
		_setup_cameras()
	cam_yaw = a.rotation.y + PI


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
	cam.fov = 75.0
	cam.near = 0.03
	cam.far = 400.0
	_cam_root.add_child(cam)
	set_view(&"fp")


static func _ensure_actions() -> void:
	for a: StringName in ACTIONS:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k: int in ACTIONS[a]:
			var ev: InputEvent
			if k < 0:
				var mb := InputEventMouseButton.new()
				mb.button_index = -k as MouseButton
				ev = mb
			else:
				var ke := InputEventKey.new()
				ke.physical_keycode = k as Key
				ev = ke
			InputMap.action_add_event(a, ev)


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
	cam.fov = FP_FOV if v == &"fp" else TP_FOV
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
		cam_yaw -= rel.x * SENS
		cam_pitch = clampf(cam_pitch - rel.y * SENS, -1.45, 1.45)
		combat.mouse(rel)
	elif event is InputEventMouseButton and event.pressed:
		if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			tp_distance = clampf(tp_distance * 0.9, 1.2, 6.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			tp_distance = clampf(tp_distance * 1.1, 1.2, 6.0)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _pressed(a: StringName) -> bool:
	return input_enabled and Input.is_action_pressed(a)


## True on the tick an action goes down.
func _edge(a: StringName) -> bool:
	var now := _pressed(a)
	var was: bool = _prev.get(a, false)
	_prev[a] = now
	return now and not was


func _physics_process(delta: float) -> void:
	if actor == null or hosted or not is_instance_valid(actor):
		return
	poll(delta)


## Reads this frame's input and sends the commands (hosts call this before flushing the bus).
func poll(dt: float) -> void:
	if actor == null:
		return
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
	if _pressed(&"yield"):
		_yield_t += dt
		if _yield_t >= YIELD_HOLD and not actor.yielded:
			_send(&"yield", {})
			_yield_t = -99.0
	else:
		_yield_t = 0.0
	var shove_edge := _edge(&"shove")
	var dodge_edge := _edge(&"dodge")
	var jump_edge := _edge(&"jump")
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var ax := float(_pressed(&"move_right")) - float(_pressed(&"move_left"))
	var az := float(_pressed(&"move_forward")) - float(_pressed(&"move_back"))
	var d := fwd * az + right * ax
	var move_dir := d.normalized() if d.length() > 0.01 else Vector3.ZERO
	var sprint := _pressed(&"sprint") and az > 0.0
	_state(&"move", {"dir": move_dir.snapped(Vector3.ONE * 0.0001), "sprint": sprint})
	_state(&"crouch", {"on": _pressed(&"crouch")})
	actor.anim.ready = actor.family != &"" and not sprint      # presentation: the weapon carried low while sprinting
	if jump_edge:
		_send(&"jump")
	if dodge_edge:
		_send(&"dodge", {"dir": move_dir if move_dir != Vector3.ZERO else -fwd})
	if shove_edge:
		_send(&"shove")
	for c: Array in combat.poll(dt, _pressed(&"attack"), _pressed(&"block")):
		if c[0] == &"block":
			_state(&"block", c[1])
		else:
			_send(c[0], c[1])
	# Facing: 1st person always looks where the camera looks; 3rd person turns toward travel, but squares
	# up to the camera's view while fighting.
	var f := actor.fsm
	var fighting := f.is_attack() or f.state in [ActionFSM.State.BLOCK, ActionFSM.State.SHOVE] or _pressed(&"attack") or _pressed(&"block")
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
		_cam_root.global_transform = Transform3D(cb, eye)
		cam.position = Vector3.ZERO
		cam_hit_distance = 0.0
		return
	var base_pivot := body.origin + Vector3(0, tp_height + actor.step_smooth, 0)
	var space := actor.get_world_3d().direct_space_state
	var sp := SphereShape3D.new()
	sp.radius = 0.10
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sp
	q.collision_mask = 1 | RigActor.ACTOR_LAYER
	q.exclude = [actor.get_rid()]

	# Sweep the shoulder offset from spine center first so narrow boxed stairs/doorframes pull the
	# shoulder inward instead of starting the backward orbit cast already embedded in a side wall!
	var sh_vec := cb.x * tp_shoulder
	q.transform = Transform3D(Basis(), base_pivot)
	q.motion = sh_vec
	var rs := space.cast_motion(q)
	var sh_frac := float(rs[0]) if (rs.size() == 2 and rs[0] < 1.0) else 1.0
	var pivot := base_pivot + sh_vec * maxf(0.0, sh_frac - 0.05)

	var want := cb.z * tp_distance
	var target_dist := tp_distance
	q.transform = Transform3D(Basis(), pivot)
	q.motion = want
	var r := space.cast_motion(q)
	if r.size() == 2 and r[0] < 1.0:
		target_dist = maxf(0.32, tp_distance * float(r[0]))
	if _tp_dist_cur < 0.0 or target_dist < _tp_dist_cur:
		_tp_dist_cur = target_dist
	else:
		_tp_dist_cur = lerpf(_tp_dist_cur, target_dist, 0.22)
	var dist := _tp_dist_cur
	cam_hit_distance = dist
	# Hide own head/upper body if squeezed very close in a tight stairwell so ears never block the view.
	var hide_self := dist < 0.52
	cam.cull_mask = (0xFFFFF & ~FP_HIDE_LAYER if hide_self else 0xFFFFF) & ~ViewModel.VM_LAYER
	_cam_root.global_transform = Transform3D(cb, pivot)
	cam.position = Vector3(0, 0, dist)
