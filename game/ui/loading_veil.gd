class_name LoadingVeil
extends CanvasLayer
## P1 perf: the loading card the launcher shows over every world swap (owner playtest 12-16: "it lagged really long
## on world load / entering tavern"). The player never sees a frozen game frame: the card is drawn before the load
## blocks, and it fades off once the new place has drawn its first frames.
##
## Regal register (UI_STYLE.md section 1.1, menu_gilt colours): a dark ground with a soft vignette, the place's name
## in IM Fell English SC between two fine gilt rules, a line in EB Garamond italic (what the door or the road is
## like, or a tip), and a progress line (gilt) under it. While the card is up it swallows input, so keys pressed
## during a long load never reach the new scene (nothing opens twice or stacks).
##
## Per launcher (no singleton). No RNG: the tip is picked by a counter.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const UiArtT := preload("res://ui/kit/ui_art.gd")
const LAYER := 120
const FADE_IN_S := 0.18
const FADE_OUT_S := 0.45
## A swap that blocks shorter than this (a parked valley coming back) gets a short fade instead of the full card.
const SHORT_LOAD_MS := 1000
## P1 perf: while a load blocks the main thread, `pump_frame` (LoadTrace.pump) draws the card at most this often, and
## lets the window manager in at most every PUMP_EVENTS_MS (so Windows never greys the window as "not responding").
const PUMP_MS := 50
const PUMP_EVENTS_MS := 250
## The rule fills along 1 - e^(-t / PROGRESS_TAU_MS) up to PROGRESS_CAP until the caller sets a step (set_progress).
const PROGRESS_TAU_MS := 9000.0
const PROGRESS_CAP := 0.92
const GLINT_PERIOD_MS := 1800.0
## Headlines (set_headlines) follow one another this often, each fading in and out over HEADLINE_FADE_MS.
const HEADLINE_MS := 2600.0
const HEADLINE_FADE_MS := 350.0
const HEADLINES_MAX := 5
## How much of the ground's dark lies over the picture of the land ahead: the words stay as easy to read as on the plain card.
const PICTURE_SHADE := 0.62

const TIPS: Array[String] = [
	"loading.the_flagons_door_is_always_open",
	"loading.opens_the_wayposts_carriage",
	"loading.the_valley_keeps_its_own_hours",
	"loading.people_remember_who_helped_them",
	"loading.a_rest_at_the_tavern_passes_the",
	"loading.roads_are_safer_than_woods_and",
	"loading.the_notice_board_in_the_square",
	"loading.opens_the_menu_and_its_settings",
]

var _root: Control
var _ground: ColorRect
var _view: TextureRect                 # the land he goes to (set_picture), dim behind the words
var _shade: ColorRect
var _vignette: TextureRect
var _title: Label
var _line: Label
var _place: Label
var _doing: Label                      # what is being built just now, under the rule (tell)
var _bar_back: ColorRect
var _bar_fill: ColorRect
var _bar_glint: TextureRect
var _rule_top: ColorRect
var _rule_bottom: ColorRect
var _head_box: Control
var _heads: Array[Label] = []          # one label a headline, all laid out before the load blocks; only their alpha moves
var _head_n := 0
var _heads_at_ms := 0
var _tween: Tween
var _tip_i := 0
var _up := false
var _shown_at_ms := 0
var _progress := 0.0
var _last_pump_ms := 0
var _last_events_ms := 0
var _3d_was_disabled := false
var _3d_off := false
## How many times the card was raised, and the input events it swallowed (tests and door_perf read them).
var raised := 0
var swallowed := 0
## Frames the card drew from inside a blocking load (pump_frame), all raises.
var pumped := 0
## The longest the card stood still between two of them since it was raised, ms.
var longest_still_ms := 0
## Tools only: when set, every 20th pumped frame is saved here as pump_<n>.png (door_perf shots=1).
var pump_capture_dir := ""


func _init() -> void:
	name = "LoadingVeil"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_build()
	visible = false


