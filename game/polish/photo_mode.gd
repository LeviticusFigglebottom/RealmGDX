class_name PhotoModeController
extends Node
## M14 Ship Quality Pack — In-Game Photo Mode Controller for RealmGDX.
##
## Features:
##   - Styled strictly with `UiSkin.build_theme("neutral")` (upright Controls, WCAG >= 4.5:1).
##   - Free-orbit camera strictly bounded around `anchor_pos` (`radius <= 18.0 m`) with
##     floor clearance protection (`cam.y >= floor_y + 0.35 m`, supporting flat floor,
##     custom `floor_sampler` Callable, or live `VoxelVolume` height scan).
##   - Clamped camera controls: FOV `30..100°`, roll/tilt `-30..+30°`, exposure `0.40..2.20`,
##     vignette `0.0..1.0`, and 4 colour-grading filter presets:
##       `natural`, `parchment_sepia`, `cold_chronicle`, `woodcut_high_contrast`.
##   - Hide-HUD toggle (`toggle_hud()` / `set_hud_hidden()`) hiding Photo Mode chrome and any
##     explicitly attached external HUD nodes cleanly.
##   - Safe PNG export to `user://photos/` with strict filename sanitization and path-traversal
##     rejection (rejects `..`, `/`, `\`, `:`, hidden dot files, control chars, reserved device names).
##   - Strictly routed through canonical `InputMap` / `InputBinder` actions (ZERO raw key/mouse codes!).
##   - Strictly MULTIPLAYER_READY: keyed by `player_slot: int`, ZERO player singletons, ZERO leaks.

