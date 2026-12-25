class_name AtlasCompassOverlay
extends Control
## Interactive Fog-of-War Cartography Atlas & Celestial Astronomy Compass Overlay
## natively inside `game/ui/hud/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Renders the live `CartographySim` illuminated 2D Fog-of-War Chronicle map texture
##     (`CartographySim.render_fog_map_image(...)`) inside a museum-grade upright `UiSkin`
##     parchment folio overlay (`rotation == 0.0`, WCAG >= 4.5:1).
##   - Live `AstronomyOmensSim` Celestial Compass Strip showing Lunar Phase & painted moon disc,
##     Spring/Neap Tide state & coastal passability, cultural Zenith Constellations, and active
##     Celestial Omen (Blood Moon, Solar Eclipse, Comet, or Clear Skies).
##   - Surveyor's Field Ledger showing live grid coordinates, biome, elevation, Watchtower &
##     Weather sight radius, coverage progress bar, compass bearing, and slot-scoped custom pins.
##   - Strictly MULTIPLAYER_READY (explicit `viewer_slot: int`, ZERO player singletons, ZERO raw
##     `KEY_*`/`MOUSE_BUTTON_*`, ZERO raw RNG, ZERO `to_dict`/`from_dict`, ZERO orphan nodes).

signal close_requested()
signal survey_requested(slot: int, gx: int, gz: int)
signal pin_requested(slot: int, gx: int, gz: int, pin_type: String, label: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const MAP_IMG_W := 800
const MAP_IMG_H := 440
## The closest the sheet comes, in cells across: a new traveller's few charted squares fill a good part of it.
const CLOSEST_CELLS := 25
const MAP_FRAME_PX := 12                 # the frame CartographySim draws inside the picture
const MOON_ICON_PX := 40

var cartography_sim: CartographySim = null
var astronomy_sim: AstronomyOmensSim = null
var viewer_slot: int = 0
var active_skin_id: String = "hearthfolk"
var active_text_scale: float = 0.88
var active_viewport_h: int = 900
var place_name: String = ""
var selected_pin_type: String = "quest"
## The drawn chart's own words, where there is a walked world: () -> {where: String, towns: Array[String], sea: bool}
## (living_valley.gd). This sheet's squares know the wide land by its records only; of the ground underfoot the chart alone
## may speak, so that the two never name different places.
var chart_says := Callable()

var _ui_built: bool = false
var _active_theme: Theme = null
var _active_spec: Dictionary = {}
var _last_map_image: Image = null
var _map_texture: ImageTexture = null
var _moon_texture: ImageTexture = null
var _last_celestial: Dictionary = {}
var _last_survey: Dictionary = {}

# UI node references (strictly parented under `self`)
var _backdrop: ColorRect = null
var _frame_margin: MarginContainer = null
var _outer_panel: PanelContainer = null
var _root_vbox: VBoxContainer = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _slot_badge_lbl: Label = null
var _survey_btn: Button = null
var _pin_btn: Button = null
var _close_btn: Button = null

var _astro_strip: PanelContainer = null
var _moon_icon_rect: TextureRect = null
var _moon_lbl: Label = null
var _tide_lbl: Label = null
var _zenith_lbl: Label = null
var _omen_badge_panel: PanelContainer = null
var _omen_lbl: Label = null

var _map_frame: PanelContainer = null
var _map_tex_rect: TextureRect = null
var _map_legend_lbl: Label = null

var _coords_lbl: Label = null
var _sight_lbl: Label = null
var _coverage_lbl: Label = null
var _coverage_bar: ProgressBar = null
var _bearing_lbl: Label = null
var _pin_type_btns: Dictionary = {} # pin_type -> Button
var _pin_count_lbl: Label = null
var _pins_vbox: VBoxContainer = null


# The sheet is a second and more of drawing: a worker draws it from a copy of the country, blank parchment lies there meanwhile.
var _sheet_task := -1
var _sheet_out: Array = []       # [Image] once drawn
var _sheet_key: Array = []       # what the sheet on the table (or being drawn) shows
var _sheet_next: Array = []      # asked for while one was being drawn: [key, copy, options]
var _window: Array = []          # the part of the country on the sheet (_sheet_window)
const UiArt := preload("res://ui/kit/ui_art.gd")
const TownName := preload("res://scenes/valley/town_name.gd")


func _init(
	p_carto: CartographySim = null,
	p_astro: AstronomyOmensSim = null,
	p_slot: int = 0,
	p_skin: String = "hearthfolk"
) -> void:
	cartography_sim = p_carto
	astronomy_sim = p_astro
	viewer_slot = p_slot if CartographySim.is_valid_slot(p_slot) else 0
	active_skin_id = p_skin.strip_edges().to_lower()
	if active_skin_id == "":
		active_skin_id = "hearthfolk"
	clip_contents = true
	rotation = 0.0
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	_ensure_ui()
	apply_skin(active_skin_id, active_text_scale, active_viewport_h)
	if cartography_sim != null or astronomy_sim != null:
		refresh()


func _exit_tree() -> void:
	_drop_sheet()
	_map_texture = null
	_moon_texture = null
	_last_map_image = null


func teardown() -> void:
	_drop_sheet()
	_map_texture = null
	_moon_texture = null
	_last_map_image = null
	_pin_type_btns.clear()
	_clear_children_immediate(self)
	_outer_panel = null
	_backdrop = null
	_ui_built = false


# ==============================================================================
# Public Binding, Skin & Inspection API
# ==============================================================================

func bind_sims(
	p_carto: CartographySim,
	p_astro: AstronomyOmensSim,
	p_slot: int = 0,
	p_place_name: String = ""
) -> void:
	cartography_sim = p_carto
	astronomy_sim = p_astro
	if CartographySim.is_valid_slot(p_slot):
		viewer_slot = p_slot
	if p_place_name.strip_edges() != "":
		place_name = p_place_name.strip_edges()
	_ensure_ui()
	apply_skin(active_skin_id, active_text_scale, active_viewport_h)
	refresh()


func set_viewer_slot(p_slot: int) -> void:
	if not CartographySim.is_valid_slot(p_slot):
		return
	viewer_slot = p_slot
	if _ui_built:
		refresh()


func set_place_name(p_name: String) -> void:
	place_name = p_name.strip_edges()
	if _ui_built and visible:
		refresh()


func get_map_image() -> Image:
	while _sheet_task >= 0:                # asked for by name: wait for the one being drawn
		_take_sheet()
	return _last_map_image


func get_celestial_summary() -> Dictionary:
	return _last_celestial.duplicate(true)


func get_survey_summary() -> Dictionary:
	return _last_survey.duplicate(true)


func apply_skin(p_skin_id: String, p_text_scale: float = 0.88, p_viewport_h: int = 900) -> void:
	var sid := p_skin_id.strip_edges().to_lower()
	if sid == "":
		sid = "hearthfolk"
	active_skin_id = sid
	active_text_scale = clampf(p_text_scale, 0.75, 1.40)
	active_viewport_h = clampi(p_viewport_h, 720, 2160)
	_ensure_ui()

	_active_spec = UiSkin.get_skin_spec(active_skin_id)
	_active_theme = UiSkin.build_theme(active_skin_id, active_text_scale, active_viewport_h)
	theme = _active_theme
	if _outer_panel != null:
		_outer_panel.theme = _active_theme

	var is_dark := active_skin_id == "dark"
	var bg_col := _spec_color("ground_color", Color(0.93, 0.88, 0.76) if not is_dark else Color(0.14, 0.13, 0.12))
	var ink_primary := _spec_color("ink_color", Color(0.14, 0.10, 0.07) if not is_dark else Color(0.92, 0.88, 0.80))
	var ink_muted := ink_primary.lerp(bg_col, 0.28)
	var accent := _spec_color("accent_color", Color(0.56, 0.24, 0.16) if not is_dark else Color(0.84, 0.56, 0.34))
	var border_col := _spec_color("metal_color", Color(0.42, 0.30, 0.18))

	# Outer parchment folio panel with generous >= 26 px content margins
	var outer_sb := StyleBoxFlat.new()
	outer_sb.bg_color = Color(bg_col.r, bg_col.g, bg_col.b, 0.97)
	outer_sb.border_color = border_col
	outer_sb.set_border_width_all(3)
	outer_sb.set_corner_radius_all(6)
	outer_sb.content_margin_left = 26
	outer_sb.content_margin_right = 26
	outer_sb.content_margin_top = 22
	outer_sb.content_margin_bottom = 22
	outer_sb.shadow_color = Color(0.05, 0.03, 0.02, 0.55)
	outer_sb.shadow_size = 18
	if _outer_panel != null:
		_outer_panel.add_theme_stylebox_override(&"panel", outer_sb)

	# Celestial Astronomy dark-indigo brass strip (high WCAG contrast >= 9:1)
	var astro_sb := StyleBoxFlat.new()
	astro_sb.bg_color = Color(0.10, 0.13, 0.21, 0.96) if not is_dark else Color(0.08, 0.10, 0.16, 0.98)
	astro_sb.border_color = Color(0.75, 0.58, 0.28, 0.95)
	astro_sb.set_border_width_all(2)
	astro_sb.set_corner_radius_all(5)
	astro_sb.content_margin_left = 14
	astro_sb.content_margin_right = 14
	astro_sb.content_margin_top = 8
	astro_sb.content_margin_bottom = 8
	if _astro_strip != null:
		_astro_strip.add_theme_stylebox_override(&"panel", astro_sb)

	# Illuminated walnut map plate frame
	var map_sb := StyleBoxFlat.new()
	map_sb.bg_color = Color(bg_col.darkened(0.12), 0.55)      # beside a map of another shape the page shows, not a black bar
	map_sb.border_color = Color(0.68, 0.52, 0.26, 1.0)
	map_sb.set_border_width_all(1)
	map_sb.set_corner_radius_all(4)
	map_sb.content_margin_left = 6
	map_sb.content_margin_right = 6
	map_sb.content_margin_top = 6
	map_sb.content_margin_bottom = 6
	if _map_frame != null:
		_map_frame.add_theme_stylebox_override(&"panel", map_sb)

	# Text color bindings (WCAG >= 4.5:1)
	if _title_lbl != null:
		_title_lbl.add_theme_color_override(&"font_color", ink_primary)
	if _subtitle_lbl != null:
		_subtitle_lbl.add_theme_color_override(&"font_color", ink_muted)
	if _slot_badge_lbl != null:
		_slot_badge_lbl.add_theme_color_override(&"font_color", accent)
	if _map_legend_lbl != null:
		_map_legend_lbl.add_theme_color_override(&"font_color", ink_muted)
	for lbl: Label in [_coords_lbl, _sight_lbl, _coverage_lbl, _bearing_lbl, _pin_count_lbl]:
		if lbl != null:
			lbl.add_theme_color_override(&"font_color", ink_primary)

	var star_ink := Color(0.95, 0.91, 0.80)
	var star_sub := Color(0.84, 0.88, 0.96)
	if _moon_lbl != null:
		_moon_lbl.add_theme_color_override(&"font_color", star_ink)
	if _tide_lbl != null:
		_tide_lbl.add_theme_color_override(&"font_color", star_sub)
	if _zenith_lbl != null:
		_zenith_lbl.add_theme_color_override(&"font_color", star_ink)

	_style_pin_type_buttons()


# ==============================================================================
# Live Refresh from CartographySim & AstronomyOmensSim
# ==============================================================================

## The part of the country the sheet shows, [x, z, wide, high] in cells: all that is charted or heard of, with room
## round it, never closer than CLOSEST_CELLS, in the sheet's own shape.
@warning_ignore("integer_division")
func _sheet_window(px: int, pz: int) -> Array:
	var lo := Vector2i(px, pz)
	var hi := lo
	for z in CartographySim.GRID_H:
		for x in CartographySim.GRID_W:
			if cartography_sim.get_fog_cell(viewer_slot, x, z) != CartographySim.FOG_UNEXPLORED:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, z))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, z))
	var shape := float(MAP_IMG_W) / float(MAP_IMG_H)
	var wide := maxi(CLOSEST_CELLS, maxi(hi.x - lo.x + 7, int(ceil(float(hi.y - lo.y + 7) * shape))))
	wide = mini(wide, CartographySim.GRID_W)
	var high := clampi(int(round(float(wide) / shape)), 4, CartographySim.GRID_H)
	if wide == CartographySim.GRID_W:
		high = CartographySim.GRID_H
	_window = [clampi((lo.x + hi.x - wide) / 2 + 1, 0, CartographySim.GRID_W - wide), clampi((lo.y + hi.y - high) / 2 + 1, 0, CartographySim.GRID_H - high), wide, high]
	return _window


