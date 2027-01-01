class_name PlayerController
extends Node
## A local player's INPUT SOURCE and cameras. It reads keyboard and mouse and produces GameCommands for one
## actor id in one PlayerSlot (MULTIPLAYER_READY rule 2); the RigActor (shared with NPCs) executes them. It
## never writes the actor's state. There is no player singleton: a split-screen or networked build makes
## one controller per local slot, and remote players have no controller at all (their commands arrive
## from the network into the same bus).
##
## Cameras (docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 2). Third person is a spring arm centred behind
## and slightly above the hero: the boom turns about a pivot at head height (1.40 m), sits 4.0 m back, and
## the lens looks a little above the boom line (TP_LOOK_ABOVE) so the hero stands in the lower half of the
## frame and what he faces shows over his shoulders. A 0.20 m probe on world collision only (layer 1) pulls
## the boom in at once and lets it out after a pause; actors never push the camera. Sub-profiles blend in:
## Locked (lock-on: the camera swings a little to one side so both fighters are in frame), Aim (bow drawn
## or staff charging: over the shoulder, closer, narrower) and Tight (boom squeezed under 1.2 m). First
## person (V) puts the eye inside the hidden head with the ViewModel arm and weapon on their own layer.
## Camera, FOV, shoulder offset and view mode are presentation (per-player prefs), not commands.
##
## Controls: WASD move, mouse look, Shift sprint, C / Ctrl crouch, Space jump, V 1st/3rd person,
## LMB attack (tap light, hold heavy), RMB block, Alt / Mouse 4 dodge, F shove, middle mouse lock-on
## (flick the mouse to switch target), B combat.style simple <-> directional, R cycle stance
## (8 / 9 / 0 = guard / flow / press), hold Y to yield, X sit down / stand up, wheel = 3rd-person distance.
## The cursor mode belongs to MouseCaptureOwner; this script never writes it.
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
	&"camera_zoom_in", &"camera_zoom_out", &"lock_on", &"lock_on_switch_left", &"lock_on_switch_right",
	&"look_up", &"look_down", &"look_left", &"look_right",
	&"pause",
]
const FP_HIDE_LAYER := 1 << 10   # render layer 11: the player's own head, chest, arms and weapon, hidden in 1st person
# What the lens leaves out when the view is his own. Indoors InteriorView.light_body also puts his meshes on the two
# body-light layers, and a part that is on any layer the lens sees is drawn: so those go too (everything else that
# carries them is on layer 1 as well). Without this his head stayed in the picture in every barrow, in both views.
const OWN_VIEW_HIDE := FP_HIDE_LAYER | InteriorView.BODY_LAYER | InteriorView.HERO_LAYER
const ARM_PARTS := [&"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l"]
var _own_arms := false
const FP_HIDE_PARTS := [&"head", &"torso", &"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l"]
const SENS := 0.0028
const LOOK_ACTION_SPEED := 2.4   # rad/s for gamepad right-stick / keyboard look actions
const FP_BEHIND_M := 0.22          # his eye is never further behind his hips than this while he is on his feet ...
const FP_OVER_M := 0.48            # ... and, thrown back that far, no lower over them
static var eye_over_belt := true   # a planted fault: it is (test_view_heave VB)
const FP_EYE := Vector3(0.0, 2.7, -2.5) / 16.0  # head-bone space: behind the neck (see update_camera)
const FP_FOV := 62.0             # used when no prefs store is bound; the pref camera.fov_deg wins (default 62)
const TP_FOV := 52.0             # third-person vertical FOV (pref camera.tp_fov_deg when the store has it)
const TP_FOV_OFFSET := TP_FOV - FP_FOV
const TP_PITCH_MIN := -1.05
const TP_PITCH_MAX := 0.60
const TP_INITIAL_PITCH := -0.24  # the camera sits about 0.95 m above the pivot and looks 14 degrees down
const TP_ZOOM_MIN := 2.0
const TP_ZOOM_MAX := 4.5
const TP_PIVOT_HEIGHT := 1.40    # metres above the feet of a scale-1.0 hero (head top 1.625)
const TP_DISTANCE := 4.0
const TP_LOOK_ABOVE := 0.10      # rad the lens looks above the boom line: the hero sits low in the frame
const TP_PROBE_RADIUS := 0.20
const TP_PROBE_MASK := 1         # world collision only; actors never move the camera (spec 2.4)
const TP_PULL_MARGIN := 0.05
const TP_MIN_BOOM := 0.30
const TP_RECOVER_DELAY := 0.25   # seconds the path must stay clear before the boom lets out again
const TP_HEAD_HIDE_BOOM := 0.90  # boom shorter than this: hide the hero's head and torso ...
const TP_HEAD_SHOW_BOOM := 1.05  # ... until it is longer than this: at one mark he came and went
const TP_NEAR := 0.05
const FP_NEAR := 0.03
const TP_NEAR_GUARD := 0.12      # a sphere this big at the lens must be clear of world collision
const TP_PROFILE_RATE := 12.0    # blend rate between sub-profiles (about 0.18 s)
const TP_TIGHT_DISTANCE := 1.2
const TP_TIGHT_SEC := 0.35
const TP_AIM_HOLD_SEC := 0.12
const TP_AIM_STAYS_SEC := 0.6     # the lens stays over his shoulder until his shot has come down, and so long after: it went home
                                  # at the release, and his own head was before the beast as the arrow came to it
const HELD_DRAWS_IN := 0.125      # who holds at full draw looks closer: by so much the view narrows, so that a deer at 40 m is a target ...
const HELD_AFTER_SEC := 0.25      # ... begins so long after he is at full draw,
const HELD_IN_SEC := 1.4          # ... is in after so long,
const HELD_OUT_SEC := 0.5         # ... and out again when his shot is down. Never with accessibility.motion_reduction
const TP_AIM_LEFT := deg_to_rad(20.0)     # ... unless he turns from where he shot, or runs off
const TP_AIM_RUNS := 3.6          # m/s
static var watches_shots := true  # (off = a planted fault: test_aim_clear)
const LOCK_YAW_RATE := 6.0       # rad/s cap while the locked camera follows
const TP_GROUND_CLEAR := 0.40      # the lens stays this far above the ground under it (m)
const LOCK_SIDE_ANGLE := 0.50    # rad the locked camera sits off the hero-target line
const LOCK_PITCH := -0.30
## P3 combat-feel: a locked fight in a tight room (a barrow chamber). The usual angle puts the lens in a wall, the boom
## collapses and the foe fills the frame. When the room leaves less than LOCK_ROOM_M behind the usual angle, the camera
## looks round the hero-target line for the angle with the most room (steeper too), takes it, and keeps it until the
## usual one has room again. In the open the usual angle always has room, so nothing changes there.
const LOCK_ROOM_M := 2.7
const LOCK_ROOM_EVERY_S := 0.2
const LOCK_ROOM_ANGLES: Array[float] = [0.50, 0.15, 0.95, 1.40, 1.85]
const LOCK_ROOM_PITCHES: Array[float] = [-0.30, -0.62, -0.88]
const LOCK_ROOM_BOOMS: Array[float] = [3.2, 2.3, 1.7]
const LOCK_ROOM_HOLD_S := 1.6
const LOCK_DODGE_RECENTRE_S := 0.45      # round eleven: after a dodge, this long at the open-air turn rate
var _was_dodging := false
var _dodge_recentre_t := 0.0
const LOCK_ROOM_YAW_RATE := 2.4           # rad/s: in a small room the view walks round, it never whips
const LOCK_ROOM_FOV_ADD := 9.0
const LOCK_KEEP_K := 0.74                 # the locked foe is kept inside this much of the half frame
const LOCK_ROOM_PIVOT_ADD := 0.22          # ... and looks over his head, not through it
const LOCK_PITCH_MIN := -0.60
const LOCK_PITCH_MAX := 0.35
const FP_AIM_ZOOM_DEG := -8.0
## Sub-profile targets: pivot height, boom, shoulder (metres to the right), vertical FOV offset from the
## third-person FOV, look-above. "explore" takes its boom from the wheel and its shoulder from the pref.
const TP_PROFILES := {
	&"explore": {"pivot": 1.40, "distance": 4.0, "shoulder": 0.0, "fov_add": 0.0, "look_above": 0.10},
	&"locked": {"pivot": 1.45, "distance": 4.0, "shoulder": 0.70, "fov_add": 0.0, "look_above": 0.10},
	&"aim": {"pivot": 1.62, "distance": 2.4, "shoulder": 0.80, "fov_add": -8.0, "look_above": 0.0},   # over the shoulder: bow and helm left of the mark
	&"tight": {"pivot": 1.30, "distance": 4.0, "shoulder": 0.0, "fov_add": 4.0, "look_above": 0.04},
}
const AIM_CROUCH_M := 0.42
var _settled_s := 0.0                    # how long he has sat on the ground, or yielded
var _way_let_go := false                 # ... and the walking keys were up once since
const YIELD_HOLD := 1.0
const BOB_AMP_Y := 0.032
const BOB_AMP_X := 0.018
const FOOT_PLANT_DIP_Y := 0.008
const STRAFE_TILT_MAX_DEG := 1.5
const SPRINT_FOV_BOOST_DEG := 3.0
const TP_FOLLOW_HORIZ_RATE := 18.0
const TP_FOLLOW_VERT_RATE := 9.0
## In the saddle it goes up and down slowly, and by itself as fast as she has been climbing: on a hill it does not stay behind.
const RIDE_FOLLOW_VERT_RATE := 3.0
const RIDE_CLIMB_RATE := 1.0
var _ride_climb := 0.0             # m/s, eased
var _ride_was_y := INF
const TP_RECOVER_RATE := 4.0
const SWIM_CAM_NEARER := 1.0      # m, over a swimmer at the surface
const SWIM_CAM_DOWN := 0.22       # rad the lens looks further down on him
const SWIM_CAM_S := 0.5
const SWIM_CAM_DEEP := 1.7        # m of water over his feet: beyond it he dives, and the lens goes with him as it was

var actor: RigActor
var source: CommandSource
var slot := 0
var view := &"fp"                 # &"fp" | &"tp"
var combat: CombatInput
var _assist_pref := -1.0      # gameplay.directional_assist as last sent
var _style_pref := &""        # gameplay.combat_style as last read from the store
var input_binder: InputBinder
var prefs_store: ClientPrefsStore
var cam: Camera3D
var cam_yaw := 0.0                # camera yaw (the camera looks along -z rotated by this)
var cam_pitch := 0.0
var tp_distance := TP_DISTANCE     # the Explore boom; the wheel changes it (2.0 to 4.5)
var tp_shoulder := 0.0            # Explore shoulder offset, metres to the right (pref, -0.40 to 0.40)
var tp_height := TP_PIVOT_HEIGHT  # Explore pivot height above the feet
var tp_fov_deg := TP_FOV          # third-person vertical FOV before profile and sprint offsets
var tp_fov_offset: float = 0.0    # extra degrees a host may add in third person (kept for old callers)
var can_recapture_mouse: Callable = Callable()   # kept for hosts that still set it; MouseCaptureOwner decides
var force_captured_input_for_test: bool = false
var mouse_owner: MouseCaptureOwner   # the cursor mode's one writer for this slot (found on first use)
var lock: LockOnTargeter          # lock-on state for this slot
var readiness := CombatReadiness.new()   # relaxed carry vs on guard for this slot (combat-anim; prefs gameplay.guard_*)
var fader: ActorFader             # fades figures between the third-person lens and the hero (spec 2.4)
var lock_toggle := true           # false: hold lock_on to stay locked (pref camera.lock_on_toggle)
var aim_assist := 1.0             # scales the soft-lock angles (pref gameplay.aim_assist)
var interior: InteriorView          # the built place the hero is in, when it has its own camera (enter_interior)
var _body_light_t := 0.0
var _group := {"shift": Vector3.ZERO, "back": 0.0}      # the interior lens: how the foes about him draw it
var _group_t := 0.0
var ranged_aiming := false        # a host sets this while the bow is drawn or the staff charges
var shot_flies := false           # ... and this while what he has shot or thrown is on its way
var probe_exclude: Array[RID] = []   # bodies the spring arm ignores (a host lists fighters that sit on layer 1)
var host_owns_weapon_swap := false   # a host with a weapon loadout handles swap_weapon itself
signal lock_on_missed(slot: int)
var _tp_lift_cur := 0.0
var body_scale := 1.0             # the rig's height scale; the third-person numbers are multiplied by it
var tp_profile := &"explore"      # explore | locked | aim | tight (what the camera is blending toward)
var cam_hit_distance := 0.0       # 3rd person: actual camera distance after collision + smooth recovery
var tp_target_distance := TP_DISTANCE   # 3rd person: raw target distance before spring recovery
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
var input_enabled := true:
	set(on):
		input_enabled = on
		if not on:
			_tapped.clear()
			if actor != null and is_instance_valid(actor):
				actor.forget_roll(&"page")
			_swing_t = _swing_s          # a page is open (the tree may stand still from this frame on): no turn is left over
var muted_actions: Dictionary = {}    # lane DG: actions another pair of hands has now (ValleyWorks while the tools are out): not read here
var camera_override := false      # tools place the camera themselves
var cameras := true               # false: a headless input source (no camera / viewmodel)
var hosted := false               # a host calls poll() in its fixed order; else _physics_process does
var vm: ViewModel                 # the 1st-person arm and weapon (single-pass ViewModel)
var _cam_root: Node3D
var _prev := {}
## Shift let go again within ROLL_TAP_S is a roll; held, he runs. Not where the run is a switch (settings: hold or toggle),
## nor on the pad, whose roll has a button of its own; Alt and the mouse's side button roll either way.
const ROLL_TAP_S := 0.2
const ROLL_TAP_FRAMES := 2         # or within so many drawn frames, whichever is longer: where the game stutters a tap is no run
var _run_key_t := -1.0             # how long the run key has been down (< 0: up, or no roll will come of it)
var _run_key_frame := 0            # the drawn frame it went down in
var _run_key_down := 0             # when it went down and how long until it came up, by the clock and not by the ticks between
var _run_key_held := -1.0
static var planted_reads_late := false      # tests only: the press lasts until the frame that reads its end, as it was
var _looks := [-1, 0, 0]           # this drawn frame, when it began, and when the one before began (usec)
var _run_by_key := false           # it was a key or a mouse button, not the pad's stick
var _tapped := {}                 # pressed since the last poll: a key pressed and let go within one slow frame still counts
var _raw_hold_prev := {}
var _sent := {}
var _yield_t := 0.0
var _heavy_hold_t := 0.0
var _weapon_seen: Node3D
var _tp_pivot_pos := Vector3.ZERO
var _tp_pivot_init := false
var _tp_smooth_dist := TP_DISTANCE
var _tp_shoulder_cur := 0.0
var _tp_pivot_h_cur := TP_PIVOT_HEIGHT
var _tp_dist_goal_cur := TP_DISTANCE
var _tp_fov_add_cur := 0.0
var _tp_look_above_cur := TP_LOOK_ABOVE
var _tp_clear_t := 0.0
var _tp_tight_t := 0.0
var _tp_aim_t := 0.0
var _tp_aim_stays := 0.0
var _held_t := 0.0
var _held_in := 0.0                       # 0..1
var _tp_aim_way := Vector2.ZERO           # yaw and pitch as he let go
var _lock_angle := LOCK_SIDE_ANGLE        # P3: the locked camera's angle off the hero-target line now (unsigned side, eased)
var _lock_side := 1.0                     # ... and which side of it the chosen angle is on
var _lock_pitch_add := 0.0
var _lock_tight_dist := 3.2
var _lock_held_s := 0.0
var _lock_room_shift := Vector3.ZERO       # the shoulder offset the last _lock_room was measured with
var _lock_room_t := 0.0
var lock_tight := false                   # the room is too small for the usual angle
var _tp_head_hidden := false
var own_view_t := 0.0             # 0 third person .. 1 his own view indoors (the first-person picture; `view` stays tp)
var _tp_guard_shape: SphereShape3D
var _tp_guard_query: PhysicsShapeQueryParameters3D
var _fp_aim_zoom_cur := 0.0
var _recentre_t := 0.0
var _recentre_yaw := 0.0
var _swing_by := 0.0                 # swing_view: how far the view turns by itself, over how long, and how long it has
var _swing_s := 0.0
var _swing_t := 0.0
var _swing_hand := 0.0               # how far the player has turned the view himself since it began (radians)
var _swing_hit := Vector3.ZERO
const SWING_HAND := 0.03             # past this his hand has it, and the swing is over (a mouse that only trembles does not end it)
var _mouse_bound := false
var _shake := 0.0
var _shake_seq := 0
## P3 combat-feel (CombatFeelHooks): a rotational kick of the lens on a spring that settles in about
## KICK_SETTLE_S, a rotational shake from the same trauma as _shake, and a short FOV punch. All zero under
## motion_reduction. shake_rot_max_deg / shake_pos_max_m come from data/combat/impact_feel.json camera.
const KICK_OMEGA := 28.0                  # critically damped: the kick peaks ~36 ms after the blow, settles ~110 ms
var _kick := Vector2.ZERO                 # (pitch, yaw) radians now
var _kick_vel := Vector2.ZERO
var _fov_punch := 0.0                     # degrees narrowed now; decays
var shake_rot_max_deg := 1.6
var shake_pos_max_m := 0.035
var last_kick_deg := Vector2.ZERO         # the last kick asked for (tools and tests read it)
var _tp_probe_shape: SphereShape3D
var _tp_probe_query: PhysicsShapeQueryParameters3D
var _last_swing_id_seen := 0
var _block_stun_prev := 0.0


## Binds this controller to an actor: `bus` = null executes commands directly on the actor (single
## player tools); otherwise commands go through the bus, validated against `p_slot`.
func attach(a: RigActor, bus: CommandBus = null, p_slot := 0, prefs := {}) -> void:
	actor = a
	a.set_meta(&"controller", self)         # whoever shakes the ground under him finds his lens by it (MonsterPresence)
	a.fallen_judge = _fallen_off
	readiness.watch(a)
	a.rests_arms = true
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
	if lock == null:
		lock = LockOnTargeter.new(slot)
	lock.slot = slot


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
	# The third-person rows are read when the store has them (spec 7.3); until then the defaults above hold.
	if prefs_store.has_pref("camera.tp_fov_deg"):
		tp_fov_deg = clampf(float(prefs_store.get_pref(slot, "camera.tp_fov_deg")), 40.0, 70.0)
	if prefs_store.has_pref("camera.tp_shoulder_offset_m"):
		tp_shoulder = clampf(float(prefs_store.get_pref(slot, "camera.tp_shoulder_offset_m")), -0.40, 0.40)
	if prefs_store.has_pref("camera.tp_distance_m"):
		tp_distance = clampf(float(prefs_store.get_pref(slot, "camera.tp_distance_m")), TP_ZOOM_MIN, TP_ZOOM_MAX)
	if prefs_store.has_pref("camera.lock_on_toggle"):
		lock_toggle = bool(prefs_store.get_pref(slot, "camera.lock_on_toggle"))
	if prefs_store.has_pref("gameplay.aim_assist"):
		aim_assist = clampf(float(prefs_store.get_pref(slot, "gameplay.aim_assist")), 0.0, 1.0)
	if prefs_store.has_pref("gameplay.always_on_guard"):
		readiness.always = bool(prefs_store.get_pref(slot, "gameplay.always_on_guard"))
	if prefs_store.has_pref("gameplay.guard_linger_s"):
		readiness.linger_s = clampf(float(prefs_store.get_pref(slot, "gameplay.guard_linger_s")), 0.0, 60.0)
	# combat.style, live: a change in the settings reaches the fighter at once (it was read only when he was made).
	var style_pref := StringName(String(prefs_store.get_pref(slot, "gameplay.combat_style")))
	if combat != null and _style_pref != &"" and style_pref != _style_pref:
		combat.style = style_pref
		_send(&"prefs", {"style": style_pref})
	_style_pref = style_pref
	var assist := float(prefs_store.get_pref(slot, "gameplay.directional_assist")) if prefs_store.has_pref("gameplay.directional_assist") else -1.0
	if not is_equal_approx(assist, _assist_pref):
		_assist_pref = assist
		_send(&"prefs", {"style": combat.style, "assist": assist})      # (the bus wants the style with every `prefs`)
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
		if prefs_store.has_pref("camera.fp_weapon_distance"):
			vm.set_distance(float(prefs_store.get_pref(slot, "camera.fp_weapon_distance")))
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
	var base := (fov_deg + _fp_aim_zoom_cur) if view == &"fp" else (tp_fov_deg + tp_fov_offset + _tp_fov_add_cur)
	var fov := clampf(base + current_fov_offset, 30.0, 120.0)
	if _held_in <= 0.0:
		return fov
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) * (1.0 - HELD_DRAWS_IN * smoothstep(0.0, 1.0, _held_in))))


