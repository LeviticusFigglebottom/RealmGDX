extends CanvasLayer
## Lane scenes: the player's HUD for the places a journey reaches outside the valley (the hamlet, the Sunken Vault),
## built from the same pieces as the inn's and the valley's (docs/prod/ui/README.md): `hud_iron` vitals in the
## HudLayout VITALS region and the weapons at bottom right (HeroPlates, as in the valley and the inn), a small crosshair, the interact prompt as key caps and the player's words in PROMPT, an
## optional place plate in CLOCK (for a scene with no calendar), and the per-scene ControlsHelp (F1) in HELP.
## Nothing here prints developer state; the scene feeds it vitals and prompt words.
## One per player slot (the scene holds it); no player singletons, no RNG, text upright.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")
const KeyCapT := preload("res://ui/kit/ui_keycap.gd")
const HelpT := preload("res://ui/hud/controls_help.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const PlayerText := preload("res://ui/kit/player_text.gd")

var player_slot := 0
var scene_id: StringName = &"hamlet"
var scene: Object = null
var text_scale := 1.0
var show_vitals := true
var place_title := ""
var place_sub := ""

var _root: Control
var _vitals_panel: Control
var _plates: HeroPlates
var _cross: Control
var _prompt_panel: PanelContainer
var _prompt_row: HBoxContainer
var _prompt: Label
var _prompt_sig := ""
var _place_panel: PanelContainer
var _place_title: Label
var _place_sub: Label
var _help: HelpT
var _blocked := false
var _cross_wanted := true
var _was_paused := false


## `opts`: vitals (bool, default true), place (String), place_sub (String). Call before adding to the tree.
func setup(p_scene_id: StringName, p_scene: Object, p_slot: int, opts: Dictionary = {}) -> CanvasLayer:
	scene_id = p_scene_id
	scene = p_scene
	player_slot = p_slot
	show_vitals = bool(opts.get("vitals", true))
	place_title = String(opts.get("place", ""))
	place_sub = String(opts.get("place_sub", ""))
	name = "PlayerHud"
	return self


func _ready() -> void:
	layer = Metrics.LAYER_HUD
	process_mode = Node.PROCESS_MODE_ALWAYS
	text_scale = PlayerText.at(scene, text_scale)
	_build()
	get_viewport().size_changed.connect(_layout)
	_layout()


## The player turned the text size: the HUD is built again in it.
func set_text_scale(s: float) -> void:
	if is_equal_approx(s, text_scale):
		return
	text_scale = s
	if _root == null:
		return
	var help_up := is_help_visible()
	var pairs := _prompt_pairs
	remove_child(_root)
	_root.queue_free()
	_prompt_sig = ""
	_build()
	_layout()
	set_prompt(pairs)
	set_blocked(_blocked)
	if help_up != is_help_visible():
		toggle_help()


func _build() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_root)
	var vh := int(round(_viewport_size().y))
	_root.theme = SkinLib.build_theme(SkinLib.resolve_skin_id("hud", {}), 1.0, vh)
	var ink := Art.ink("hud_iron")
	var muted: Color = Art.palette("hud_iron")["muted"]

	# Vitals and weapons: the valley's own (HeroPlates).
	_plates = HeroPlates.new()
	_plates.mount(_root, text_scale)
	_vitals_panel = _plates.vitals
	_plates.show(show_vitals)

	# Crosshair: a small ivory cross on a dark backing, readable on light and dark stone.
	_cross = Control.new()
	_cross.name = "Crosshair"
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cross)
	for r: Rect2 in [Rect2(-9, -1, 6, 2), Rect2(3, -1, 6, 2), Rect2(-1, -9, 2, 6), Rect2(-1, 3, 2, 6)]:
		var sh := ColorRect.new()
		sh.color = Color(0.05, 0.04, 0.03, 0.72)
		sh.position = r.position - Vector2(1, 1)
		sh.size = r.size + Vector2(2, 2)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(sh)
		var c := ColorRect.new()
		c.color = Color(ink.r, ink.g, ink.b, 0.9)
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(c)

	# Interact prompt, bottom centre: key caps and the player's words on a wash.
	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "WorldPromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_prompt_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {content = Vector4(30.0, 8.0, 30.0, 8.0)}))
	_root.add_child(_prompt_panel)
	_prompt_row = HBoxContainer.new()
	_prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_row.add_theme_constant_override(&"separation", 10)
	_prompt_panel.add_child(_prompt_row)
	_prompt = _label("", float(Metrics.PROMPT_FONT + 2), Art.FONT_BODY_SEMI, ink, Metrics.FLOOR_BODY)
	_prompt.name = "WorldPrompt"
	_prompt_row.add_child(_prompt)
	Layout.tag(_prompt_panel, Layout.PROMPT)

	# Place plate, top right (only where no calendar sits there).
	_place_panel = PanelContainer.new()
	_place_panel.name = "PlacePlate"
	_place_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {content = Vector4(24.0, 8.0, 24.0, 8.0)}))
	_place_panel.visible = place_title != ""
	_root.add_child(_place_panel)
	var pv := VBoxContainer.new()
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_theme_constant_override(&"separation", 0)
	_place_panel.add_child(pv)
	_place_title = _label(place_title, 18.0, Art.FONT_LABEL, Art.accent("hud_iron"), Metrics.FLOOR_BODY)
	_place_title.name = "PlaceTitle"
	_place_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pv.add_child(_place_title)
	_place_sub = _label(place_sub, 14.0, Art.FONT_BODY_ITALIC, muted, Metrics.FLOOR_LABEL)
	_place_sub.name = "PlaceSub"
	_place_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place_sub.visible = place_sub != ""
	pv.add_child(_place_sub)
	Layout.tag(_place_panel, Layout.CLOCK)

	# Controls help (F1): this scene's keys as key caps, in its own region.
	_help = HelpT.new()
	_root.add_child(_help)
	_help.bind_scene(scene_id, scene, player_slot)


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_layout):
		vp.size_changed.disconnect(_layout)