## Names on the sheet, in the mapmaker's hand: every town charted or heard of, and a warning where nobody has been.
func _chart_word() -> Dictionary:
	var said := {"where": "", "towns": [], "sea": true}
	if chart_says.is_valid():
		said.merge(chart_says.call() as Dictionary, true)
	return said


func _draw_map_names() -> void:
	if cartography_sim == null or _map_texture == null or _window.is_empty():
		return
	var box := _map_tex_rect.size
	var k := minf(box.x / float(MAP_IMG_W), box.y / float(MAP_IMG_H))
	var off := (box - Vector2(MAP_IMG_W, MAP_IMG_H) * k) * 0.5
	var inner := Vector2(MAP_IMG_W - 2 * MAP_FRAME_PX - 1, MAP_IMG_H - 2 * MAP_FRAME_PX - 1)
	var at := func(x: int, z: int) -> Vector2:
		return off + (Vector2(MAP_FRAME_PX, MAP_FRAME_PX) + Vector2((x - int(_window[0]) + 0.5) / float(_window[2]), (z - int(_window[1]) + 0.5) / float(_window[3])) * inner) * k
	var font := UiSkin.load_font("res://fonts/IMFellEnglishSC-Regular.ttf")
	var ital := UiSkin.load_font("res://fonts/EBGaramond-Italic.ttf")
	var fs := int(round(19.0 * active_text_scale))
	var taken: Array[Rect2] = []
	var here := cartography_sim.get_slot_state(viewer_slot)
	var me: Vector2 = at.call(int(here.get("pos_x", 0)), int(here.get("pos_z", 0)))
	taken.append(Rect2(me - Vector2(14, 14), Vector2(28, 28)))
	if place_name != "":                       # where you stand has a name before any other
		var ps := font.get_string_size(place_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pp := me + Vector2(-ps.x * 0.5, 14.0 + ps.y * 0.8)
		taken.append(Rect2(pp - Vector2(0, ps.y * 0.8), ps))
		_map_tex_rect.draw_string_outline(font, pp, place_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(UiArt.palette("manuscript")["ground"], 0.9))
		_map_tex_rect.draw_string(font, pp, place_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiArt.accent("manuscript"))
	var ids := cartography_sim.settlements.keys()
	ids.sort()
	var charted: Array = _chart_word()["towns"]
	for sid: Variant in ids:
		var st: Dictionary = cartography_sim.settlements[sid]
		var x := int(st.get("gx", st.get("x", -1)))
		var z := int(st.get("gz", st.get("z", -1)))
		if x < int(_window[0]) or z < int(_window[1]) or x >= int(_window[0]) + int(_window[2]) or z >= int(_window[1]) + int(_window[3]):
			continue
		var fog := cartography_sim.get_fog_cell(viewer_slot, x, z)
		if fog == CartographySim.FOG_UNEXPLORED:
			continue
		var nm := ChronicleFormat.tell_twin(String(st.get("name", "")))
		if nm == TownName.held_recorded and nm != "":
			nm = ValleyMap.HOME_NAME
		if nm == place_name or (chart_says.is_valid() and not nm in charted):
			continue
		var sz := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var p: Vector2 = at.call(x, z)
		for spot: Vector2 in [Vector2(-sz.x * 0.5, -10.0), Vector2(-sz.x * 0.5, 12.0 + sz.y * 0.8), Vector2(12.0, sz.y * 0.3), Vector2(-12.0 - sz.x, sz.y * 0.3)]:
			var box_r := Rect2(p + spot - Vector2(0, sz.y * 0.8), sz)
			if taken.any(func(t: Rect2) -> bool: return t.intersects(box_r)) or not Rect2(off, Vector2(MAP_IMG_W, MAP_IMG_H) * k).grow(-10.0).encloses(box_r):
				continue
			taken.append(box_r)
			_map_tex_rect.draw_string_outline(font, p + spot, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(UiArt.palette("manuscript")["ground"], 0.9))
			_map_tex_rect.draw_string(font, p + spot, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiArt.ink("manuscript") if fog == CartographySim.FOG_CHARTED else UiArt.palette("manuscript")["muted"])
			break
	# The far corner nobody has walked.
	var warn := ScreenWords.w("screen.atlas.nobody_has_been")
	var ws := ital.get_string_size(warn, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var best := Vector2.ZERO
	var far := 0.0
	for cx: float in [0.24, 0.76]:
		for cy: float in [0.20, 0.84]:
			var c := off + Vector2(MAP_IMG_W * cx, MAP_IMG_H * cy) * k
			var d := c.distance_to(me) * (0.6 if cx < 0.5 and cy > 0.5 else 1.0)      # the rose stands at the lower left
			if d > far:
				far = d
				best = c
	var wr := Rect2(best - Vector2(ws.x * 0.5, ws.y), ws)
	if not taken.any(func(t: Rect2) -> bool: return t.intersects(wr)):
		_map_tex_rect.draw_string(ital, best - Vector2(ws.x * 0.5, 0), warn, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiArt.palette("manuscript")["muted"], 0.85))


func _ask_sheet(options: Dictionary) -> void:
	var copy := cartography_sim.render_copy(viewer_slot)
	var key := [cartography_sim.get_instance_id(), viewer_slot, options.hash(), copy.slots.hash(), copy.settlements.hash(), copy.landmarks.hash(), copy.factions.hash(), copy.road_links.hash(),
		hash(copy.faction_owner_grid), hash(copy.land_grid), hash(copy.biome_idx_grid)]
	if key == _sheet_key and (_sheet_task >= 0 or _last_map_image != null):
		_sheet_next = []
		return
	if _sheet_task >= 0:
		_sheet_next = [key, copy, options]
		return
	if _map_texture == null:
		var blank := Image.create(MAP_IMG_W, MAP_IMG_H, false, Image.FORMAT_RGBA8)
		blank.fill(Color8(210, 189, 144))      # the parchment of ground nobody has seen (render_fog_map_image)  # theme-lint: ok (the sheet's own paper)
		_show_sheet(blank)
	_draw_sheet(key, copy, options)


func _draw_sheet(key: Array, copy: CartographySim, options: Dictionary) -> void:
	_sheet_key = key
	_sheet_out = []
	_sheet_task = WorkerThreadPool.add_task(_sheet_work.bind(copy, viewer_slot, options, _sheet_out), true, "the atlas sheet")
	set_process(true)


static func _sheet_work(copy: CartographySim, slot: int, options: Dictionary, out: Array) -> void:
	out.append(copy.render_fog_map_image(slot, MAP_IMG_W, MAP_IMG_H, options))


func _process(_dt: float) -> void:
	if _sheet_task < 0:
		set_process(false)
	elif WorkerThreadPool.is_task_completed(_sheet_task):
		_take_sheet()


func _take_sheet() -> void:
	WorkerThreadPool.wait_for_task_completion(_sheet_task)
	_sheet_task = -1
	var img := _sheet_out[0] as Image if not _sheet_out.is_empty() else null
	if img != null and not img.is_empty():
		_last_map_image = img
		_show_sheet(img)
	if not _sheet_next.is_empty():
		var nx := _sheet_next
		_sheet_next = []
		_draw_sheet(nx[0], nx[1], nx[2])


func _show_sheet(img: Image) -> void:
	_map_texture = ImageTexture.create_from_image(img)
	if _map_tex_rect != null:
		_map_tex_rect.texture = _map_texture
		_map_tex_rect.queue_redraw()


func _drop_sheet() -> void:
	if _sheet_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_sheet_task)
	_sheet_task = -1
	_sheet_next = []
	_sheet_key = []