func _look_closer(eff_dt: float) -> void:
	_held_t = _held_t + eff_dt if ranged_aiming and ranged_draw >= 0.98 else 0.0
	var watches := not ranged_aiming and (shot_flies or view != &"fp" and _tp_aim_stays > 0.0)
	if motion_reduction or is_locked():
		_held_in = 0.0 if motion_reduction else move_toward(_held_in, 0.0, eff_dt / HELD_OUT_SEC)
	elif _held_t >= HELD_AFTER_SEC:
		_held_in = move_toward(_held_in, 1.0, eff_dt / HELD_IN_SEC)
	elif not watches:
		_held_in = move_toward(_held_in, 0.0, eff_dt / HELD_OUT_SEC)


## Sets the third-person shoulder offset (metres to the right, -0.40 to 0.40) and stores it when the prefs
## store has the row.
func set_shoulder_offset(metres: float) -> void:
	tp_shoulder = clampf(metres, -0.40, 0.40)
	if prefs_store != null and prefs_store.has_pref("camera.tp_shoulder_offset_m"):
		prefs_store.set_pref(slot, "camera.tp_shoulder_offset_m", tp_shoulder)


func _setup_cameras() -> void:
	vm = ViewModel.new(actor, actor.rig.desc, actor._mat, actor._glow)
	add_child(vm)
	vm.set_family(actor.family)
	vm.look_sway_enabled = not motion_reduction
	vm.sway_strength = 0.0 if motion_reduction else clampf(0.4 + 0.6 * effective_head_bob(), 0.0, 1.2)
	actor.rig.set_part_layers(FP_HIDE_PARTS, FP_HIDE_LAYER)
	_ensure_probe()
	_reset_tp_blend()
	_cam_root = Node3D.new()
	_cam_root.name = "PlayerCamera"
	_cam_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam_root)
	cam = Camera3D.new()
	cam.fov = _effective_cam_fov()
	cam.near = FP_NEAR
	GraphicsQuality.see_far(cam)
	_cam_root.add_child(cam)
	if cam.is_inside_tree():
		cam.make_current()
	set_view(&"fp")


## Ensures all 133 canonical actions from data/input/actions.json exist in Godot's InputMap (idempotent, fast).
## Does not clobber already-registered custom bindings unless `force_apply` is true.
static func _ensure_actions(binder: InputBinder = null, p_slot: int = -1, force_apply: bool = false) -> void:
	if not force_apply:
		if (InputMap.has_action(&"move_forward") and InputMap.has_action(&"camera_zoom_in")
				and InputMap.has_action(&"pause") and InputMap.has_action(&"menu_back")
				and InputMap.has_action(&"dialogue_close") and InputMap.has_action(&"debug_time_step_forward")
				and InputMap.has_action(&"lock_on") and InputMap.has_action(&"debug_worldline")):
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


func _send(op: StringName, args := {}) -> bool:
	if actor == null:
		return false
	if source == null:
		actor.command(op, args)
		return true
	var why := source.send(op, args)
	if why == "":
		return true
	if Time.get_ticks_msec() - _refused_ms > 5000:       # his keys go nowhere: never again without a word in the log
		_refused_ms = Time.get_ticks_msec()
		push_warning("KEYS refused: %s for slot %d: %s" % [op, slot, why])
	return false


## State ops (move / look / block / crouch) are sent only when their value changes.
var _refused_ms := -5000
var _guard_asked := false            # the block button is down (as the actor was told)
var _was_free := true


func _state(op: StringName, args: Dictionary) -> void:
	if _sent.get(op, null) == args:
		return
	if _send(op, args):
		_sent[op] = args                 # a refused one is asked again on the next tick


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
		_reset_tp_blend()
		cam_roll_rad = 0.0
	cam.near = FP_NEAR if v == &"fp" else TP_NEAR
	cam.fov = _effective_cam_fov()
	_tp_head_hidden = false
	own_view_t = 0.0
	cam.cull_mask = (0xFFFFF & ~OWN_VIEW_HIDE if v == &"fp" else 0xFFFFF) & ~ViewModel.VM_LAYER
	if cam.is_inside_tree():
		cam.make_current()
	update_camera(0.0)
	_update_vm(0.0)


## What the player sees is the first-person picture: the mode itself, or his own view indoors (`view` is still tp).
func first_person_picture() -> bool:
	return view == &"fp" or own_view_t > 0.5


func toggle_view() -> void:
	set_view(&"tp" if view == &"fp" else &"fp")
	if view_chosen.is_valid():
		view_chosen.call(view)


## Told the view the player has just chosen by his key (&"fp" | &"tp"): the scene keeps it for the next load.
var view_chosen := Callable()
var seat_fn := Callable()                  # the host's: he sits down on the bench he is by, or false (ValleySeats.sit)


func _ensure_probe() -> void:
	if _tp_probe_shape == null:
		_tp_probe_shape = SphereShape3D.new()
		_tp_probe_shape.radius = TP_PROBE_RADIUS
	if _tp_probe_query == null:
		_tp_probe_query = PhysicsShapeQueryParameters3D.new()
		_tp_probe_query.shape = _tp_probe_shape
		_tp_probe_query.collision_mask = TP_PROBE_MASK
	if _tp_guard_shape == null:
		_tp_guard_shape = SphereShape3D.new()
		_tp_guard_shape.radius = TP_NEAR_GUARD
	if _tp_guard_query == null:
		_tp_guard_query = PhysicsShapeQueryParameters3D.new()
		_tp_guard_query.shape = _tp_guard_shape
		_tp_guard_query.collision_mask = TP_PROBE_MASK


func _reset_tp_blend() -> void:
	_tp_pivot_init = false
	_tp_smooth_dist = tp_distance
	tp_target_distance = tp_distance
	_tp_shoulder_cur = tp_shoulder
	_tp_pivot_h_cur = tp_height
	_tp_dist_goal_cur = tp_distance
	_tp_fov_add_cur = 0.0
	_tp_look_above_cur = TP_LOOK_ABOVE
	_tp_clear_t = 0.0
	_tp_tight_t = 0.0
	_tp_aim_t = 0.0
	_tp_aim_stays = 0.0


## The ray under the crosshair: from the lens through the screen centre, in either view. Shots are solved to
## pass through the first thing this ray meets (spec 5.2), so a shoulder offset never moves the hit.
## While the view alone is turned (a foe on him indoors, or the walk round to where there is room) the lens looks another
## way than he does: the ray is then his own, from his eyes along cam_yaw, or a spell would fly 17 degrees wide.
func aim_ray() -> Dictionary:
	var turned := view == &"tp" and tp_profile != &"aim" and absf(_int_walk_off + _fight_turn) > 0.02
	if not turned and cam != null and is_instance_valid(cam) and cam.is_inside_tree():
		return {"origin": cam.global_position, "forward": (-cam.global_basis.z).normalized(), "from_camera": true}
	var cb := Basis.from_euler(Vector3(cam_pitch, cam_yaw, 0.0))
	var at := actor.global_position + Vector3(0.0, 1.34, 0.0) if actor != null else Vector3.ZERO
	return {"origin": at, "forward": (-cb.z).normalized(), "from_camera": false}


const FALLEN_OFF_M := 0.45     # this near the middle of his view (m, at the body)
const FALLEN_REACH_M := 2.0
const FALLEN_TP_PITCH := -0.42 # over his shoulder: the camera tilted this far (it stands at TP_INITIAL_PITCH by itself)

## How far from the middle of the view one who lies on the ground is (m), INF when the player does not look down at him: with
## his own eyes what the crosshair is on, over his shoulder the way the camera is turned and tilted (its line runs through the
## hero's breast, and comes down metres beyond a man at his feet). Mouse and stick turn the same view. While somebody is
## locked it is him he means; only in his own view, where the lock does not turn the lens, may he look down at one who lies
## at his feet while the locked one is far out of his reach (LOCK_FAR_M).
func _fallen_off(t: RigActor) -> float:
	var fp := view == &"fp"
	if actor == null or (lock != null and lock.target_id != "" and not (fp and _locked_far())):
		return INF
	var out := INF
	var way := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var eye := aim_ray()
	for hb: Hurtbox in t._hurt_areas():
		if hb.zone == &"arm":
			continue
		var at := hb.centre()
		var flat := Vector3(at.x - actor.global_position.x, 0.0, at.z - actor.global_position.z)
		if flat.length() > FALLEN_REACH_M:
			continue
		if fp:
			var to := at - (eye.origin as Vector3)
			if to.dot(eye.forward) > 0.0:
				out = minf(out, to.cross(eye.forward).length())
		elif cam_pitch < FALLEN_TP_PITCH and flat.dot(way) > -0.2:
			out = minf(out, flat.cross(way).length())
	return out if out <= FALLEN_OFF_M else INF


const LOCK_FAR_M := 4.0

func _locked_far() -> bool:
	var at: Variant = lock.current().get("point", null)
	return at is Vector3 and (at as Vector3).is_finite() and (at as Vector3).distance_to(actor.global_position) > LOCK_FAR_M


## A short camera kick for a hit taken or a guard break (feedback.json camera_shake). Nothing under motion
## reduction.
func add_shake(strength: float) -> void:
	if motion_reduction:
		return
	_shake = clampf(maxf(_shake, strength), 0.0, 1.0)


## P3: a rotational kick of the lens, `pitch_deg` up (negative rocks it back) and `yaw_deg` to the right. Its
## peak is about the angle asked for; it springs back by itself. Nothing under motion reduction.
func add_kick(pitch_deg: float, yaw_deg := 0.0) -> void:
	last_kick_deg = Vector2(pitch_deg, yaw_deg)
	if motion_reduction:
		return
	# A critically damped spring given velocity v peaks at v / (omega * e).
	_kick_vel += Vector2(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg)) * KICK_OMEGA * 2.71828
	_kick_vel = _kick_vel.limit_length(deg_to_rad(6.0) * KICK_OMEGA * 2.71828)


## P3: narrows the field of view by `deg` for a moment (a parry, a riposte).
func add_fov_punch(deg: float) -> void:
	if motion_reduction:
		return
	_fov_punch = maxf(_fov_punch, deg)


func kick_now_deg() -> Vector2:
	return Vector2(rad_to_deg(_kick.x), rad_to_deg(_kick.y))


## The lens's rotation offset this frame: the kick's spring plus the rotational part of the shake.
func _kick_rot(eff_dt: float, trauma: float) -> Vector3:
	if motion_reduction:
		_kick = Vector2.ZERO
		_kick_vel = Vector2.ZERO
		_fov_punch = 0.0
		return Vector3.ZERO
	if eff_dt > 0.0:
		var steps := maxi(1, ceili(eff_dt / 0.004))
		var h := eff_dt / float(steps)
		for _i in steps:
			var acc := -KICK_OMEGA * KICK_OMEGA * _kick - 2.0 * KICK_OMEGA * _kick_vel
			_kick_vel += acc * h
			_kick += _kick_vel * h
		_fov_punch = maxf(0.0, _fov_punch - eff_dt * 18.0)
	var rot := Vector3(_kick.x, _kick.y, 0.0)
	if trauma > 0.0005:
		var ph := float(_shake_seq)
		var amp := deg_to_rad(shake_rot_max_deg) * trauma * trauma
		rot += Vector3(sin(ph * 2.9) * amp, cos(ph * 2.1) * amp, sin(ph * 1.3) * amp * 0.5)
	return rot


func _bind_mouse_owner() -> void:
	if _mouse_bound or not is_inside_tree():
		return
	_mouse_bound = true
	mouse_owner = MouseCaptureOwner.of(self, slot)
	# A scene that never says so (a bare test or tool scene with a camera) still wants live-play capture,
	# after one click, as before.
	if mouse_owner != null and cameras and not mouse_owner.gameplay_wants_capture and DisplayServer.get_name() != "headless":
		mouse_owner.set_gameplay_capture(true)
		mouse_owner.user_release()


## The lock-on button: drop the lock, take the best target, or (nothing to take) swing the camera behind
## the hero.
func press_lock_on() -> void:
	if lock == null or actor == null:
		return
	var space: PhysicsDirectSpaceState3D = actor.get_world_3d().direct_space_state if actor.is_inside_tree() else null
	var cam_pos := _lock_eye()
	var seen_yaw := cam_yaw + _int_walk_off      # what the view shows is what he may lock
	var fwd := Vector3(-sin(seen_yaw), 0.0, -cos(seen_yaw))
	if lock.has_target():
		if not lock.to_who_fights(get_tree() if is_inside_tree() else null, actor.global_position, cam_pos, fwd, space, _sight_exclude()):
			lock.clear()
		return
	var faces := Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw)) if in_interior_view() and absf(_int_walk_off) > 0.35 else Vector3.ZERO
	if not lock.acquire(get_tree() if is_inside_tree() else null, actor.global_position, cam_pos, fwd, space, _sight_exclude(), faces):
		lock_on_missed.emit(slot)
		if view == &"tp":
			_recentre_yaw = actor.face_yaw + PI
			_recentre_t = 0.2 if not in_interior_view() else 0.7      # in a room the view walks round: slower


func _switch_lock(dir_sign: float) -> void:
	if lock == null or not lock.has_target() or actor == null or not actor.is_inside_tree():
		return
	var cam_pos := _lock_eye()
	lock.switch_target(get_tree(), dir_sign, actor.global_position, cam_pos, actor.get_world_3d().direct_space_state, _sight_exclude())


## Where the lock looks from: the lens; in an interior the hero's own eyes, for there the lens stands outside walls
## that are only cut from view and would lose every foe behind them.
func _lock_eye() -> Vector3:
	if cam != null and cam.is_inside_tree() and not in_interior_view():
		return cam.global_position
	return actor.global_position + Vector3(0.0, 1.4, 0.0)


## Bodies a line of sight passes through: the hero and whatever the host listed in `probe_exclude`.
func _sight_exclude() -> Array[RID]:
	var out: Array[RID] = [actor.get_rid()]
	out.append_array(probe_exclude)
	return out


func is_locked() -> bool:
	return lock != null and lock.has_target()


static func _layer_all(n: Node, layers: int) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = layers
		_layer_all(c, layers)


var _helm: HelmView = null


## The sight slit of a closed helm (combat.helmet_vision), while this player's own eyes are the camera.
func _update_helm() -> void:
	var on := view == &"fp" and cam.is_current() and not actor.is_down() and bool(actor.config.get("combat.helmet_vision", true)) \
		and actor.rig != null and HelmView.closed(actor.rig.desc)
	if on and _helm == null:
		_helm = HelmView.new()
		add_child(_helm)
	if _helm != null and _helm.visible != on:
		_helm.visible = on


func _update_vm(dt: float) -> void:
	if vm == null or cam == null:
		return
	_update_helm()
	if actor.weapon != _weapon_seen:
		_weapon_seen = actor.weapon
		if actor.weapon:
			_layer_all(actor.weapon, FP_HIDE_LAYER)
		if vm.family != actor.family:
			vm.set_family(actor.family)
	# combat-anim: in the saddle the hands are on the reins (shown); hidden while climbing on or off. And only before the
	# player's own lens: in a talk another one looks, and their hands would hang in its corner.
	# Round nine: indoors his own view hands back before he sits or lies; the hands go down with that blend (they are
	# not taken away on the frame he sits, which left the room with nothing of him in it).
	var seat_ok := view != &"fp" or actor.is_riding() or (actor.sitting == &"" and actor.anim.sit_w < 0.5)
	vm.set_shown((view == &"fp" or own_view_t > INTERIOR_OWN_HANDS_AT) and (cam.is_current() or not cam.is_inside_tree()) and not actor.is_down()
		and seat_ok and not actor.anim.mount_active() and not actor.yielded and not actor.hands_wet())
	if actor.hands_wet():
		vm.draw_again()                          # on land again he draws it, it is not simply there
	# Climbing out of the water his own arms are seen at the edge, not the drawn hands before the lens.
	# On a seat likewise: they lie on the table before him, or on his thighs (SeatedArms).
	var own := view == &"fp" and (actor.climbing() or actor.is_swimming or actor.on_seat() and not seat_ok)
	actor.anim.swim_eyes = 1.0 if view == &"fp" else 0.0
	if own and not _own_arms:
		_own_arms = actor.rig.show_part_layers(ARM_PARTS, 1)
	elif _own_arms and not own:
		_own_arms = false
		actor.rig.set_part_layers(ARM_PARTS, FP_HIDE_LAYER)
	elif not own and view == &"fp" and actor.in_water:
		actor.rig.show_part_layers(ARM_PARTS, 1, true)      # he wades: the arms he swims with are made ready
	vm.update(cam, dt)
	# Handed over to his own view indoors, the hands come up from below the frame over the blend's last part, and go
	# down the same way on the way out, instead of appearing whole in one frame.
	if view != &"fp" and vm.visible:
		var down := 1.0 - smoothstep(INTERIOR_OWN_HANDS_AT, INTERIOR_OWN_HANDS_UP, own_view_t)
		if down > 0.0:
			vm.global_position -= cam.global_transform.basis.y.normalized() * INTERIOR_OWN_HANDS_DROP_M * down


## Round nine: no first person indoors while he sits, lies, is down, yields or rides (or is getting on or off): it hands
## back to over the shoulder first (on the frame he is told to sit) and stays there until he is half way up: getting up
## with his back to a wall, the lens a hand off his helmet, waiting until he was fully up showed the helmet whole.
func _own_view_barred() -> bool:
	return actor.sitting != &"" or actor.anim.sit_w > 0.5 or actor.is_down() or actor.yielded or actor.is_riding() \
		or actor.anim.mount_active()


## Round ten: sitting (told to, or half way down or up): the rest's own camera, before him.
func _seated_rest() -> bool:
	return actor.sitting != &"" or actor.anim.sit_w > 0.5


## Before him at SEAT_CAM_M, turned SEAT_CAM_TURN to the side with more room (kept for the whole rest), at his head's
## height, looking at his face; pulled in (not below 0.7 m) by what stands there.
func _seat_camera(space: PhysicsDirectSpaceState3D, excl: Array[RID]) -> Transform3D:
	var head: Vector3 = (actor.rig.bones[&"head"] as Node3D).global_position if actor.rig != null and actor.rig.bones.has(&"head") \
		else actor.global_position + Vector3(0.0, 1.0, 0.0)
	var foes := _seat_foes(head)
	if not foes.is_empty():
		var with_foe := _seat_camera_foe(space, excl, head, foes)
		if with_foe.origin.is_finite():
			return with_foe
	var fwd := Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw))
	var best := -1.0
	var best_dir := fwd
	var sides: Array[float] = [1.0, -1.0]
	if _seat_side != 0.0 and _seated_cam:
		sides = [_seat_side]
	for side: float in sides:
		var dir := (fwd.rotated(Vector3.UP, side * SEAT_CAM_TURN) + Vector3(0.0, SEAT_CAM_UP_M / SEAT_CAM_M, 0.0)).normalized()
		_tp_probe_query.exclude = excl
		_tp_probe_query.transform = Transform3D(Basis.IDENTITY, head)
		_tp_probe_query.motion = dir * SEAT_CAM_M * body_scale
		var r := space.cast_motion(_tp_probe_query)
		var room := SEAT_CAM_M * body_scale * (float(r[0]) if r.size() == 2 else 1.0)
		if room > best + 0.05:
			best = room
			best_dir = dir
			_seat_side = side
	var at := head + best_dir * maxf(0.7 * body_scale, best - TP_PULL_MARGIN)
	var look := head + Vector3(0.0, -0.1 * body_scale, 0.0) - at
	return Transform3D(Basis.looking_at(look, Vector3.UP), at)


