extends Control
## Chronicle watch mode (M1 Track S). Map with biomes, provinces and coloured realm borders,
## settlements sized by population, armies/caravans, an event ticker, speed control
## (pause / 1x / fast), preset + seed pickers and a jump-to-year control.
##
## Capture mode (windowed; headless cannot render):
##   godot --path spikes/chronicle_view --fixed-fps 60 -- --capture=<dir> [--preset=old_empire]
##         [--seeds=1,2,3] [--years=0,50,100]

const MAP_PX := 860
const SPEEDS := {"pause": 0, "1x": 1, "fast": 30}       # game days per frame

var data_dir := ""
var ch: Object
var speed := 1
var map_tex: ImageTexture
var settlements: Array = []
var realms: Array = []
var parties: Array = []
var realm_color := {}
var ev_cursor := 0
var ticker_lines: Array[String] = []
var last_border_tick := -1
var world_vox := 1

var map_rect: TextureRect
var overlay: Control
var year_label: Label
var info_label: Label
var preset_pick: OptionButton
var seed_box: SpinBox
var jump_box: SpinBox
var ticker: RichTextLabel
var realm_list: RichTextLabel
var speed_buttons := {}

func _ready() -> void:
	data_dir = ProjectSettings.globalize_path("res://").path_join("../../data/config").simplify_path()
	_build_ui()
	var args := _user_args()
	if args.has("capture"):
		await _capture(args)
		get_tree().quit()
		return
	_new_world()

func _user_args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		var s: String = a.trim_prefix("--")
		var eq := s.find("=")
		if eq >= 0:
			d[s.substr(0, eq)] = s.substr(eq + 1)
		else:
			d[s] = "1"
	return d

# ------------------------------------------------------------------ UI
func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.09, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	map_rect = TextureRect.new()
	map_rect.position = Vector2(20, 20)
	map_rect.size = Vector2(MAP_PX, MAP_PX)
	map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(map_rect)
	overlay = Control.new()
	overlay.position = map_rect.position
	overlay.size = map_rect.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.clip_contents = true
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)

	var panel := VBoxContainer.new()
	panel.position = Vector2(MAP_PX + 40, 20)
	panel.size = Vector2(1440 - MAP_PX - 60, 860)
	panel.add_theme_constant_override("separation", 6)
	add_child(panel)

	year_label = Label.new()
	year_label.add_theme_font_size_override("font_size", 30)
	panel.add_child(year_label)
	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 13)
	info_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	panel.add_child(info_label)

	var row1 := HBoxContainer.new()
	panel.add_child(row1)
	preset_pick = OptionButton.new()
	for f in DirAccess.get_files_at(data_dir.path_join("presets")):
		if f.ends_with(".json"):
			preset_pick.add_item(f.get_basename())
	for i in preset_pick.item_count:
		if preset_pick.get_item_text(i) == "old_empire":
			preset_pick.select(i)
	row1.add_child(preset_pick)
	var sl := Label.new(); sl.text = " seed"; row1.add_child(sl)
	seed_box = SpinBox.new(); seed_box.min_value = 1; seed_box.max_value = 999999; seed_box.value = 1
	row1.add_child(seed_box)
	var gen := Button.new(); gen.text = "New world"; gen.pressed.connect(_new_world); row1.add_child(gen)

	var row2 := HBoxContainer.new()
	panel.add_child(row2)
	for k in ["pause", "1x", "fast"]:
		var b := Button.new()
		b.text = k
		b.toggle_mode = true
		b.pressed.connect(_set_speed.bind(k))
		row2.add_child(b)
		speed_buttons[k] = b
	var jl := Label.new(); jl.text = "   jump to year"; row2.add_child(jl)
	jump_box = SpinBox.new(); jump_box.min_value = 0; jump_box.max_value = 2000; jump_box.value = 50
	row2.add_child(jump_box)
	var jb := Button.new(); jb.text = "Go"; jb.pressed.connect(func(): _jump(int(jump_box.value))); row2.add_child(jb)

	realm_list = RichTextLabel.new()
	realm_list.bbcode_enabled = true
	realm_list.custom_minimum_size = Vector2(0, 250)
	realm_list.add_theme_font_size_override("normal_font_size", 12)
	panel.add_child(realm_list)

	var tl := Label.new(); tl.text = "Chronicle"; tl.add_theme_font_size_override("font_size", 16)
	panel.add_child(tl)
	ticker = RichTextLabel.new()
	ticker.bbcode_enabled = true
	ticker.scroll_following = true
	ticker.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ticker.add_theme_font_size_override("normal_font_size", 12)
	panel.add_child(ticker)
	_set_speed("1x")