signal mode_toggled(slot: int, active: bool)
signal filter_changed(slot: int, preset_id: StringName)
signal hud_visibility_changed(slot: int, hud_hidden: bool)
signal photo_exported(slot: int, receipt: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const DEFAULT_EXPORT_DIR := "user://photos"
const MAX_ORBIT_RADIUS_M := 18.0
const MIN_ORBIT_RADIUS_M := 1.2
const MIN_FLOOR_CLEARANCE_M := 0.35
const MIN_PITCH_DEG := -78.0
const MAX_PITCH_DEG := 78.0
const MIN_FOV_DEG := 30.0
const MAX_FOV_DEG := 100.0
const MIN_ROLL_DEG := -30.0
const MAX_ROLL_DEG := 30.0
const MIN_EXPOSURE := 0.40
const MAX_EXPOSURE := 2.20
const MIN_VIGNETTE := 0.0
const MAX_VIGNETTE := 1.0
const MAX_FILENAME_LEN := 96
const DRAG_DEG_PER_PX := 0.25

const PRESET_NATURAL := &"natural"
const PRESET_PARCHMENT_SEPIA := &"parchment_sepia"
const PRESET_COLD_CHRONICLE := &"cold_chronicle"
const PRESET_WOODCUT_HIGH_CONTRAST := &"woodcut_high_contrast"

const FILTER_PRESETS: Array[StringName] = [
	&"natural",
	&"parchment_sepia",
	&"cold_chronicle",
	&"woodcut_high_contrast",
]

const KeyCapKit := preload("res://ui/kit/ui_keycap.gd")

const PRESET_LABELS := {
	&"natural": "Natural Daylight",
	&"parchment_sepia": "Parchment Sepia",
	&"cold_chronicle": "Cold Chronicle",
	&"woodcut_high_contrast": "Woodcut Engraving",
}

const RESERVED_WIN_STEMS: PackedStringArray = [
	"con", "prn", "aux", "nul",
	"com1", "com2", "com3", "com4", "com5", "com6", "com7", "com8", "com9",
	"lpt1", "lpt2", "lpt3", "lpt4", "lpt5", "lpt6", "lpt7", "lpt8", "lpt9",
]

## Canonical InputMap action names from `data/input/actions.json` (ZERO raw key constants!).
const ACTION_MOVE_FWD := &"move_forward"
const ACTION_MOVE_BACK := &"move_back"
const ACTION_MOVE_LEFT := &"move_left"
const ACTION_MOVE_RIGHT := &"move_right"
const ACTION_ASCEND := &"jump"
const ACTION_DESCEND := &"crouch"
const ACTION_LOOK_UP := &"look_up"
const ACTION_LOOK_DOWN := &"look_down"
const ACTION_LOOK_LEFT := &"look_left"
const ACTION_LOOK_RIGHT := &"look_right"
const ACTION_ZOOM_IN := &"camera_zoom_in"
const ACTION_ZOOM_OUT := &"camera_zoom_out"
const ACTION_FILTER_PREV := &"menu_tab_prev"
const ACTION_FILTER_NEXT := &"menu_tab_next"
const ACTION_CAPTURE := &"menu_confirm"
const ACTION_EXIT := &"menu_back"
const ACTION_TOGGLE_HUD := &"menu_secondary"
const ACTION_RESET_CAM := &"menu_tertiary"

const POST_SHADER_CODE := """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int preset_index = 0;
uniform float exposure = 1.0;
uniform float vignette = 0.15;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb * exposure;
	col = clamp(col, vec3(0.0), vec3(1.0));
	if (preset_index == 1) {
		// Parchment Sepia: warm vellum highlights & iron-gall shadow warmth
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 sep = vec3(
			min(1.0, col.r * 0.393 + col.g * 0.769 + col.b * 0.189),
			min(1.0, col.r * 0.349 + col.g * 0.686 + col.b * 0.168),
			min(1.0, col.r * 0.272 + col.g * 0.534 + col.b * 0.131)
		);
		col = mix(vec3(luma), sep, 0.88) * vec3(1.04, 0.99, 0.88);
	} else if (preset_index == 2) {
		// Cold Chronicle: muted slate highlights, cool northern twilight tint
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 desat = mix(vec3(luma), col, 0.52);
		col = desat * vec3(0.84, 0.94, 1.12) + vec3(0.01, 0.025, 0.055);
	} else if (preset_index == 3) {
		// Woodcut High Contrast: crisp carved ink & vellum tonal curve
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		float hc = clamp((luma - 0.5) * 1.85 + 0.5, 0.0, 1.0);
		vec3 ink = vec3(0.08, 0.07, 0.06);
		vec3 paper = vec3(0.94, 0.90, 0.81);
		col = mix(ink, paper, smoothstep(0.18, 0.84, hc));
	}
	vec2 d = (SCREEN_UV - vec2(0.5)) * vec2(1.42, 1.42);
	float vig = clamp(1.0 - dot(d, d) * vignette * 0.85, 0.18, 1.0);
	COLOR = vec4(clamp(col * vig, vec3(0.0), vec3(1.0)), 1.0);
}
"""

var player_slot: int = 0
var active: bool = false
var hud_hidden: bool = false
var export_dir: String = DEFAULT_EXPORT_DIR
var _pictures_taken := 0

# Anchor & orbit camera state
var anchor_pos: Vector3 = Vector3.ZERO
var pan_offset: Vector3 = Vector3.ZERO
var yaw_deg: float = 35.0
var pitch_deg: float = -18.0
var orbit_radius_m: float = 7.5
var fov_deg: float = 55.0
var roll_deg: float = 0.0
var exposure: float = 1.0
var vignette: float = 0.15
var filter_preset: StringName = PRESET_NATURAL

# Floor clearance providers (optional)
var default_floor_y: float = 0.0
var floor_sampler: Callable = Callable()
var voxel_volume: VoxelVolume = null
var voxel_size_m: float = 1.0 / 16.0
var volume_origin_world: Vector3 = Vector3.ZERO

# Orbit sensitivity parameters
var pan_speed_mps: float = 6.0
var orbit_yaw_speed_dps: float = 65.0
var orbit_pitch_speed_dps: float = 50.0
var zoom_step_m: float = 1.1

var active_theme: Theme = null
var active_spec: Dictionary = {}

var _input_binder: InputBinder = null
var _camera: Camera3D = null
var _owns_camera: bool = false
var _prev_camera: Camera3D = null
var _hud_layer: CanvasLayer = null
var _hud_root: Control = null
var _post_rect: ColorRect = null
var _post_mat: ShaderMaterial = null
var _hud_panel: PanelContainer = null
var _status_lbl: Label = null
var _preset_lbl: Label = null
var _metrics_lbl: Label = null
var _acts: HFlowContainer = null
var _external_huds: Array[CanvasItem] = []
var _external_saved_vis: Dictionary = {}
var _photo_seq: int = 0
var _hud_built: bool = false


func _ready() -> void:
	if name == "":
		name = "PhotoModeController"


func _exit_tree() -> void:
	teardown()


func _process(delta: float) -> void:
	if not active:
		return
	var axes := _sample_input_map_axes()
	step_camera(delta, axes)


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if handle_input_event(event):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


# ==============================================================================
# Lifecycle, Binding & Zero-Leak Teardown
# ==============================================================================

func bind_input_binder(binder: InputBinder, p_slot: int = 0) -> void:
	_input_binder = binder
	player_slot = maxi(0, p_slot)
	_refresh_hud_text()


func bind_floor_volume(vol: VoxelVolume, p_voxel_m: float = 1.0 / 16.0, p_origin: Vector3 = Vector3.ZERO) -> void:
	voxel_volume = vol
	voxel_size_m = maxf(0.01, p_voxel_m)
	volume_origin_world = p_origin


func register_external_hud(node: CanvasItem) -> void:
	if node != null and not (node in _external_huds):
		_external_huds.append(node)


func unregister_external_hud(node: CanvasItem) -> void:
	if node == null:
		return
	var iid := node.get_instance_id()
	if _external_saved_vis.has(iid) and is_instance_valid(node):
		node.visible = bool(_external_saved_vis[iid])
	_external_saved_vis.erase(iid)
	_external_huds.erase(node)


## Enters Photo Mode centered on `p_anchor`, optionally using a caller Camera3D or creating one.
func activate(
	p_anchor: Vector3,
	p_camera: Camera3D = null,
	p_slot: int = -1,
	p_build_hud: bool = true
) -> Dictionary:
	if p_slot >= 0:
		player_slot = p_slot
	anchor_pos = p_anchor
	pan_offset = Vector3.ZERO
	active = true
	hud_hidden = false

	if p_camera != null:
		_camera = p_camera
		_owns_camera = false
	elif _camera == null or not is_instance_valid(_camera):
		_camera = Camera3D.new()
		_camera.name = "PhotoModeCamera"
		_camera.near = 0.05
		GraphicsQuality.see_far(_camera)
		add_child(_camera)
		_owns_camera = true

	var vp := get_viewport()
	if vp != null:
		var cur_cam := vp.get_camera_3d()
		if cur_cam != null and cur_cam != _camera:
			_prev_camera = cur_cam
	if _camera.is_inside_tree():
		_camera.make_current()

	if p_build_hud:
		build_hud()
	_apply_camera_transform()
	_sync_post_process()
	_sync_hud_visibility()
	_refresh_hud_text()
	mode_toggled.emit(player_slot, true)
	return state_summary()


func deactivate() -> void:
	if not active:
		return
	active = false
	set_hud_hidden(false)
	if is_instance_valid(_prev_camera) and _prev_camera.is_inside_tree():
		_prev_camera.make_current()
	_prev_camera = null
	if is_instance_valid(_hud_layer):
		_hud_layer.visible = false
	mode_toggled.emit(player_slot, false)


## Releases all owned HUD nodes, post-process materials, and owned camera cleanly with 0 leaks.
func teardown() -> void:
	for n: CanvasItem in _external_huds.duplicate():
		unregister_external_hud(n)
	_external_huds.clear()
	_external_saved_vis.clear()
	active = false
	hud_hidden = false
	if is_instance_valid(_hud_layer):
		if _hud_layer.get_parent() == self:
			remove_child(_hud_layer)
		_hud_layer.free()
	_hud_layer = null
	_hud_root = null
	_post_rect = null
	_post_mat = null
	_hud_panel = null
	_status_lbl = null
	_preset_lbl = null
	_metrics_lbl = null
	_acts = null
	_hud_built = false
	if _owns_camera and is_instance_valid(_camera):
		if _camera.get_parent() == self:
			remove_child(_camera)
		_camera.free()
	_camera = null
	_owns_camera = false
	_prev_camera = null
	_input_binder = null
	voxel_volume = null
	floor_sampler = Callable()


# ==============================================================================
# Bounded Free-Orbit Camera, Floor Clearance & Parameter Controls
# ==============================================================================

func reset_camera() -> Dictionary:
	pan_offset = Vector3.ZERO
	yaw_deg = 35.0
	pitch_deg = -18.0
	orbit_radius_m = 7.5
	fov_deg = 55.0
	roll_deg = 0.0
	exposure = 1.0
	vignette = 0.15
	filter_preset = PRESET_NATURAL
	_apply_camera_transform()
	_sync_post_process()
	_refresh_hud_text()
	return state_summary()


func set_orbit(p_yaw_deg: float, p_pitch_deg: float, p_radius_m: float) -> Vector3:
	if is_finite(p_yaw_deg):
		yaw_deg = fposmod(p_yaw_deg + 180.0, 360.0) - 180.0
	if is_finite(p_pitch_deg):
		pitch_deg = clampf(p_pitch_deg, MIN_PITCH_DEG, MAX_PITCH_DEG)
	if is_finite(p_radius_m):
		orbit_radius_m = clampf(p_radius_m, MIN_ORBIT_RADIUS_M, MAX_ORBIT_RADIUS_M)
	return _apply_camera_transform()


func set_pan_offset(offset: Vector3) -> Vector3:
	if is_finite(offset.x) and is_finite(offset.y) and is_finite(offset.z):
		pan_offset = offset
		var max_pan := MAX_ORBIT_RADIUS_M - MIN_ORBIT_RADIUS_M
		if pan_offset.length() > max_pan:
			pan_offset = pan_offset.normalized() * max_pan
	return _apply_camera_transform()


func set_fov(p_fov_deg: float) -> float:
	if is_finite(p_fov_deg):
		fov_deg = clampf(p_fov_deg, MIN_FOV_DEG, MAX_FOV_DEG)
	_apply_camera_transform()
	_refresh_hud_text()
	return fov_deg


func set_roll(p_roll_deg: float) -> float:
	if is_finite(p_roll_deg):
		roll_deg = clampf(p_roll_deg, MIN_ROLL_DEG, MAX_ROLL_DEG)
	_apply_camera_transform()
	_refresh_hud_text()
	return roll_deg


func set_exposure(p_exposure: float) -> float:
	if is_finite(p_exposure):
		exposure = clampf(p_exposure, MIN_EXPOSURE, MAX_EXPOSURE)
	_sync_post_process()
	_refresh_hud_text()
	return exposure


func set_vignette(p_vignette: float) -> float:
	if is_finite(p_vignette):
		vignette = clampf(p_vignette, MIN_VIGNETTE, MAX_VIGNETTE)
	_sync_post_process()
	_refresh_hud_text()
	return vignette


func set_filter_preset(preset_id: StringName) -> bool:
	var norm := StringName(String(preset_id).strip_edges().to_lower())
	if not (norm in FILTER_PRESETS):
		return false
	filter_preset = norm
	_sync_post_process()
	_refresh_hud_text()
	filter_changed.emit(player_slot, filter_preset)
	return true


func cycle_filter_preset(direction: int = 1) -> StringName:
	var idx := FILTER_PRESETS.find(filter_preset)
	if idx < 0:
		idx = 0
	var next_idx := posmod(idx + (1 if direction >= 0 else -1), FILTER_PRESETS.size())
	set_filter_preset(FILTER_PRESETS[next_idx])
	return filter_preset


func set_hud_hidden(hidden: bool) -> void:
	hud_hidden = hidden
	_sync_hud_visibility()
	hud_visibility_changed.emit(player_slot, hud_hidden)


func toggle_hud() -> bool:
	set_hud_hidden(not hud_hidden)
	return hud_hidden


## Computes bounded camera world position enforcing BOTH `distance(cam, anchor) <= 18.0 m`
## AND `cam.y >= floor_y(cam.x, cam.z) + MIN_FLOOR_CLEARANCE_M`.
func compute_bounded_camera_pos() -> Vector3:
	var yaw_r := deg_to_rad(yaw_deg)
	var pitch_r := deg_to_rad(pitch_deg)
	var cos_p := cos(pitch_r)
	var orbit_dir := Vector3(
		sin(yaw_r) * cos_p,
		-sin(pitch_r),
		cos(yaw_r) * cos_p
	)
	var target := anchor_pos + pan_offset
	var pos := target + orbit_dir * clampf(orbit_radius_m, MIN_ORBIT_RADIUS_M, MAX_ORBIT_RADIUS_M)

	# 1. Bound spherical distance around anchor_pos strictly <= MAX_ORBIT_RADIUS_M (18.0 m)
	var rel := pos - anchor_pos
	if rel.length() > MAX_ORBIT_RADIUS_M:
		pos = anchor_pos + rel.normalized() * MAX_ORBIT_RADIUS_M

	# 2. Enforce floor clearance strictly >= floor_y + MIN_FLOOR_CLEARANCE_M
	var fy := sample_floor_y(pos.x, pos.z)
	var min_y := fy + MIN_FLOOR_CLEARANCE_M
	if pos.y < min_y:
		pos.y = min_y
		# Re-enforce spherical bound while preserving floor clearance
		var dy := pos.y - anchor_pos.y
		if absf(dy) >= MAX_ORBIT_RADIUS_M:
			pos.x = anchor_pos.x
			pos.z = anchor_pos.z
			pos.y = maxf(min_y, anchor_pos.y + clampf(dy, -MAX_ORBIT_RADIUS_M, MAX_ORBIT_RADIUS_M))
		else:
			var max_horiz := sqrt(maxf(0.0, MAX_ORBIT_RADIUS_M * MAX_ORBIT_RADIUS_M - dy * dy))
			var horiz := Vector2(pos.x - anchor_pos.x, pos.z - anchor_pos.z)
			if horiz.length() > max_horiz and horiz.length() > 1e-6:
				horiz = horiz.normalized() * max_horiz
				pos.x = anchor_pos.x + horiz.x
				pos.z = anchor_pos.z + horiz.y
				# Re-check floor at pulled-in XZ
				pos.y = maxf(pos.y, sample_floor_y(pos.x, pos.z) + MIN_FLOOR_CLEARANCE_M)
	return pos


func sample_floor_y(world_x: float, world_z: float) -> float:
	if floor_sampler.is_valid():
		var val: Variant = floor_sampler.call(world_x, world_z)
		if (val is float or val is int) and is_finite(float(val)):
			return float(val)
	if voxel_volume != null:
		var sz := voxel_volume.get_size()
		var vx := int(floor((world_x - volume_origin_world.x) / voxel_size_m))
		var vz := int(floor((world_z - volume_origin_world.z) / voxel_size_m))
		if vx >= 0 and vz >= 0 and vx < sz.x and vz < sz.z:
			for vy in range(sz.y - 1, -1, -1):
				if voxel_volume.get_voxel(vx, vy, vz) != 0:
					return volume_origin_world.y + float(vy + 1) * voxel_size_m
	return default_floor_y


func _apply_camera_transform() -> Vector3:
	var pos := compute_bounded_camera_pos()
	if is_instance_valid(_camera):
		var target := anchor_pos + pan_offset
		if pos.distance_to(target) < 0.05:
			target = pos + Vector3(0.0, 0.0, -1.0)
		var up := Vector3.UP
		if absf((target - pos).normalized().dot(Vector3.UP)) > 0.99:
			up = Vector3.FORWARD
		_camera.fov = clampf(fov_deg, MIN_FOV_DEG, MAX_FOV_DEG)
		if _camera.is_inside_tree():
			_camera.look_at_from_position(pos, target, up)
		else:
			_camera.transform = Transform3D(Basis.looking_at(target - pos, up), pos)
		if not is_zero_approx(roll_deg):
			_camera.rotate_object_local(Vector3.FORWARD, deg_to_rad(clampf(roll_deg, MIN_ROLL_DEG, MAX_ROLL_DEG)))
	return pos


func get_camera() -> Camera3D:
	return _camera


# ==============================================================================
# InputMap / InputBinder Routing (ZERO raw KEY_* / MOUSE_BUTTON_* checks!)
# ==============================================================================

func _sample_input_map_axes() -> Dictionary:
	var mx := _action_strength(ACTION_MOVE_RIGHT) - _action_strength(ACTION_MOVE_LEFT)
	var mz := _action_strength(ACTION_MOVE_BACK) - _action_strength(ACTION_MOVE_FWD)
	var my := _action_strength(ACTION_ASCEND) - _action_strength(ACTION_DESCEND)
	var ly := _action_strength(ACTION_LOOK_RIGHT) - _action_strength(ACTION_LOOK_LEFT)
	var lp := _action_strength(ACTION_LOOK_UP) - _action_strength(ACTION_LOOK_DOWN)
	return {
		"move": Vector3(mx, my, mz),
		"look": Vector2(ly, lp),
	}


static func _action_strength(action_name: StringName) -> float:
	if InputMap.has_action(action_name):
		return Input.get_action_strength(action_name)
	return 0.0


## Processes discrete InputMap action presses cleanly (zero raw key/mouse checks).
func handle_input_event(event: InputEvent) -> bool:
	if not active or event == null:
		return false
	if _is_action_pressed(event, ACTION_EXIT):
		deactivate()
		return true
	if _is_action_pressed(event, ACTION_TOGGLE_HUD):
		toggle_hud()
		return true
	if _is_action_pressed(event, ACTION_FILTER_NEXT):
		cycle_filter_preset(1)
		return true
	if _is_action_pressed(event, ACTION_FILTER_PREV):
		cycle_filter_preset(-1)
		return true
	if _is_action_pressed(event, ACTION_ZOOM_IN):
		set_orbit(yaw_deg, pitch_deg, orbit_radius_m - zoom_step_m)
		_refresh_hud_text()
		return true
	if _is_action_pressed(event, ACTION_ZOOM_OUT):
		set_orbit(yaw_deg, pitch_deg, orbit_radius_m + zoom_step_m)
		_refresh_hud_text()
		return true
	if _is_action_pressed(event, ACTION_RESET_CAM):
		reset_camera()
		return true
	if _is_action_pressed(event, ACTION_CAPTURE):
		_take_picture()
		return true
	# The hand: a drag beside the card turns the camera; with the card hidden a click brings it back.
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask != 0:
		var by := (event as InputEventMouseMotion).relative
		set_orbit(yaw_deg - by.x * DRAG_DEG_PER_PX, pitch_deg - by.y * DRAG_DEG_PER_PX, orbit_radius_m)
		_refresh_hud_text()
		return true
	if hud_hidden and event is InputEventMouseButton and event.is_pressed():
		set_hud_hidden(false)
		return true
	return false


static func _is_action_pressed(event: InputEvent, action_name: StringName) -> bool:
	return InputMap.has_action(action_name) and event.is_action_pressed(action_name)


## Deterministic camera tick for both live InputMap polling and headless unit tests.
func step_camera(delta: float, input_axes: Dictionary = {}) -> Vector3:
	if delta <= 0.0 or not is_finite(delta):
		return compute_bounded_camera_pos()
	var look_v: Variant = input_axes.get("look", Vector2.ZERO)
	if look_v is Vector2:
		var lv := look_v as Vector2
		if not lv.is_zero_approx():
			yaw_deg = fposmod(yaw_deg + lv.x * orbit_yaw_speed_dps * delta + 180.0, 360.0) - 180.0
			pitch_deg = clampf(pitch_deg + lv.y * orbit_pitch_speed_dps * delta, MIN_PITCH_DEG, MAX_PITCH_DEG)

	var move_v: Variant = input_axes.get("move", Vector3.ZERO)
	if move_v is Vector3:
		var mv := move_v as Vector3
		if not mv.is_zero_approx():
			var yaw_r := deg_to_rad(yaw_deg)
			var right := Vector3(cos(yaw_r), 0.0, -sin(yaw_r))
			var back := Vector3(sin(yaw_r), 0.0, cos(yaw_r))
			var world_delta := (right * mv.x + Vector3.UP * mv.y + back * mv.z) * pan_speed_mps * delta
			set_pan_offset(pan_offset + world_delta)
			return _apply_camera_transform()

	var pos := _apply_camera_transform()
	_refresh_hud_text()
	return pos


# ==============================================================================
# UiSkin ("neutral") Photo Mode HUD Overlay
# ==============================================================================

func build_hud(viewport_h: int = 900, text_scale: float = 0.90) -> CanvasLayer:
	if _hud_built and is_instance_valid(_hud_layer):
		_sync_hud_visibility()
		_refresh_hud_text()
		return _hud_layer

	_hud_built = true
	active_spec = SkinLib.get_skin_spec("neutral")
	active_theme = SkinLib.build_theme("neutral", text_scale, viewport_h)

	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "PhotoModeHudLayer"
	_hud_layer.layer = 40
	add_child(_hud_layer)

	# Full-rect canvas post-process grading layer (behind HUD controls, above 3D world)
	_post_rect = ColorRect.new()
	_post_rect.name = "PhotoPostProcess"
	_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_rect.focus_mode = Control.FOCUS_NONE
	_post_rect.rotation = 0.0
	var sh := Shader.new()
	sh.code = POST_SHADER_CODE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = sh
	_post_rect.material = _post_mat
	_hud_layer.add_child(_post_rect)

	_hud_root = Control.new()
	_hud_root.name = "PhotoHudRoot"
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.focus_mode = Control.FOCUS_NONE
	_hud_root.rotation = 0.0
	_hud_root.theme = active_theme
	_hud_layer.add_child(_hud_root)

	# Compact bottom-left UiSkin neutral control card (strictly upright, >= 4.5:1 WCAG contrast)
	_hud_panel = PanelContainer.new()
	_hud_panel.name = "PhotoControlCard"
	_hud_panel.theme = active_theme
	_hud_panel.rotation = 0.0
	_hud_panel.custom_minimum_size = Vector2(360, 0)
	_hud_panel.position = Vector2(18, 18)
	_hud_root.add_child(_hud_panel)

	var vb := VBoxContainer.new()
	vb.name = "PhotoColumn"
	vb.rotation = 0.0
	vb.add_theme_constant_override("separation", 6)
	_hud_panel.add_child(vb)

	var eyebrow := Label.new()
	eyebrow.name = "PhotoEyebrow"
	eyebrow.theme_type_variation = &"SectionLabel"
	eyebrow.text = ScreenWords.w("photo.photo_mode")
	eyebrow.rotation = 0.0
	vb.add_child(eyebrow)

	_preset_lbl = Label.new()
	_preset_lbl.name = "PhotoPresetLabel"
	_preset_lbl.theme_type_variation = &"TitleLabel"
	_preset_lbl.add_theme_font_size_override("font_size", 20)
	_preset_lbl.rotation = 0.0
	vb.add_child(_preset_lbl)

	var sep := HSeparator.new()
	sep.rotation = 0.0
	vb.add_child(sep)

	_metrics_lbl = Label.new()
	_metrics_lbl.name = "PhotoMetricsLabel"
	_metrics_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_metrics_lbl.add_theme_font_size_override("font_size", 15)
	_metrics_lbl.rotation = 0.0
	vb.add_child(_metrics_lbl)

	# What the keys do, each a button for the hand. No focus: Enter takes the picture, whatever was clicked last.
	_acts = HFlowContainer.new()
	_acts.name = "PhotoActs"
	_acts.add_theme_constant_override(&"h_separation", 8)
	_acts.add_theme_constant_override(&"v_separation", 6)
	vb.add_child(_acts)
	for row: Array in [["PhotoTake", _take_picture], ["PhotoHide", toggle_hud], ["PhotoFilter", cycle_filter_preset.bind(1)], ["PhotoLeave", deactivate]]:
		var b := Button.new()
		b.name = String(row[0])
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func() -> void: (row[1] as Callable).call())
		_acts.add_child(b)

	_status_lbl = Label.new()
	_status_lbl.name = "PhotoStatusLabel"
	_status_lbl.theme_type_variation = &"SectionLabel"
	_status_lbl.rotation = 0.0
	vb.add_child(_status_lbl)

	_sync_post_process()
	_sync_hud_visibility()
	_refresh_hud_text()
	return _hud_layer


