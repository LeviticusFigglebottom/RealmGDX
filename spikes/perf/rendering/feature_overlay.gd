class_name FeatureOverlay
extends CanvasLayer
## Dev overlay: lists the render features with their F-key, on/off state and the GPU frame time.
## F1..F12 toggle features in registry order; F12 hides the overlay.

var features: RenderFeatures
var _label := Label.new()
var _gpu_ms := 0.0


func _init(registry: RenderFeatures) -> void:
	features = registry
	layer = 10
	visible = false  # F12 shows it


func _ready() -> void:
	_label.position = Vector2(16, 14)
	_label.add_theme_font_size_override(&"font_size", 13)
	_label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_label.add_theme_constant_override(&"shadow_offset_y", 1)
	add_child(_label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(_delta: float) -> void:
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_gpu_ms = lerpf(_gpu_ms, ms, 0.1)
	var lines := PackedStringArray(["GPU %.2f ms   %d fps" % [_gpu_ms, Engine.get_frames_per_second()]])
	var names := features.names()
	for i in names.size():
		lines.append("F%d  %s  %s" % [i + 1, "on " if features.is_enabled(names[i]) else "off", names[i]])
	_label.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k == KEY_F12:
			visible = not visible
		elif k >= KEY_F1 and k <= KEY_F11:
			var i := k - KEY_F1
			if i < features.names().size():
				features.toggle(features.names()[i])
