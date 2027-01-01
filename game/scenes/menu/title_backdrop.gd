extends Control
## The title screen's backdrop: views of today's game (menu_pictures.gd), taken in the real country: a town, the open country, a castle, a
## coast, a dungeon's mouth. Each start begins with another; after a journey, one of the world he last played. The eye moves a hand's breadth
## from side to side, near things against far ones (the picture knows how near everything is: <id>_near.jpg), and after a while the next view
## comes up through the last. With motion reduced nothing moves, and the views still change.
##
## Files are read on a worker; until the first is there, and where there is none at all, a plain dusk ground stands, never an empty frame.
## Behind a journey everything is let go. Per instance; no singletons; no input.

const Pictures := preload("res://scenes/menu/menu_pictures.gd")
## Where the number of the start is kept, so that the next one begins with another view.
const SEEN_FILE := "title_view.txt"
const EACH_S := 34.0
const FADE_S := 2.6
const SWAY_PERIOD_S := 38.0
## How far the eye goes to each side, metres, and how near the picture's whitest points are (menu_pictures.gd, tools: 3 m).
const SWAY_M := 0.13
## The picture stands this much larger than the screen: what the sway uncovers at its edge stays out of sight.
const GROW := 1.045
const NEAR_M := 3.0
const KEPT_ASPECT := 16.0 / 9.0
const HIDDEN_KEEP_S := 5.0
const GROUND := Color("#131722")
const SHADER := """shader_type canvas_item;
uniform sampler2D near_tex : filter_linear, repeat_disable;
uniform vec2 eye = vec2(0.0);      // metres to the right and up, times the focal length, over the nearest distance
uniform float rest = 0.12;         // nearness that stands still: the eye looks at it while it moves
uniform float grow = 1.0;
uniform vec2 cover = vec2(1.0);
void fragment() {
	vec2 uv = (UV - 0.5) * cover / grow + 0.5;
	float lay = 1.0;
	vec2 at = uv;
	for (int i = 0; i < 28; i++) {
		at = uv + eye * (lay - rest);
		if (texture(near_tex, at).r >= lay) { break; }
		lay -= 1.0 / 28.0;
	}
	COLOR = vec4(texture(TEXTURE, at).rgb, COLOR.a);
}"""

## Set before the node enters the tree. False keeps the plain ground (headless runs, `enable_backdrop` off).
var want_live := true
## 0 stops the sway (reduced motion).
var motion_scale := 1.0
## The world of the last journey (a preset's id); "" when there was none.
var last_world := "":
	set(w):
		if w == last_world:
			return
		last_world = w
		_views.clear()
		if live and _front == null:            # told before the first picture is up: begin with that world's
			_let_go()
			build_live()
var prefs_dir := ""

var live := false
var status := "plain"
var showing := ""
var _views: Array[String] = []
var _at := 0
var _start := -1                        # the number of this start, counted once
var _front: TextureRect = null
var _back: TextureRect = null
var _asked := ""                       # the view being read
var _held := 0.0
var _t := 0.0
var _torn_down := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if want_live and DisplayServer.get_name() != "headless":
		build_live()


func _exit_tree() -> void:
	teardown()


func teardown() -> void:
	if not _torn_down:
		_torn_down = true
		_let_go()


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or _torn_down or not is_inside_tree():
		return
	if not is_visible_in_tree():
		if live:
			get_tree().create_timer(HIDDEN_KEEP_S, true, false, true).timeout.connect(func() -> void:
				if live and is_inside_tree() and not is_visible_in_tree():
					_let_go()
					status = "let go behind a journey")
	elif want_live and not live and DisplayServer.get_name() != "headless":
		build_live()


func _let_go() -> void:
	live = false
	_asked = ""
	showing = ""
	for n: Node in [_front, _back]:
		if n != null and is_instance_valid(n):
			n.free()
	_front = null
	_back = null
	_held = 0.0


## True when there is a view to show; its picture comes up as soon as it is read.
func build_live() -> bool:
	if live or _torn_down:
		return live
	if _views.is_empty():
		_views = Pictures.title_views(last_world)
		_at = _start_at()
	if _views.is_empty():
		status = "plain: no picture to show"
		return false
	live = true
	status = "reading"
	_ask(_views[_at % _views.size()])
	return true