func refresh() -> void:
	_ensure_ui()

	# 1. Celestial Astronomy & Tide Compass Strip
	var eph: Dictionary = {}
	var ev: Dictionary = {}
	var tide: Dictionary = {}
	var zenith_names: Array[String] = []
	var culture_id := active_skin_id if active_skin_id != "dark" else "hearthfolk"

	if astronomy_sim != null:
		eph = astronomy_sim.get_current_ephemeris()
		ev = eph.get("events", {}) as Dictionary
		tide = eph.get("tide", {}) as Dictionary
		var z_ids: Array = eph.get("zenith_constellations", []) as Array
		for zid_v in z_ids:
			var zid := String(zid_v)
			var cname := astronomy_sim.get_constellation_cultural_name(zid, culture_id)
			if cname == "":
				cname = _humanize(zid)
			zenith_names.append(cname)

	var phase_key := String(eph.get("lunar_phase", "waxing_gibbous"))
	var lunar_day := int(eph.get("lunar_day", 0))
	var illum_pct := int(eph.get("lunar_illumination_bps", 5000)) / 100
	var is_blood := bool(ev.get("is_blood_moon", false))
	var is_eclipse := bool(ev.get("is_solar_eclipse", false))
	var is_comet := bool(ev.get("is_comet_passage", false))
	var comet_name := String(ev.get("comet_name", ""))
	var primary_omen := String(ev.get("primary_omen", ""))
	var tide_regime := String(eph.get("tide_regime", "moderate_tide"))
	var tide_mm := int(eph.get("tide_level_mm", 1500))
	var sea_cave_ok := bool(tide.get("sea_cave_accessible", false))
	var bar_ok := bool(tide.get("shallow_bar_passable", false))
	var astro_weather := String(eph.get("weather", "clear"))
	var clock_phase := String(eph.get("clock_phase", "day"))
	var cal_season := String(eph.get("season", "Spring"))
	var cal_day := int(eph.get("day", 1))
	var cal_year := int(eph.get("year", 1))

	_last_celestial = {
		"lunar_phase": phase_key,
		"lunar_day": lunar_day,
		"illumination_pct": illum_pct,
		"tide_regime": tide_regime,
		"tide_level_mm": tide_mm,
		"sea_cave_accessible": sea_cave_ok,
		"shallow_bar_passable": bar_ok,
		"zenith_constellations": zenith_names.duplicate(),
		"primary_omen": primary_omen,
		"is_blood_moon": is_blood,
		"is_solar_eclipse": is_eclipse,
		"is_comet_passage": is_comet,
		"comet_name": comet_name,
		"weather": astro_weather,
		"season": cal_season,
		"day": cal_day,
		"year": cal_year,
		"clock_phase": clock_phase,
	}

	var moon_img := _render_lunar_disc_image(lunar_day, is_blood, is_eclipse)
	_moon_texture = ImageTexture.create_from_image(moon_img)
	if _moon_icon_rect != null:
		_moon_icon_rect.texture = _moon_texture

	if _moon_lbl != null:
		_moon_lbl.text = ScreenWords.w("screen.atlas.moon", {"phase": _humanize(phase_key), "season": cal_season, "sky": _humanize(astro_weather).to_lower()})
	if _tide_lbl != null:
		_tide_lbl.visible = bool(_chart_word()["sea"])          # inland nobody asks after the tide
		_tide_lbl.text = "%s. %s %s" % [_humanize(tide_regime),
			ScreenWords.w("screen.atlas.sea_caves_open" if sea_cave_ok else "screen.atlas.sea_caves_shut"),
			ScreenWords.w("screen.atlas.bar_open" if bar_ok else "screen.atlas.bar_shut")]
	if _zenith_lbl != null:
		var z_txt := ", ".join(zenith_names) if not zenith_names.is_empty() else "Circumpolar Crown"
		_zenith_lbl.text = ScreenWords.w("screen.atlas.overhead", {"stars": z_txt})

	var omen_text := ScreenWords.w("screen.atlas.omen_none")
	var omen_bg := Color(0.16, 0.30, 0.24, 0.95)
	var omen_border := Color(0.45, 0.78, 0.60, 0.95)
	if is_blood:
		omen_text = ScreenWords.w("screen.atlas.omen_blood")
		omen_bg = Color(0.46, 0.10, 0.11, 0.98)
		omen_border = Color(0.95, 0.42, 0.38, 1.0)
	elif is_eclipse:
		omen_text = ScreenWords.w("screen.atlas.omen_eclipse")
		omen_bg = Color(0.32, 0.16, 0.42, 0.98)
		omen_border = Color(0.88, 0.68, 0.32, 1.0)
	elif is_comet:
		omen_text = ScreenWords.w("screen.atlas.omen_comet", {"name": comet_name if comet_name != "" else "the Herald Star"})
		omen_bg = Color(0.15, 0.26, 0.44, 0.98)
		omen_border = Color(0.62, 0.84, 0.98, 1.0)

	if _omen_badge_panel != null:
		var osb := StyleBoxFlat.new()
		osb.bg_color = omen_bg
		osb.border_color = omen_border
		osb.set_border_width_all(2)
		osb.set_corner_radius_all(4)
		osb.content_margin_left = 10
		osb.content_margin_right = 10
		osb.content_margin_top = 4
		osb.content_margin_bottom = 4
		_omen_badge_panel.add_theme_stylebox_override(&"panel", osb)
	if _omen_lbl != null:
		_omen_lbl.text = omen_text
		_omen_lbl.add_theme_color_override(&"font_color", Color(0.98, 0.96, 0.90))

	# 2. Cartography Fog-of-War Map Image & Surveyor's Telemetry
	var gx := CartographySim.GRID_W / 2
	var gz := CartographySim.GRID_H / 2
	var biome_id := "temperate_meadow"
	var elev_m := 150
	var charted := 0
	var rumored := 0
	var cov_bps := 0
	var sight_info := {}
	var pins: Array[Dictionary] = []
	var bearing_txt := ScreenWords.w("screen.atlas.no_bearing")

	if cartography_sim != null:
		if not cartography_sim.is_slot_active(viewer_slot):
			cartography_sim.join_slot(viewer_slot, 1001 + viewer_slot, "Surveyor %d" % viewer_slot, 150, culture_id)
		var sl := cartography_sim.get_slot_state(viewer_slot)
		gx = int(sl.get("pos_x", CartographySim.GRID_W / 2))
		gz = int(sl.get("pos_z", CartographySim.GRID_H / 2))
		charted = int(sl.get("charted_cells", 0))
		rumored = int(sl.get("rumored_cells", 0))
		cov_bps = int(sl.get("coverage_bps", 0))
		biome_id = cartography_sim.biome_id_at(gx, gz)
		elev_m = cartography_sim.elevation_at(gx, gz)
		sight_info = cartography_sim.compute_sight_radius_tenths(gx, gz)
		pins = cartography_sim.list_pins(viewer_slot)

		_ask_sheet({
			"draw_roads": true,
			"draw_pins": true,
			"draw_sight_ring": true,
			"draw_compass": true,
			"draw_filigree": false,           # said in the hand's own letters instead (_draw_map_names)
			"window": _sheet_window(gx, gz),
		})

		# Compute compass bearing to nearest settlement or custom pin
		var best_dist := 999999
		var best_target_x := gx
		var best_target_z := gz
		var best_label := ""
		for p: Dictionary in pins:
			var px := int(p.get("x", gx))
			var pz := int(p.get("z", gz))
			var d2 := (px - gx) * (px - gx) + (pz - gz) * (pz - gz)
			if d2 > 0 and d2 < best_dist:
				best_dist = d2
				best_target_x = px
				best_target_z = pz
				best_label = String(p.get("label", "Mark"))
		if best_label == "":
			for sid_k in cartography_sim.settlements.keys():
				var st: Dictionary = cartography_sim.settlements[sid_k]
				var sx := int(st.get("gx", gx))
				var sz := int(st.get("gz", gz))
				var d2 := (sx - gx) * (sx - gx) + (sz - gz) * (sz - gz)
				if d2 > 0 and d2 < best_dist:
					best_dist = d2
					best_target_x = sx
					best_target_z = sz
					best_label = ChronicleFormat.tell_twin(String(st.get("name", "Settlement")))
		if best_label != "":
			var comp := cartography_sim.query_compass(viewer_slot, best_target_x, best_target_z, best_label)
			if bool(comp.get("ok", false)):
				bearing_txt = ScreenWords.w("screen.atlas.bearing", {"place": best_label, "metres": int(comp.get("distance_m", 0)),
					"way": {"N": "north", "NE": "north-east", "E": "east", "SE": "south-east", "S": "south", "SW": "south-west", "W": "west", "NW": "north-west"}.get(String(comp.get("cardinal", "N")), "north")})

	var sight_tenths := int(sight_info.get("sight_radius_tenths", CartographySim.BASE_SIGHT_RADIUS_TENTHS))
	var sight_m := int(sight_info.get("sight_radius_m", 320))
	var vantage_lbl := String(sight_info.get("vantage_label", "Valley Floor (1.0x)"))
	var weather_bps := int(sight_info.get("weather_bps", 10000))
	var cov_pct := float(cov_bps) / 100.0

	_last_survey = {
		"player_slot": viewer_slot,
		"gx": gx,
		"gz": gz,
		"biome_id": biome_id,
		"elevation_m": elev_m,
		"charted_cells": charted,
		"rumored_cells": rumored,
		"total_cells": CartographySim.TOTAL_CELLS,
		"coverage_bps": cov_bps,
		"coverage_pct": cov_pct,
		"sight_radius_tenths": sight_tenths,
		"sight_radius_m": sight_m,
		"vantage_label": vantage_lbl,
		"weather_bps": weather_bps,
		"pin_count": pins.size(),
		"bearing": bearing_txt,
	}

	var ptitle := place_name if place_name != "" else "Living Valley Chronicle"
	if _subtitle_lbl != null:
		var cdate := cartography_sim.chronicle_date if (cartography_sim != null and cartography_sim.chronicle_date != "") else ("%s, Year %d" % [cal_season, cal_year])
		_subtitle_lbl.text = ScreenWords.w("screen.atlas.subtitle", {"place": ptitle, "date": PlayerWords.date_words(cdate).strip_edges()})
	if _slot_badge_lbl != null:
		_slot_badge_lbl.text = ScreenWords.w("screen.atlas.charted", {"pct": int(round(cov_pct))})

	if _coords_lbl != null:
		var where := String(_chart_word()["where"])
		_coords_lbl.text = where if chart_says.is_valid() else "You stand in %s, %d m up." % [_humanize(biome_id).to_lower(), elev_m]
		_coords_lbl.visible = _coords_lbl.text != ""
	if _sight_lbl != null:
		_sight_lbl.text = ScreenWords.w("screen.atlas.sight" if weather_bps >= 9000 else "screen.atlas.sight_dimmed", {"metres": sight_m})
	if _coverage_lbl != null:
		_coverage_lbl.text = ScreenWords.w("screen.atlas.coverage", {"charted": charted, "rumoured": rumored})
	if _coverage_bar != null:
		_coverage_bar.value = clampf(cov_pct, 0.0, 100.0)
	if _bearing_lbl != null:
		_bearing_lbl.text = bearing_txt
		_bearing_lbl.visible = not chart_says.is_valid()      # the way to the next place is on the chart

	_rebuild_pins_list(pins)