func _build() -> void:
	var pal: Dictionary = UiArtT.palette("menu_gilt")
	_root = Control.new()
	_root.name = "VeilRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_ground = ColorRect.new()
	_ground.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: the loading veil hides the whole screen while a place loads
	_ground.color = (pal["ground"] as Color).darkened(0.35)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ground)
	_view = TextureRect.new()
	_view.name = "LandAhead"
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: the loading veil hides the whole screen while a place loads
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.visible = false
	_root.add_child(_view)
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: the loading veil hides the whole screen while a place loads
	_shade.color = Color(pal["ground"] as Color, PICTURE_SHADE)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	_root.add_child(_shade)
	# A warm glow in the middle falling to near black at the edges (lamplight on a dark wall).
	var g := Gradient.new()
	g.set_color(0, Color(0.42, 0.20, 0.10, 0.55))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 256
	gt.height = 256
	_vignette = TextureRect.new()
	_vignette.texture = gt
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_vignette)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 14)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(col)
	_place = _label(UiArtT.FONT_BODY_ITALIC, 22, pal["muted"] as Color)
	col.add_child(_place)
	_rule_top = _rule(pal["accent"] as Color)
	col.add_child(_rule_top)
	_title = _label(UiArtT.FONT_TITLE, 54, pal["ink"] as Color)
	col.add_child(_title)
	_rule_bottom = _rule(pal["accent"] as Color)
	col.add_child(_rule_bottom)
	_line = _label(UiArtT.FONT_BODY_ITALIC, 26, pal["ink"] as Color)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(760, 0)
	col.add_child(_line)
	var bar_box := CenterContainer.new()
	bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_box.custom_minimum_size = Vector2(0, 26)
	col.add_child(bar_box)
	_bar_back = ColorRect.new()
	_bar_back.custom_minimum_size = Vector2(420, 2)
	_bar_back.color = Color(pal["accent"] as Color, 0.22)
	_bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_box.add_child(_bar_back)
	_bar_fill = ColorRect.new()
	_bar_fill.color = pal["accent"] as Color
	_bar_fill.size = Vector2(_bar_back.custom_minimum_size.x, 2)
	_bar_fill.position = Vector2(-_bar_fill.size.x, 0.0)   # progress slides the fill in from the left (_fill_to)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_back.add_child(_bar_fill)
	# A soft glint of lamplight that travels along the rule while the place is made (it moves even while the load
	# blocks: pump_frame).
	var gg := Gradient.new()
	gg.set_color(0, Color(1.0, 0.93, 0.74, 0.0))
	gg.add_point(0.5, Color(1.0, 0.93, 0.74, 0.9))
	gg.set_color(gg.get_point_count() - 1, Color(1.0, 0.93, 0.74, 0.0))
	var gtx := GradientTexture2D.new()
	gtx.gradient = gg
	gtx.width = 64
	gtx.height = 1
	_bar_glint = TextureRect.new()
	_bar_glint.texture = gtx
	_bar_glint.stretch_mode = TextureRect.STRETCH_SCALE
	_bar_glint.size = Vector2(72, 3)
	_bar_glint.position = Vector2(-72, -0.5)
	_bar_glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_back.add_child(_bar_glint)
	_bar_back.clip_contents = true
	_head_box = Control.new()
	_head_box.name = "Headlines"
	_head_box.custom_minimum_size = Vector2(760, 64)
	_head_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_head_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_box.visible = false
	col.add_child(_head_box)
	for i in HEADLINES_MAX:
		var l := _label(UiArtT.FONT_BODY_ITALIC, 22, pal["muted"] as Color)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.modulate.a = 0.0
		_head_box.add_child(l)
		_heads.append(l)
	_doing = _label(UiArtT.FONT_BODY_ITALIC, 20, pal["muted"] as Color)
	_doing.custom_minimum_size = Vector2(760, 26)      # its room is kept, so nothing on the card moves when it speaks
	col.add_child(_doing)