func _label(t: String, base_du: float, font_path: String, col: Color, floor_du: int) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = SkinLib.load_font(font_path)
	if f != null:
		l.add_theme_font_override(&"font", f)
	l.add_theme_font_size_override(&"font_size", Metrics.font(base_du, Metrics.hud_text_scale(text_scale), floor_du))
	l.add_theme_color_override(&"font_color", col)
	Art.outline_label(l, 3 if base_du < 16.0 else 4)
	return l


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


func _layout() -> void:
	if _root == null:
		return
	var vs := _viewport_size()
	_plates.layout(vs)
	_cross.position = (vs * 0.5).round()
	_fit_prompt()
	_place_panel.reset_size()
	Layout.place(_place_panel, Layout.CLOCK, vs, Vector2(1.0, 0.0))
	_help.layout_in(vs)


func _fit_prompt() -> void:
	_prompt_panel.reset_size()
	var r: Rect2 = Layout.place(_prompt_panel, Layout.PROMPT, _viewport_size(), Vector2(0.5, 1.0))
	# Large text on a low screen: a prompt too wide to stand between the plates of the bottom row stands over them.
	for plate: Control in [_plates.vitals, _plates.weapons]:
		if plate != null and plate.is_visible_in_tree() and Rect2(plate.position, plate.size).grow(-1.0).intersects(r):
			r.position.y = minf(r.position.y, roundf(plate.position.y - Layout.GAP - r.size.y))
	_prompt_panel.position = r.position


# ------------------------------------------------------------------ feeding the HUD

## Health and stamina from the slot's own body (RigActor vitals); ticks the bars' easing. No magic is spent here.
func update_actor(a: Node, delta: float) -> void:
	if a == null or not is_instance_valid(a):
		return
	var v: Variant = a.get(&"vitals")
	if v == null:
		return
	_plates.feed(delta, float(v.hp) / maxf(1.0, float(v.max_hp)), float(v.stamina) / maxf(1.0, float(v.max_stamina)), 1.0, false)