## Round eleven: the live foes within SEAT_FOE_M of a rest that he can see (on his floor), the nearest first.
func _seat_foes(head: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	_seat_foe_h.clear()
	if lock == null:
		return out
	for r: Dictionary in lock.candidates(get_tree()):
		if not bool(r.get("valid", true)):
			continue
		var p: Vector3 = r.get("point", Vector3.INF)
		if not p.is_finite() or absf(p.y - head.y) > 3.0:
			continue
		if Vector2(p.x - head.x, p.z - head.z).length() >= SEAT_FOE_M:
			continue
		var q := PhysicsRayQueryParameters3D.create(head, p, 1, [actor.get_rid()])
		var hit := actor.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit["position"] as Vector3).distance_to(p) > 0.6:
			continue                           # behind a wall (the next room): not in this rest's picture
		out.append(p)
		_seat_foe_h[p] = float(r.get("height", 1.2))
	out.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.distance_squared_to(head) < y.distance_squared_to(head))
	return out


## Round eleven: a rest with a foe in sight of it. The lens goes round him (16 headings, 2.1 to 3.6 m) to where both his
## face and the foe are inside the frame's middle 80% and the foe is not behind his body, the room clear to it; his
## front preferred, then the nearest. Its origin is INF when no place will do (the plain rest camera then).
func _seat_camera_foe(space: PhysicsDirectSpaceState3D, excl: Array[RID], head: Vector3, foes: Array[Vector3]) -> Transform3D:
	var foe: Vector3 = foes[0]
	var fwd := Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw))
	var half_v := deg_to_rad(cam.fov) * 0.5
	var aspect := 16.0 / 9.0
	var vp := get_viewport()
	if vp != null and vp.get_visible_rect().size.y > 0.0:
		aspect = vp.get_visible_rect().size.x / vp.get_visible_rect().size.y
	var half_h := atan(tan(half_v) * aspect)
	var feet := actor.global_position
	var best_score := -INF
	var best := Transform3D(Basis.IDENTITY, Vector3.INF)
	for i in 16:
		var a := TAU * float(i) / 16.0
		var dir := fwd.rotated(Vector3.UP, a)
		var front := absf(angle_difference(0.0, a))
		if front > 2.0:                        # never from behind him: it is his face the rest shows
			continue
		for far: float in [2.1, 2.8, 3.6, 4.5]:
			var reach := far * body_scale
			_tp_probe_query.exclude = excl
			_tp_probe_query.transform = Transform3D(Basis.IDENTITY, head)
			_tp_probe_query.motion = (dir + Vector3(0.0, SEAT_CAM_UP_M / SEAT_CAM_M, 0.0)).normalized() * reach
			var r := space.cast_motion(_tp_probe_query)
			if r.size() == 2 and float(r[0]) < 1.0:
				continue
			var at := head + (dir + Vector3(0.0, SEAT_CAM_UP_M / SEAT_CAM_M, 0.0)).normalized() * reach
			var aim := ((head + feet) * 0.5 + Vector3(0.0, 0.15 * body_scale, 0.0)).lerp(foe, 0.4)
			var b := Basis.looking_at(aim - at, Vector3.UP)
			var ok := true
			# Round twelve: whole bodies, not points: his helmet and his feet, the foe's head and feet (the goblins a metre
			# off lost their heads at the frame's top edge when only the lock points were framed).
			var fh := float(_seat_foe_h.get(foe, 1.2))
			for p: Vector3 in [head + Vector3(0.0, 0.25 * body_scale, 0.0), feet, foe + Vector3(0.0, fh * 0.45, 0.0), foe - Vector3(0.0, fh * 0.6, 0.0)]:
				var l := b.inverse() * (p - at)
				if l.z > -0.3 or absf(atan2(l.x, -l.z)) > half_h * 0.85 or absf(atan2(l.y, -l.z)) > half_v * 0.85:
					ok = false
			if not ok:
				continue
			var near := Geometry3D.get_closest_points_between_segments(at, foe, feet + Vector3(0.0, 0.2, 0.0), head)
			if near[0].distance_to(near[1]) < 0.35 * body_scale:
				continue                       # the foe behind his own body
			var blocked := false
			for q2: Vector3 in foes:           # ... nor a foe's body between the lens and him, nor at the lens
				var on := Geometry3D.get_closest_point_to_segment(q2, at, head)
				if at.distance_to(q2) < 1.2 or (q2.distance_to(on) < 0.6 and on.distance_to(head) > 0.4):
					blocked = true
					break
			if blocked:
				continue
			var q := PhysicsRayQueryParameters3D.create(at, foe, _tp_probe_query.collision_mask, excl)
			var hit := space.intersect_ray(q)
			var seen := 1.0 if hit.is_empty() or (hit["position"] as Vector3).distance_to(foe) < 0.6 else 0.0
			var score := -front * 0.8 - far * 0.3 + seen * 2.0
			if score > best_score:
				best_score = score
				best = Transform3D(b, at)
	return best


## The host's word that the hero went into (null: out of) an interior with its own third-person view.
func enter_interior(v: InteriorView) -> void:
	if interior != null and interior != v:
		interior.follow(actor.global_position if actor != null and actor.is_inside_tree() else Vector3.ZERO, false, -1.0)
	if actor != null and v == null:
		InteriorView.light_body(actor, false)
	_body_light_t = 0.0
	interior = v
	_reset_tp_blend()


## True while the lens uses the interior's view: third person, not aiming a bow or a staff.
func in_interior_view() -> bool:
	return interior != null and view == &"tp" and tp_profile != &"aim"


func _pitch_min() -> float:
	return TP_PITCH_MIN if view == &"tp" else -1.45


func _pitch_max() -> float:
	return TP_PITCH_MAX if view == &"tp" else 1.45


func _apply_mouse_motion(motion: InputEventMouseMotion) -> void:
	var rel: Vector2 = motion.relative
	if view == &"tp" and is_locked():
		# Locked: the camera follows the target; the mouse only flicks between targets (spec 2.5).
		# (Directional: the mouse picks the side of a blow or a guard, so it does not also change the target; the
		# target keys still do.)
		var flick := lock.feed_flick(rel.x) if combat == null or combat.style != &"directional" else 0
		if flick != 0:
			_switch_lock(float(flick))
		if combat != null:
			combat.mouse(rel)
		return
	var sens_scale := clampf(mouse_sensitivity, 0.2, 4.0)
	var eff_sens := SENS * sens_scale
	var y_sign := -1.0 if invert_y else 1.0
	cam_yaw -= rel.x * eff_sens
	_swing_hand += absf(rel.x) * eff_sens
	_int_hand_t = INTERIOR_HAND_S
	cam_pitch = clampf(cam_pitch - rel.y * eff_sens * y_sign, _pitch_min(), _pitch_max())
	if vm != null and first_person_picture() and not motion_reduction:
		vm.add_look_impulse(rel * sens_scale)
	if combat != null:
		combat.mouse(rel)


func _is_mouse_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or force_captured_input_for_test


func _zoom(factor: float) -> void:
	tp_distance = clampf(tp_distance * factor, TP_ZOOM_MIN, TP_ZOOM_MAX)
	if prefs_store != null and prefs_store.has_pref("camera.tp_distance_m"):
		prefs_store.set_pref(slot, "camera.tp_distance_m", tp_distance)


func _input(event: InputEvent) -> void:
	_bind_mouse_owner()
	if not input_enabled or camera_override:
		return
	_note_tap(event)
	if event is InputEventMouseMotion:
		if _is_mouse_captured():
			_apply_mouse_motion(event as InputEventMouseMotion)
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		return
	if _is_mouse_captured():
		if event.is_action_pressed(&"camera_zoom_in"):
			_zoom(0.9)
			var vp_in := get_viewport()
			if vp_in != null:
				vp_in.set_input_as_handled()
		elif event.is_action_pressed(&"camera_zoom_out"):
			_zoom(1.1)
			var vp_out := get_viewport()
			if vp_out != null:
				vp_out.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or camera_override:
		return
	if event is InputEventMouseMotion:
		# A free cursor never turns the camera (it used to, on the way to the taskbar). Headless tests push
		# motion events with no cursor at all, and those still count.
		if DisplayServer.get_name() == "headless" and not _is_mouse_captured():
			_apply_mouse_motion(event as InputEventMouseMotion)
		return
	if event.is_action_pressed(&"camera_zoom_in"):
		_zoom(0.9)
	elif event.is_action_pressed(&"camera_zoom_out"):
		_zoom(1.1)
	elif event.is_action_pressed(&"pause"):
		# Nobody took Esc (no pause menu in this scene): free the cursor; the next click takes it back.
		if mouse_owner != null:
			mouse_owner.user_release()


## A press that a card of the HUD has answered is none of the hero's: what it is bound to stays dead until it is let go.
func spend_press(event: InputEvent) -> void:
	for a: StringName in TAPS:
		if InputMap.has_action(a) and event.is_action_pressed(a):
			_spent[a] = true
			_tapped.erase(a)


var _spent := {}


func _pressed(a: StringName) -> bool:
	if _spent.has(a):
		if Input.is_action_pressed(a):
			return false
		_spent.erase(a)
	return input_enabled and InputMap.has_action(a) and not muted_actions.has(a) and (Input.is_action_pressed(a) or _tapped.has(a))


## What the polls below read by its edge or as a held button. At 85 ms a frame (blows in the inn) a quick click is pressed and let
## go between two polls, and `Input` says nothing of it any more.
const TAPS: Array[StringName] = [&"toggle_view", &"lock_on", &"lock_on_switch_left", &"lock_on_switch_right", &"swap_weapon", &"toggle_style",
	&"sit", &"stance_cycle", &"stance_guard", &"stance_flow", &"stance_press", &"heavy_attack", &"shove", &"dodge", &"jump", &"attack", &"block",
	&"crouch", &"sprint"]


## An input event has no time of its own: it comes at the start of a drawn frame, and happened somewhere since the last one began.
func _look() -> void:
	if int(_looks[0]) != Engine.get_process_frames():
		_looks = [Engine.get_process_frames(), Time.get_ticks_usec(), _looks[1]]


func _note_tap(event: InputEvent) -> void:
	_look()
	if event.is_action_released(&"sprint") and _run_key_down > 0:
		_run_key_held = (float(maxi(_looks[2], _run_key_down)) + float(Time.get_ticks_usec())) * 0.5e-6 - float(_run_key_down) * 1e-6
		if planted_reads_late:
			_run_key_held = float(Time.get_ticks_usec() - _run_key_down) * 1e-6
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	for a: StringName in TAPS:
		if InputMap.has_action(a) and event.is_action_pressed(a):
			_tapped[a] = true
			if a == &"sprint":
				_run_by_key = not event is InputEventJoypadButton
				_run_key_frame = Engine.get_process_frames()
				_run_key_down = Time.get_ticks_usec()
				_run_key_held = -1.0


func _strength(a: StringName) -> float:
	if not input_enabled or not InputMap.has_action(a):
		return 0.0
	return Input.get_action_strength(a)


## True on the tick an action goes down.
func _edge(a: StringName) -> bool:
	var now := _pressed(a)
	var was: bool = _prev.get(a, false)
	_prev[a] = now
	return now and (not was or _tapped.has(a))


## True on the tick the run key comes up again after a tap. The tap is timed by the clock of the polls, so a press that began
## and ended between two of them counts as well.
func _run_key_tapped() -> bool:
	if input_binder != null and input_binder.is_toggle_mode(slot, "sprint") or not input_enabled or actor.saddle != null or actor.is_swimming:
		_run_key_t = -1.0
		return false
	if _pressed(&"sprint"):
		if _tapped.has(&"sprint"):
			_run_key_t = 0.0 if _run_by_key else -1.0
		elif _run_key_t >= 0.0:
			_run_key_t += get_physics_process_delta_time()
		return false
	if _run_key_t < 0.0:
		return false
	var whole := float(Time.get_ticks_usec() - _run_key_down) * 1e-6
	var held := _run_key_held if _run_key_held >= 0.0 else whole
	if _run_key_t > whole + 0.15:         # the game runs ahead of the clock (a film at a fixed rate): its own time counts
		held = _run_key_t
	_run_key_t = -1.0
	return held <= ROLL_TAP_S or Engine.get_process_frames() - _run_key_frame <= ROLL_TAP_FRAMES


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
	_look()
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
	if cam != null and not (_in_room and view == &"tp"):      # (under a roof its lens gives the angle, _room_view)
		cam.fov = _effective_cam_fov()

	# 5. ViewModel combat swing & block recoil hooks (1st person, respects motion_reduction).
	if vm != null and actor.fsm != null:
		var fsm := actor.fsm
		if fsm.swing_id != _last_swing_id_seen:
			_last_swing_id_seen = fsm.swing_id
			if first_person_picture() and not motion_reduction and fsm.is_attack():
				vm.trigger_swing_impulse(fsm.dir, fsm.heavy)
		if fsm.block_stun > _block_stun_prev + 0.01 and first_person_picture() and not motion_reduction:
			vm.trigger_block_impact(1.0)
		_block_stun_prev = fsm.block_stun


## Reads this frame's input and sends the commands (hosts call this before flushing the bus).
func poll(dt: float) -> void:
	if actor == null:
		return
	# Analog/keyboard look axes (gamepad right stick or remapped look_* actions)
	var lx := _strength(&"look_right") - _strength(&"look_left")
	var ly := _strength(&"look_down") - _strength(&"look_up")
	if view == &"tp" and is_locked():
		# Locked: the camera follows the target, so the right stick only switches targets: past 0.7 to one
		# side switches once, and it must come back under 0.3 before it switches again (spec 2.5).
		var stick := lock.feed_stick(lx) if combat == null or combat.style != &"directional" else 0
		if stick != 0:
			_switch_lock(float(stick))
		if combat != null and (absf(lx) > 0.001 or absf(ly) > 0.001):
			combat.mouse(Vector2(lx, ly) * 18.0)
	elif absf(lx) > 0.001 or absf(ly) > 0.001:
		var sens_scale := clampf(mouse_sensitivity, 0.2, 4.0)
		var look_scale := LOOK_ACTION_SPEED * sens_scale * dt
		var y_sign := -1.0 if invert_y else 1.0
		cam_yaw -= lx * look_scale
		_swing_hand += absf(lx) * look_scale
		if absf(lx) > 0.01:
			_int_hand_t = INTERIOR_HAND_S
		cam_pitch = clampf(cam_pitch - ly * look_scale * y_sign, _pitch_min(), _pitch_max())
		if vm != null and first_person_picture() and not motion_reduction:
			vm.add_look_impulse(Vector2(lx, ly) * 18.0 * sens_scale)
		if combat != null:
			combat.mouse(Vector2(lx, ly) * 18.0)

	_bind_mouse_owner()
	if _edge(&"toggle_view"):
		toggle_view()
	var lock_edge := _edge(&"lock_on")
	if lock_edge:
		press_lock_on()
	elif not lock_toggle and is_locked() and not _pressed(&"lock_on"):
		lock.clear()                       # hold-to-lock: released
	if _edge(&"lock_on_switch_left"):
		_switch_lock(-1.0)
	if _edge(&"lock_on_switch_right"):
		_switch_lock(1.0)
	if lock != null and actor.is_inside_tree():
		var lock_cam := _lock_eye()
		lock.update(dt, get_tree() if is_inside_tree() else null, actor.global_position, lock_cam, actor.get_world_3d().direct_space_state, _sight_exclude())
	if _edge(&"swap_weapon") and not actor.fsm.is_busy() and not host_owns_weapon_swap:
		_send(&"equip", {"family": &"heavy" if actor.family == &"blade" else &"blade"})
	if _edge(&"toggle_style"):
		combat.style = &"directional" if combat.style == &"simple" else &"simple"
		_send(&"prefs", {"style": combat.style})
	if _edge(&"sit") and not actor.is_down() and not (actor.bench == null and actor.sitting == &"" and seat_fn.is_valid() and bool(seat_fn.call())):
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
		if _yield_t >= YIELD_HOLD:           # on his knees already: the same key has him up again
			_send(&"yield", {"rise": true} if actor.yielded else {})
			_yield_t = -99.0
			if input_binder != null and input_binder.is_toggle_mode(slot, "yield"):
				input_binder.on_action_press(slot, "yield")
	else:
		_yield_t = 0.0

	var sprint_active := _hold_action_active(&"sprint")
	var crouch_active := _hold_action_active(&"crouch")
	var attack_active := _hold_action_active(&"attack")
	var block_active := _hold_action_active(&"block")
	if mouse_owner != null and mouse_owner.swallowing_buttons():
		# The click that took the cursor back is not an attack or a block (spec 3.3).
		attack_active = false
		block_active = false
	spell_radial_active = _hold_action_active(&"spell_radial")

	if _edge(&"heavy_attack") and _heavy_hold_t <= 0.0:
		_heavy_hold_t = ActionFSM.HOLD_T + 0.04
	if _heavy_hold_t > 0.0:
		_heavy_hold_t = maxf(0.0, _heavy_hold_t - dt)
	var eff_attack := attack_active or _heavy_hold_t > 0.0

	var shove_edge := _edge(&"shove")
	var dodge_edge := _edge(&"dodge") or _run_key_tapped()
	var jump_edge := _edge(&"jump")
	# (while the view swings by itself, forward is where it swings to: or she would turn round to where he looked before)
	var way_yaw := steps_yaw() + (_swing_by * (1.0 - smoothstep(0.0, _swing_s, _swing_t)) if swinging() else 0.0)
	var fwd := Vector3(-sin(way_yaw), 0, -cos(way_yaw))
	var right := Vector3(cos(way_yaw), 0, -sin(way_yaw))
	# Locked in third person: forward is toward the target, so left and right circle it (spec 2.5).
	var lock_dir := Vector3.ZERO
	var seat := actor.saddle
	if seat != null:
		seat.locked_id = lock.target_id if is_locked() else ""
	actor.rival_at = lock.target_point() if is_locked() else Vector3.INF      # whose blows ask for the right side (directional style)
	if view == &"tp" and is_locked():
		lock_dir = lock.target_point() - actor.global_position
		lock_dir.y = 0.0
		if lock_dir.length_squared() > 0.01:
			lock_dir = lock_dir.normalized()
			fwd = lock_dir
			right = Vector3(-lock_dir.z, 0.0, lock_dir.x)
		else:
			lock_dir = Vector3.ZERO
	var ax := _strength(&"move_right") - _strength(&"move_left")
	var az := _strength(&"move_forward") - _strength(&"move_back")
	if seat != null and (seat.hands_busy() or is_locked()):
		# Both hands and his eyes are on the foe: the reins lie on her neck. She keeps her way; the stick leans her off it,
		# and does not turn her toward the view (a rider shooting to his left would be carried left).
		fwd = Vector3(sin(actor.rotation.y), 0.0, cos(actor.rotation.y))
		right = Vector3(-fwd.z, 0.0, fwd.x)
		ax *= 0.55 if az > 0.0 else 1.0
	var d := fwd * az + right * ax
	var move_dir := d.normalized() if d.length() > 0.01 else Vector3.ZERO
	_rise_by_walking(move_dir, dt)
	var sprint := sprint_active and az > 0.0
	var swimming := actor.is_swimming
	_state(&"move", {"dir": move_dir.snapped(Vector3.ONE * 0.0001), "sprint": sprint, "ahead": az > 0.0})
	_state(&"crouch", {"on": false if swimming else crouch_active})
	if actor.swim_controller != null and (swimming or actor.in_water):
		var swim_v := float(_pressed(&"jump")) - float(crouch_active)
		if actor.swim_vertical != swim_v:
			_sent.erase(&"swim")               # (put somewhere else, he had forgotten what is held)
		_state(&"swim", {"vertical": swim_v})
	elif actor.swim_controller != null and _sent.has(&"swim") and float((_sent[&"swim"] as Dictionary).get("vertical", 0.0)) != 0.0:
		_state(&"swim", {"vertical": 0.0})
	# Presentation: the weapon carried low while sprinting, and relaxed out of a fight (CombatReadiness).
	actor.anim.ready = readiness.tick(dt, actor, is_locked(), lock, get_tree() if is_inside_tree() else null) and (actor.family != &"" or actor.anim.weapon_stance == &"fists") and not sprint
	if jump_edge:
		_send(&"jump")
	if dodge_edge:
		_send(&"dodge", {"dir": move_dir if move_dir != Vector3.ZERO else -fwd})
	if shove_edge:
		_send(&"shove")
	for c: Array in combat.poll(dt, eff_attack, block_active):
		if c[0] == &"block":
			_state(&"block", c[1])
			_guard_asked = bool((c[1] as Dictionary).get("on", false))
		else:
			_send(c[0], c[1])
	# The button is still down and his hands are free again (a blow, a roll or a stagger is over): the guard comes up by
	# itself. Asked for once each time he comes free, so a guard that is refused (in the saddle, without a board) is not begged for.
	var free := actor.fsm.state == ActionFSM.State.IDLE
	if free and not _was_free and _guard_asked and not eff_attack:
		_sent.erase(&"block")
		_state(&"block", {"on": true, "dir": combat.guard_dir(), "kept": true})
	_was_free = free
	# Facing: 1st person always looks where the camera looks; 3rd person turns toward travel, but squares
	# up to the camera's view while fighting.
	var f := actor.fsm
	var fighting := f.is_attack() or f.state in [ActionFSM.State.BLOCK, ActionFSM.State.SHOVE] or eff_attack or block_active
	var yaw := actor.face_yaw
	var rate := 40.0
	if view == &"tp" and lock_dir != Vector3.ZERO and not sprint:
		# Locked: the hero faces the target; holding sprint lets him turn and run (as in Souls).
		yaw = atan2(lock_dir.x, lock_dir.z)
		rate = 16.0
	elif first_person_picture() or fighting or ranged_aiming or seat != null:
		# (his own view indoors is first person: the body squares to the lens, so the hands and the blow go where he looks)
		yaw = cam_yaw + PI
		rate = 40.0 if first_person_picture() else 14.0
	elif move_dir != Vector3.ZERO:
		yaw = atan2(move_dir.x, move_dir.z)
		rate = 10.0
	var pitch := cam_pitch if (first_person_picture() or fighting or ranged_aiming) else 0.0
	_state(&"look", {"yaw": snappedf(yaw, 0.0001), "pitch": snappedf(pitch, 0.0001), "rate": rate})
	_tapped.clear()
	_update_camera_feel(dt)