func _label(font_path: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", load(font_path) as Font)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _rule(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(360, 1)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.color = Color(c, 0.75)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The player's text size (accessibility.text_size). The title is large as it is; the lines under it follow, up to
## what the card's width holds.
func set_text_scale(v: float) -> void:
	if _line == null:
		return
	var k := clampf(v, 0.85, 1.75)
	_line.add_theme_font_size_override(&"font_size", roundi(26.0 * minf(k, 1.35)))
	_place.add_theme_font_size_override(&"font_size", roundi(22.0 * minf(k, 1.5)))


## The next tip (a fixed rotation, no RNG).
## The tips under the place's name: the theme's own (`card.tips`, "|" between them), else the game's.
static func tips() -> PackedStringArray:
	var own := ThemeData.word("card.tips", "")
	return own.split("|") if own != "" else PackedStringArray(ScreenWords.said(TIPS))


func next_tip() -> String:
	var said := tips()
	var t := said[_tip_i % said.size()]
	_tip_i += 1
	return InputPrompt.fill(t)   # "[@interact]" reads as the key or pad button the player has now


## Raises the card: `title` the place, `line` a sentence under it ("" = the next tip), `place` a small line above it
## (the settlement and the hour). The caller waits `await veil.drawn()` before it starts a load that blocks.
func raise(title: String, line: String = "", place: String = "", progress: float = 0.0) -> void:
	_title.text = title
	_line.text = InputPrompt.fill(line) if line != "" else next_tip()
	_place.text = place
	_place.visible = place != ""
	set_picture(null)
	set_headlines(PackedStringArray())
	tell("")
	set_progress(progress)
	raised += 1
	longest_still_ms = 0
	if not _up:
		_held_before = InputMap.get_actions().filter(func(a: StringName) -> bool: return Input.is_action_pressed(a))
	_up = true
	_shown_at_ms = Time.get_ticks_msec()
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_root.modulate.a = 1.0 if DisplayServer.get_name() == "headless" else maxf(_root.modulate.a, 0.0)
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 1.0, FADE_IN_S)


## The land he goes to, dim behind the words; null: the plain ground. Called after raise(), before the load blocks.
func set_picture(view: Texture2D) -> void:
	if _view == null:
		return
	_view.texture = view
	_view.visible = view != null
	_shade.visible = view != null
	_vignette.visible = view == null


## Lines that follow one another under the rule while the card is up (a new journey: what happened in this world before
## him, HistoryHeadlines). Called after raise(), before the load blocks: the words are laid out now, and later only
## alpha changes, which reaches the renderer without a process frame.
func set_headlines(texts: PackedStringArray) -> void:
	_head_n = mini(texts.size(), HEADLINES_MAX)
	_heads_at_ms = Time.get_ticks_msec()
	if _head_box == null:
		return
	_head_box.visible = _head_n > 0
	for i in _heads.size():
		_heads[i].text = texts[i] if i < _head_n else ""
	_show_headline(0.0)


## The headline of `t` ms since they were set; the last is followed by the first.
func _show_headline(t: float) -> void:
	if _head_n <= 0:
		return
	var at := int(t / HEADLINE_MS) % _head_n
	var u := fmod(t, HEADLINE_MS)
	for i in _heads.size():
		_heads[i].modulate.a = clampf(minf(u, HEADLINE_MS - u) / HEADLINE_FADE_MS, 0.0, 1.0) if i == at else 0.0


## The headline that can be read now ("" none).
func headline_now() -> String:
	for i in _head_n:
		if _heads[i].modulate.a > 0.5:
			return _heads[i].text
	return ""


## Waits until the card is fully opaque and has been drawn (headless: two frames).
func drawn() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if DisplayServer.get_name() != "headless":
		var end := Time.get_ticks_msec() + int(FADE_IN_S * 1000.0) + 400
		while _root.modulate.a < 0.999 and Time.get_ticks_msec() < end:
			await tree.process_frame
		_root.modulate.a = 1.0
	await tree.process_frame
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_hide_3d(true)
		_last_pump_ms = Time.get_ticks_msec()


## What is being built just now ("" for nothing to say).
func tell(what: String) -> void:
	if _doing.text != what:
		_doing.text = what


## A known step of the load (0..1): the rule never goes back, and the timed creep (_animate) starts from here.
func set_progress(p: float) -> void:
	_progress = clampf(p, 0.0, 1.0) if not _up else maxf(_progress, clampf(p, 0.0, 1.0))
	_fill_to(_progress)


## The rule filled to `p`: the full-width fill slides in from the left, clipped by the rule. A Control's position
## reaches the renderer at once (its scale and size wait for a process frame, which a blocking load never gives).
func _fill_to(p: float) -> void:
	if _bar_fill != null:
		_bar_fill.position = Vector2(-_bar_fill.size.x * (1.0 - clampf(p, 0.0, 1.0)), 0.0)