# ==============================================================================
# Internal UI Construction (Strictly Upright, Zero Raw Keys, Zero Orphans)
# ==============================================================================

func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	_backdrop = ColorRect.new()
	_backdrop.name = "AtlasBackdrop"
	_backdrop.color = Color(0.06, 0.05, 0.04, 0.44)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.rotation = 0.0
	add_child(_backdrop)

	_frame_margin = MarginContainer.new()
	_frame_margin.name = "AtlasMargin"
	_frame_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame_margin.add_theme_constant_override(&"margin_left", 68)
	_frame_margin.add_theme_constant_override(&"margin_right", 68)
	_frame_margin.add_theme_constant_override(&"margin_top", 44)
	_frame_margin.add_theme_constant_override(&"margin_bottom", 44)
	_frame_margin.rotation = 0.0
	add_child(_frame_margin)

	_outer_panel = PanelContainer.new()
	_outer_panel.name = "AtlasFolioPanel"
	_outer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outer_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_outer_panel.rotation = 0.0
	_frame_margin.add_child(_outer_panel)

	_root_vbox = VBoxContainer.new()
	_root_vbox.name = "AtlasRootVBox"
	_root_vbox.add_theme_constant_override(&"separation", 12)
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.rotation = 0.0
	_outer_panel.add_child(_root_vbox)

	# --- Row 1: Header Bar ---
	var header := HBoxContainer.new()
	header.name = "HeaderBar"
	header.add_theme_constant_override(&"separation", 14)
	header.rotation = 0.0
	_root_vbox.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override(&"separation", 2)
	title_box.rotation = 0.0
	header.add_child(title_box)

	_title_lbl = Label.new()
	_title_lbl.name = "AtlasTitle"
	_title_lbl.text = ScreenWords.w("screen.atlas.title")
	_title_lbl.add_theme_font_size_override(&"font_size", 22)
	_title_lbl.rotation = 0.0
	title_box.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.name = "AtlasSubtitle"
	_subtitle_lbl.text = ""
	_subtitle_lbl.add_theme_font_size_override(&"font_size", 16)
	_subtitle_lbl.rotation = 0.0
	title_box.add_child(_subtitle_lbl)

	var actions_box := HBoxContainer.new()
	actions_box.add_theme_constant_override(&"separation", 8)
	actions_box.alignment = BoxContainer.ALIGNMENT_END
	actions_box.rotation = 0.0
	header.add_child(actions_box)

	_slot_badge_lbl = Label.new()
	_slot_badge_lbl.name = "SlotCoverageBadge"
	_slot_badge_lbl.text = ScreenWords.w("screen.atlas.charted", {"pct": 0})
	_slot_badge_lbl.add_theme_font_size_override(&"font_size", 16)
	_slot_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_slot_badge_lbl.rotation = 0.0
	actions_box.add_child(_slot_badge_lbl)

	_survey_btn = Button.new()
	_survey_btn.name = "SurveyHereBtn"
	_survey_btn.text = ScreenWords.w("screen.atlas.survey")
	_survey_btn.focus_mode = Control.FOCUS_ALL
	_survey_btn.rotation = 0.0
	_survey_btn.pressed.connect(_on_survey_pressed)
	actions_box.add_child(_survey_btn)

	_pin_btn = Button.new()
	_pin_btn.name = "DropPinBtn"
	_pin_btn.text = ScreenWords.w("screen.atlas.drop_pin")
	_pin_btn.focus_mode = Control.FOCUS_ALL
	_pin_btn.rotation = 0.0
	_pin_btn.pressed.connect(_on_drop_pin_pressed)
	actions_box.add_child(_pin_btn)

	_close_btn = Button.new()
	_close_btn.name = "CloseAtlasBtn"
	_close_btn.text = "Close"
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.rotation = 0.0
	_close_btn.pressed.connect(func() -> void: close_requested.emit())
	actions_box.add_child(_close_btn)

	# --- Row 2: Live AstronomyOmensSim Celestial Compass Strip ---
	_astro_strip = PanelContainer.new()
	_astro_strip.name = "AstronomyCompassStrip"
	_astro_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_astro_strip.rotation = 0.0
	_root_vbox.add_child(_astro_strip)

	var astro_hbox := HBoxContainer.new()
	astro_hbox.add_theme_constant_override(&"separation", 14)
	astro_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	astro_hbox.rotation = 0.0
	_astro_strip.add_child(astro_hbox)

	_moon_icon_rect = TextureRect.new()
	_moon_icon_rect.name = "LunarDiscIcon"
	_moon_icon_rect.custom_minimum_size = Vector2(MOON_ICON_PX, MOON_ICON_PX)
	_moon_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_moon_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_moon_icon_rect.rotation = 0.0
	astro_hbox.add_child(_moon_icon_rect)

	var astro_mid := VBoxContainer.new()
	astro_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	astro_mid.add_theme_constant_override(&"separation", 2)
	astro_mid.rotation = 0.0
	astro_hbox.add_child(astro_mid)

	_moon_lbl = Label.new()
	_moon_lbl.name = "LunarPhaseLabel"
	_moon_lbl.text = ""
	_moon_lbl.add_theme_font_size_override(&"font_size", 16)
	_moon_lbl.rotation = 0.0
	astro_mid.add_child(_moon_lbl)

	_tide_lbl = Label.new()
	_tide_lbl.name = "TideStateLabel"
	_tide_lbl.text = ""
	_tide_lbl.add_theme_font_size_override(&"font_size", 16)
	_tide_lbl.rotation = 0.0
	astro_mid.add_child(_tide_lbl)

	_zenith_lbl = Label.new()
	_zenith_lbl.name = "ZenithConstellationLabel"
	_zenith_lbl.text = ""
	_zenith_lbl.add_theme_font_size_override(&"font_size", 16)
	_zenith_lbl.rotation = 0.0
	astro_mid.add_child(_zenith_lbl)

	_omen_badge_panel = PanelContainer.new()
	_omen_badge_panel.name = "OmenBadgePanel"
	_omen_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_omen_badge_panel.rotation = 0.0
	astro_hbox.add_child(_omen_badge_panel)

	_omen_lbl = Label.new()
	_omen_lbl.name = "CelestialOmenLabel"
	_omen_lbl.text = ScreenWords.w("screen.atlas.omen_none")
	_omen_lbl.add_theme_font_size_override(&"font_size", 16)
	_omen_lbl.rotation = 0.0
	_omen_badge_panel.add_child(_omen_lbl)

	# --- Row 3: Split Map Plate (Left 66%) + Surveyor's Ledger (Right 34%) ---
	var body := HBoxContainer.new()
	body.name = "AtlasSplitBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 18)
	body.rotation = 0.0
	_root_vbox.add_child(body)

	var map_col := VBoxContainer.new()
	map_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_col.size_flags_stretch_ratio = 2.4
	map_col.add_theme_constant_override(&"separation", 6)
	map_col.rotation = 0.0
	body.add_child(map_col)

	_map_frame = PanelContainer.new()
	_map_frame.name = "FogMapFrame"
	_map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_frame.rotation = 0.0
	map_col.add_child(_map_frame)

	_map_tex_rect = TextureRect.new()
	_map_tex_rect.name = "FogMapTexture"
	_map_tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_map_tex_rect.rotation = 0.0
	_map_tex_rect.draw.connect(_draw_map_names)
	_map_frame.add_child(_map_tex_rect)

	_map_legend_lbl = Label.new()
	_map_legend_lbl.name = "MapLegendLabel"
	_map_legend_lbl.text = ScreenWords.w("screen.atlas.legend")
	_map_legend_lbl.add_theme_font_size_override(&"font_size", 15)
	_map_legend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_legend_lbl.rotation = 0.0
	map_col.add_child(_map_legend_lbl)

	# Right Surveyor's Ledger Column
	var side_col := VBoxContainer.new()
	side_col.name = "SurveyorLedgerColumn"
	side_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_col.size_flags_stretch_ratio = 1.0
	side_col.add_theme_constant_override(&"separation", 8)
	side_col.rotation = 0.0
	body.add_child(side_col)

	var ledger_hdr := Label.new()
	ledger_hdr.text = ScreenWords.w("screen.atlas.where_you_stand")
	ledger_hdr.theme_type_variation = &"HeadingLabel"
	ledger_hdr.rotation = 0.0
	side_col.add_child(ledger_hdr)

	_coords_lbl = Label.new()
	_coords_lbl.name = "SurveyCoordsLabel"
	_coords_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coords_lbl.add_theme_font_size_override(&"font_size", 16)
	_coords_lbl.rotation = 0.0
	side_col.add_child(_coords_lbl)

	_sight_lbl = Label.new()
	_sight_lbl.name = "SurveySightLabel"
	_sight_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sight_lbl.add_theme_font_size_override(&"font_size", 16)
	_sight_lbl.rotation = 0.0
	side_col.add_child(_sight_lbl)

	_coverage_lbl = Label.new()
	_coverage_lbl.name = "SurveyCoverageLabel"
	_coverage_lbl.add_theme_font_size_override(&"font_size", 16)
	_coverage_lbl.rotation = 0.0
	side_col.add_child(_coverage_lbl)

	_coverage_bar = ProgressBar.new()
	_coverage_bar.name = "SurveyCoverageBar"
	_coverage_bar.min_value = 0.0
	_coverage_bar.max_value = 100.0
	_coverage_bar.value = 0.0
	_coverage_bar.show_percentage = false
	_coverage_bar.custom_minimum_size = Vector2(0, 14)
	_coverage_bar.rotation = 0.0
	side_col.add_child(_coverage_bar)

	_bearing_lbl = Label.new()
	_bearing_lbl.name = "CompassBearingLabel"
	_bearing_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bearing_lbl.add_theme_font_size_override(&"font_size", 16)
	_bearing_lbl.rotation = 0.0
	side_col.add_child(_bearing_lbl)

	var sep := HSeparator.new()
	sep.rotation = 0.0
	side_col.add_child(sep)

	_pin_count_lbl = Label.new()
	_pin_count_lbl.name = "PinLedgerHeader"
	_pin_count_lbl.text = ScreenWords.w("screen.atlas.pins")
	_pin_count_lbl.theme_type_variation = &"HeadingLabel"
	_pin_count_lbl.rotation = 0.0
	side_col.add_child(_pin_count_lbl)

	var pin_type_row := HFlowContainer.new()
	pin_type_row.name = "PinTypeSelectorRow"
	pin_type_row.add_theme_constant_override(&"h_separation", 6)
	pin_type_row.add_theme_constant_override(&"v_separation", 6)
	pin_type_row.rotation = 0.0
	side_col.add_child(pin_type_row)

	for pt: String in CartographySim.PIN_TYPES:
		var b := Button.new()
		b.name = "PinType_%s" % pt
		b.text = pt.capitalize()
		b.focus_mode = Control.FOCUS_ALL
		b.rotation = 0.0
		var pt_cap := pt
		b.pressed.connect(func() -> void:
			selected_pin_type = pt_cap
			_style_pin_type_buttons()
		)
		pin_type_row.add_child(b)
		_pin_type_btns[pt] = b

	var pins_scroll := ScrollContainer.new()
	pins_scroll.name = "PinsScroll"
	pins_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pins_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pins_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pins_scroll.rotation = 0.0
	side_col.add_child(pins_scroll)
	# The list asks for its whole height and the atlas itself scrolls (by the right stick too): on a low screen this list
	# got no height at all, and by pad nothing could move it.
	pins_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	_pins_vbox = VBoxContainer.new()
	_pins_vbox.name = "PinsVBox"
	_pins_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pins_vbox.add_theme_constant_override(&"separation", 5)
	_pins_vbox.rotation = 0.0
	pins_scroll.add_child(_pins_vbox)


