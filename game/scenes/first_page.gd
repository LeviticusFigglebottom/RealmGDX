extends CanvasLayer
## The program's first scene: the game's name on a dark page, with a light going along the rule under it, while the
## launcher and everything that hangs on it (1,300 scripts) are read on a worker. Read as the program's first scene, they
## took the window its first twenty seconds: no picture, no answer, and Windows called it dead.
## The launcher is the same one, put in whole; this page goes when it stands. Nothing here may name a class of the game:
## one name would bring all the scripts in before the first picture (test_first_page F2).

const LAUNCHER := "res://scenes/launcher.tscn"
const ALL_STAND := "res://core/workers_end.gd"
const WORDS := "res://ui/strings/en_ui.json"
## The package's build writes one word into the pack and the same into the data folder beside the game (build_windows_release.ps1). A new build
## unpacked over an old one, or half of one, has two: the game would fall on it later without a word. From source there is none.
const STAMP := "data_stamp.txt"
const GROUND := Color(0.055, 0.045, 0.04)
const INK := Color(0.93, 0.87, 0.74)
const GOLD := Color(0.72, 0.55, 0.28)
const RULE_W := 420.0

var _light: ColorRect
var _rule: ColorRect
var _asked := false
var _t := 0.0
var pack_stamp := "res://" + STAMP
var data_dir := ""             # (a test's own)
var refused := false           # the data folder is another build's: said on the page, and nothing is read
var _stands := 0               # the launcher is in: pictures of it this page has lain over


func _ready() -> void:
	get_tree().auto_accept_quit = false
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
	col.add_child(_line(String(said.get("menu.realm", "REALM")), "res://fonts/IMFellEnglishSC-Regular.ttf", 72, INK))      # l10n: ok (the words come from the table; this stands only if the table cannot be read)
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
	refused = not _data_fits()
	if refused:
		_rule.hide()
		var why := String(said.get("menu.another_data_folder", "The data folder belongs to another version of the game."))      # l10n: ok (as above)
		col.add_child(_line(why, "res://fonts/EBGaramond-Italic.ttf", 26, INK))
		printerr("FIRST PAGE: ", why)
		if DisplayServer.get_name() == "headless":
			get_tree().quit(1)


func _data_fits() -> bool:
	if not FileAccess.file_exists(pack_stamp) or (data_dir == "" and OS.get_environment("REALM_DATA_DIR") != ""):
		return true
	var dir := data_dir if data_dir != "" else OS.get_executable_path().get_base_dir().path_join("data")
	var at := dir.path_join(STAMP)
	return FileAccess.file_exists(at) and FileAccess.get_file_as_string(at).strip_edges() == FileAccess.get_file_as_string(pack_stamp).strip_edges()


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


## The window closed while the game is read: the program ends there and then. The engine's own way out tears the scripts down under the
## worker that reads them, and falls (0xC0000005); nothing is open yet that could be lost: no journey, no settings, no save.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _stands == 0:
		OS.kill(OS.get_process_id())


## Every other way out (the program told to end, its frame limit reached): the reading is waited for first, for the same reason.
func _exit_tree() -> void:
	if not _asked or _stands > 0:
		return
	if ResourceLoader.load_threaded_get_status(LAUNCHER) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		ResourceLoader.load_threaded_get(LAUNCHER)
	(load(ALL_STAND) as GDScript).call(&"wait_for_all")      # the scene is there, and its last worker still has something in hand


func _process(dt: float) -> void:
	if _stands > 0:
		_stands += 1
		if _stands > 3:
			queue_free()
		return
	if refused:
		if Input.is_action_just_pressed(&"ui_cancel") or Input.is_action_just_pressed(&"ui_accept"):
			get_tree().quit(1)
		return
	_t += minf(dt, 0.05)
	_light.position.x = (RULE_W + 90.0) * fposmod(_t * 0.45, 1.0) - 90.0
	if not _asked:
		_asked = Engine.get_process_frames() > 2         # the page is seen before the reading begins
		if _asked and ResourceLoader.load_threaded_request(LAUNCHER, "PackedScene", true) != OK:
			_go(load(LAUNCHER) as PackedScene)
		return
	match ResourceLoader.load_threaded_get_status(LAUNCHER):
		ResourceLoader.THREAD_LOAD_LOADED:
			_go(ResourceLoader.load_threaded_get(LAUNCHER) as PackedScene)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_go(load(LAUNCHER) as PackedScene)       # once more in the plain way: what is wrong with it is said there


## The launcher takes this page's place as the tree's scene; the page lies over it until the menu has been drawn once.
func _go(pack: PackedScene) -> void:
	_stands = 1
	get_tree().auto_accept_quit = true
	if pack == null:
		push_error("the launcher could not be read: %s" % LAUNCHER)
		get_tree().quit(1)
		return
	var tree := get_tree()
	var launcher := pack.instantiate()
	tree.root.add_child(launcher)
	tree.current_scene = launcher