## Playtest 3, A9. Whoever sat down on the ground (X) or yielded (Y held) gets up by walking. Nobody in the game ever spares a
## player, and nothing told him of X, so either key pressed by mistake beside those of the pages took his legs for good.
## A way still held from before does not count: he lets go first, and a surrender stands for half a second at least.
func _rise_by_walking(way: Vector3, dt: float) -> void:
	if not (actor.yielded or actor.sitting == &"sit_ground") or actor.is_down():
		_settled_s = 0.0
		_way_let_go = false
		return
	_settled_s += dt
	if way == Vector3.ZERO:
		_way_let_go = true
	elif _way_let_go and _settled_s >= (0.5 if actor.yielded else 0.0):
		if actor.yielded:
			_send(&"yield", {"rise": true})
		if actor.sitting == &"sit_ground":
			_send(&"sit", {"pose": &""})


## Turns the view softly until it looks along `yaw` (a body's yaw): in the saddle, where she looks. It stops where it is when
## the player turns the view himself, at a blow, out of the saddle, and when a page takes the keys. With "Reduce Camera
## Motion" the view is there at once.
func swing_view(yaw: float) -> void:
	_swing_by = 0.0 if is_locked() else angle_difference(cam_yaw, yaw + PI)
	_swing_s = 0.45 + 0.35 * absf(_swing_by)
	_swing_t = 0.0
	_swing_hand = 0.0
	_swing_hit = actor.anim.hit if actor != null and actor.anim != null else Vector3.ZERO
	if motion_reduction:
		cam_yaw += _swing_by
		_swing_t = _swing_s


var _bench_seen: BenchSeat = null


func swinging() -> bool:
	return _swing_t < _swing_s


## In his own view his eyes go toward the table as he sits down.
func _look_from_seat() -> void:
	if actor.on_seat() and _bench_seen != actor.bench and first_person_picture():      # his eyes sit down with him, toward the table
		swing_view(actor.bench.yaw)
	_bench_seen = actor.bench if actor.on_seat() else null


func _swing(dt: float) -> void:
	var hit := actor.anim.hit if actor.anim != null else Vector3.ZERO
	var struck := hit.length() > _swing_hit.length() + 0.01 or (actor.fsm != null and actor.fsm.is_attack())
	_swing_hit = hit
	if struck or not (actor.is_riding() or actor.on_seat()) or is_locked() or not input_enabled or camera_override or _swing_hand > SWING_HAND:
		_swing_t = _swing_s
		return
	var was := smoothstep(0.0, _swing_s, _swing_t)
	_swing_t += dt
	cam_yaw += _swing_by * (smoothstep(0.0, _swing_s, _swing_t) - was)


func _process(delta: float) -> void:
	_look()
	if actor == null or not is_instance_valid(actor):
		return
	_look_from_seat()
	if swinging():
		_swing(delta)
	update_camera(delta)
	_update_vm(delta)
	_update_actor_fade(delta)


## Third person only: figures in front of the lens go to a dither ghost (ActorFader). First person, or a
## tool holding the camera, lets them all come back.
func _update_actor_fade(dt: float) -> void:
	if cam == null or actor.rig == null or not is_inside_tree():
		return
	if fader == null:
		fader = ActorFader.new(slot)
	fader.whole = _in_room and view == &"tp"
	if camera_override:
		fader.release()
		return
	var keep: Array = []
	if is_locked():
		keep.append(lock.current().get("node", null))
	var chest := actor.global_position + Vector3(0.0, 1.0 * body_scale, 0.0)
	fader.step(dt, get_tree(), view == &"tp" and cam.is_inside_tree() and cam.is_current(), cam.global_position, chest, actor.rig, keep, false, keep[0] as Node if wall_view and _big > 0.5 and not keep.is_empty() else null)


func _exit_tree() -> void:
	if fader != null:
		fader.release()


var ranged_draw := 0.0            # 0..1 bow draw or staff charge, set by the host with `ranged_aiming`
var _tp_blocked := false


func _shake_offset(eff_dt: float) -> Vector3:
	if _shake <= 0.0005 or motion_reduction:
		_shake = 0.0
		return Vector3.ZERO
	# Two sines that never line up: the kick is presentation, not simulation, and uses no RNG.
	_shake_seq += 1
	var ph := float(_shake_seq)
	var off := Vector3(sin(ph * 1.7), cos(ph * 2.3), 0.0) * shake_pos_max_m * _shake
	_shake = maxf(0.0, _shake - eff_dt * 3.5)
	return off


## Which third-person sub-profile the camera should be blending toward (spec 2.2).
func _pick_tp_profile(eff_dt: float) -> StringName:
	_tp_aim_t = _tp_aim_t + eff_dt if ranged_aiming else 0.0
	if _tp_aim_t >= TP_AIM_HOLD_SEC:
		_tp_aim_stays = TP_AIM_STAYS_SEC
		_tp_aim_way = Vector2(cam_yaw, cam_pitch)
		return &"aim"
	if is_locked():
		_tp_aim_stays = 0.0
		return &"locked"
	if ranged_aiming:                # he draws again: it stays where it is
		_tp_aim_way = Vector2(cam_yaw, cam_pitch)
	elif Vector2(wrapf(cam_yaw - _tp_aim_way.x, -PI, PI), cam_pitch - _tp_aim_way.y).length() > TP_AIM_LEFT \
			or not actor.is_riding() and Vector2(actor.velocity.x, actor.velocity.z).length() > TP_AIM_RUNS * body_scale:
		_tp_aim_stays = 0.0
	if _tp_aim_stays > 0.0 and watches_shots:
		if not shot_flies:
			_tp_aim_stays -= eff_dt
		return &"aim"
	if _tp_tight_t >= TP_TIGHT_SEC:
		return &"tight"
	return &"explore"


## Locked: swing the camera to sit a little to one side of the hero-target line, looking past the hero at
## the target, pitched down enough that the target stands clear above the hero's shoulders.
func _drive_locked_camera(body_origin: Vector3, eff_dt: float) -> void:
	# Round eleven (lead, Dark Souls): a dodge ends in a short recentre: the room is looked for again at once (the kept
	# view's hold let go) and for a moment the view turns at the open-air rate even in a room.
	var dodging := actor.get(&"_dodge_v") != null and (actor.get(&"_dodge_v") as Vector3).length_squared() > 0.01
	if _was_dodging and not dodging:
		_lock_room_t = 0.0
		_lock_held_s = LOCK_ROOM_HOLD_S
		_dodge_recentre_t = LOCK_DODGE_RECENTRE_S
	_was_dodging = dodging
	_dodge_recentre_t = maxf(0.0, _dodge_recentre_t - eff_dt)
	var tp_pt := lock.target_point()
	var flat := Vector3(tp_pt.x - body_origin.x, 0.0, tp_pt.z - body_origin.z)
	if interior != null and _group.has("facing") and _group["facing"] != Vector3.ZERO:      # he is at blows with another than the one he watches: never hide that one
		flat = _group["facing"]
	var dist := flat.length()
	if dist < 0.2:
		return
	_find_lock_room(body_origin, flat / dist, dist, eff_dt)
	var look := (flat / dist).rotated(Vector3.UP, _lock_angle * _lock_side)
	var want_yaw := atan2(-look.x, -look.z)
	# Stage four, round five: whatever the room made of the view, the foe stays in it. The lens as it stands now is asked where
	# he is; the view may not turn further from him than LOCK_KEEP_K of the half frame, and once he is past it the room view's
	# hold is let go and the camera follows at the open-air rate (a spider was circled for 2 s outside the frame: the hold
	# asked only whether there was still room behind the hero).
	var lost := false
	if cam != null and eff_dt > 0.0:
		var from := tp_pt - cam.global_position
		if Vector2(from.x, from.z).length() > 0.5:
			var foe_yaw := atan2(-from.x, -from.z)
			var lim := _lock_half_h() * LOCK_KEEP_K * (1.8 if wall_view and lock_tight and _big > 0.5 else 1.0)      # (_pan_for gives the rest)
			var want_off := wrapf(want_yaw - foe_yaw, -PI, PI)
			if absf(want_off) > lim:
				want_yaw = foe_yaw + signf(want_off) * lim
			lost = absf(wrapf(cam_yaw - foe_yaw, -PI, PI)) > lim
			if lost:
				_lock_held_s = LOCK_ROOM_HOLD_S
	var dy := wrapf(want_yaw - cam_yaw, -PI, PI)
	var step := (LOCK_ROOM_YAW_RATE if (lock_tight and _dodge_recentre_t <= 0.0 and not lost) else LOCK_YAW_RATE) * eff_dt
	if wall_view and _big > 0.5:               # before a big foe the arm is long: at the end of it 6 rad/s was half a metre in a tick
		step = minf(step, WALL_SWING_MPS * eff_dt / (cam_hit_distance + WALL_SHOULDER_M) * _wall_brake)
	cam_yaw += clampf(dy * minf(1.0, 10.0 * eff_dt), -step, step) if eff_dt > 0.0 else dy
	var elev := atan2(tp_pt.y - (body_origin.y + 1.1), maxf(dist, 1.0))
	var want_pitch := clampf(LOCK_PITCH + elev * 0.6, LOCK_PITCH_MIN, LOCK_PITCH_MAX) + _lock_pitch_add
	cam_pitch = lerpf(cam_pitch, want_pitch, 1.0 - exp(-6.0 * eff_dt)) if eff_dt > 0.0 else want_pitch


## P3 round six: inside (InteriorView) the third-person camera is the same one as outdoors, on a shorter boom: behind the
## hero, free to turn, pulled in by walls; a post that stands between is dithered away instead. The lens never leaves
## the room he is in, and it never climbs for lack of room (the lead's rulings, 12-17): with a wall behind it comes in
## along its arm at shoulder height, a little to the right of his head, looking past it at eye level with the player's
## own pitch; under TP_HEAD_HIDE_BOOM his head, chest and arms are hidden and the view is his own.
const INTERIOR_POST_M := 0.95             # what this much of the boom's path holds is a post, not a wall
const INTERIOR_OWN_BLEND_S := 0.22        # the hand-over to his eye and back
const INTERIOR_OWN_SMOOTH_S := 0.25      # the lens-to-head distance the hand-over is judged on lets out this slowly (s)
var _own_d := 9.0
var _seated_cam := false
var _seat_side := 0.0
const ROOM_INSET_M := 0.25                # round ten: the lens keeps this far inside the walls of the hero's room
const SEAT_CAM_M := 2.1                   # seated or lying in a rest: the lens this far before him, a quarter turned ...
const SEAT_CAM_TURN := 0.7                # ... (rad, to whichever side has room), at his head's height plus ...
const SEAT_CAM_UP_M := 0.15               # ... this, looking at his face
var _seat_foe_h := {}                     # round eleven: the framed foes' heights (lock point -> m), for head-to-foot framing
const SEAT_FOE_M := 12.0                  # round eleven: a foe this near a rest is in the rest's picture too
var _tp_pivot_jumped := false
const INTERIOR_OWN_HEAD_BACK := 0.0       # his head is hidden past this much of the blend: from its first frame (round nine) ...
const INTERIOR_OWN_HANDS_AT := 0.0        # ... and his hands are up from the same frame, rising from a little below until
const INTERIOR_OWN_HANDS_UP := 0.4        # this much, so no frame of the blend shows an empty room nor his helmet ...
const INTERIOR_OWN_HANDS_DROP_M := 0.2    # ... by this much, in the lens's own space
const INTERIOR_OWN_VIEW_M := 1.0          # lens behind his head (m, along the level view): nearer than this indoors and the
const INTERIOR_OWN_VIEW_OFF_M := 1.15     # view is his own, until it is further than this. Round nine: the boom shortens first
                                          # (along the shoulder line), first person is the last resort (was 1.25 / 1.4, level);
                                          # round eleven (lead): from 1.0 m, not 0.8, so no frame shows his helmet a metre off
const FP_DOWN_EYE_M := 0.38               # first person, downed: the lens is at least this far over the floor
## A foe within arm's length before him, indoors, and no lock: he hid it (it stood exactly behind his head). The lens
## steps out to the locked view's own shoulder and turns a little across him, so the foe stands clear beside his head.
## Only the view turns, never cam_yaw: his aim and his steps stay the player's (steps_yaw).
const INTERIOR_FIGHT_TURN := 0.30


static var steps_by_lens := false          # (true: a planted fault, test_fight_axis)

## The way the key "forward" takes him, and a blow with it: one axis, cam_yaw. While the view alone is turned (a foe on him) the lens stands
## aside and looks across it: the two lines cross at the foe, near the middle of the picture. By the lens's own line, 17 to 21 degrees aside,
## he walked and struck past him.
func steps_yaw() -> float:
	return cam_yaw + (_int_walk_off + _fight_turn if view == &"tp" and steps_by_lens else 0.0)


const INTERIOR_FIGHT_RATE := 1.2          # rad/s
const OPEN_FIGHT_HOLD_S := 1.2            # a foe who steps out of reach and in again does not swing the view each time
var _open_hold := 0.0
## A foe clearly taller or broader than he is (lead, the Warden's film): the hero stood exactly before him and hid the arm he
## raised and half his head. For such a one the lens goes further back, further out to the shoulder, a little more round him,
## and it stands high enough to see over the hero, locked or not, in a hall or in the open. By his size, for every foe alike
## (InteriorView.bigness: 0 a man, 1 half as tall again or as broad as a bear); a wall behind pulls it in as always.
const BIG_BACK_K := 1.5                   # the boom, this many times as long
static var BIG_SHOULDER_M := 1.7          # (a variable for the plant in test_big_foe_camera only)
const BIG_TURN := 0.66                    # rad (the free view), and the locked view's angle off the line ...
const BIG_LOCK_ANGLE := 0.66              # 38 degrees: his back three quarters to us, not a fight seen from the side (lead)
const BIG_LENS_Y := 3.1                  # m over his feet: at this height nothing above his own chest hides behind him
const BIG_RISE_MAX := 1.5                 # ... but the arm's foot never rises more than this (he looks up: the view is his)
const BIG_UP_K := 0.7                   # ... and only this much of it when he looks up in the free view, or a low broad beast sinks out of it
## In the free view, breast to breast, a blow drawn back on the far side would be behind him at that angle: for as long as such
## a one winds up the lens slides out by so much, softly, and comes back (lead).
const BIG_SLIDE := 0.2                    # rad
const BIG_SLIDE_NEAR_M := 2.0
const BIG_SLIDE_RATE := 0.6               # rad/s
var _big_slide := 0.0
var _big_drawn := false
const WALL_SHOULDER_M := 0.9              # where there is no room for the arm: so far aside only, or he is out of the picture
const WALL_UNDER_M := 0.08                # the arm's foot stays so far off a ceiling and off a side wall: touching it, no sweep from there got anywhere
var _wall_pan := 0.0
const WALL_PAN_AT := 0.7                  # of half the picture's width: no further out than this stand either of them
const WALL_AHEAD_S := 0.4           # so far ahead it looks where its arm is swinging, and comes in for what is there at
const WALL_OVER_MPS := 4.0
const WALL_GRAZE := 0.05            # rad
const WALL_IN_MPS := 9.0            # this pace
const WALL_SWING_MPS := 11.0        # the lens goes round no faster than this (the view turns by _pan_for meanwhile)
const WALL_WAIST_M := 0.72          # ... and so far down he himself has to be in the picture
const WALL_WIDER_DEG := 22.0        # ... which may open by so much for it
const WALL_CLEAR_M := 1.1                 # so far from his head the lens shows him, however short its arm
static var wall_view := true              # (test_wall_camera plants false)
const BIG_RATE := 1.6                     # per second, 0 to 1
## Locked on a big foe the middle of the picture lies between his breast and the hero's head (lead, the Warden's second film: it
## lay on the wall over his crest, the fight stood in the lower corner and the hero was cut at the knee). The view tilts, not
## the arm, or the lens would leave its height: his crest BIG_CREST_AT up from the middle, and lower if the hero's soles want
## it; but what he raises over his crest stays in, and before a giant (taller than GIANT_M, for whom the lens goes further back
## still) his head comes before the hero's legs, as far as the hero's breast stays at the lower edge. In the free view where he
## looks is the player's.
const BIG_CREST_AT := 0.5                 # of half the picture's height: a quarter of the picture below its upper edge
const BIG_SOLES_AT := -0.92
const BIG_RAISED_AT := 0.94
const BIG_RAISED_K := 1.5                 # what he lifts over his head stands so high (his height 1): the Warden's halberd 1.45
static var big_frame := true              # (a variable for the plant in test_big_foe_camera only)
const BIG_CREST_LOW := 0.4                # ... for one no taller than LOW_M (a broad low one's crest so high pushed the hero up over his belt)
const LOW_M := 1.4
const LOW_FULL_M := 1.8
const TALL_M := 2.7                       # from here to GIANT_M the giant's rules come in: a step back ...
const TALL_ARMS_M := 2.95                 # ... and, later, no arms raised half his height over him (the bone lich, 2.89 m, lost his hand)
const TALL_BACK_K := 0.12
const GIANT_M := 3.2
const GIANT_FULL_M := 9.0
const GIANT_BACK_K := 0.7                 # so much further at GIANT_FULL_M
const GIANT_EDGE := 0.05                  # rad kept between head and frame
const GIANT_RATE := 4.0
var _foe_h := 0.0                         # of the one he is locked on (m)
var _foe_at := Vector3.ZERO
var _giant_tilt := 0.0
var _big := 0.0
var _big_want := 0.0
var regard := {}                          # one who is no foe (any more) but is to be seen past the hero: a row like a lock's
var _big_hold := 0.0
var _fight_side := 0.0                    # +1 right, -1 left, 0 nobody on him
var _fight_turn := 0.0
const INTERIOR_SIDE_M := 0.70             # pulled in by a wall, the lens stands this far right of his head and looks past it
const INTERIOR_EYE_M := 1.62
const INTERIOR_SIDE_SHORT_K := 0.55       # ... but never more than this times the boom (+5 cm): his head stays in the frame
const INTERIOR_SIDE_FROM_M := 1.1         # boom (m): shorter than this the side step is full ...
const INTERIOR_SIDE_AT_M := 2.4           # ... and longer than this there is none
const INTERIOR_LOCK_PITCHES: Array[float] = [-0.30]     # locked in a small room: level, never down on his helmet
## Free camera, his back to a wall, a foe on him: the view walks round to where there is room, with the foe still in it,
## unless the player turned it himself within INTERIOR_HAND_S. Only the view turns (`_int_walk_off`): an unlocked hero
## strikes and walks by cam_yaw, and that is the player's alone.
const INTERIOR_HAND_S := 0.8
const INTERIOR_WALK_BOOM_M := 1.2
const INTERIOR_WALK_ENOUGH_M := 2.4
const INTERIOR_WALK_RATE := 2.4           # rad/s, as the locked view in a small room
const INTERIOR_WALK_ANGLES: Array[float] = [0.2, -0.2, 0.4, -0.4, 0.55, -0.55]   # inside the lock's 35 degrees: the foe stays in the frame and can be locked
var _int_hand_t := 0.0
const INTERIOR_WALK_MAX := 1.3            # never further than this from where he looks
var _int_walk_off := 0.0                  # the view stands this far round from cam_yaw; the aim stays cam_yaw
var _int_walk_want := 0.0
var _int_walk_t := 0.0