func _sync_post_process() -> void:
	if _post_mat == null:
		return
	var p_idx := maxi(0, FILTER_PRESETS.find(filter_preset))
	_post_mat.set_shader_parameter(&"preset_index", p_idx)
	_post_mat.set_shader_parameter(&"exposure", exposure)
	_post_mat.set_shader_parameter(&"vignette", vignette)


func _sync_hud_visibility() -> void:
	if is_instance_valid(_hud_layer):
		_hud_layer.visible = active
	if is_instance_valid(_hud_root):
		_hud_root.visible = active and (not hud_hidden)
	for n: CanvasItem in _external_huds:
		if not is_instance_valid(n):
			continue
		var iid := n.get_instance_id()
		if active and hud_hidden:
			if not _external_saved_vis.has(iid):
				_external_saved_vis[iid] = n.visible
			n.visible = false
		else:
			if _external_saved_vis.has(iid):
				n.visible = bool(_external_saved_vis[iid])
				_external_saved_vis.erase(iid)


func _refresh_hud_text() -> void:
	if not _hud_built or not is_instance_valid(_hud_panel):
		return
	var pname := String(PRESET_LABELS.get(filter_preset, String(filter_preset)))
	_preset_lbl.text = ScreenWords.w("photo.filter", {"pname": pname})
	var pos := compute_bounded_camera_pos()
	var dist := pos.distance_to(anchor_pos)
	_metrics_lbl.text = ScreenWords.w("photo.steps_away_view_wide_tilt", {"dist": "%.0f" % [dist / 0.75], "fov_deg": "%.0f" % [fov_deg], "roll_deg": "%.0f" % [roll_deg], "exposure": "%.0f" % [exposure * 100.0], "vignette": "%.0f" % [vignette * 100.0]})
	var cap_hint := KeyCapKit.prompt_line(ACTION_CAPTURE, ScreenWords.w("photo.take_the_picture"))
	var hid_hint := KeyCapKit.prompt_line(ACTION_TOGGLE_HUD, ScreenWords.w("photo.hide_this_card"))
	var flt_hint := KeyCapKit.prompt_line(ACTION_FILTER_NEXT, ScreenWords.w("photo.filter_2"))
	var ext_hint := KeyCapKit.prompt_line(ACTION_EXIT, ScreenWords.w("photo.leave"))
	var says := [cap_hint, hid_hint, flt_hint, ext_hint]
	for i in says.size():
		(_acts.get_child(i) as Button).text = says[i]
	_status_lbl.text = ScreenWords.w("photo.pictures_are_kept_in_the_games") if _pictures_taken == 0 else ScreenWords.w("photo.picture_taken_it_is_in_the")


