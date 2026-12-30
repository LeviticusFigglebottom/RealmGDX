class_name OverPageLine
extends CanvasLayer
## One short line at the foot of the screen, over whatever talk, card or page is open (the HUD's own feedback line rests
## under those). It goes by itself. Per scene, no singleton.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const SECONDS := 3.5
const FOOT_DU := 40.0

var words: Label
var _panel: PanelContainer
var _left_s := 0.0


func _init() -> void:
	name = "OverPageLine"
	layer = Metrics.LAYER_WINDOW + 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_panel = PanelContainer.new()
	_panel.name = "OverPagePanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	words = Label.new()
	words.name = "OverPageWords"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(words)


func say(text: String, text_scale: float = 1.0, seconds: float = SECONDS) -> void:
	words.text = text
	_panel.theme = Art.theme("menu_gilt", text_scale)
	_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {"content": Vector4(34, 12, 34, 12)}))   # theme-lint: ok (the name of a picture)
	words.add_theme_font_size_override(&"font_size", Metrics.font(18, text_scale, Metrics.FLOOR_BODY))
	visible = true
	_left_s = seconds
	_panel.reset_size()
	var canvas := Metrics.canvas_size(get_viewport())
	var need := _panel.get_combined_minimum_size()
	_panel.position = Vector2((canvas.x - need.x) * 0.5, canvas.y - need.y - FOOT_DU).round()
	set_process(true)


func _process(dt: float) -> void:
	_left_s -= dt
	if _left_s <= 0.0:
		visible = false
		set_process(false)