func _track_interior(feet: Vector3, eff_dt: float, inside: bool) -> void:
	_body_light_t -= eff_dt
	if _body_light_t <= 0.0:                     # new armour and weapons are lit as well
		_body_light_t = 0.5
		InteriorView.light_body(actor, true)
	if not inside:
		return
	_group_t -= eff_dt
	if _group_t <= 0.0 and lock != null and is_inside_tree():
		_group_t = 0.1
		var rows: Array = lock.candidates(get_tree())
		if not regard.is_empty():
			rows.append(regard)
		_group = interior.frame_group(feet, rows, lock.target_id, actor.face_yaw)
		_size_up(feet, rows)


## Outdoors: only the foe before him counts, and only while he is on his guard (a neighbour he talks to moves no lens).
func _track_open(feet: Vector3, eff_dt: float) -> void:
	_open_hold = maxf(0.0, _open_hold - eff_dt)
	_group_t -= eff_dt
	if _group_t > 0.0:
		return
	_group_t = 0.1
	var foe := Vector3.ZERO
	var rows: Array = []
	if lock != null and is_inside_tree() and (is_locked() or actor.anim != null and actor.anim.ready and not actor.is_riding()):
		rows = lock.candidates(get_tree())
		if not regard.is_empty():
			rows.append(regard)
	if not is_locked():
		foe = InteriorView.foe_before(feet, rows, actor.face_yaw)
	_size_up(feet, rows)
	if foe != Vector3.ZERO:
		_open_hold = OPEN_FIGHT_HOLD_S
	_group = {"shift": Vector3.ZERO, "back": 0.0}
	if _open_hold > 0.0 and actor.anim.ready and not actor.is_riding():
		_group["facing"] = foe


## The size of the one he fights: the locked one, or the one before him. Kept a moment after he has stepped away.
func _size_up(feet: Vector3, rows: Array) -> void:
	_big_hold = maxf(0.0, _big_hold - 0.1)
	var row := {}
	if is_locked():
		for r: Dictionary in rows:
			if String(r.get("id", "")) == lock.target_id:
				row = r
	else:
		row = InteriorView.foe_row_before(feet, rows, actor.face_yaw)
	if not row.is_empty():
		_big_want = InteriorView.bigness(row)
		_foe_h = float(row.get("height", 1.7))
		_foe_at = row.get("feet", row.get("point", feet))
		_big_drawn = not is_locked() and String(row.get("state", "")) == "windup" \
			and Vector2(_foe_at.x - feet.x, _foe_at.z - feet.z).length() - float(row.get("radius", 0.4)) < BIG_SLIDE_NEAR_M
		_big_hold = OPEN_FIGHT_HOLD_S
	else:
		_big_drawn = false
	if row.is_empty() and _big_hold <= 0.0:
		_big_want = 0.0


func _giant_back() -> float:
	if not is_locked():
		return 1.0
	var tall := TALL_BACK_K * smoothstep(TALL_M, GIANT_M, _foe_h)
	return 1.0 + maxf(tall, GIANT_BACK_K * clampf((_foe_h - GIANT_M) / (GIANT_FULL_M - GIANT_M), 0.0, 1.0))


## How far the locked view is to tilt (rad, up is more) from `pitch` at a lens at `lens`: 0 before a man.
func _tilt_for(lens: Vector3, pitch: float, feet: Vector3) -> float:
	if not is_locked() or _big <= 0.0 or not big_frame:
		return 0.0
	var ahead := -cam.global_basis.z * Vector3(1.0, 0.0, 1.0)
	ahead = ahead.normalized() if ahead.length_squared() > 0.0001 else Vector3.FORWARD
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var to_foe := maxf((_foe_at - lens).dot(ahead), 0.5)
	var to_him := maxf((feet - lens).dot(ahead), 0.3)
	# (each: the pitch at which that point stands at that height of the picture)
	var crest := atan2(_foe_at.y + _foe_h * 0.97 - lens.y, to_foe) - atan(half * lerpf(BIG_CREST_LOW, BIG_CREST_AT, smoothstep(LOW_M, LOW_FULL_M, _foe_h)))
	var soles := atan2(feet.y - lens.y, to_him) - atan(half * BIG_SOLES_AT)
	var his_soles := atan2(_foe_at.y - lens.y, to_foe) - atan(half * BIG_SOLES_AT)
	var raised := atan2(_foe_at.y + _foe_h * lerpf(BIG_RAISED_K, 1.0, smoothstep(TALL_ARMS_M, GIANT_M, _foe_h)) - lens.y, to_foe) - atan(half * BIG_RAISED_AT)
	var breast := atan2(feet.y + (WALL_WAIST_M if wall_view and lock_tight else 1.1) * body_scale - lens.y, to_him) + atan(half) - GIANT_EDGE
	var want := minf(maxf(minf(crest, minf(soles, his_soles)), raised), maxf(breast, minf(soles, his_soles)))
	want = pitch + (want - pitch) * _big
	_tilt_haste = 0.0
	if both_whole:
		# Both whole before raised arms: from the ground under both to the crest, where the height of the picture holds it (_wall_wider).
		var under := minf(atan2(feet.y - lens.y, to_him), atan2(_foe_at.y - lens.y, to_foe)) + atan(half) - BOTH_EDGE
		var over := atan2(_foe_at.y + _foe_h - lens.y, to_foe) - atan(half) + BOTH_EDGE
		var held := clampf(want, over, under) if over <= under else (under + over) * 0.5
		want = lerpf(want, held, smoothstep(0.0, 0.25, _big))      # (one of 2.1 m is only half a big foe, and has soles and a crest all the same)
		_tilt_haste = smoothstep(0.0, BOTH_EDGE, absf(pitch + _giant_tilt - held) - BOTH_EDGE * 0.5) if over <= under else 1.0
	return want - pitch


## The hero from his soles and the big foe to his crest: neither is cut by the picture's edge (the king's hall: both stood cut off
## at the knee under a picture half full of ceiling, for the sake of arms he might raise). (false: planted, test_tall_foe_in_hall.)
static var both_whole := true
const BOTH_EDGE := 0.06                    # rad kept free at the upper and the lower edge
const BOTH_WIDER_DEG := 10.0
const BOTH_OPENS_DPS := 150.0
var _both_more := 0.0
var _tilt_haste := 0.0                     # 1: the view does not hold both now and follows quicker


## By how much the picture is widened at a wall (degrees) so that he, down to his waist, and the big foe's crest both go into its height.
func _wall_wider(feet: Vector3) -> float:
	if not wall_view or not is_locked() or not (lock_tight or both_whole) or _big <= 0.0 or cam == null:
		return 0.0
	var lens := cam.global_position
	var low := atan2(feet.y + (0.0 if both_whole else WALL_WAIST_M * body_scale) - lens.y, maxf(Vector2(feet.x - lens.x, feet.z - lens.z).length(), 0.3))
	var top := atan2(_foe_at.y + _foe_h - lens.y, maxf(Vector2(_foe_at.x - lens.x, _foe_at.z - lens.z).length(), 0.5))
	return clampf(rad_to_deg(top - low + 2.0 * GIANT_EDGE) - (tp_fov_deg + tp_fov_offset + (LOCK_ROOM_FOV_ADD if lock_tight else 0.0)), 0.0, WALL_WIDER_DEG) * (smoothstep(0.0, 0.25, _big) if both_whole else _big)


## At a wall the arm runs along it, and the view turns back from it so that both he and the big foe stand in the picture (rad; `yaw`: the arm's).
func _pan_for(lens: Vector3, feet: Vector3, yaw: float) -> float:
	if not wall_view or not is_locked() or not lock_tight or _big <= 0.0:
		return 0.0
	var him := feet - lens
	var foe := _foe_at - lens
	if Vector2(him.x, him.z).length() < 0.3 or Vector2(foe.x, foe.z).length() < 0.3:
		return _wall_pan
	var a := wrapf(atan2(-him.x, -him.z) - yaw, -PI, PI)
	var b := wrapf(atan2(-foe.x, -foe.z) - yaw, -PI, PI)
	var lim := _lock_half_h() * WALL_PAN_AT
	# A lens that looks down pushes what stands high further out than its bearing says: the foe's crest from that point of the picture.
	var lean := cam_pitch + _tp_look_above_cur + _giant_tilt + _near_tilt
	var stretch := 1.0 / maxf(cos(lean) + (foe.y + _foe_h) / Vector2(foe.x, foe.z).length() * sin(lean), 0.3)
	var lim_b := atan(tan(lim) / maxf(stretch, 1.0)) if both_whole else lim
	var low := maxf(a - lim, b - lim_b)
	var high := minf(a + lim, b + lim_b)
	# (one of 2.1 m is only half a big foe and got half the turn: in a corner his head stood outside the picture)
	return (clampf(0.0, low, high) if low <= high else ((low + high) if both_whole else (a + b)) * 0.5) * (smoothstep(0.0, 0.25, _big) if both_whole else _big)


## The locked view's shoulder for the foe he is at.
func _lock_shoulder() -> float:
	return lerpf(float(TP_PROFILES[&"locked"]["shoulder"]), WALL_SHOULDER_M if wall_view and lock_tight and is_locked() else BIG_SHOULDER_M, _big)


func _lock_side_angle() -> float:
	return lerpf(LOCK_SIDE_ANGLE, BIG_LOCK_ANGLE, _big)


## The side of him with the more room for the lens (his own shoulder when both have it).
func _roomier_side(feet: Vector3) -> float:
	var own := -1.0 if tp_shoulder < -0.01 else 1.0
	var space := cam.get_world_3d().direct_space_state if cam != null and cam.is_inside_tree() else null
	if space == null or _tp_probe_query == null:
		return own
	var b := Basis.from_euler(Vector3(0.0, cam_yaw, 0.0))
	var from := feet + Vector3(0.0, 1.4, 0.0)
	var free := {}
	for s: float in [own, -own]:
		var q := PhysicsRayQueryParameters3D.create(from, from + b.x * s * 1.0 + b.z * 2.4, 1)
		q.exclude = _tp_probe_query.exclude
		var hit := space.intersect_ray(q)
		free[s] = 9.0 if hit.is_empty() else from.distance_to(hit.position)
	return own if float(free[own]) + 0.3 >= float(free[-own]) else -own


func _walk_to_room(feet: Vector3, eff_dt: float, snap: bool) -> void:
	var by_hand := _int_hand_t > 0.0
	_int_hand_t = maxf(0.0, _int_hand_t - eff_dt)
	if snap or by_hand or _recentre_t > 0.0 or is_locked():
		cam_yaw += _int_walk_off             # his hand, or the lock, takes the view from where it stands
		_int_walk_off = 0.0
		_int_walk_want = 0.0
		return
	var shift: Vector3 = _group.get("shift", Vector3.ZERO)
	if shift.length() < 0.05:                # nobody on him: back to where he looks
		_int_walk_want = 0.0
	elif _tp_smooth_dist < INTERIOR_WALK_BOOM_M * body_scale:
		_int_walk_t -= eff_dt
		if _int_walk_t <= 0.0:
			_int_walk_t = 0.4
			var to_foe := shift.normalized()
			var best := -INF
			for a: float in INTERIOR_WALK_ANGLES:
				var look := to_foe.rotated(Vector3.UP, a)
				var off := angle_difference(cam_yaw, atan2(-look.x, -look.z))
				if absf(off) > INTERIOR_WALK_MAX:
					continue
				var score := minf(_lock_room(feet, to_foe, a, cam_pitch), INTERIOR_WALK_ENOUGH_M) - absf(off - _int_walk_off) * 0.35 - absf(a) * 0.2
				if score > best:
					best = score
					_int_walk_want = off
	_int_walk_off = move_toward(_int_walk_off, _int_walk_want, INTERIOR_WALK_RATE * eff_dt)


## The boom's way back (`want` from `from`, blocked at `frac` of it) is crossed by something thin, and beyond it the lens
## would stand in the open in the room the hero is in: see past it.
func _only_a_post(space: PhysicsDirectSpaceState3D, feet: Vector3, from: Vector3, want: Vector3, frac: float) -> bool:
	var lens := from + want
	if not interior.same_room(feet, lens):
		return false
	_tp_guard_query.exclude = _tp_probe_query.exclude
	_tp_guard_query.transform = Transform3D(Basis.IDENTITY, lens)
	if not space.intersect_shape(_tp_guard_query, 1).is_empty():
		return false
	var keep_at := _tp_probe_query.transform
	var keep_motion := _tp_probe_query.motion
	_tp_probe_query.transform = Transform3D(Basis.IDENTITY, lens)
	_tp_probe_query.motion = -want
	var r := space.cast_motion(_tp_probe_query)
	_tp_probe_query.transform = keep_at
	_tp_probe_query.motion = keep_motion
	return r.size() == 2 and want.length() * (1.0 - frac - float(r[0])) <= INTERIOR_POST_M


## How far along `want` from `from` the lens gets before a big foe, `frac` of it being free to the first thing: past whole things that
## go for the lens (InteriorView.blocks), so long as it does not come to stand in one.
func _past_things(space: PhysicsDirectSpaceState3D, from: Vector3, want: Vector3, frac: float) -> float:
	if not wall_view or _big <= 0.5 or interior == null or interior.blocks.is_empty() or frac >= 1.0:
		return frac
	var keep_at := _tp_probe_query.transform
	var keep_motion := _tp_probe_query.motion
	var far := want.length()
	var dir := want / maxf(far, 0.001)
	var at := frac * far
	var got := at
	for _i in 3:
		var out := -1.0
		for list: Array in interior.blocks.values():
			for b: Dictionary in list:
				var box := (b.box as AABB).grow(TP_PROBE_RADIUS + 0.06)
				if box.has_point(from + dir * (at + 0.02)):
					var back: Variant = box.intersects_segment(from + dir * (far + 20.0), from + dir * at)
					if back != null:
						out = maxf(out, from.distance_to(back as Vector3) + 0.02)
		if out < 0.0 or out >= far:
			break
		_tp_probe_query.transform = Transform3D(Basis.IDENTITY, from + dir * out)
		_tp_probe_query.motion = dir * (far - out)
		var r := space.cast_motion(_tp_probe_query)
		at = out + (far - out) * (float(r[0]) if r.size() == 2 else 1.0)
		if at > out + 0.05:
			got = at
		if at >= far - 0.001:
			break
	_tp_probe_query.transform = keep_at
	_tp_probe_query.motion = keep_motion
	return got / maxf(far, 0.001)


## How long the arm could be from `foot`.
func _room_from(space: PhysicsDirectSpaceState3D, foot: Vector3, want: Vector3) -> float:
	_tp_probe_query.transform = Transform3D(Basis.IDENTITY, foot)
	_tp_probe_query.motion = want
	var r := space.cast_motion(_tp_probe_query)
	return _past_things(space, foot, want, float(r[0]) if r.size() == 2 else 1.0) * want.length()


## Does what the guard's sphere touches belong to whole things that go for the lens, all of it?
func _only_a_thing(space: PhysicsDirectSpaceState3D) -> bool:
	var met := space.collide_shape(_tp_guard_query, 8)      # pairs: on the sphere, on what it touches
	for i in range(1, met.size(), 2):
		if not _in_a_thing(met[i], 0.03):
			return false
	return not met.is_empty()


## Is `at` in, or at, a whole thing that goes for the lens?
func _in_a_thing(at: Vector3, near := TP_PROBE_RADIUS + 0.06) -> bool:
	if interior != null:
		for list: Array in interior.blocks.values():
			for b: Dictionary in list:
				if (b.box as AABB).grow(near).has_point(at):
					return true
	return false