func _set_speed(k: String) -> void:
	speed = SPEEDS[k]
	for n in speed_buttons:
		speed_buttons[n].button_pressed = n == k

# ------------------------------------------------------------------ world
func _new_world(preset := "", seed := -1) -> bool:
	if preset == "":
		preset = preset_pick.get_item_text(preset_pick.selected)
	if seed < 0:
		seed = int(seed_box.value)
	ch = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	if not ch.create(data_dir.path_join("presets/%s.json" % preset), seed, data_dir.path_join("schema.json")):
		push_error("chronicle: " + ch.get_error())
		return false
	world_vox = max(1, ch.world_size_vox())
	ev_cursor = 0
	ticker_lines.clear()
	ticker.clear()
	last_border_tick = -1
	_refresh(true)
	return true

func _jump(year: int) -> void:
	if ch == null:
		return
	if year * 518400 < ch.get_tick():          # TICKS_PER_YEAR: going back = regenerate and replay
		_new_world()
	ch.run_to_tick(year * 518400)
	_refresh(true)

func _process(_dt: float) -> void:
	if ch == null or speed == 0 or _user_args().has("capture"):
		return
	ch.advance_days(speed)
	_refresh(false)

func _refresh(force: bool) -> void:
	var tick: int = ch.get_tick()
	# The map raster only changes when borders change: re-render at most once a game month.
	if force or last_border_tick < 0 or tick - last_border_tick >= 43200:
		map_tex = ImageTexture.create_from_image(ch.render_map(0))
		map_rect.texture = map_tex
		last_border_tick = tick
		realms = ch.get_realms()
		realm_color.clear()
		for r in realms:
			realm_color[r.id] = r.color
		_update_realms()
	settlements = ch.get_settlements()
	parties = ch.get_parties()
	var s: Dictionary = ch.get_summary()
	year_label.text = "Year %d   (%s)" % [ch.get_year(), ch.get_date()]
	info_label.text = "%s   seed %d   pop %d   realms %d   notables %d (%d promoted)   events %d" % [
		preset_pick.get_item_text(preset_pick.selected), ch.get_seed(), s.population, s.realms, s.notables, s.promoted, s.events]
	for e in ch.events_since(ev_cursor, 0.45, true):
		var col := _event_color(String(e.text))
		ticker_lines.append("[color=#8a8a96]%s[/color] [color=%s]%s[/color]" % [e.date, col, String(e.text).strip_edges()])
	ev_cursor = ch.event_count()
	if ticker_lines.size() > 400:
		ticker_lines = ticker_lines.slice(ticker_lines.size() - 400)
	ticker.text = "\n".join(ticker_lines.slice(max(0, ticker_lines.size() - 60)))
	overlay.queue_redraw()

func _event_color(t: String) -> String:
	if t.begins_with("WAR") or t.begins_with("BATTLE") or t.begins_with("CAPTURE") or t.begins_with("SACK") or t.begins_with("FALL"):
		return "#ff8a7a"
	if t.begins_with("MUTINY") or t.begins_with("PLOT") or t.begins_with("GALLOWS") or t.begins_with("CRISIS"):
		return "#e0a0ff"
	if t.begins_with("FIRE") or t.begins_with("BURNED") or t.begins_with("FIREBREAK"):
		return "#ffb347"
	if t.begins_with("PEACE") or t.begins_with("PACT") or t.begins_with("MARRIAGE") or t.begins_with("REBUILT") or t.begins_with("CHARTER") or t.begins_with("FEALTY"):
		return "#9be89b"
	if t.begins_with("CROWN") or t.begins_with("DEATH") or t.begins_with("FALLEN"):
		return "#ffe27a"
	return "#d8d8e0"

