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
	if not InputMap.has_action(ACTION_TOGGLE_OVERLAY):
		var ib := InputBinder.new(true)
		var def := ib.get_action_def(String(ACTION_TOGGLE_OVERLAY))
		InputMap.add_action(ACTION_TOGGLE_OVERLAY)
		var keys: Array = def.get("default_keys", ["KEY_F12"])
		for kt_v in keys:
			var ev := InputBinder.key_token_to_event(String(kt_v))
			if ev != null:
				InputMap.action_add_event(ACTION_TOGGLE_OVERLAY, ev)
	for i in FEATURE_ACTIONS.size():
		var act := FEATURE_ACTIONS[i]
		if not InputMap.has_action(act):
			InputMap.add_action(act)
			var ev := InputBinder.key_token_to_event("KEY_F%d" % (i + 1))
			if ev != null:
				InputMap.action_add_event(act, ev)


func _process(_delta: float) -> void:
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_gpu_ms = lerpf(_gpu_ms, ms, 0.1)
	var lines := PackedStringArray(["GPU %.2f ms   %d fps" % [_gpu_ms, Engine.get_frames_per_second()]])
	var names := features.names()
	for i in names.size():
		lines.append("F%d  %s  %s" % [i + 1, "on " if features.is_enabled(names[i]) else "off", names[i]])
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