## Before a big foe the lens looks ahead where its arm is swinging: what will be in the way there brings it in evenly, before it gets there
## (it came in by half a metre and more in one tick). `raw`: the room it has now; what it may be this tick.
func _in_time(space: PhysicsDirectSpaceState3D, feet: Vector3, pivot: Vector3, want: Vector3, raw: float, eff_dt: float) -> float:
	if eff_dt > 0.0 and wall_view and whole_or_gone and not (_big > 0.5 and is_locked()) and absf(_yaw_speed) > SWING_FROM and not _tp_pivot_jumped:
		# He looks round in a passage or on a stair: the lens comes in for the wall it swings towards before it is there.
		var near := raw
		for part: float in [0.3, 0.6, 1.0]:
			_tp_probe_query.transform = Transform3D(Basis.IDENTITY, pivot)
			_tp_probe_query.motion = Basis(Vector3.UP, _yaw_speed * WALL_AHEAD_S * part) * want
			var got := space.cast_motion(_tp_probe_query)
			var free := _past_things(space, pivot, _tp_probe_query.motion, float(got[0]) if got.size() == 2 else 1.0) * want.length()
			near = minf(near, maxf(TP_MIN_BOOM, free - TP_PULL_MARGIN))
		_wall_brake = 1.0
		return maxf(near, minf(raw, _tp_smooth_dist - PULL_MPS * eff_dt))
	if not wall_view or _big <= 0.5 or not is_locked() or eff_dt <= 0.0:
		_wall_brake = 1.0
		return raw
	var least := raw
	# (and a little to both sides always: along a wall a hundredth of a turn is half a metre of arm)
	var drift := (pivot - _foot_before) / eff_dt if _foot_before.is_finite() else Vector3.ZERO       # (its foot goes too, most as it changes sides)
	_foot_before = pivot
	drift = drift.limit_length(WALL_SWING_MPS) if drift.length() < 60.0 else Vector3.ZERO
	for ahead: Vector2 in [Vector2(_yaw_speed * WALL_AHEAD_S * 0.5, WALL_AHEAD_S * 0.5), Vector2(_yaw_speed * WALL_AHEAD_S * 0.25, WALL_AHEAD_S * 0.25), Vector2(_yaw_speed * WALL_AHEAD_S * 0.12, WALL_AHEAD_S * 0.12),
			Vector2(_yaw_speed * WALL_AHEAD_S, WALL_AHEAD_S), Vector2(WALL_GRAZE, 0.0), Vector2(-WALL_GRAZE, 0.0)]:
		var turn := Basis(Vector3.UP, ahead.x)
		var from := pivot + drift * ahead.y if ahead.y > 0.0 else feet + turn * (pivot - feet)
		_tp_guard_query.exclude = _tp_probe_query.exclude
		_tp_guard_query.transform = Transform3D(Basis.IDENTITY, from)
		if ahead.y > 0.0 and not space.intersect_shape(_tp_guard_query, 1).is_empty():
			# In stone there: as far on its way as it can go.
			_tp_guard_query.transform = Transform3D(Basis.IDENTITY, pivot)
			_tp_guard_query.motion = from - pivot
			var got := space.cast_motion(_tp_guard_query)
			_tp_guard_query.motion = Vector3.ZERO
			from = pivot + (from - pivot) * (float(got[0]) if got.size() == 2 else 0.0)
		_tp_probe_query.transform = Transform3D(Basis.IDENTITY, from)
		_tp_probe_query.motion = turn * want
		var r := space.cast_motion(_tp_probe_query)
		var free := _past_things(space, from, turn * want, float(r[0]) if r.size() == 2 else 1.0) * want.length()
		least = minf(least, maxf(TP_MIN_BOOM, free - TP_PULL_MARGIN))
	_wall_brake = clampf(1.0 - (_tp_smooth_dist - least) / (WALL_IN_MPS * WALL_AHEAD_S * 0.5), 0.25, 1.0)      # (the more it has to come in, the slower it swings)
	return maxf(least, minf(raw, _tp_smooth_dist - WALL_IN_MPS * eff_dt))


const SWING_FROM := 0.5        # rad/s
var _yaw_speed := 0.0          # rad/s the locked view is turning
var _yaw_before := 0.0
var _wall_brake := 1.0
var _wall_sf := 1.0
var _foot_before := Vector3.INF


## P3: how much room there is behind each angle of the locked camera, and the best of them when the usual one has none.
func _find_lock_room(body_origin: Vector3, to_foe: Vector3, dist: float, eff_dt: float) -> void:
	_lock_room_t -= eff_dt
	if _lock_room_t > 0.0 and eff_dt > 0.0:
		return
	_lock_room_t = LOCK_ROOM_EVERY_S
	_lock_held_s += LOCK_ROOM_EVERY_S
	var now := Vector3(_lock_angle * _lock_side, LOCK_PITCH + _lock_pitch_add, _lock_tight_dist)
	if lock_tight and _lock_held_s < LOCK_ROOM_HOLD_S and minf(_lock_room(body_origin, to_foe, now.x, now.y), now.z) > 1.1:
		return                                  # a view once taken is kept a while: the fight moves, not the camera
	var usual := _lock_room(body_origin, to_foe, _lock_side_angle() * lock.side_sign, LOCK_PITCH)
	if usual >= LOCK_ROOM_M + (0.5 if lock_tight else 0.0):
		lock_tight = false
		_lock_angle = _lock_side_angle()
		_lock_side = lock.side_sign
		_lock_pitch_add = 0.0
		return
	var kept := _lock_angle * _lock_side
	var kept_pitch := LOCK_PITCH + _lock_pitch_add
	var best := Vector3(kept, kept_pitch, _lock_tight_dist)
	var best_score := _lock_view_score(body_origin, to_foe, dist, best) + 1.0 if lock_tight else -INF
	for p: float in (LOCK_ROOM_PITCHES if interior == null else INTERIOR_LOCK_PITCHES):
		for a: float in LOCK_ROOM_ANGLES:
			for side: float in [lock.side_sign, -lock.side_sign]:
				for far: float in LOCK_ROOM_BOOMS:
					var v := Vector3(a * side, p, far)
					var score := _lock_view_score(body_origin, to_foe, dist, v)
					if score > best_score:
						best_score = score
						best = v
	if not lock_tight or not best.is_equal_approx(Vector3(kept, kept_pitch, _lock_tight_dist)):
		_lock_held_s = 0.0
	lock_tight = true
	_lock_side = 1.0 if best.x >= 0.0 else -1.0
	_lock_angle = absf(best.x)
	_lock_pitch_add = best.y - LOCK_PITCH
	_lock_tight_dist = best.z


## How good a view of the fight the lens has from `v` = (angle off the hero-foe line, pitch, boom): room behind the
## hero first, then the foe clear of the hero's own body, a frame that is not half wall (a lens down a passage),
## and last the usual angle, a level look and as little turning of the view as will do.
func _lock_view_score(body_origin: Vector3, to_foe: Vector3, dist: float, v: Vector3) -> float:
	var room := minf(_lock_room(body_origin, to_foe, v.x, v.y), v.z)
	var look := to_foe.rotated(Vector3.UP, v.x)
	var turn := absf(angle_difference(cam_yaw, atan2(-look.x, -look.z)))
	var score := room - maxf(0.0, 1.5 - room) * 3.0 - absf(absf(v.x) - _lock_side_angle()) * 0.3 - absf(v.y - LOCK_PITCH) * 0.8 - turn * 0.5
	var cb := Basis.from_euler(Vector3(v.y, atan2(-look.x, -look.z), 0.0))
	var lens := body_origin + Vector3(0.0, _tp_pivot_h_cur, 0.0) + _lock_room_shift + cb.z * room
	var foe := body_origin + to_foe * dist + Vector3(0.0, 0.7, 0.0)
	var near := Geometry3D.get_closest_points_between_segments(lens, foe, body_origin + Vector3(0.0, 0.3, 0.0), body_origin + Vector3(0.0, 1.5, 0.0))
	score -= clampf(1.0 - near[0].distance_to(near[1]) / 0.6, 0.0, 1.0) * 2.8
	# Round eleven (lead, Dark Souls): the foe is in the frame at every range. Turned far round off the line with a wall
	# behind him (a lens 100 degrees round), the view looked along the wall and the foe was off its edge: a lens that
	# keeps the foe inside the middle of the frame wins, if it has to come in for it.
	var half_h := _lock_half_h()
	var off_axis := (-cb.z).angle_to(foe - lens)
	# (Stage four: 4 was less than a long boom could win. From a corner of the cistern the lens stood 3.4 m off, square to the
	# line, with the locked spider out of the picture: nothing outweighs losing the foe now, his own view included.)
	if not (wall_view and _big > 0.0):             # (before a big foe the view turns from the arm, _pan_for)
		score -= clampf((off_axis - half_h * 0.7) / (half_h * 0.3), 0.0, 1.0) * 10.0
	if wall_view and _big > 0.0:
		# Before a big foe, at a wall: the hero himself has to be in the picture too (the lens came to stand beside him, looking past him),
		# and the lens not in the foe's skin.
		var him := body_origin - lens
		var apart := absf(wrapf(atan2(-him.x, -him.z) - atan2(-(foe - lens).x, -(foe - lens).z), -PI, PI)) * 0.5
		score -= clampf((apart - half_h * 0.55) / (half_h * 0.25), 0.0, 1.0) * 10.0 * _big
		# ... nor under it: from his hips to the foe's crest has to go into the picture's height, wherever the tilt lays it
		var half_v := deg_to_rad(_effective_cam_fov() + LOCK_ROOM_FOV_ADD) * 0.5
		var hips := atan2(him.y + 0.95 * body_scale, maxf(Vector2(him.x, him.z).length(), 0.05))
		var crest := atan2(body_origin.y + _foe_h * 0.95 - lens.y, maxf(Vector2(foe.x - lens.x, foe.z - lens.z).length(), 0.05))
		score -= clampf((absf(crest - hips) * 0.5 - half_v * 0.75) / (half_v * 0.4), 0.0, 1.0) * 10.0 * _big
		var skin := Vector2(foe.x - lens.x, foe.z - lens.z).length() - 0.5
		score -= clampf((1.0 - skin) / 0.5, 0.0, 1.0) * 5.0 * _big
	var space := actor.get_world_3d().direct_space_state
	# How much of the frame is a wall at the lens: the open distance toward the left and right thirds of the view.
	var open := 0.0
	for deg: float in [-42.0, -24.0, 24.0, 42.0]:
		var q := PhysicsRayQueryParameters3D.create(lens, lens + (-cb.z).rotated(cb.y, deg_to_rad(deg)) * 3.0, _tp_probe_query.collision_mask, _tp_probe_query.exclude)
		var hit := space.intersect_ray(q)
		open += 3.0 if hit.is_empty() else lens.distance_to(hit["position"] as Vector3)
	return score + open / 12.0 * 2.0


## Half the width of the locked view (rad).
func _lock_half_h() -> float:
	return atan(tan(deg_to_rad(_effective_cam_fov() + LOCK_ROOM_FOV_ADD) * 0.5) * _lock_aspect())


func _lock_aspect() -> float:
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null and vp.get_visible_rect().size.y > 0.0:
		return vp.get_visible_rect().size.x / vp.get_visible_rect().size.y
	return 16.0 / 9.0


## Metres the lens can stand behind the hero when it looks along the hero-foe line turned by `ang`, at `pitch`.
func _lock_room(body_origin: Vector3, to_foe: Vector3, ang: float, pitch: float) -> float:
	_ensure_probe()
	var look := to_foe.rotated(Vector3.UP, ang)
	var back := Basis.from_euler(Vector3(pitch, atan2(-look.x, -look.z), 0.0)).z
	var excl: Array[RID] = [actor.get_rid()]
	excl.append_array(probe_exclude)
	_tp_probe_query.exclude = excl
	# Up to the arm's foot as the lens goes (update_camera 4): begun under a low ceiling's stone, the sweep found nothing but room.
	var foot := body_origin + Vector3(0.0, _tp_pivot_h_cur, 0.0)
	if wall_view and _tp_pivot_h_cur > 1.0:
		_tp_probe_query.transform = Transform3D(Basis.IDENTITY, body_origin + Vector3(0.0, 1.0, 0.0))
		_tp_probe_query.motion = Vector3(0.0, _tp_pivot_h_cur - 1.0, 0.0)
		var ur := actor.get_world_3d().direct_space_state.cast_motion(_tp_probe_query)
		if ur.size() == 2:
			ur[0] = _past_things(actor.get_world_3d().direct_space_state, body_origin + Vector3(0.0, 1.0, 0.0), Vector3(0.0, _tp_pivot_h_cur - 1.0, 0.0), float(ur[0]))
			foot.y = body_origin.y + 1.0 + (_tp_pivot_h_cur - 1.0) * float(ur[0]) - (WALL_UNDER_M if float(ur[0]) < 1.0 else 0.0)
	_tp_probe_query.transform = Transform3D(Basis.IDENTITY, foot)
	# Out to the shoulder first, as the lens itself goes, then back.
	var shift := Vector3.UP.cross(back).normalized() * _lock_shoulder() * (1.0 if ang >= 0.0 else -1.0)
	_tp_probe_query.motion = shift
	var sr := actor.get_world_3d().direct_space_state.cast_motion(_tp_probe_query)
	var out_to := _past_things(actor.get_world_3d().direct_space_state, foot, shift, float(sr[0])) if sr.size() == 2 else 1.0
	if wall_view and out_to < 1.0:
		out_to = maxf(0.0, out_to - WALL_UNDER_M / shift.length())
	_lock_room_shift = shift * out_to
	_tp_probe_query.transform.origin += _lock_room_shift
	_lock_room_shift.y += foot.y - body_origin.y - _tp_pivot_h_cur
	var far := (TP_DISTANCE if interior == null else interior.boom + 0.2) * lerpf(1.0, BIG_BACK_K * _giant_back(), _big)
	_tp_probe_query.motion = back * far
	var space := actor.get_world_3d().direct_space_state
	var r := space.cast_motion(_tp_probe_query)
	var cap := _room_cap(body_origin, _tp_probe_query.transform.origin, back * far) if interior != null else INF
	if interior != null and r.size() == 2 and float(r[0]) < 1.0 \
			and _only_a_post(space, body_origin, _tp_probe_query.transform.origin, back * far, float(r[0])):
		return minf(far, cap)
	return minf(far * _past_things(space, _tp_probe_query.transform.origin, back * far, float(r[0]) if r.size() == 2 else 1.0), cap)


## Round ten: how far along `want` from `from` the lens may go and still be inside the room the hero at `feet` stands in
## (0.25 m in from its walls, level only). INF when he is in no room (a passage) or the view knows no rooms.
func _room_cap(feet: Vector3, from: Vector3, want: Vector3) -> float:
	if interior == null or interior.rooms.is_empty():
		return INF
	var p := feet + Vector3(0.0, 0.5, 0.0)
	for box: AABB in interior.rooms:
		if not box.grow(0.1).has_point(p):
			continue
		var lo := Vector2(box.position.x + ROOM_INSET_M, box.position.z + ROOM_INSET_M)
		var hi := Vector2(box.end.x - ROOM_INSET_M, box.end.z - ROOM_INSET_M)
		var o := Vector2(from.x, from.z)
		var d := Vector2(want.x, want.z)
		# Round twelve: the arm's foot is the shoulder, 0.7 m to his side; near a wall it pokes past the inset and the old
		# "return 0" pulled the lens into his own view with open floor behind him (33 of the scenes lane's 124 vault spots).
		# Measure from the foot brought back inside instead.
		o = Vector2(clampf(o.x, lo.x, maxf(lo.x, hi.x)), clampf(o.y, lo.y, maxf(lo.y, hi.y)))
		var u := 1.0
		if d.x > 0.0001:
			u = minf(u, (hi.x - o.x) / d.x)
		elif d.x < -0.0001:
			u = minf(u, (lo.x - o.x) / d.x)
		if d.y > 0.0001:
			u = minf(u, (hi.y - o.y) / d.y)
		elif d.y < -0.0001:
			u = minf(u, (lo.y - o.y) / d.y)
		return maxf(0.0, u) * want.length()
	return INF


## In the water the head goes up and down with every stroke, in the saddle with her every step; the eye follows it slowly, so the
## horizon stays calm.
const RIDE_EYE := 0.9
var _wet_eye := INF
var _swim_cam := 0.0
func _calm_eye(h: float, dt: float) -> float:
	var w := maxf(actor.anim.swim_w, actor.anim.ride_w * RIDE_EYE if actor.is_riding() else 0.0)
	if w < 0.01 or _wet_eye == INF:
		_wet_eye = h
		return h
	_wet_eye = lerpf(_wet_eye, h, 1.0 - exp(-(1.5 if motion_reduction else 2.5 if actor.is_riding() else 4.0) * dt))
	return lerpf(h, _wet_eye, w)


## THE RULE, for every place he can be in (houses, halls, delves, the open): he is in the picture whole, or he is not in it.
## (Where the arm had no room his head, trunk and arms were taken away and his hips and legs went on walking before the lens: the
## owner, 30 December, "half of the player's body". Only at his own eye, looking down it, are legs without a trunk right.)
## Nearer than HERO_GO_M to the line of his body all of him goes in a few frames, clothes, weapon and shield alike, and he is back
## past HERO_BACK_M: never half dissolved for as long as the lens stands there. At HERO_GONE_M, a hand before his skin, he is
## gone at once. On the way to his own eye he is gone from its first frames.
const HERO_GO_M := 0.72
const HERO_BACK_M := 0.92
const HERO_GONE_M := 0.52
const HERO_FADE_RATE := 9.0             # a second
var _hero_goes := false
const PULL_MPS := 18.0                   # the lens comes in for a door's post or a stair's side no faster, where it does not stand in stone
const HERO_ASKS := 1000                  # (VoxelRig.set_fade's asker: beside the faders of the other lenses, by slot)
static var whole_or_gone := true         # (test_whole_or_gone plants false)
var _squeezed_t := 0.0
var _hero_fade := 0.0


## How near `lens` is to the line of his body: from his feet by his hips to his head, as he stands, sits or stoops (his size 1).
func _hero_near(lens: Vector3, feet: Vector3) -> float:
	var hips := (actor.rig.bones[&"hips"] as Node3D).global_position
	var head := (actor.rig.bones[&"head"] as Node3D).global_transform * Vector3(0.0, 0.15, 0.0)
	return minf(Geometry3D.get_closest_point_to_segment(lens, feet, hips).distance_to(lens), Geometry3D.get_closest_point_to_segment(lens, hips, head).distance_to(lens)) / body_scale


const CUT_NEAR_M := 2.4
const KNEE_LOW := -0.94                # of half the picture's height: so low his knees stand in it with a short arm
const CROWN_HIGH := 0.92               # ... and so high his crown, which comes first
const NEAR_TILT_MOST := 0.6            # rad the view may tip down for it
const SIDE_CLEAR_M := 0.62             # m the lens keeps from a wall beside it, where there is more room on its other side
var _near_tilt := 0.0
var _side_push := 0.0


func _hip_y(feet: Vector3) -> float:
	return clampf((actor.rig.bones[&"torso"] as Node3D).global_position.y - feet.y, 0.2, 1.1 * body_scale)


## With a short arm in a small room the lens stands high over him: the view tips down until he is in it to the knees (rad, 0 or less).
func _tip_down(lens: Vector3, pitch: float, feet: Vector3) -> float:
	if not whole_or_gone or is_locked() or _seated_cam or tp_profile == &"aim" or not _tp_blocked or actor.rig == null:
		return 0.0
	var flat := maxf(Vector2(lens.x - feet.x, lens.z - feet.z).length(), 0.3)
	var k := tan(deg_to_rad(cam.fov) * 0.5)
	var hip := _hip_y(feet)
	var knees := atan2(feet.y + hip * 0.55 - lens.y, flat) + atan(k * -KNEE_LOW)
	var crown := atan2(feet.y + hip + 0.95 * body_scale - lens.y, flat) - atan(k * CROWN_HIGH)
	return clampf(maxf(minf(knees, pitch), crown) - pitch, -NEAR_TILT_MOST, 0.0)


## A wall close beside the lens fills a third of the picture: the arm's foot steps away from it, as far as the other side has room.
func _off_the_wall(space: PhysicsDirectSpaceState3D, lens: Vector3, side: Vector3, excl: Array[RID], dt: float, snap: bool) -> void:
	var want := 0.0
	if whole_or_gone and _tp_blocked and own_view_t <= 0.0 and not is_locked() and tp_profile != &"aim":
		var free: Array[float] = []
		for s: float in [1.0, -1.0]:
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(lens, lens + side * s * SIDE_CLEAR_M * 2.0, 1, excl))
			free.append(SIDE_CLEAR_M * 2.0 if h.is_empty() else lens.distance_to(h["position"]))
		if free[0] < SIDE_CLEAR_M or free[1] < SIDE_CLEAR_M:
			want = clampf((free[0] - free[1]) * 0.5, -(SIDE_CLEAR_M - minf(free[0], free[1])), SIDE_CLEAR_M - minf(free[0], free[1]))
		want = clampf(_side_push + want, -0.6, 0.6)
	_side_push = want if snap else move_toward(_side_push, want, 1.2 * dt)


