extends CanvasLayer
## The program's first scene: the game's name on a dark page, with a light going along the rule under it, while the
## launcher and everything that hangs on it (1,300 scripts) are read on a worker. Read as the program's first scene, they
## took the window its first twenty seconds: no picture, no answer, and Windows called it dead.
## The launcher is the same one, put in whole; this page goes when it stands. Nothing here may name a class of the game:
## one name would bring all the scripts in before the first picture (test_first_page F2).

const LAUNCHER := "res://scenes/launcher.tscn"
const WORDS := "res://ui/strings/en_ui.json"
const GROUND := Color(0.055, 0.045, 0.04)
const INK := Color(0.93, 0.87, 0.74)
const GOLD := Color(0.72, 0.55, 0.28)
const RULE_W := 420.0

var _light: ColorRect
var _rule: ColorRect
var _asked := false
var _t := 0.0


func _ready() -> void:
	layer = 1
	var ground := ColorRect.new()
	ground.color = GROUND
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 14)
	add_child(col)
	var said := _words()
	col.add_child(_line(String(said.get("menu.realm", "REALM")), "res://fonts/IMFellEnglishSC-Regular.ttf", 72, INK))
	_rule = ColorRect.new()
	_rule.color = Color(GOLD, 0.35)
	_rule.custom_minimum_size = Vector2(RULE_W, 2)
	_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rule.clip_contents = true
	col.add_child(_rule)
	_light = ColorRect.new()
	_light.color = GOLD
	_light.size = Vector2(90, 2)
	_rule.add_child(_light)
	col.add_child(_line(String(said.get("menu.a_realm_that_remembers_what", "")), "res://fonts/EBGaramond-Italic.ttf", 20, Color(INK, 0.7)))


func _line(words: String, font: String, px: int, ink: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", load(font) as Font)
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", ink)
	return l


static func _words() -> Dictionary:
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORDS))
	if all is Dictionary and (all as Dictionary).get("strings") is Dictionary:
		all = (all as Dictionary)["strings"]
	return all if all is Dictionary else {}


func _process(dt: float) -> void:
	_t += minf(dt, 0.05)
	_light.position.x = (RULE_W + 90.0) * fposmod(_t * 0.45, 1.0) - 90.0
	if not _asked:
		if Engine.get_process_frames() < 3:          # the page is seen before the reading begins
			return
		_asked = true
		if ResourceLoader.load_threaded_request(LAUNCHER, "PackedScene", true) != OK:
			_go(load(LAUNCHER) as PackedScene)
		return
	match ResourceLoader.load_threaded_get_status(LAUNCHER):
		ResourceLoader.THREAD_LOAD_LOADED:
			_go(ResourceLoader.load_threaded_get(LAUNCHER) as PackedScene)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_go(load(LAUNCHER) as PackedScene)       # once more in the plain way: what is wrong with it is said there


## The launcher takes this page's place as the tree's scene; the page lies over it until the menu has been drawn once.
func _go(pack: PackedScene) -> void:
	set_process(false)
	if pack == null:
		push_error("the launcher could not be read: %s" % LAUNCHER)
		get_tree().quit(1)
		return
	var tree := get_tree()
	var launcher := pack.instantiate()
	tree.root.add_child(launcher)
	tree.current_scene = launcher
	await tree.process_frame
	await tree.process_frame
	queue_free()