func _style_pin_type_buttons() -> void:
	for pt_k in _pin_type_btns.keys():
		var pt := String(pt_k)
		var b: Button = _pin_type_btns[pt] as Button
		if b == null:
			continue
		var sel := (pt == selected_pin_type)
		var spec: Dictionary = CartographySim.PIN_TYPE_SPECS.get(pt, {}) as Dictionary
		var rgb: Array = spec.get("rgb", [120, 100, 80]) as Array
		var col := Color(float(rgb[0]) / 255.0, float(rgb[1]) / 255.0, float(rgb[2]) / 255.0)
		# A word with its mark's own diamond before it, ruled under when it is the one in hand.
		b.icon = _pin_diamond(col)
		b.add_theme_constant_override(&"h_separation", 5)
		var ink := _spec_color("ink_color", Color(0.14, 0.10, 0.07))
		for st: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(ink, 0.08 if sel else (0.05 if st != &"normal" else 0.0))
			sb.border_color = ink
			sb.border_width_bottom = 2 if sel else (1 if st != &"normal" else 0)
			sb.content_margin_left = 6
			sb.content_margin_right = 8
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
			b.add_theme_stylebox_override(st, sb)
		for c: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
			b.add_theme_color_override(c, ink)
		b.add_theme_font_override(&"font", UiSkin.load_font("res://fonts/EBGaramond-SemiBold.ttf" if sel else "res://fonts/EBGaramond-Regular.ttf"))
		b.add_theme_font_size_override(&"font_size", int(round(18.0 * active_text_scale)))