func _show_whole(feet: Vector3, dt: float, snap: bool) -> void:
	if not whole_or_gone or actor.rig == null:
		return
	var near := _hero_near(cam.global_position, feet)
	# Nor is he in it as a head and shoulders at the lower edge (a small room, the head of a stair): from the crown to the hips, or he goes.
	var cut := false
	if near < CUT_NEAR_M and not is_locked() and not _seated_cam:
		var hips := cam.global_transform.affine_inverse() * (feet + Vector3(0.0, _hip_y(feet), 0.0))
		var half := tan(deg_to_rad(cam.fov) * 0.5) * maxf(-hips.z, 0.01)
		var room := 1.0 if not _hero_goes else 0.94
		cut = hips.z > -0.1 or absf(hips.y) > half * room or absf(hips.x) > half * _lock_aspect() * room
	_hero_goes = cut or near < (HERO_BACK_M if _hero_goes else HERO_GO_M)
	if own_view_t >= 1.0:
		_set_hero_fade(0.0)
		return
	var want := 1.0 if _hero_goes or own_view_t > 0.0 else 0.0
	_set_hero_fade(want if snap or near < HERO_GONE_M else move_toward(_hero_fade, want, HERO_FADE_RATE * dt))


func _set_hero_fade(to: float) -> void:
	if to == _hero_fade and to == 0.0:
		return
	_hero_fade = to
	actor.rig.set_fade(to, HERO_ASKS + actor.slot)


## The hand-over to his own eye, as far as own_view_t says.
func _to_his_eye(drawn: Transform3D, shake_off: Vector3, kick_rot: Vector3) -> void:
	if own_view_t > 0.0:
		var k := smoothstep(0.0, 1.0, own_view_t)
		var head_b: Node3D = actor.rig.bones[&"head"]
		var eye_b := drawn * head_b.global_transform * FP_EYE
		var up := cam_pitch
		if both_whole and is_locked() and _big > 0.0:      # from his own eyes too the tall one has a head
			var eye := (drawn * head_b.global_transform * FP_EYE)
			var crest := atan2(_foe_at.y + _foe_h - eye.y, maxf(Vector2(_foe_at.x - eye.x, _foe_at.z - eye.z).length(), 0.5))
			up = maxf(up, crest - deg_to_rad(fov_deg + current_fov_offset) * 0.5 + BOTH_EDGE)
		var cb_own := Basis.from_euler(Vector3(up, cam_yaw, 0.0))       # the aim itself, without the view's walk
		if vm != null and vm.visible and not motion_reduction:
			cb_own = cb_own * Basis.from_euler(vm.view_sway())
		var from := cam.global_transform
		cam.global_transform = Transform3D(from.basis.orthonormalized().slerp(cb_own * Basis.from_euler(kick_rot), k), from.origin.lerp(eye_b + cb_own * shake_off, k))
		cam.fov = lerpf(cam.fov, maxf(30.0, clampf(fov_deg + current_fov_offset, 30.0, 120.0) - _fov_punch), k)


const RoomLens := preload("res://actors/player/room_lens.gd")
var room_lens := RoomLens.new()           # the lens under a roof (RoomLens)
var _in_room := false                # it is that one's picture now
var _mix := 0.0                      # 1 -> 0: from the picture of the other lens to this one's
var _mix_from := Transform3D.IDENTITY
var _mix_last := Transform3D.IDENTITY
const MIX_S := 0.35


## Whether what stands between `from` and `to` is a wall (thicker than a post): behind that the lens would show its far face.
func _wall_between(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, excl: Array[RID]) -> bool:
	var a := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, excl))
	if a.is_empty():
		return false
	var b := space.intersect_ray(PhysicsRayQueryParameters3D.create(to, from, 1, excl))
	return b.is_empty() or (a["position"] as Vector3).distance_to(b["position"]) > RoomLens.THIN_M


## From one lens to the other in MIX_S: from where the picture was taken, seen from him, to where it is taken now.
func _mix_lens(in_room: bool, feet: Vector3, dt: float, snap: bool) -> void:
	if in_room != _in_room:
		_in_room = in_room
		_mix = 1.0 if not snap and own_view_t <= 0.0 else 0.0
		_mix_from = _mix_last
	_mix = maxf(0.0, _mix - dt / MIX_S)
	if _mix > 0.0:
		var k := smoothstep(0.0, 1.0, _mix)
		var now := cam.global_transform
		var at := now.origin.lerp(feet + _mix_from.origin, k)
		if in_room:
			# on the way too it is on his side of the wall, and shows him down to the belt
			var from := feet + Vector3(0.0, 1.55 * body_scale, 0.0)
			var h := actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, at, 1, _sight_exclude()))
			if not h.is_empty() and _wall_between(actor.get_world_3d().direct_space_state, from, at, _sight_exclude()):
				at = from + (at - from).normalized() * minf(from.distance_to(h["position"]) - RoomLens.WALL_CLEAR_M, from.distance_to(at))
		var to := now.basis.orthonormalized().slerp(_mix_from.basis, k)
		if in_room and not room_lens.out:
			var e := to.get_euler()
			e.x = minf(e.x, room_lens.belt_pitch(at, feet, e.y, deg_to_rad(cam.fov) * 0.5))
			to = Basis.from_euler(e)
		cam.global_transform = Transform3D(to, at)
	_mix_last = Transform3D(cam.global_basis.orthonormalized(), cam.global_position - feet)


## Whether the picture is RoomLens's: third person under a roof, nobody locked, nothing aimed, no foe before him.
func _room_takes_it(feet: Vector3) -> bool:
	if not RoomLens.on or not whole_or_gone or is_locked() or ranged_aiming or not (tp_profile == &"explore" or tp_profile == &"tight") \
			or _big > 0.0 or _group.has("facing") or _own_view_barred() or actor.is_swimming or actor.rig == null:
		return false
	return room_lens.under_roof(actor.get_world_3d().direct_space_state, feet, _sight_exclude())


func _room_view(body: Transform3D, drawn: Transform3D, shake_off: Vector3, kick_rot: Vector3, dt: float, snap: bool) -> void:
	if _recentre_t > 0.0 and dt > 0.0:
		var k_re := clampf(dt / _recentre_t, 0.0, 1.0)
		cam_yaw = lerp_angle(cam_yaw, _recentre_yaw, k_re)
		_recentre_t = maxf(0.0, _recentre_t - dt)
	_int_walk_off = 0.0
	_fight_turn = 0.0
	cam_pitch = clampf(cam_pitch, TP_PITCH_MIN, TP_PITCH_MAX)
	body_scale = clampf(absf(actor.rig.scale.y), 0.5, 2.5)
	var angle := _effective_cam_fov()
	if not _in_room:
		room_lens.reset()
	room_lens.reach = tp_distance * (interior.boom / TP_DISTANCE if interior != null else 1.0)
	var head := drawn * (actor.rig.bones[&"head"] as Node3D).global_position
	var hips := drawn * (actor.rig.bones[&"torso"] as Node3D).global_position
	room_lens.step(actor.get_world_3d().direct_space_state, body.origin, head, hips, cam_yaw, cam_pitch, angle, _lock_aspect(), body_scale, _sight_exclude(),
		0.0 if snap else dt)
	own_view_t = float(room_lens.out) if snap else move_toward(own_view_t, float(room_lens.out), dt / INTERIOR_OWN_BLEND_S)
	_tp_head_hidden = room_lens.out
	cam_hit_distance = room_lens.arm
	tp_target_distance = room_lens.arm
	# the other lens goes on from here
	_tp_smooth_dist = room_lens.arm
	_tp_dist_goal_cur = room_lens.arm
	_tp_pivot_pos = body.origin + Vector3(0.0, _tp_pivot_h_cur, 0.0)
	_tp_pivot_init = true
	_yaw_before = cam_yaw
	_cam_root.global_transform = Transform3D(room_lens.basis, room_lens.lens)
	cam.transform = Transform3D(Basis.from_euler(kick_rot), shake_off)
	cam.fov = maxf(30.0, angle + room_lens.fov_add - _fov_punch)
	_mix_lens(true, body.origin, dt, snap)
	_to_his_eye(drawn, shake_off, kick_rot)
	if interior != null:
		interior.own_view(cam.global_position + cam.global_transform.basis.z.normalized() * 0.9 + Vector3(0.0, 0.25, 0.0), own_view_t)
	var mask := (0xFFFFF & ~OWN_VIEW_HIDE if own_view_t > 0.5 else 0xFFFFF) & ~ViewModel.VM_LAYER
	if cam.cull_mask != mask:
		cam.cull_mask = mask
	_hero_goes = own_view_t > 0.0
	_set_hero_fade(0.0 if own_view_t >= 1.0 else maxf(smoothstep(0.0, 0.25, own_view_t), float(room_lens.at_his_head)))      # (gone before the lens sets out for his eye)
	_set_near()


func _set_near() -> void:
	var near_now := FP_NEAR if own_view_t > 0.5 else TP_NEAR
	if not is_equal_approx(cam.near, near_now):
		cam.near = near_now