## The weapons the hero carries here (the sockets at bottom right); `keys`: the scene answers the weapon keys.
func set_loadout(lo: WeaponLoadoutController, keys: bool) -> void:
	_plates.set_loadout(lo, keys)


## The prompt: up to two [action, words] pairs, each a key cap (read from the InputMap) and the player's words.
## An empty list hides it.
func set_prompt(pairs: Array) -> void:
	if _prompt == null:
		return
	_prompt_pairs = pairs.duplicate()
	var sig := str(KeyCapT.glyph_stamp()) + "#"   # pad <-> keys redraws the caps
	for p: Array in pairs:
		sig += String(p[0]) + ":" + String(p[1]) + "|"
	if sig != _prompt_sig:
		_prompt_sig = sig
		_prompt.text = String((pairs[0] as Array)[1]) if not pairs.is_empty() else ""
		for c in _prompt_row.get_children():
			_prompt_row.remove_child(c)
			if c != _prompt:
				c.queue_free()
		var ink := Art.ink("hud_iron")
		for i in pairs.size():
			var p: Array = pairs[i]
			if i > 0:
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(18.0, 0.0)
				gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_prompt_row.add_child(gap)
			var act := StringName(p[0])
			if act != &"":
				var caps := KeyCapT.action_caps(act, KeyCapT.pad_connected())
				if not caps.is_empty():
					_prompt_row.add_child(KeyCapT.new(caps[0], Metrics.hud_text_scale(text_scale), 15.0))
			if i == 0:
				_prompt_row.add_child(_prompt)
			else:
				var wl := _label(String(p[1]), float(Metrics.PROMPT_FONT + 2), Art.FONT_BODY_SEMI, ink, Metrics.FLOOR_BODY)
				wl.name = "PromptWords%d" % i
				_prompt_row.add_child(wl)
		if _prompt.get_parent() == null:
			_prompt_row.add_child(_prompt)
	_sync()


## Every action the prompt offers, in its words; "" when none shows.
func prompt_text() -> String:
	if _prompt_panel == null or not _prompt_panel.visible:
		return ""
	var words: PackedStringArray = []
	for c in _prompt_row.get_children():
		if c is Label and (c as Label).text.strip_edges() != "":
			words.append((c as Label).text)
	return " · ".join(words)


func get_prompt_panel() -> PanelContainer:
	return _prompt_panel


## A modal, pause, dialogue or activity window is up: the prompt, crosshair and help step aside (the help keeps the
## player's wish and comes back after).
func set_blocked(on: bool) -> void:
	_blocked = on
	if _help != null:
		_help.set_blocked(on)
	_sync()


func set_crosshair_wanted(on: bool) -> void:
	_cross_wanted = on
	_sync()


## The prompt and crosshair step aside while the game is paused (the scene's own process stops then).
var _prompt_pairs: Array = []


var _scale_t := 0.0


func _process(dt: float) -> void:
	_scale_t += dt
	if _scale_t >= 0.5:
		_scale_t = 0.0
		set_text_scale(PlayerText.at(scene, text_scale))
	if not _prompt_pairs.is_empty() and not _prompt_sig.begins_with(str(KeyCapT.glyph_stamp()) + "#"):
		set_prompt(_prompt_pairs)
	var p := get_tree().paused
	if p != _was_paused:
		_was_paused = p
		_sync()


func _sync() -> void:
	if _prompt_panel == null:
		return
	var off := _blocked or (is_inside_tree() and get_tree().paused)
	var has_txt := _prompt.text.strip_edges() != "" and not off
	_prompt_panel.visible = has_txt
	if has_txt:
		_fit_prompt()
	_cross.visible = _cross_wanted and not off


func set_place(title: String, sub: String = "") -> void:
	place_title = title
	place_sub = sub
	if _place_title == null:
		return
	_place_title.text = title
	_place_sub.text = sub
	_place_sub.visible = sub != ""
	_place_panel.visible = title != ""
	_layout()


func toggle_help() -> bool:
	if _help == null:
		return false
	var on: bool = _help.toggle()
	_layout()
	return on


func is_help_visible() -> bool:
	return _help != null and _help.is_shown()


func help() -> Control:
	return _help
