class_name PlayerController
extends RigActor
## The player: a RigActor driven by keyboard and mouse, with a 1st-person camera (default, per owner
## decision #2) and a 3rd-person orbit camera (V toggles) that is pushed in by walls.
##
## Controls: WASD move, mouse look, Shift sprint, C / Ctrl crouch, Space jump, V 1st/3rd person,
## LMB attack (tap light, hold heavy), RMB block, Alt dodge, F shove, Q swap blade / two-handed axe,
## B combat.style simple <-> directional, X sit down / stand up, Esc frees the mouse, wheel = 3rd-person distance.
##
## Inputs go through InputMap actions (registered here if missing), so tests drive the player with
## Input.action_press() and pushed mouse-motion events, the same path as a real player.

const ACTIONS := {
	&"move_forward": [KEY_W], &"move_back": [KEY_S], &"move_left": [KEY_A], &"move_right": [KEY_D],
	&"sprint": [KEY_SHIFT], &"crouch": [KEY_C, KEY_CTRL], &"jump": [KEY_SPACE], &"toggle_view": [KEY_V],
	&"dodge": [KEY_ALT], &"shove": [KEY_F], &"swap_weapon": [KEY_Q], &"toggle_style": [KEY_B], &"sit": [KEY_X],
	&"attack": [-MOUSE_BUTTON_LEFT], &"block": [-MOUSE_BUTTON_RIGHT],
}
const FP_HIDE_LAYER := 1 << 10   # render layer 11: the player's own head, chest, arms and weapon, hidden in 1st person
const FP_HIDE_PARTS := [&"head", &"torso", &"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l"]
const WALK := 2.8
const SPRINT := 5.0
const CROUCH := 1.3
const SENS := 0.0028
const FP_EYE := Vector3(0.0, 3.5, -2.5) / 16.0  # head-bone space: behind the neck (see update_camera)
const FP_FOV := 68.0
const TP_FOV := 72.0

var view := &"fp"                 # &"fp" | &"tp"
var combat := CombatInput.new()
var cam: Camera3D
var cam_yaw := 0.0                # camera yaw (the camera looks along -z rotated by this)
var cam_pitch := 0.0
var tp_distance := 2.6
var tp_shoulder := 0.38
var tp_height := 1.35
var cam_hit_distance := 0.0       # 3rd person: how far the camera actually is (after collision)
var input_enabled := true
var camera_override := false      # tools place the camera themselves
var _cam_root: Node3D
var vm: ViewModel                 # the 1st-person arm and weapon (its own camera and FOV)
var _prev := {}
var _eye_y := 0.0


func setup_player(rig_desc: Dictionary, s: RigStyle, mat: Material, glow: Material) -> void:
	_ensure_actions()
	vm = ViewModel.new(self, rig_desc, mat, glow)
	add_child(vm)
	setup(rig_desc, s, mat, glow, &"blade")
	turn_rate = 40.0
	# 1st person draws the legs from the body, and the arm and weapon from the ViewModel; the body's own
	# head, chest, arms and weapon would sit in the lens (they still cast their shadows).
	rig.set_part_layers(FP_HIDE_PARTS, FP_HIDE_LAYER)
	_cam_root = Node3D.new()
	_cam_root.name = "PlayerCamera"
	_cam_root.top_level = true
	_cam_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam_root)
	cam = Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.03
	cam.far = 400.0
	_cam_root.add_child(cam)
	cam_yaw = rotation.y + PI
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


func set_view(v: StringName) -> void:
	view = v
	# The world-space body swings the same in both views (hits do not depend on the camera); in 1st person
	# the player sees the ViewModel instead of the body's arms and weapon.
	anim.fp = false
	cam.fov = FP_FOV if v == &"fp" else TP_FOV
	cam.cull_mask = (0xFFFFF & ~FP_HIDE_LAYER if v == &"fp" else 0xFFFFF) & ~ViewModel.VM_LAYER
	update_camera()
	_update_vm(0.0)


func set_family(f: StringName) -> void:
	super(f)
	if weapon:
		_layer_all(weapon, FP_HIDE_LAYER)
	if vm:
		vm.set_family(f)


static func _layer_all(n: Node, layers: int) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = layers
		_layer_all(c, layers)


func _update_vm(dt: float) -> void:
	if vm == null or cam == null:
		return
	vm.set_shown(view == &"fp" and not dead and sitting == &"" and anim.sit_w < 0.5)
	vm.update(cam, dt)