## Which view this start begins with: the next after the last start's; of his last journey's world while it has one.
func _start_at() -> int:
	var own := _views.filter(func(id: String) -> bool: return Pictures.rows().any(func(r: Dictionary) -> bool: return String(r["id"]) == id and String(r["world"]) == last_world)).size()
	var of_these := own if own > 0 else _views.size()
	if of_these <= 0 or prefs_dir == "":
		return 0
	var file := prefs_dir.path_join(SEEN_FILE)
	if _start >= 0:
		return posmod(_start, of_these)
	var n := (FileAccess.get_file_as_string(file).strip_edges().to_int() + 1) if FileAccess.file_exists(file) else 0
	_start = n
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_string(str(n))
	return posmod(n, of_these)


func _ask(id: String) -> void:
	_asked = id
	for p: String in _files(id):
		ResourceLoader.load_threaded_request(p)


static func _files(id: String) -> Array[String]:
	var out: Array[String] = [Pictures.path_of(id, true)]
	var near := Pictures.DIR + id + "_near.jpg"
	if ResourceLoader.exists(near):
		out.append(near)
	return out


func _bring_up(id: String) -> void:
	var tex: Array = _files(id).map(func(p: String) -> Resource: return ResourceLoader.load_threaded_get(p))
	if tex[0] == null:
		return
	if _back != null and is_instance_valid(_back):
		_back.free()
	_back = _front
	_front = TextureRect.new()
	_front.name = "TitleView"
	_front.texture = tex[0]
	_front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_front.stretch_mode = TextureRect.STRETCH_SCALE
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: the title's picture fills the screen
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex.size() > 1 and tex[1] != null:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = SHADER
		m.set_shader_parameter(&"near_tex", tex[1])
		_front.material = m
	else:
		_front.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_front.modulate.a = 0.0
	add_child(_front)
	_held = 0.0
	showing = id
	status = "live: " + id


## The eye's place `t` seconds in, metres to the right and up: a slow figure, never at a stop for long.
func eye_at(t: float) -> Vector2:
	return Vector2(sin(t * TAU / SWAY_PERIOD_S), 0.25 * sin(t * TAU / (SWAY_PERIOD_S * 0.61))) * SWAY_M * motion_scale


## How far that moves the nearest thing in the picture, in parts of its width and height (taken at 60 degrees: focal length 0.97 half widths).
func shift_at(t: float) -> Vector2:
	return eye_at(t) * Vector2(1.0, -KEPT_ASPECT) * 0.97 / NEAR_M * 0.5


func _process(dt: float) -> void:
	if not live or not is_visible_in_tree():
		return
	dt = clampf(dt, 0.0, 0.1)
	_t += dt
	_held += dt
	if _asked != "":
		var all_in := true
		for p: String in _files(_asked):
			var st := ResourceLoader.load_threaded_get_status(p)
			all_in = all_in and st != ResourceLoader.THREAD_LOAD_IN_PROGRESS
		if all_in:
			var id := _asked
			_asked = ""
			_bring_up(id)
	elif _held > EACH_S and _views.size() > 1:
		_at = (_at + 1) % _views.size()
		_held = 0.0
		_ask(_views[_at])
	if _front == null:
		return
	_front.modulate.a = minf(1.0, _front.modulate.a + dt / FADE_S)
	if _front.modulate.a >= 1.0 and _back != null:
		_back.free()
		_back = null
	for r: TextureRect in [_front, _back]:
		if r != null and r.material is ShaderMaterial and size.y > 1.0:
			var pic := (r.texture as Texture2D).get_size()
			var wide := (size.x / size.y) / (pic.x / pic.y)
			var m := r.material as ShaderMaterial
			m.set_shader_parameter(&"cover", Vector2(minf(1.0, wide), minf(1.0, 1.0 / wide)))
			m.set_shader_parameter(&"grow", GROW)
			m.set_shader_parameter(&"eye", shift_at(_t))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GROUND)