func hud_panel_visible() -> bool:
	return is_instance_valid(_hud_root) and _hud_root.visible


func all_hud_controls_upright() -> bool:
	if not is_instance_valid(_hud_root):
		return true
	return _check_upright_recursive(_hud_root)


static func _check_upright_recursive(n: Node) -> bool:
	if n is Control and not is_zero_approx((n as Control).rotation):
		return false
	for ch: Node in n.get_children():
		if not _check_upright_recursive(ch):
			return false
	return true


# ==============================================================================
# Deterministic CPU Filter Pipeline (Exact Parity with GPU Post Shader)
# ==============================================================================

## Applies any of the 4 Photo Mode filter presets + exposure + vignette deterministically
## onto a copy of `src` (returning a fresh `FORMAT_RGB8` Image without mutating `src`).
static func apply_filter_to_image(
	src: Image,
	preset_id: StringName = PRESET_NATURAL,
	p_exposure: float = 1.0,
	p_vignette: float = 0.15
) -> Image:
	if src == null or src.is_empty():
		return null
	var out := src.duplicate() as Image
	if out.get_format() != Image.FORMAT_RGB8:
		out.convert(Image.FORMAT_RGB8)
	var w := out.get_width()
	var h := out.get_height()
	var p_idx := FILTER_PRESETS.find(StringName(String(preset_id).strip_edges().to_lower()))
	if p_idx < 0:
		p_idx = 0
	var exp_v := clampf(p_exposure if is_finite(p_exposure) else 1.0, MIN_EXPOSURE, MAX_EXPOSURE)
	var vig_v := clampf(p_vignette if is_finite(p_vignette) else 0.15, MIN_VIGNETTE, MAX_VIGNETTE)

	var data := out.get_data()
	var inv_w := 1.0 / float(maxi(1, w - 1))
	var inv_h := 1.0 / float(maxi(1, h - 1))
	var inv_255 := 1.0 / 255.0

	for y in h:
		var vy := (float(y) * inv_h - 0.5) * 1.42
		var vy2 := vy * vy
		var row_off := y * w * 3
		for x in w:
			var idx := row_off + x * 3
			var r := clampf(float(data[idx]) * inv_255 * exp_v, 0.0, 1.0)
			var g := clampf(float(data[idx + 1]) * inv_255 * exp_v, 0.0, 1.0)
			var b := clampf(float(data[idx + 2]) * inv_255 * exp_v, 0.0, 1.0)

			if p_idx == 1:
				# Parchment Sepia
				var luma := 0.299 * r + 0.587 * g + 0.114 * b
				var sr := minf(1.0, r * 0.393 + g * 0.769 + b * 0.189)
				var sg := minf(1.0, r * 0.349 + g * 0.686 + b * 0.168)
				var sb := minf(1.0, r * 0.272 + g * 0.534 + b * 0.131)
				r = lerpf(luma, sr, 0.88) * 1.04
				g = lerpf(luma, sg, 0.88) * 0.99
				b = lerpf(luma, sb, 0.88) * 0.88
			elif p_idx == 2:
				# Cold Chronicle
				var luma := 0.299 * r + 0.587 * g + 0.114 * b
				var dr := lerpf(luma, r, 0.52)
				var dg := lerpf(luma, g, 0.52)
				var db := lerpf(luma, b, 0.52)
				r = dr * 0.84 + 0.01
				g = dg * 0.94 + 0.025
				b = db * 1.12 + 0.055
			elif p_idx == 3:
				# Woodcut High Contrast
				var luma := 0.299 * r + 0.587 * g + 0.114 * b
				var hc := clampf((luma - 0.5) * 1.85 + 0.5, 0.0, 1.0)
				var t := clampf((hc - 0.18) / (0.84 - 0.18), 0.0, 1.0)
				t = t * t * (3.0 - 2.0 * t)
				r = lerpf(0.08, 0.94, t)
				g = lerpf(0.07, 0.90, t)
				b = lerpf(0.06, 0.81, t)

			if vig_v > 0.0001:
				var vx := (float(x) * inv_w - 0.5) * 1.42
				var vig := clampf(1.0 - (vx * vx + vy2) * vig_v * 0.85, 0.18, 1.0)
				r *= vig
				g *= vig
				b *= vig

			data[idx] = clampi(int(round(clampf(r, 0.0, 1.0) * 255.0)), 0, 255)
			data[idx + 1] = clampi(int(round(clampf(g, 0.0, 1.0) * 255.0)), 0, 255)
			data[idx + 2] = clampi(int(round(clampf(b, 0.0, 1.0) * 255.0)), 0, 255)

	return Image.create_from_data(w, h, false, Image.FORMAT_RGB8, data)