func _update_realms() -> void:
	# Largest realms first; two lines each up to 5 realms, one compact line each beyond that, so every
	# living realm fits the panel (verifier: the 5th realm was cut off).
	var alive: Array = realms.filter(func(r): return r.alive)
	alive.sort_custom(func(a, b): return a.population > b.population)
	var compact := alive.size() > 5
	var lines: Array[String] = []
	for r in alive:
		var sw := "[color=#%s]■[/color]" % Color(r.color).to_html(false)
		if compact:
			lines.append("%s %s  [color=#9a9aa6]%d st, pop %d, coh %.2f, leg %.2f[/color]" % [sw, r.name, r.settlements, r.population, r.cohesion, r.legitimacy])
		else:
			lines.append("%s %s\n    %d settlements, pop %d, coh %.2f, leg %.2f, admin %.1f/%.1f, ruler %s" % [
				sw, r.name, r.settlements, r.population, r.cohesion, r.legitimacy, r.admin_capacity, r.admin_load, r.leader_name])
	realm_list.text = "\n".join(lines)

func _to_px(x: int, z: int) -> Vector2:
	return Vector2(float(x) / world_vox * MAP_PX, float(z) / world_vox * MAP_PX)

func _draw_overlay() -> void:
	if ch == null:
		return
	var font := ThemeDB.fallback_font
	for p in parties:
		var pos := _to_px(p.x, p.z)
		var c: Color = realm_color.get(p.owner, Color.GRAY)
		if p.kind == "army":
			var r := 4.0 + sqrt(float(p.troops)) * 0.25
			overlay.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r), pos + Vector2(r, r), pos + Vector2(-r, r)]), Color(0.1, 0.1, 0.1))
			overlay.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r + 2), pos + Vector2(r - 2, r - 1), pos + Vector2(-r + 2, r - 1)]), c.lightened(0.2))
		elif p.moving:
			overlay.draw_circle(pos, 1.6, Color(0.95, 0.9, 0.7, 0.85))
	for s in settlements:
		var pos := _to_px(s.x, s.z)
		var r := 2.0 + sqrt(float(s.population)) * 0.16
		var c: Color = realm_color.get(s.owner, Color(0.6, 0.6, 0.6))
		overlay.draw_circle(pos, r + 1.5, Color(0.05, 0.05, 0.05))
		overlay.draw_circle(pos, r, c.lightened(0.35))
		if s.fire:
			overlay.draw_circle(pos, r * 0.6, Color(1.0, 0.45, 0.1))
		elif s.famine:
			overlay.draw_arc(pos, r + 3, 0, TAU, 20, Color(0.9, 0.85, 0.2), 1.5)
		if s.besieged:
			overlay.draw_arc(pos, r + 5, 0, TAU, 20, Color(1, 0.2, 0.2), 2.0)
		if s.tier >= 2:
			var w := font.get_string_size(s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var at := pos + Vector2(r + 3, 4)
			if at.x + w > MAP_PX - 2:
				at.x = pos.x - r - 3 - w
			at.y = clamp(at.y, 12.0, MAP_PX - 4.0)
			overlay.draw_string(font, at + Vector2(1, 1), s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0, 0.7))
			overlay.draw_string(font, at, s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.95))

# ------------------------------------------------------------------ capture
func _capture(args: Dictionary) -> void:
	var out: String = args.get("capture", "captures")
	DirAccess.make_dir_recursive_absolute(out)
	var preset: String = args.get("preset", "old_empire")
	for i in preset_pick.item_count:
		if preset_pick.get_item_text(i) == preset:
			preset_pick.select(i)
	var seeds := (args.get("seeds", "1,2,3") as String).split(",")
	var years := (args.get("years", "0,50,100") as String).split(",")
	var log := FileAccess.open(out.path_join("capture_log.txt"), FileAccess.WRITE)   # hash per capture (vs CLI)
	for sd in seeds:
		seed_box.value = int(sd)
		if not _new_world(preset, int(sd)):
			continue
		for y in years:
			ch.run_to_tick(int(y) * 518400)
			_refresh(true)
			for k in 4:
				await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var path := out.path_join("%s_seed%s_y%03d.png" % [preset, sd, int(y)])
			img.save_png(path)
			print("captured ", path, "  ", ch.hash_line())
			if log:
				log.store_line("%s seed=%s %s" % [path.get_file(), sd, ch.hash_line()])
	if log:
		log.close()