static func _pin_diamond(col: Color) -> ImageTexture:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := absf(x - 7.5) + absf(y - 7.5)
			if d <= 7.0:
				im.set_pixel(x, y, col.darkened(0.55) if d > 5.0 else col)
	return ImageTexture.create_from_image(im)


func _spec_color(key: String, fallback: Color) -> Color:
	var v: Variant = _active_spec.get(key, fallback)
	if v is Color:
		return v as Color
	return fallback


func _rebuild_pins_list(pins: Array[Dictionary]) -> void:
	if _pins_vbox == null:
		return
	_clear_children_immediate(_pins_vbox)
	if _pin_count_lbl != null:
		_pin_count_lbl.text = ScreenWords.w("screen.atlas.pins")
	var bg_col := _spec_color("ground_color", Color(0.93, 0.88, 0.76))
	var ink_primary := _spec_color("ink_color", Color(0.14, 0.10, 0.07))
	var ink_muted := ink_primary.lerp(bg_col, 0.28)
	if pins.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = ScreenWords.w("screen.atlas.no_pins")
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override(&"font_size", 15)
		empty_lbl.add_theme_color_override(&"font_color", ink_muted)
		empty_lbl.rotation = 0.0
		_pins_vbox.add_child(empty_lbl)
		return

	var shown := mini(8, pins.size())
	for i in shown:
		var p: Dictionary = pins[i]
		var pt := String(p.get("pin_type", "quest"))
		var lbl_txt := String(p.get("label", "Marker"))
		var px := int(p.get("x", 0))
		var pz := int(p.get("z", 0))
		var row := Label.new()
		row.text = "%s: %s" % [pt.capitalize(), lbl_txt]
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override(&"font_size", 16)
		row.add_theme_color_override(&"font_color", ink_primary)
		row.rotation = 0.0
		_pins_vbox.add_child(row)