# ==============================================================================
# Safe Sanitized PNG Export (`user://photos/`, ZERO Path Traversal!)
# ==============================================================================

## Validates and normalizes a photo filename strictly without allowing any directory traversal,
## separators, drive letters, hidden dot prefixes, control characters, or Windows device names.
static func validate_photo_filename(raw_name: String) -> Dictionary:
	var trimmed := raw_name.strip_edges()
	if trimmed == "":
		return {"ok": false, "code": "empty_filename", "filename": "", "error": "filename must not be empty"}
	if trimmed.length() > MAX_FILENAME_LEN:
		return {"ok": false, "code": "filename_too_long", "filename": "", "error": "filename exceeds %d characters" % MAX_FILENAME_LEN}
	if trimmed.find("..") >= 0 or trimmed.find("/") >= 0 or trimmed.find("\\") >= 0 or trimmed.find(":") >= 0:
		return {"ok": false, "code": "path_traversal", "filename": "", "error": "path traversal or directory separator forbidden in '%s'" % raw_name}
	if trimmed.begins_with(".") or trimmed.ends_with("."):
		return {"ok": false, "code": "invalid_filename", "filename": "", "error": "leading or trailing dot forbidden in '%s'" % raw_name}

	# Strip optional .png suffix before strict character validation
	var stem := trimmed
	if stem.to_lower().ends_with(".png"):
		stem = stem.substr(0, stem.length() - 4)
	if stem == "" or stem.find(".") >= 0:
		return {"ok": false, "code": "invalid_filename", "filename": "", "error": "invalid photo stem '%s'" % stem}
	if stem.to_lower() in RESERVED_WIN_STEMS:
		return {"ok": false, "code": "reserved_filename", "filename": "", "error": "reserved system filename '%s' forbidden" % stem}

	for i in stem.length():
		var c := stem.unicode_at(i)
		var is_alnum := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122)
		var is_safe_sym := (c == 95 or c == 45)  # '_' or '-'
		if not (is_alnum or is_safe_sym):
			return {"ok": false, "code": "invalid_characters", "filename": "", "error": "unsafe character in filename '%s'" % raw_name}

	return {"ok": true, "code": "", "filename": stem + ".png", "error": ""}