## The card's motion at `now_ms`: the rule creeps on with the time the card has been up, and the glint travels.
## Only transforms and modulates change, which reach the renderer without a process frame (pump_frame).
func _animate(now_ms: int) -> void:
	if _bar_fill == null:
		return
	var t := float(now_ms - _shown_at_ms)
	var creep := PROGRESS_CAP * (1.0 - exp(-t / PROGRESS_TAU_MS))
	_fill_to(maxf(_progress, creep))
	_show_headline(float(now_ms - _heads_at_ms))
	var w := _bar_back.custom_minimum_size.x
	var u := fmod(t, GLINT_PERIOD_MS) / GLINT_PERIOD_MS
	_bar_glint.position = Vector2(-_bar_glint.size.x + u * (w + _bar_glint.size.x * 2.0), -0.5)


func _process(_delta: float) -> void:
	if _up:
		_animate(Time.get_ticks_msec())


## P1 perf (LoadTrace.pump): called from inside a load that blocks the main thread. At most every PUMP_MS it moves
## the card on and draws one frame of it (RenderingServer.force_draw; the 3D world is not drawn while the card is
## opaque, so a pumped frame costs about a millisecond), and at most every PUMP_EVENTS_MS it lets the window manager
## in. Input that arrives is swallowed by _input as usual. No-op when the card is down or headless.
func pump_frame() -> void:
	if not _up or not _3d_off or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var now := Time.get_ticks_msec()
	if now - _last_pump_ms < PUMP_MS:
		return
	longest_still_ms = maxi(longest_still_ms, now - _last_pump_ms)
	_last_pump_ms = now
	if now - _last_events_ms >= PUMP_EVENTS_MS:
		_last_events_ms = now
		DisplayServer.process_events()
	_animate(now)
	RenderingServer.force_draw(true, float(PUMP_MS) / 1000.0)
	pumped += 1
	if pump_capture_dir != "" and pumped % 20 == 1:
		get_viewport().get_texture().get_image().save_png("%s/pump_%03d.png" % [pump_capture_dir, pumped])


## The 3D world drawn behind the card (`on`) or not, during a load (RealmLauncher's inn pipeline warm-up).
func show_3d(on: bool) -> void:
	_hide_3d(not on)


## The 3D world is not drawn while the card hides it (pumped frames stay cheap; the new place's half-built scene is
## never rendered). It comes back before the hold frames of lower(), so those warm the new place's pipelines.
func _hide_3d(on: bool) -> void:
	var vp := get_viewport()
	if vp == null or on == _3d_off:
		return
	if on:
		_3d_was_disabled = vp.disable_3d
		vp.disable_3d = true
	else:
		vp.disable_3d = _3d_was_disabled
	_3d_off = on


func is_up() -> bool:
	return _up


## Lowers the card after `hold_frames` drawn frames of the new place (its first frames carry the pipeline and shadow
## warm-up) and the pipeline sweep (prewarm_pipelines), then fades it off. Input pressed while it was up is dropped.
func lower(hold_frames: int = 3) -> void:
	if not _up:
		_hide_3d(false)
		return
	var mine := raised
	set_progress(1.0)
	_hide_3d(false)
	if is_inside_tree():
		# P1 perf (round five): the sweep's own frames are drawn frames of the new place too, so one hold frame is
		# enough before it (three, then eight sweep frames, kept the card up about 0.2 s longer at the door).
		for i in (mini(hold_frames, 1) if sweep_on_lower else hold_frames):
			await get_tree().process_frame
		if sweep_on_lower:
			for n: Node in get_tree().get_nodes_in_group(&"first_looks"):      # what can appear suddenly there (FirstLooks): once a journey
				await n.call(&"draw_once")
			await prewarm_pipelines()
	if raised != mine:
		return                    # another place is being loaded behind the card already: its own lower() takes it down (the world stayed grey)
	Input.flush_buffered_events()
	_release_held_actions()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_root.modulate.a = 0.0
		_finish_lower()
		return
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 0.0, FADE_OUT_S)
	_tween.tween_callback(_finish_lower)
	_up = false


