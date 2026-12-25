extends SceneTree
## Hub empty states (polish round three, R27 "empty Character, Companions, Council and Crime pages").
## A new journey binds no ledger to these four pages. Each must then be a designed page, not two blank panes:
## the detail pane shows the page's own art over its flourish, the empty line, and a line of guidance that says
## in the player's words how the page fills. When the page does hold something (a perk, a rank), the crest and
## the guidance stay away: the empty states are the fallback when data is absent, never laid over data.
## Checks, per page: art visible with a texture, guidance visible and worded for players (no bullet glyphs, no
## developer words), guidance and empty line at WCAG >= 4.5:1 on the ground they lie on, art inside the pane.
## Headless: godot --headless --path game --script res://ui/tests/test_hub_empty_states.gd   (exit = failed checks)

const HostT := preload("res://ui/screens/player_screens_host.gd")
const CharacterScreenT := preload("res://ui/screens_m7/character_screen.gd")
const Page := preload("res://ui/screens/hub_page.gd")

const PAGES: Array[StringName] = [&"character", &"companions", &"council", &"crime"]
## Words that belong to the code, not to the realm.
const DEV_WORDS: Array[String] = ["slot", "bound", "null", "n/a", "ledger is", "session", "todo", "debug"]
const GLYPHS: Array[String] = ["●", "◇", "✓", "▲", "■", "•"]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s" % ["PASS" if cond else "FAIL", msg])