## Places the camera: the eye inside the hidden head (1st person), or the spring arm (3rd person): smoothed
## pivot, sub-profile blend, probe pull-in on world collision, delayed recovery, and a last check that the
## lens itself is clear.
func update_camera(dt: float = -1.0) -> void:
	if cam == null or not actor.is_inside_tree() or camera_override:
		if camera_override and actor.rig != null:      # (another lens has him: a talk, a scene)
			_set_hero_fade(0.0)
		return
	var eff_dt := dt if dt >= 0.0 else (get_process_delta_time() if is_inside_tree() else (1.0 / 60.0))
	eff_dt = clampf(eff_dt, 0.0, 0.05)
	_look_closer(eff_dt)
	var body := TickSmooth.at(actor)                          # where he is drawn, between two ticks
	var drawn := body * actor.global_transform.affine_inverse()
	var trauma := _shake
	var shake_off := _shake_offset(eff_dt)
	var kick_rot := _kick_rot(eff_dt, trauma)
	if interior != null and (view == &"fp" or camera_override):
		interior.follow(body.origin, false, -1.0)
	if view == &"fp":
		_set_hero_fade(0.0)
		# The 1st-person eye sits inside the (hidden) head, 2.5 voxels behind the neck rather than at the
		# face: Barony-proportioned arms are short (shoulder to fist 6 voxels), so from the face the guard
		# and every swing would pass a hand's width from the lens and fill the screen.
		var cb_fp := Basis.from_euler(Vector3(cam_pitch, cam_yaw, cam_roll_rad))
		var head: Node3D = actor.rig.bones[&"head"]
		var eye := drawn * head.global_transform * FP_EYE
		var calm := body.origin.y - actor.borne_bob
		eye.y = _calm_eye(eye.y - calm, eff_dt) + calm
		if eye_over_belt and not actor.is_down() and not actor.is_swimming:
			# Thrown back by a blow, his head was so far behind his hips that he saw his own belt cut off at the waist.
			var ahead := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
			var hips := drawn * (actor.rig.bones[&"hips"] as Node3D).global_transform.origin
			var behind := (hips - eye).dot(ahead)
			eye += ahead * maxf(0.0, behind - FP_BEHIND_M)
			eye.y = lerpf(eye.y, maxf(eye.y, hips.y + FP_OVER_M * body_scale), smoothstep(FP_BEHIND_M, FP_BEHIND_M + 0.12, behind))
		if head_bob_offset != Vector3.ZERO or absf(landing_dip_offset) > 0.00001:
			eye += cb_fp.x * head_bob_offset.x + cb_fp.y * (head_bob_offset.y + landing_dip_offset)
		# Bow drawn past 60%: a short zoom (spec 2.6).
		var want_zoom := FP_AIM_ZOOM_DEG if (ranged_aiming and ranged_draw > 0.6) else 0.0
		_fp_aim_zoom_cur = lerpf(_fp_aim_zoom_cur, want_zoom, 1.0 - exp(-eff_dt / 0.05)) if eff_dt > 0.0 else want_zoom
		if actor.is_down():                      # lying, his eye was in the floor and the lens looked under it
			eye.y = maxf(eye.y, body.origin.y + FP_DOWN_EYE_M)
		_cam_root.global_transform = Transform3D(cb_fp, eye)
		cam.position = shake_off
		# combat-anim: the view takes part in the blow (ViewModel.view_sway: into the cut, the overhead's dip, kicks).
		cam.rotation = kick_rot + (vm.view_sway() if vm != null and vm.visible and not motion_reduction else Vector3.ZERO)
		if not actor.climb.is_empty() and not motion_reduction:      # over the edge he looks at his hands; the pull rocks him
			var u := float(actor.climb.t) / float(actor.climb.dur)
			var big := smoothstep(0.35, 0.9, float(actor.climb.rise))
			cam.rotation += Vector3(-0.30 * smoothstep(0.2, 0.5, u) * (1.0 - smoothstep(0.62, 0.95, u)), 0.0, 0.035 * sin(u * TAU) * (1.0 - u)) * big
		cam.fov = maxf(30.0, _effective_cam_fov() - _fov_punch)
		cam_hit_distance = 0.0
		return

	_ensure_probe()
	var snap := not _tp_pivot_init or eff_dt <= 0.0

	# 1. Sub-profile targets, blended.
	tp_profile = _pick_tp_profile(eff_dt)
	var inside := interior != null and tp_profile != &"aim"
	if interior != null:
		_track_interior(body.origin, eff_dt, inside)
		var at_big := wall_view and _big > 0.5 and is_locked()
		interior.big_foe = _foe_at if at_big else Vector3.INF
		interior.big_foe_tall = _foe_h
		interior.follow(body.origin, inside, -1.0 if snap else eff_dt, cam_yaw,
			lock.target_point() if is_locked() else Vector3.INF)
	else:
		_track_open(body.origin, maxf(eff_dt, 0.0))
	_big = _big_want if snap else move_toward(_big, _big_want, BIG_RATE * eff_dt)
	if _room_takes_it(body.origin):
		_room_view(body, drawn, shake_off, kick_rot, eff_dt, snap)
		return
	if _in_room:
		RoomLens.give_way(Vector3.ZERO, 0.0)
	var prof: Dictionary = TP_PROFILES[tp_profile]
	var want_pivot_h := float(prof["pivot"]) + (tp_height - TP_PIVOT_HEIGHT)
	var want_dist := tp_distance if (tp_profile == &"explore" or tp_profile == &"tight") else float(prof["distance"])
	var want_shoulder := tp_shoulder
	if tp_profile == &"aim":
		want_shoulder = float(prof["shoulder"]) * (signf(tp_shoulder) if absf(tp_shoulder) > 0.01 else 1.0)
		if actor.anim != null:
			want_pivot_h -= AIM_CROUCH_M * actor.anim.crouch_w      # crouched he is as far down the picture as he stands in it
	elif tp_profile == &"locked":
		want_shoulder = _lock_shoulder() * (_lock_side if lock_tight else lock.side_sign)
	elif tp_profile == &"tight" and not whole_or_gone:
		want_shoulder = 0.0
	var on_him := tp_profile == &"explore" and not ranged_aiming and _group.has("facing")
	if not on_him:
		_fight_side = 0.0
	elif _fight_side == 0.0:
		_fight_side = _roomier_side(body.origin)
	if on_him:
		want_shoulder = _lock_shoulder() * _fight_side
	var slide := BIG_SLIDE * _big if on_him and _big_drawn else 0.0
	_big_slide = slide if snap else move_toward(_big_slide, slide, BIG_SLIDE_RATE * eff_dt)
	var turn := (lerpf(INTERIOR_FIGHT_TURN, BIG_TURN, _big) + _big_slide) * _fight_side
	_fight_turn = turn if snap else move_toward(_fight_turn, turn, INTERIOR_FIGHT_RATE * (5.0 if ranged_aiming else 1.0) * eff_dt)
	if (inside or _tp_blocked and whole_or_gone) and tp_profile != &"locked" and tp_profile != &"aim":
		var near := 1.0 - smoothstep(INTERIOR_SIDE_FROM_M, INTERIOR_SIDE_AT_M, _tp_smooth_dist / body_scale)
		want_shoulder = lerpf(want_shoulder, maxf(want_shoulder, INTERIOR_SIDE_M), near)
		want_pivot_h = lerpf(want_pivot_h, maxf(want_pivot_h, INTERIOR_EYE_M), near)     # eye level, where the foe is
		# Round nine: with the boom short (the hand-over now waits until 0.8 m) the full side step put his head at the
		# frame's left edge, and seated out of it: the step shrinks with the boom, so he stays some 30 degrees off centre.
		var side_cap := INTERIOR_SIDE_SHORT_K * _tp_smooth_dist / body_scale + 0.05
		if _own_view_barred():
			side_cap = minf(side_cap, 0.35)
		want_shoulder = minf(want_shoulder, maxf(0.0, side_cap)) if want_shoulder > 0.0 else maxf(want_shoulder, -side_cap)
	if tp_profile != &"locked" and tp_profile != &"aim":
		want_shoulder += _side_push
	if inside:
		want_dist = interior.boom * (want_dist / TP_DISTANCE)
	if _big > 0.0 and (on_him or tp_profile == &"locked"):
		want_dist *= lerpf(1.0, BIG_BACK_K * _giant_back(), _big)
	if tp_profile == &"locked" and lock_tight:
		want_dist = minf(want_dist, _lock_tight_dist)
		want_pivot_h += LOCK_ROOM_PIVOT_ADD if interior == null else 0.0
	if _big > 0.0 and (on_him or tp_profile == &"locked"):
		var lens_y := want_pivot_h + minf(want_dist, _tp_smooth_dist / body_scale) * sin(-cam_pitch)
		var up := clampf((cam_pitch - TP_INITIAL_PITCH) / 0.3, 0.0, 1.0) if tp_profile != &"locked" else 0.0
		want_pivot_h += clampf(BIG_LENS_Y - lens_y, 0.0, BIG_RISE_MAX * lerpf(1.0, BIG_UP_K, up)) * _big
	# The numbers are for a scale-1.0 hero (head top 1.625 m). A host that stretches the rig gets the same
	# framing: pivot, boom and shoulder grow with the body, so the hero fills the same share of the frame.
	body_scale = clampf(absf(actor.rig.scale.y), 0.5, 2.5) if actor.rig != null else 1.0
	# In the water only his head and back are seen: the lens comes nearer and looks down on him, and gives both back on land.
	var afloat := actor.is_swimming and actor.anim.swim_top < SWIM_CAM_DEEP and not is_locked() and tp_profile != &"aim"
	_swim_cam = float(afloat) if snap else move_toward(_swim_cam, float(afloat), eff_dt / SWIM_CAM_S)
	var wet := smoothstep(0.0, 1.0, _swim_cam)
	want_dist = maxf(want_dist - SWIM_CAM_NEARER * wet, minf(want_dist, 2.0))
	want_pivot_h *= body_scale
	want_dist *= body_scale
	want_shoulder *= body_scale
	var kb := 1.0 if snap else 1.0 - exp(-TP_PROFILE_RATE * eff_dt)
	_tp_pivot_h_cur = lerpf(_tp_pivot_h_cur, want_pivot_h, kb)
	var goal := lerpf(_tp_dist_goal_cur, want_dist, kb)
	if wall_view and _big > 0.5 and not snap:
		goal = maxf(goal, _tp_dist_goal_cur - WALL_IN_MPS * eff_dt)
	_tp_dist_goal_cur = goal
	var over := lerpf(_tp_shoulder_cur, want_shoulder, kb)
	if wall_view and _big > 0.5 and not snap:         # (from one shoulder to the other is 1.8 m: at a walk, not a leap)
		over = move_toward(_tp_shoulder_cur, over, WALL_OVER_MPS * eff_dt)
	_tp_shoulder_cur = over
	var locked_tight := tp_profile == &"locked" and lock_tight
	_tp_fov_add_cur = lerpf(_tp_fov_add_cur, (LOCK_ROOM_FOV_ADD if locked_tight else float(prof["fov_add"])) + (_wall_wider(body.origin) if tp_profile == &"locked" else 0.0), kb)
	# The whole man stands in the picture, ground under his soles (HeroFraming); before a big foe his head goes first.
	var above := float(prof["look_above"])
	if tp_profile != &"aim":
		above = lerpf(HeroFraming.look_above(above, cam_pitch, _tp_pivot_h_cur, _tp_smooth_dist, _tp_lift_cur, _effective_cam_fov(), body_scale), above, _big)
	_tp_look_above_cur = lerpf(_tp_look_above_cur, above, kb)

	# 2. Who turns the camera: the locked target, a recentre, or the player (already applied to cam_yaw).
	if is_locked():
		_drive_locked_camera(body.origin, eff_dt)
		_recentre_t = 0.0
	elif _recentre_t > 0.0 and eff_dt > 0.0:
		var k_re := clampf(eff_dt / _recentre_t, 0.0, 1.0)
		cam_yaw = lerp_angle(cam_yaw, _recentre_yaw, k_re)
		cam_pitch = lerpf(cam_pitch, TP_INITIAL_PITCH, k_re)
		_recentre_t = maxf(0.0, _recentre_t - eff_dt)
	if inside:
		_walk_to_room(body.origin, eff_dt, snap)
	else:
		_int_walk_off = 0.0
	cam_pitch = clampf(cam_pitch, TP_PITCH_MIN, TP_PITCH_MAX)
	var cb := Basis.from_euler(Vector3(maxf(cam_pitch - SWIM_CAM_DOWN * wet, minf(cam_pitch, TP_PITCH_MIN)), cam_yaw + _int_walk_off + _fight_turn, 0.0))

	# 3. Pivot: follows the head, tighter side to side than up and down (steps and landings do not bob).
	var target_base := body.origin + Vector3(0.0, _tp_pivot_h_cur - actor.borne_bob + actor.step_smooth + landing_dip_offset * 0.65, 0.0)
	if snap or target_base.distance_to(_tp_pivot_pos) > 2.5:
		_tp_pivot_jumped = _tp_pivot_init and not snap      # (a teleport: what held the last place's view lets go)
		_tp_pivot_pos = target_base
		_tp_pivot_init = true
	else:
		_tp_pivot_jumped = false
		var kh := 1.0 - exp(-TP_FOLLOW_HORIZ_RATE * eff_dt)
		var kv := 1.0 - exp(-TP_FOLLOW_VERT_RATE * eff_dt)
		_tp_pivot_pos.x = lerpf(_tp_pivot_pos.x, target_base.x, kh)
		_tp_pivot_pos.z = lerpf(_tp_pivot_pos.z, target_base.z, kh)
		if actor.is_riding() and eff_dt > 0.0:
			var climbs := (target_base.y - _ride_was_y) / eff_dt if _ride_was_y != INF else 0.0
			_ride_climb = lerpf(_ride_climb, clampf(climbs, -6.0, 6.0), 1.0 - exp(-RIDE_CLIMB_RATE * eff_dt))
			_tp_pivot_pos.y += _ride_climb * eff_dt
			kv = 1.0 - exp(-RIDE_FOLLOW_VERT_RATE * eff_dt)
		_tp_pivot_pos.y = lerpf(_tp_pivot_pos.y, target_base.y, kv)
	if not actor.is_riding() or snap:
		_ride_climb = 0.0
	_ride_was_y = target_base.y if actor.is_riding() else INF

	var space := actor.get_world_3d().direct_space_state
	var excl: Array[RID] = [actor.get_rid()]
	excl.append_array(probe_exclude)
	_tp_probe_query.exclude = excl
	_tp_guard_query.exclude = excl

	# 4. Leash: the smoothed pivot lags the hero and can cut a corner. Sweep to it from a point that is
	#    always inside the hero's own capsule, and stop short of anything in between.
	var anchor := body.origin + Vector3(0.0, minf(_tp_pivot_h_cur, 1.0), 0.0)
	var pivot := _tp_pivot_pos
	var to_pivot := _tp_pivot_pos - anchor
	if to_pivot.length_squared() > 0.0001:
		_tp_probe_query.transform = Transform3D(Basis.IDENTITY, anchor)
		_tp_probe_query.motion = to_pivot
		var lr := space.cast_motion(_tp_probe_query)
		if lr.size() == 2:
			lr[0] = _past_things(space, anchor, to_pivot, float(lr[0]))
		if lr.size() == 2 and float(lr[0]) < 1.0:
			pivot = anchor + to_pivot * (maxf(0.0, float(lr[0]) - WALL_UNDER_M / to_pivot.length()) if wall_view else float(lr[0]))
			_tp_pivot_pos = pivot

	# 5. Shoulder offset, kept clear of side walls.
	var shoulder_vec := cb.x * _tp_shoulder_cur
	if shoulder_vec.length_squared() > 0.0001:
		_tp_probe_query.transform = Transform3D(Basis.IDENTITY, pivot)
		_tp_probe_query.motion = shoulder_vec
		var sr := space.cast_motion(_tp_probe_query)
		if sr.size() == 2:
			sr[0] = _past_things(space, pivot, shoulder_vec, float(sr[0]))
		var sf := 1.0
		if sr.size() == 2 and float(sr[0]) < 1.0:
			sf = maxf(0.0, float(sr[0]) - (WALL_UNDER_M / shoulder_vec.length() if wall_view else 0.0))
		if wall_view and _big > 0.5 and not snap:
			# Out to the side evenly; in as evenly, unless that would leave the arm's foot in the stone.
			var step := WALL_IN_MPS * eff_dt / shoulder_vec.length()
			var eased := move_toward(_wall_sf, sf, step)
			if eased > sf:
				_tp_probe_query.transform = Transform3D(Basis.IDENTITY, pivot + shoulder_vec * eased)
				_tp_probe_query.motion = Vector3.ZERO
				if not space.intersect_shape(_tp_probe_query, 1).is_empty()\
						and not (_in_a_thing(pivot + shoulder_vec * eased) and _room_from(space, pivot + shoulder_vec * eased, cb.z * _tp_dist_goal_cur) > _tp_smooth_dist * 0.7):
					eased = sf
			sf = eased
		_wall_sf = sf
		pivot += shoulder_vec * sf

	# 6. Boom: sphere-cast back from the pivot on world collision only.
	var want := cb.z * _tp_dist_goal_cur
	var raw_dist := _tp_dist_goal_cur
	var hit := false
	_tp_probe_query.transform = Transform3D(Basis.IDENTITY, pivot)
	_tp_probe_query.motion = want
	var r := space.cast_motion(_tp_probe_query)
	if r.size() == 2 and float(r[0]) < 1.0 and not (inside and _only_a_post(space, body.origin, pivot, want, float(r[0]))):
		var free := _past_things(space, pivot, want, float(r[0]))
		if free < 1.0:
			hit = true
			raw_dist = maxf(TP_MIN_BOOM, _tp_dist_goal_cur * free - TP_PULL_MARGIN)
	_yaw_speed = lerpf(_yaw_speed, wrapf(cam_yaw - _yaw_before, -PI, PI) / eff_dt, 0.3) if eff_dt > 0.0 and not snap else 0.0
	_yaw_before = cam_yaw
	var soon := _in_time(space, body.origin, pivot, want, raw_dist, eff_dt)
	if soon < raw_dist:
		hit = true
		raw_dist = soon
	# Round ten: in a room, the lens stays in that room (it stood 3 m back in the passage, looking in through the door).
	var room_cap := _room_cap(body.origin, pivot, want) if inside else INF
	if room_cap < raw_dist:
		hit = true
		raw_dist = maxf(TP_MIN_BOOM, room_cap)
	tp_target_distance = raw_dist
	_tp_tight_t = _tp_tight_t + eff_dt if (hit and raw_dist < TP_TIGHT_DISTANCE) else 0.0

	# Pull-in is immediate. Letting out waits until the path has been clear for a moment, then eases, so the
	# camera does not pump in and out while the hero walks past posts and trunks.
	var pull := _tp_smooth_dist - PULL_MPS * eff_dt
	if whole_or_gone and not snap and not _tp_pivot_jumped and raw_dist < pull:
		# A post slid between them: the lens stood free a tick ago. It comes in over some frames, not in one, unless it would
		# stand in stone meanwhile.
		_tp_guard_query.transform = Transform3D(Basis.IDENTITY, pivot + cb.z * pull)
		if space.intersect_shape(_tp_guard_query, 1).is_empty() and not _wall_between(space, pivot, pivot + cb.z * pull, excl):
			raw_dist = pull
	if snap or raw_dist <= _tp_smooth_dist:
		_tp_smooth_dist = raw_dist
		if hit:
			_tp_blocked = true
			_tp_clear_t = 0.0
	elif _tp_blocked:
		if hit:
			_tp_clear_t = 0.0
		else:
			_tp_clear_t += eff_dt
		if _tp_clear_t >= TP_RECOVER_DELAY or hit:
			_tp_smooth_dist = lerpf(_tp_smooth_dist, raw_dist, 1.0 - exp(-TP_RECOVER_RATE * eff_dt))
			if absf(raw_dist - _tp_smooth_dist) < 0.01:
				_tp_smooth_dist = raw_dist
				_tp_blocked = hit
	else:
		_tp_smooth_dist = raw_dist      # nothing was in the way: follow the blended goal (wheel, profile)

	# 7. The lens itself must be clear: step in until a small sphere around it touches nothing.
	var boom := _tp_smooth_dist
	for _i in 5:
		_tp_guard_query.transform = Transform3D(Basis.IDENTITY, pivot + cb.z * boom)
		if space.intersect_shape(_tp_guard_query, 1).is_empty():
			break
		if wall_view and _big > 0.5 and _only_a_thing(space):
			break                                # (a post that goes for the lens: the arm went through it as well)
		boom = maxf(0.0, boom - 0.10)
		if boom <= 0.0:
			break
	if boom < _tp_smooth_dist:
		_tp_smooth_dist = boom
		_tp_blocked = true
		_tp_clear_t = 0.0

	# A boom this short would fill the frame with the back of the hero's head: hide head, chest and arms, and the view
	# is his own. The lens comes in along its arm at shoulder height; it never climbs for lack of room.
	var hide_at := TP_HEAD_SHOW_BOOM if _tp_head_hidden else TP_HEAD_HIDE_BOOM
	if inside or whole_or_gone:      # a helmet a metre from the lens is a fifth of the frame: his own view from a little further out, and no flicker
		hide_at = INTERIOR_OWN_VIEW_OFF_M if _tp_head_hidden else INTERIOR_OWN_VIEW_M
	var hide_head := boom < hide_at * body_scale
	# Before a big foe the arm's foot is high and well to one side: at a wall the arm is short and the lens still two metres from him.
	# He was taken out of the picture then, and in a hall the view went into his head. What counts is how near the lens is to him.
	var lens_off := (pivot + cb.z * boom).distance_to(body.origin + Vector3(0.0, 1.5 * body_scale, 0.0)) / body_scale
	var clear_of_him := wall_view and _big > 0.0 and is_locked() and lens_off > (WALL_CLEAR_M if _tp_head_hidden else WALL_CLEAR_M - 0.2)
	if inside or whole_or_gone:      # ... measured from the lens to his head, since the lens stands to one side of its arm's foot
		var head_at := body.origin + Vector3(0.0, 1.5 * body_scale, 0.0)
		var from_head := pivot + cb.z * boom - head_at
		# Judged on a distance that follows the lens in at once and out only smoothed over a quarter second: near a wall the
		# arm's side step and its length feed each other and the lens pumps a few centimetres either side of the mark, which
		# turned the view in and out a few times a second standing still.
		var back_dir := Vector2(cb.z.x, cb.z.z)
		var level := Vector2(from_head.x, from_head.z).dot(back_dir.normalized()) if back_dir.length_squared() > 0.0001 \
			else Vector2(from_head.x, from_head.z).length()
		_own_d = level if (snap or _tp_pivot_jumped or level < _own_d) else lerpf(_own_d, level, 1.0 - exp(-eff_dt / INTERIOR_OWN_SMOOTH_S))
		hide_head = _own_d < hide_at * body_scale
	if clear_of_him:
		hide_head = false
	_tp_head_hidden = hide_head
	# Indoors his own view is the game's first person (round eight): the lens goes on to his eye over a short blend and
	# the view model (hands, weapon, shield rim) comes up; out again the same way. `view` stays third person, so the
	# weapon's timing table does not change because he backed into a wall.
	# In the open he may only be passing a post: his own view comes when the wall stays. Until then he fades (_whole_or_gone).
	_squeezed_t = _squeezed_t + eff_dt if hide_head else 0.0
	var room_for_him := inside or whole_or_gone and (_squeezed_t >= TP_TIGHT_SEC or own_view_t > 0.0)
	var want_own := 1.0 if (room_for_him and hide_head and not _own_view_barred()) else 0.0
	# Round ten (lead: no frame of a helmet a hand off the lens, none of a falling sword without him): into his own view
	# is the short blend, his body gone and the hands up from its first frame; out of it, and in or out of a rest, is a
	# cut, so the frame that shows him again is the frame the lens is back behind him.
	var seated_now := inside and _seated_rest()
	if snap or want_own < 0.5 or (_seated_cam and not seated_now):
		own_view_t = want_own
	else:
		own_view_t = move_toward(own_view_t, want_own, eff_dt / INTERIOR_OWN_BLEND_S)
	_seated_cam = seated_now
	var hide_now := own_view_t > INTERIOR_OWN_HEAD_BACK if inside else hide_head
	if whole_or_gone:               # at his own eye only the legs below it are left; anywhere else all of him goes or nothing
		hide_now = own_view_t > 0.5
	var mask := (0xFFFFF & ~OWN_VIEW_HIDE if hide_now else 0xFFFFF) & ~ViewModel.VM_LAYER
	if cam.cull_mask != mask:
		cam.cull_mask = mask

	# 8. Paving, plinths and steps are often drawn a little above their collision. Looking up from low down,
	#    keep the lens a clear height above the ground under it, so it never sinks into what is drawn there.
	var lens := pivot + cb.z * boom
	var gq := PhysicsRayQueryParameters3D.create(lens + Vector3(0.0, 0.15, 0.0), lens - Vector3(0.0, TP_GROUND_CLEAR, 0.0), 1, excl)
	var gh := space.intersect_ray(gq)
	var lift := 0.0
	if not gh.is_empty():
		lift = maxf(0.0, (gh["position"] as Vector3).y + TP_GROUND_CLEAR - lens.y)
	if wall_view and _big > 0.5 and not snap and lift > _tp_lift_cur:
		# Out of the stone at once, the clear height above it evenly: a sill under the lens was half a metre in one tick.
		lift = clampf(_tp_lift_cur + WALL_OVER_MPS * eff_dt, lift - TP_GROUND_CLEAR + 0.05, lift)
	_tp_lift_cur = lift if (snap or lift > _tp_lift_cur) else lerpf(_tp_lift_cur, lift, 1.0 - exp(-TP_RECOVER_RATE * eff_dt))

	cam_hit_distance = boom
	_cam_root.global_transform = Transform3D(cb, pivot)
	cam.position = Vector3(0.0, 0.0, boom) + shake_off
	cam.global_position += Vector3(0.0, _tp_lift_cur, 0.0)
	cam.fov = maxf(30.0, _effective_cam_fov() - _fov_punch)
	var tilt := _tilt_for(cam.global_position, cam_pitch + _tp_look_above_cur, body.origin)
	_giant_tilt = tilt if snap else lerpf(_giant_tilt, tilt, 1.0 - exp(-GIANT_RATE * (1.0 + 2.0 * _tilt_haste) * eff_dt))
	var tip := _tip_down(cam.global_position, cam_pitch + _tp_look_above_cur, body.origin)
	_near_tilt = tip if snap else lerpf(_near_tilt, tip, 1.0 - exp(-10.0 * eff_dt))
	_off_the_wall(space, cam.global_position, cb.x, excl, eff_dt, snap)
	var pan := _pan_for(cam.global_position, body.origin, atan2(cb.z.x, cb.z.z))
	_wall_pan = pan if snap else lerpf(_wall_pan, pan, 1.0 - exp(-GIANT_RATE * eff_dt))
	if absf(_wall_pan) > 0.0001:             # turned about the upright, not about the leaning arm's own axis: that laid the horizon aslant
		cam.global_basis = Basis.from_euler(Vector3(cam_pitch + _tp_look_above_cur + _giant_tilt + _near_tilt, atan2(cb.z.x, cb.z.z) + _wall_pan, 0.0)) * Basis.from_euler(kick_rot)
	else:
		cam.rotation = Vector3(_tp_look_above_cur + _giant_tilt + _near_tilt, 0.0, 0.0) + kick_rot
	if both_whole and big_frame and is_locked() and _big > 0.0:
		# The last word on his own soles: measured as the picture now stands (_tilt_for eases, and knows nothing of the pan).
		var e := cam.global_basis.orthonormalized().get_euler()
		var flat_way := Vector3(-sin(e.y), 0.0, -cos(e.y))
		var c := cam.global_position
		# where neither fits with the other the picture opens a little more
		var low := atan2(body.origin.y - c.y, maxf((body.origin - c).dot(flat_way), 0.3))
		var high := atan2(_foe_at.y + _foe_h - c.y, maxf((_foe_at - c).dot(flat_way), 0.5))
		var more := clampf(rad_to_deg(high - low + BOTH_EDGE) - cam.fov, 0.0, BOTH_WIDER_DEG)
		var eased := lerpf(_both_more, more, 1.0 - exp(-12.0 * eff_dt))
		# (the arm runs in at the room's pace, and the ease came after it: what the two need just now is opened at once)
		var bare := clampf(rad_to_deg(high - low + BOTH_EDGE * 0.4) - cam.fov, 0.0, BOTH_WIDER_DEG)
		_both_more = more if snap else maxf(eased, minf(bare, _both_more + BOTH_OPENS_DPS * eff_dt))
		cam.fov += _both_more * smoothstep(0.0, 0.25, _big)
		var half_now := deg_to_rad(cam.fov) * 0.5
		var his := low + half_now - BOTH_EDGE * 0.4
		var crest_low := high - half_now + BOTH_EDGE * 0.4
		# (no height for both free edges: the two share what is missing, not his soles alone)
		var held := minf(e.x, his if crest_low <= his else (his + crest_low) * 0.5)
		if held < e.x:
			cam.global_basis = Basis.from_euler(Vector3(lerpf(e.x, held, smoothstep(0.0, 0.25, _big)), e.y, e.z))
	# Round ten: seated (a rest) the lens stands before him a quarter turned, level with his head, Dark Souls style; a
	# wall behind the lens or between is the room's cut (InteriorView), not a reason to look down on him from above.
	if _seated_cam:
		cam.global_transform = _seat_camera(space, excl)
		cam.fov = maxf(30.0, _effective_cam_fov() - _fov_punch)
		cam_hit_distance = cam.global_position.distance_to(pivot)
	_mix_lens(false, body.origin, eff_dt, snap)
	_to_his_eye(drawn, shake_off, kick_rot)
	if interior != null:
		# (the light stands a little behind his eye: at the lens itself a pillar a hand off burned white)
		interior.own_view(cam.global_position + cam.global_transform.basis.z.normalized() * 0.9 + Vector3(0.0, 0.25, 0.0), own_view_t)
	_show_whole(body.origin, eff_dt, snap)
	_set_near()