func toggle_view() -> void:
	set_view(&"tp" if view == &"fp" else &"fp")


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


func tick(dt: float) -> void:
	_read_input(dt)
	super(dt)
	update_camera()


func _read_input(dt: float) -> void:
	if _edge(&"toggle_view"):
		toggle_view()
	if _edge(&"swap_weapon") and not fsm.is_busy():
		set_family(&"heavy" if family == &"blade" else &"blade")
	if _edge(&"toggle_style"):
		combat.style = &"directional" if combat.style == &"simple" else &"simple"
	if _edge(&"sit") and not dead:
		sitting = &"sit_ground" if sitting == &"" else &""
	var shove_edge := _edge(&"shove")
	var dodge_edge := _edge(&"dodge")
	var jump_edge := _edge(&"jump")
	if dead:
		move_dir = Vector3.ZERO
		return
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var ax := float(_pressed(&"move_right")) - float(_pressed(&"move_left"))
	var az := float(_pressed(&"move_forward")) - float(_pressed(&"move_back"))
	var d := fwd * az + right * ax
	move_dir = d.normalized() if d.length() > 0.01 else Vector3.ZERO
	want_crouch = _pressed(&"crouch")
	var sprint := _pressed(&"sprint") and az > 0.0 and not crouched
	move_speed = CROUCH if crouched else (SPRINT if sprint else WALK)
	if az < 0.0 and view == &"fp":
		move_speed *= 0.75
	if sitting != &"" and move_dir != Vector3.ZERO:
		sitting = &""                              # walking off stands you up
	want_jump = jump_edge
	anim.ready = family != &"" and not sprint
	if dodge_edge:
		dodge(move_dir if move_dir != Vector3.ZERO else -fwd)
	if shove_edge:
		fsm.shove()
	combat.tick(dt, _pressed(&"attack"), _pressed(&"block"), fsm)
	# Facing: 1st person always looks where the camera looks; 3rd person turns toward travel, but
	# squares up to the camera's view while fighting.
	var fighting := fsm.is_attack() or fsm.state in [ActionFSM.State.BLOCK, ActionFSM.State.SHOVE]
	if view == &"fp" or fighting:
		face_yaw = cam_yaw + PI
		turn_rate = 40.0 if view == &"fp" else 14.0
	elif move_dir != Vector3.ZERO:
		face_yaw = atan2(move_dir.x, move_dir.z)
		turn_rate = 10.0
	aim_pitch = cam_pitch if (view == &"fp" or fighting) else 0.0


func _process(delta: float) -> void:
	update_camera()
	_update_vm(delta)


## Places the camera: the eye (1st person), or an orbit behind the shoulder pulled in by walls (3rd).
func update_camera() -> void:
	if cam == null or not is_inside_tree() or camera_override:
		return
	var cb := Basis.from_euler(Vector3(cam_pitch, cam_yaw, 0))
	var body := get_global_transform_interpolated() if Engine.is_in_physics_frame() == false else global_transform
	if view == &"fp":
		# The 1st-person eye sits inside the (hidden) head, 2.5 voxels behind the neck rather than at the
		# face: Barony-proportioned arms are short (shoulder to fist 6 voxels), so from the face the guard
		# and every swing would pass a hand's width from the lens and fill the screen.
		var head: Node3D = rig.bones[&"head"]
		var eye := head.global_transform * FP_EYE
		_cam_root.global_transform = Transform3D(cb, eye)
		cam.position = Vector3.ZERO
		cam_hit_distance = 0.0
		return
	var pivot := body.origin + Vector3(0, tp_height + step_smooth, 0) + cb.x * tp_shoulder
	var want := cb.z * tp_distance
	var dist := tp_distance
	var space := get_world_3d().direct_space_state
	var sp := SphereShape3D.new()
	sp.radius = 0.14
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sp
	q.transform = Transform3D(Basis(), pivot)
	q.motion = want
	# The world and other actors' bodies (capsules head to toe) both stop the orbit camera, so it never ends
	# up inside an NPC's head; our own body is excluded.
	q.collision_mask = 1 | ACTOR_LAYER
	q.exclude = [get_rid()]
	var r := space.cast_motion(q)
	if r.size() == 2 and r[0] < 1.0:
		dist = maxf(0.25, tp_distance * float(r[0]))
	cam_hit_distance = dist
	_cam_root.global_transform = Transform3D(cb, pivot)
	cam.position = Vector3(0, 0, dist)