## P1 perf: the pipelines a place needs are compiled while the card still hides it. A camera like the player's, at the
## same spot, turns through SWEEP_HEADINGS headings (and looks a little down and up), one drawn frame each, so every
## material, mesh format and light around the player is drawn once; it holds a heading while the renderer is still
## compiling pipelines at draw time (Performance PIPELINE_COMPILATIONS_DRAW rising), up to SWEEP_MAX_FRAMES frames in
## all. The player's camera is current again before the card fades. Returns the pipelines compiled.
const SWEEP_HEADINGS := 8
const SWEEP_MAX_FRAMES := 40
const SWEEP_ORDER: Array[int] = [0, 4, 2, 6, 1, 5, 3, 7]
const SWEEP_MIN_HEADINGS := 4
var sweep_on_lower := true
## The last sweep: frames drawn, pipelines compiled at draw time, ms (door_perf reads it).
var last_sweep := {}


func prewarm_pipelines() -> int:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null or DisplayServer.get_name() == "headless" or not cam.is_inside_tree():
		last_sweep = {"frames": 0, "draw_compiles": 0, "ms": 0}
		return 0
	var t0 := Time.get_ticks_msec()
	var d0 := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
	var sc := Camera3D.new()
	sc.name = "VeilPipelineSweep"
	sc.fov = cam.fov
	sc.near = cam.near
	sc.far = cam.far
	sc.cull_mask = cam.cull_mask
	sc.environment = cam.environment
	sc.attributes = cam.attributes
	sc.compositor = cam.compositor
	sc.projection = cam.projection
	sc.size = cam.size
	add_child(sc)
	sc.global_transform = cam.global_transform
	var pos := cam.global_position
	var fwd := -cam.global_basis.z
	var yaw0 := atan2(fwd.x, fwd.z)
	sc.make_current()
	var frames := 0
	var tree := get_tree()
	var per: Array[String] = []          # each frame: ms, process ms, physics ms (door_perf reads them)
	var tf := Time.get_ticks_usec()
	for i in SWEEP_HEADINGS:
		# P1 perf (round five): the four quarters first (0, 180, 90, 270 degrees, then the diagonals); a place whose
		# first SWEEP_MIN_HEADINGS headings compiled nothing new (a parked or prebuilt place) stops there.
		if i >= SWEEP_MIN_HEADINGS and int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)) == d0:
			break
		var h: int = SWEEP_ORDER[i] if i < SWEEP_ORDER.size() else i
		var yaw := yaw0 + TAU * float(h) / float(SWEEP_HEADINGS)
		var pitch := -0.25 if i % 2 == 0 else 0.1
		sc.look_at_from_position(pos, pos + Vector3(sin(yaw), pitch, cos(yaw)), Vector3.UP)
		while frames < SWEEP_MAX_FRAMES:
			var before := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
			await RenderingServer.frame_post_draw
			frames += 1
			var now := Time.get_ticks_usec()
			per.append("%d/%d/%d" % [(now - tf) / 1000, int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
				int(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)])
			tf = now
			if int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)) == before:
				break
		if frames >= SWEEP_MAX_FRAMES:
			break
	if is_instance_valid(cam) and cam.is_inside_tree():
		cam.make_current()
	sc.queue_free()
	await tree.process_frame
	var n := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)) - d0
	last_sweep = {"frames": frames, "draw_compiles": n, "ms": Time.get_ticks_msec() - t0, "per_frame": per}
	return n


func _finish_lower() -> void:
	_up = false
	if _root.modulate.a <= 0.001:
		visible = false


## Actions held only because their press arrived during the load are let go (no walking off, no menu toggle). What he
## held before the card and holds still stays pressed: a rider who keeps his key down rides on when it goes.
var _held_before: Array = []


func _release_held_actions() -> void:
	for a: StringName in InputMap.get_actions():
		if String(a).begins_with("ui_") or a in _held_before:
			continue
		if Input.is_action_pressed(a):
			Input.action_release(a)


func _input(event: InputEvent) -> void:
	if _up and not (event is InputEventMouseMotion):
		swallowed += 1
		get_viewport().set_input_as_handled()


## The milliseconds the card has been up (0 when down).
func up_ms() -> int:
	return Time.get_ticks_msec() - _shown_at_ms if _up else 0