static func validate_export_dir(raw_dir: String) -> Dictionary:
	var d := raw_dir.strip_edges()
	if d == "":
		return {"ok": false, "code": "empty_dir", "dir": "", "error": "export directory must not be empty"}
	if d.find("..") >= 0 or d.find("\\") >= 0:
		return {"ok": false, "code": "path_traversal", "dir": "", "error": "path traversal forbidden in export dir '%s'" % raw_dir}
	if not d.begins_with("user://"):
		return {"ok": false, "code": "unsafe_dir_scheme", "dir": "", "error": "photo export directory must stay under user:// (got '%s')" % raw_dir}
	return {"ok": true, "code": "", "dir": d.trim_suffix("/"), "error": ""}


## Exports `src_img` (applying the active filter preset if `apply_active_filter` is true) to a
## validated PNG path under `base_dir` (default `user://photos/`). Never allows path traversal!
func export_photo(
	src_img: Image,
	raw_filename: String = "",
	base_dir: String = "",
	apply_active_filter: bool = true
) -> Dictionary:
	if src_img == null or src_img.is_empty():
		return {"ok": false, "code": "invalid_image", "path": "", "error": "cannot export null or empty image"}

	var target_dir := base_dir if base_dir != "" else export_dir
	var dir_check := validate_export_dir(target_dir)
	if not bool(dir_check["ok"]):
		return {"ok": false, "code": String(dir_check["code"]), "path": "", "error": String(dir_check["error"])}
	var clean_dir := String(dir_check["dir"])

	var clean_file := ""
	if raw_filename == "":
		_photo_seq += 1
		clean_file = "realm_photo_s%d_%04d_%s.png" % [player_slot, _photo_seq, String(filter_preset)]
	else:
		var fn_check := validate_photo_filename(raw_filename)
		if not bool(fn_check["ok"]):
			return {"ok": false, "code": String(fn_check["code"]), "path": "", "error": String(fn_check["error"])}
		clean_file = String(fn_check["filename"])

	var user_path := clean_dir.path_join(clean_file)
	var abs_dir := ProjectSettings.globalize_path(clean_dir).simplify_path()
	var abs_path := ProjectSettings.globalize_path(user_path).simplify_path()
	var norm_dir := abs_dir.replace("\\", "/")
	var norm_path := abs_path.replace("\\", "/")
	if not norm_path.begins_with(norm_dir + "/"):
		return {"ok": false, "code": "path_traversal", "path": "", "error": "resolved path escaped export root"}

	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(abs_dir):
		return {"ok": false, "code": "mkdir_failed", "path": "", "error": "cannot create photo directory (err=%d)" % mk_err}

	var out_img := apply_filter_to_image(src_img, filter_preset, exposure, vignette) if apply_active_filter else src_img
	if out_img == null or out_img.is_empty():
		return {"ok": false, "code": "filter_failed", "path": "", "error": "image filter failed"}

	var save_err := out_img.save_png(abs_path)
	if save_err != OK:
		return {"ok": false, "code": "save_failed", "path": "", "error": "save_png failed (err=%d)" % save_err}

	var receipt := {
		"ok": true,
		"code": "",
		"error": "",
		"slot": player_slot,
		"filename": clean_file,
		"user_path": user_path,
		"abs_path": abs_path,
		"preset": filter_preset,
		"width": out_img.get_width(),
		"height": out_img.get_height(),
		"exposure": snappedf(exposure, 0.001),
		"vignette": snappedf(vignette, 0.001),
	}
	photo_exported.emit(player_slot, receipt)
	return receipt


