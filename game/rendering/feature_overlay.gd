class_name FeatureOverlay
extends CanvasLayer
## Dev overlay: lists the render features with their F-key, on/off state and the GPU frame time.
## F1..F12 toggle features in registry order; F12 hides the overlay.

const ACTION_TOGGLE_OVERLAY := &"debug_render_overlay"
const FEATURE_ACTIONS: Array[StringName] = [
	&"debug_render_feature_1",
	&"debug_render_feature_2",
	&"debug_render_feature_3",
	&"debug_render_feature_4",
	&"debug_render_feature_5",
	&"debug_render_feature_6",
	&"debug_render_feature_7",
	&"debug_render_feature_8",
	&"debug_render_feature_9",
	&"debug_render_feature_10",
	&"debug_render_feature_11",
]

var features: RenderFeatures
var _label := Label.new()
var _gpu_ms := 0.0


func _init(registry: RenderFeatures) -> void:
	features = registry
	layer = 10
	visible = false  # F12 shows it


func _ready() -> void:
	_ensure_debug_actions()
	_label.position = Vector2(16, 14)
	_label.add_theme_font_size_override(&"font_size", 13)
	_label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_label.add_theme_constant_override(&"shadow_offset_y", 1)
	add_child(_label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


static func _ensure_debug_actions() -> void:
	PlayerController._ensure_actions()      # keys come from data/input/actions.json, nowhere else


## The key bound to feature `i`, as the player would read it (from the InputMap, so remaps show).
static func _feature_key_text(i: int) -> String:
	if i >= 0 and i < FEATURE_ACTIONS.size() and InputMap.has_action(FEATURE_ACTIONS[i]):
		for ev: InputEvent in InputMap.action_get_events(FEATURE_ACTIONS[i]):
			if ev is InputEventKey:
				return (ev as InputEventKey).as_text_physical_keycode() if (ev as InputEventKey).keycode == 0 else (ev as InputEventKey).as_text_keycode()
	return "--"


func _process(_delta: float) -> void:
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_gpu_ms = lerpf(_gpu_ms, ms, 0.1)
	var lines := PackedStringArray(["GPU %.2f ms   %d fps" % [_gpu_ms, Engine.get_frames_per_second()]])
	var names := features.names()
	for i in names.size():
		lines.append("%s  %s  %s" % [_feature_key_text(i), "on " if features.is_enabled(names[i]) else "off", names[i]])
	_label.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event == null:
		return
	if InputMap.has_action(ACTION_TOGGLE_OVERLAY) and event.is_action_pressed(ACTION_TOGGLE_OVERLAY):
		visible = not visible
		return
	if features == null:
		return
	var feature_names := features.names()
	for i in mini(FEATURE_ACTIONS.size(), feature_names.size()):
		var act := FEATURE_ACTIONS[i]
		if InputMap.has_action(act) and event.is_action_pressed(act):
			features.toggle(feature_names[i])
			return