func _run() -> void:
	await _check_new_journey()
	await _check_bound_page_keeps_its_data()
	print("HUB_EMPTY_STATES_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


## Every EmptyState box directly in `pane`.
func _empty_states(pane: Node) -> Array[Control]:
	var out: Array[Control] = []
	for c in pane.get_children():
		if c.has_meta(&"hub_empty_state") and not c.is_queued_for_deletion():
			out.append(c as Control)
	return out


## The colour a label lies on: the nearest ancestor panels' grounds, composited from the first opaque one up.
func _ground_colour(ctrl: Control) -> Color:
	var layers: Array[Color] = []
	var n: Node = ctrl.get_parent()
	while n != null:
		if n is PanelContainer:
			var sb: StyleBox = (n as PanelContainer).get_theme_stylebox(&"panel")
			var col := _stylebox_colour(sb)
			if col.a > 0.0:
				layers.append(col)
				if col.a >= 0.999:
					break
		n = n.get_parent()
	var out := Color(0, 0, 0, 1)
	for i in range(layers.size() - 1, -1, -1):
		var c: Color = layers[i]
		out = Color(lerpf(out.r, c.r, c.a), lerpf(out.g, c.g, c.a), lerpf(out.b, c.b, c.a), 1.0)
	return out


func _stylebox_colour(sb: StyleBox) -> Color:
	if sb is StyleBoxFlat:
		var sf := sb as StyleBoxFlat
		return sf.bg_color if sf.draw_center else Color(0, 0, 0, 0)
	if sb is StyleBoxTexture:
		var st := sb as StyleBoxTexture
		return _centre_mean(st.texture, false) * st.modulate_color if st.draw_center else Color(0, 0, 0, 0)
	# The kit's nine-slice (ui/kit/ui_nine_slice.gd): a flat colour, a tiling ground over it, else the art's centre.
	if sb != null and "ground_color" in sb and "ground" in sb:
		if not bool(sb.get("draw_center")):
			return Color(0, 0, 0, 0)
		var under: Color = sb.get("ground_color")
		var gtex: Texture2D = sb.get("ground")
		var top := Color(0, 0, 0, 0)
		if gtex != null:
			top = _centre_mean(gtex, true) * (sb.get("ground_modulate") as Color)
		else:
			top = _centre_mean(sb.get("texture") as Texture2D, false)
		top *= sb.get("modulate") as Color
		if under.a <= 0.0:
			return top
		var a := top.a
		return Color(lerpf(under.r, top.r, a), lerpf(under.g, top.g, a), lerpf(under.b, top.b, a), maxf(under.a, a))
	return Color(0, 0, 0, 0)


## Mean colour of a texture: the whole tile, or a 9x9 patch at the centre of a nine-slice.
func _centre_mean(tex: Texture2D, whole: bool) -> Color:
	if tex == null:
		return Color(0, 0, 0, 0)
	var img := tex.get_image()
	if img == null or img.is_empty():
		return Color(0, 0, 0, 0)
	if img.is_compressed():
		img.decompress()
	var acc := Color(0, 0, 0, 0)
	var k := 0
	if whole:
		var step := maxi(1, img.get_width() / 32)
		for y in range(0, img.get_height(), step):
			for x in range(0, img.get_width(), step):
				acc += img.get_pixel(x, y)
				k += 1
	else:
		var cx := img.get_width() / 2
		var cy := img.get_height() / 2
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				acc += img.get_pixel(clampi(cx + dx, 0, img.get_width() - 1), clampi(cy + dy, 0, img.get_height() - 1))
				k += 1
	return acc / float(maxi(k, 1))


func _player_words(text: String) -> bool:
	var low := text.to_lower()
	for w in DEV_WORDS:
		if low.contains(w):
			return false
	for g in GLYPHS:
		if text.contains(g):
			return false
	return text.strip_edges() != "" and not text.contains("_")


func _check_new_journey() -> void:
	print("-- New journey: the four pages unbound, 1920x1080 --")
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.size_2d_override = Vector2i(1600, 900)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var host: Control = HostT.new()
	host.manage_mouse_mode = false
	host.input_enabled = false
	vp.add_child(host)
	await process_frame
	for sid: StringName in PAGES:
		host.open_screen(sid)
		await process_frame
		await process_frame
		var scr: Control = host.get_screen(sid)
		var pane: Control = scr.get("_right_box")
		var states := _empty_states(pane)
		_ok(states.size() >= 1, "%s: the detail pane has a designed empty state (%d)" % [sid, states.size()])
		if states.is_empty():
			continue
		var first: Control = states[0]
		var art_row: Control = first.get_node_or_null("PageArt")
		var guide: Label = first.get_node_or_null("Guidance")
		var line: Label = null
		for c in first.get_children():
			if c is Label and c != guide:
				line = c
		var pics := 0
		if art_row != null:
			for p in art_row.get_children():
				if p is TextureRect and (p as TextureRect).texture != null:
					pics += 1
		_ok(art_row != null and art_row.is_visible_in_tree() and pics >= 1,
			"%s: the page's art shows over the rule (%d image(s))" % [sid, pics])
		_ok(guide != null and guide.is_visible_in_tree() and guide.text.length() >= 40,
			"%s: a line of guidance shows under the empty line" % sid)
		if guide == null or line == null:
			continue
		_ok(_player_words(line.text) and _player_words(guide.text),
			"%s: worded for players: '%s' / '%s'" % [sid, line.text, guide.text])
		var ground := _ground_colour(guide)
		var c_guide := UiSkin.contrast_ratio(guide.get_theme_color(&"font_color"), ground)
		var c_line := UiSkin.contrast_ratio(line.get_theme_color(&"font_color"), ground)
		_ok(c_guide >= 4.5 and c_line >= 4.5,
			"%s: contrast on the pane's ground guidance %.2f:1, line %.2f:1 (>= 4.5)" % [sid, c_guide, c_line])
		_ok(guide.get_theme_font_size(&"font_size") >= 14, "%s: guidance at the hub text floor (%d >= 14)" % [sid, guide.get_theme_font_size(&"font_size")])
		var pane_rect := (scr.get("_right_panel") as Control).get_global_rect()
		var art_rect := art_row.get_global_rect() if art_row != null else Rect2()
		_ok(pane_rect.grow(1.0).encloses(art_rect) and art_rect.size.y >= 40.0,
			"%s: the art lies inside the detail pane (%s in %s)" % [sid, str(art_rect), str(pane_rect)])
		# Only one crest to a pane.
		var crests := 0
		for st: Control in states:
			var ar: Control = st.get_node_or_null("PageArt")
			if ar != null and ar.visible:
				crests += 1
		_ok(crests == 1, "%s: one crest to the pane (%d)" % [sid, crests])
	host.close()
	vp.queue_free()
	await process_frame


func _check_bound_page_keeps_its_data() -> void:
	print("-- A page with something in it: no crest over the data --")
	# The rule itself, on a pane built line by line as the pages build theirs.
	var pane := VBoxContainer.new()
	pane.custom_minimum_size = Vector2(500, 400)
	Page.set_empty_art(pane, "hud_iron/crest", "Every mark you earn is entered here.")
	root.add_child(pane)
	var head := Label.new()
	head.theme_type_variation = "SectionLabel"
	head.text = "PERKS"
	pane.add_child(head)
	var perk := Label.new()
	perk.text = "Riposte (5)"
	pane.add_child(perk)
	pane.add_child(HSeparator.new())
	var after_data := Page.empty_state(Label.new())
	pane.add_child(after_data)
	await process_frame
	_ok(not (after_data.get_node("PageArt") as Control).visible and not (after_data.get_node("Guidance") as Control).visible,
		"an empty line under a real line: no crest, no guidance")
	pane.remove_child(perk)
	perk.free()
	var bare := VBoxContainer.new()
	Page.set_empty_art(bare, "hud_iron/crest", "Every mark you earn is entered here.")
	root.add_child(bare)
	var h2 := Label.new()
	h2.theme_type_variation = "SectionLabel"
	h2.text = "FACTIONS"
	bare.add_child(h2)
	var lead := Page.empty_state(Label.new())
	bare.add_child(lead)
	_ok((lead.get_node("PageArt") as Control).visible, "a heading and an empty line: the crest shows at once")
	var later := Label.new()
	later.text = "Hearth Watch: Sworn"
	bare.add_child(later)
	await process_frame
	await process_frame
	_ok(not (lead.get_node("PageArt") as Control).visible,
		"a real line added after the empty one: the crest goes once the page has finished")
	pane.queue_free()
	bare.queue_free()

	# A Character page with a proven blade: wherever a crest shows, its pane is bare.
	var prog := ProgressionWorld.new(7701)
	prog.join_player(0, "Wren", 400, 1001, 1001)
	for _i in 40:
		prog.weapon_skills.record_combat_use(0, "wpn.blade.arming", "riposte", {"target_kind": "live_foe", "threat_mult": 1.0})
	var scr: Control = CharacterScreenT.new()
	scr.custom_minimum_size = Vector2(1100, 600)
	root.add_child(scr)
	await process_frame
	scr.call("bind", 0, prog, "clanfolk")
	var with_data := 0
	var crest_over_data := 0
	for tab: StringName in [&"overview", &"skills", &"factions", &"honours"]:
		scr.call("select_tab", tab)
		await process_frame
		await process_frame
		var rb: Control = scr.get("_right_box")
		if not Page.pane_is_bare(rb):
			with_data += 1
		for st: Control in _empty_states(rb):
			var ar: Control = st.get_node_or_null("PageArt")
			if ar != null and ar.visible and not Page.pane_is_bare(rb, st):
				crest_over_data += 1
	_ok(with_data >= 1 and crest_over_data == 0,
		"character page with a proven blade: %d tab(s) hold data, %d crest(s) laid over data" % [with_data, crest_over_data])
	scr.queue_free()
	await process_frame