## A picture of the scene without this card in it: the card steps aside for one drawn frame.
func _take_picture() -> void:
	var card_shown := is_instance_valid(_hud_root) and _hud_root.visible
	if card_shown and DisplayServer.get_name() != "headless":
		_hud_root.visible = false
		await RenderingServer.frame_post_draw
	var r := capture_viewport_photo()
	if bool(r.get("ok", false)):
		_pictures_taken += 1
	if not is_inside_tree():
		return
	_sync_hud_visibility()
	_refresh_hud_text()


func capture_viewport_photo(raw_filename: String = "", base_dir: String = "") -> Dictionary:
	var vp := get_viewport()
	if vp == null or vp.get_texture() == null or DisplayServer.get_name() == "headless":      # without a screen the picture has no image
		return {"ok": false, "code": "no_viewport", "path": "", "error": "viewport texture unavailable"}
	var img := vp.get_texture().get_image()
	return export_photo(img, raw_filename, base_dir, true)


func state_summary() -> Dictionary:
	var pos := compute_bounded_camera_pos()
	return {
		"slot": player_slot,
		"active": active,
		"hud_hidden": hud_hidden,
		"anchor": anchor_pos,
		"camera_pos": pos,
		"anchor_distance_m": snappedf(pos.distance_to(anchor_pos), 0.001),
		"floor_clearance_m": snappedf(pos.y - sample_floor_y(pos.x, pos.z), 0.001),
		"yaw_deg": snappedf(yaw_deg, 0.01),
		"pitch_deg": snappedf(pitch_deg, 0.01),
		"orbit_radius_m": snappedf(orbit_radius_m, 0.01),
		"fov_deg": snappedf(fov_deg, 0.01),
		"roll_deg": snappedf(roll_deg, 0.01),
		"exposure": snappedf(exposure, 0.001),
		"vignette": snappedf(vignette, 0.001),
		"filter_preset": filter_preset,
		"export_dir": export_dir,
	}