func _on_survey_pressed() -> void:
	var gx := int(_last_survey.get("gx", CartographySim.GRID_W / 2))
	var gz := int(_last_survey.get("gz", CartographySim.GRID_H / 2))
	survey_requested.emit(viewer_slot, gx, gz)


func _on_drop_pin_pressed() -> void:
	var gx := int(_last_survey.get("gx", CartographySim.GRID_W / 2))
	var gz := int(_last_survey.get("gz", CartographySim.GRID_H / 2))
	var pcount := int(_last_survey.get("pin_count", 0))
	var label := "%s %d" % [ScreenWords.w("screen.atlas.pin_mark"), pcount + 1]
	pin_requested.emit(viewer_slot, gx, gz, selected_pin_type, label)


static func _render_lunar_disc_image(lunar_day: int, is_blood: bool, is_eclipse: bool) -> Image:
	var sz := MOON_ICON_PX
	var px := PackedByteArray()
	px.resize(sz * sz * 4)
	var half := float(sz) * 0.5
	var rad := half - 3.0
	var phase_t := float(posmod(lunar_day, AstronomyOmensSim.LUNAR_CYCLE_DAYS)) / float(AstronomyOmensSim.LUNAR_CYCLE_DAYS)
	var lit_col := Color(0.95, 0.90, 0.72)
	if is_blood:
		lit_col = Color(0.86, 0.22, 0.18)
	elif is_eclipse:
		lit_col = Color(0.96, 0.76, 0.34)
	var dark_col := Color(0.14, 0.17, 0.25)
	var rim_col := Color(0.82, 0.68, 0.36)

	for py in range(sz):
		for px_i in range(sz):
			var off := (py * sz + px_i) * 4
			var dx := (float(px_i) + 0.5) - half
			var dy := (float(py) + 0.5) - half
			var dist := sqrt(dx * dx + dy * dy)
			if dist > rad + 1.5:
				px[off] = 0; px[off + 1] = 0; px[off + 2] = 0; px[off + 3] = 0
				continue
			if dist > rad - 0.6:
				var c := lit_col if is_eclipse else rim_col
				px[off] = int(c.r * 255.0); px[off + 1] = int(c.g * 255.0); px[off + 2] = int(c.b * 255.0); px[off + 3] = 255
				continue
			var nx := dx / maxf(1.0, sqrt(maxf(1.0, rad * rad - dy * dy)))
			var is_lit := false
			if is_eclipse:
				is_lit = (dist > rad * 0.80)
			else:
				var cos_p := cos(phase_t * TAU)
				if phase_t <= 0.5:
					is_lit = (nx >= cos_p)
				else:
					is_lit = (nx <= -cos_p)
			var col := lit_col if is_lit else dark_col
			px[off] = int(col.r * 255.0)
			px[off + 1] = int(col.g * 255.0)
			px[off + 2] = int(col.b * 255.0)
			px[off + 3] = 255
	return Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, px)


static func _humanize(raw: String) -> String:
	var parts := raw.strip_edges().replace("-", " ").replace("_", " ").split(" ", false)
	var out: Array[String] = []
	for p: String in parts:
		if p.length() > 0:
			out.append(p.substr(0, 1).to_upper() + p.substr(1).to_lower())
	return " ".join(out)


static func _clear_children_immediate(parent_node: Node) -> void:
	if parent_node == null:
		return
	var kids := parent_node.get_children()
	for k: Node in kids:
		parent_node.remove_child(k)
		k.free()
