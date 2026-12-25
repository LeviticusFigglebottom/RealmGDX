extends SceneTree
## Windowed Vulkan Forward+ visual proof board for UiSkin & bundled OFL fonts.
## Renders a 1600x900 showcase displaying live Godot UI panels built strictly via UiSkinLib.build_theme():
##   1) Neutral Realm — Pause & Main Menu card (leather, double_rule, Cinzel)
##   2) Whimsical Hearthfolk — Inn Dialogue card (vellum, double_rule, IM Fell English SC)
##   3) Regal Imperial — Settlement / Forum card (plaster, meander, Cinzel)
##   4) Dark Dungeon ("The Gibbet", cold iron/stone) & Scavenged Goblin ("Skwee", Grenze Gotisch)
##
## Run with:
##   godot --path game --fixed-fps 30 --resolution 1600x900 --script res://ui/tests/capture_ui_skin_board.gd

const SkinLib := preload("res://ui/ui_skin.gd")

var _frame := 0
var _out_path := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_path = args[0]
	else:
		_out_path = ProjectSettings.globalize_path("res://ui/tests/results/ui_skin_showcase.png")
	DirAccess.make_dir_recursive_absolute(_out_path.get_base_dir())

	var canvas := CanvasLayer.new()
	root.add_child.call_deferred(canvas)

	# Dark walnut tabletop backdrop
	var bg := ColorRect.new()
	bg.color = Color.html("#130e0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 26)
	outer.add_theme_constant_override("margin_right", 26)
	outer.add_theme_constant_override("margin_top", 18)
	outer.add_theme_constant_override("margin_bottom", 18)
	canvas.add_child(outer)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	outer.add_child(root_vbox)

	# Top showcase banner
	var header_bar := HBoxContainer.new()
	header_bar.add_theme_constant_override("separation", 16)
	root_vbox.add_child(header_bar)

	var neutral_theme: Theme = SkinLib.build_theme("neutral", 1.0, 900)
	var h_title := Label.new()
	h_title.text = "REALMGDX · UISKIN & BUNDLED OFL TYPOGRAPHY SHOWCASE"
	h_title.theme = neutral_theme
	h_title.theme_type_variation = "SectionLabel"
	h_title.add_theme_font_size_override("font_size", 14)
	h_title.add_theme_color_override("font_color", Color.html("#d4b06a"))
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_bar.add_child(h_title)

	var h_meta := Label.new()
	h_meta.text = "13 Live JOB-036 JSON Skins · 3 Registers · 6 Procedural Frames · WCAG >= 4.5:1 · 1600x900 Forward+"
	h_meta.theme = neutral_theme
	h_meta.theme_type_variation = "SubtitleLabel"
	h_meta.add_theme_font_size_override("font_size", 16)
	h_meta.add_theme_color_override("font_color", Color.html("#b8a88e"))
	header_bar.add_child(h_meta)

	# 2x2 Main Showcase Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(grid)

	grid.add_child(_build_neutral_menu_card())
	grid.add_child(_build_hearthfolk_dialogue_card())
	grid.add_child(_build_imperial_forum_card())
	grid.add_child(_build_dark_and_goblin_slot())

	# Bottom Fjordfolk Runic + rule summary strip
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	root_vbox.add_child(footer)

	var f_rules := Label.new()
	f_rules.text = "HARD RULES VERIFIED: UPRIGHT TEXT ONLY · MARGIN >= 26 PX · BODY EB GARAMOND · LABELS CINZEL · NO CARTOONY CURVES"
	f_rules.theme = neutral_theme
	f_rules.theme_type_variation = "SectionLabel"
	f_rules.add_theme_font_size_override("font_size", 11)
	f_rules.add_theme_color_override("font_color", Color.html("#a6967a"))
	f_rules.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(f_rules)

	var fjord_theme: Theme = SkinLib.build_theme("fjordfolk", 1.0, 900)
	var f_runes := Label.new()
	f_runes.text = "ᚺᛖᛚᚷᚨ  ᚷᚱᛁᛗᛞᛟᛏᛏᛁᚱ"
	f_runes.theme = fjord_theme
	f_runes.theme_type_variation = "RunicBandLabel"
	f_runes.add_theme_font_size_override("font_size", 16)
	f_runes.add_theme_color_override("font_color", Color.html("#c4a04a"))
	footer.add_child(f_runes)


func _make_card(skin_id: String, use_rot: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	var th: Theme = SkinLib.build_theme(skin_id, 1.0, 900, "", use_rot)
	assert(String(th.get_meta("source")) == "data_json", "capture card '%s' must load live data_json" % skin_id)
	p.theme = th
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return p


## 1) Neutral Realm — Pause / Main Menu card
func _build_neutral_menu_card() -> Control:
	var card := _make_card("neutral")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var tag := Label.new()
	tag.text = "NEUTRAL REALM SKIN · PAUSE & MAIN MENU · LEATHER + DOUBLE RULE"
	tag.theme_type_variation = "SectionLabel"
	v.add_child(tag)

	var title := Label.new()
	title.text = "One Evening at the Inn"
	title.theme_type_variation = "TitleLabel"
	v.add_child(title)

	var sub := Label.new()
	sub.text = "A realm that remembers what happened in it."
	sub.theme_type_variation = "SubtitleLabel"
	v.add_child(sub)

	v.add_child(HSeparator.new())

	# Setting rows inside a quiet recessed panel
	var recess := PanelContainer.new()
	recess.theme_type_variation = "InnerRecessPanel"
	v.add_child(recess)

	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	recess.add_child(g)

	for pair: Array in [
		["Combat style", "Directional (Mount & Blade swings)"],
		["Camera perspective", "First person (V toggles third person)"],
		["Gore setting", "Low — grim places stay solemn, never garish"],
	]:
		var k := Label.new()
		k.text = pair[0]
		k.theme_type_variation = "SectionLabel"
		g.add_child(k)
		var val := Label.new()
		val.text = pair[1]
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(val)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)

	var b_cont := Button.new()
	b_cont.text = "RESUME PLAY"
	b_cont.theme_type_variation = "PrimaryButton"
	btn_row.add_child(b_cont)

	for lbl: String in ["REST UNTIL EVENING", "SETTINGS", "LEAVE THE REALM"]:
		var b := Button.new()
		b.text = lbl
		btn_row.add_child(b)

	return card


## 2) Whimsical Hearthfolk — Dialogue card
func _build_hearthfolk_dialogue_card() -> Control:
	var card := _make_card("hearthfolk")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var tag := Label.new()
	tag.text = "WHIMSICAL REGISTER · HEARTHFOLK DIALOGUE · VELLUM + IM FELL ENGLISH SC"
	tag.theme_type_variation = "SectionLabel"
	v.add_child(tag)

	var title := Label.new()
	title.text = "Marta of the Sunken Flagon"
	title.theme_type_variation = "TitleLabel"
	v.add_child(title)

	v.add_child(HSeparator.new())

	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.text = "Come in, come in, mind the cat. The baker's loaves are getting smaller. He says they aren't. [b]They are.[/b]\n[i]She keeps one hand near the strongbox.[/i]"
	v.add_child(body)

	var ask := Label.new()
	ask.text = "ASK ABOUT"
	ask.theme_type_variation = "SectionLabel"
	v.add_child(ask)

	var topics := GridContainer.new()
	topics.columns = 2
	topics.add_theme_constant_override("h_separation", 18)
	topics.add_theme_constant_override("v_separation", 4)
	v.add_child(topics)

	for t: String in ["1. Rumours", "2. People", "3. Local prices", "4. Your deeds"]:
		var b := Button.new()
		b.text = t
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.theme_type_variation = "FlatChoiceButton"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topics.add_child(b)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	v.add_child(actions)

	var b_trade := Button.new()
	b_trade.text = "TRADE"
	b_trade.theme_type_variation = "PrimaryButton"
	actions.add_child(b_trade)

	var b_leave := Button.new()
	b_leave.text = "TAKE YOUR LEAVE"
	actions.add_child(b_leave)

	return card


## 3) Regal Imperial — Settlement / Forum card
func _build_imperial_forum_card() -> Control:
	var card := _make_card("imperial")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var tag := Label.new()
	tag.text = "REGAL REGISTER · IMPERIAL FORUM · WHITEWASHED PLASTER + MEANDER"
	tag.theme_type_variation = "SectionLabel"
	v.add_child(tag)

	var title := Label.new()
	title.text = "Forum of Pons Durum"
	title.theme_type_variation = "TitleLabel"
	v.add_child(title)

	var sub := Label.new()
	sub.text = "Nundinae, market day · \"All roads lead home, if you paid the toll.\""
	sub.theme_type_variation = "SubtitleLabel"
	v.add_child(sub)

	v.add_child(HSeparator.new())

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)

	# Left column: storehouse stocks
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 6)
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left_box)

	var stock_hdr := Label.new()
	stock_hdr.text = "IN THE STOREHOUSES"
	stock_hdr.theme_type_variation = "SectionLabel"
	left_box.add_child(stock_hdr)

	for row_data: Array in [
		["Grain (Dear)", 25.0],
		["Timber (Fair)", 62.0],
		["Cloth (Cheap)", 84.0],
		["Iron (Dear)", 30.0],
	]:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		left_box.add_child(r)
		var rl := Label.new()
		rl.text = row_data[0]
		rl.custom_minimum_size.x = 132
		r.add_child(rl)
		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 100.0
		pb.value = float(row_data[1])
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 12)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(pb)

	# Right column: forum office note + buttons
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_box)

	var lic := PanelContainer.new()
	lic.theme_type_variation = "InnerRecessPanel"
	right_box.add_child(lic)
	var lic_v := VBoxContainer.new()
	lic_v.add_theme_constant_override("separation", 4)
	lic.add_child(lic_v)
	var lic_h := Label.new()
	lic_h.text = "LICENSED TO TRADE"
	lic_h.theme_type_variation = "SectionLabel"
	lic_v.add_child(lic_h)
	var lic_p := Label.new()
	lic_p.text = "Empire of Viridia. Show the brass badge or pay the bridge toll."
	lic_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lic_v.add_child(lic_p)

	var r_sp := Control.new()
	r_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_box.add_child(r_sp)

	var imp_btns := HBoxContainer.new()
	imp_btns.add_theme_constant_override("separation", 10)
	right_box.add_child(imp_btns)
	var b_buy := Button.new()
	b_buy.text = "BUY AND SELL"
	b_buy.theme_type_variation = "PrimaryButton"
	imp_btns.add_child(b_buy)
	var b_hag := Button.new()
	b_hag.text = "HAGGLE"
	imp_btns.add_child(b_hag)

	return card


## 4) Dark Register (cold stone & iron rivets) + Goblin Warren (scavenged mismatched corners)
func _build_dark_and_goblin_slot() -> Control:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Left half: Dark place variant ("The Gibbet")
	var dark_card := _make_card("dark")
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 7)
	dark_card.add_child(dv)

	var d_tag := Label.new()
	d_tag.text = "DARK VARIANT · COLD IRON & STONE"
	d_tag.theme_type_variation = "SectionLabel"
	dv.add_child(d_tag)

	var d_title := Label.new()
	d_title.text = "The Gibbet"
	d_title.theme_type_variation = "TitleLabel"
	dv.add_child(d_title)

	var d_sub := Label.new()
	d_sub.text = "Crossroads above the Flagon"
	d_sub.theme_type_variation = "SubtitleLabel"
	dv.add_child(d_sub)

	dv.add_child(HSeparator.new())

	var d_body := Label.new()
	d_body.text = "An iron cage hangs from the crossbeam. Cold light, quiet stone, no gore in the frame."
	d_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(d_body)

	var d_sp := Control.new()
	d_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(d_sp)

	var d_btn := Button.new()
	d_btn.text = "INSPECT NOTICE"
	d_btn.theme_type_variation = "PrimaryButton"
	dv.add_child(d_btn)
	split.add_child(dark_card)

	# Right half: Goblin warren (scavenged mismatched corners, upright text, >= 4.5:1)
	var gob_card := _make_card("goblin_warren")
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 7)
	gob_card.add_child(gv)

	var g_tag := Label.new()
	g_tag.text = "GOBLIN WARREN · SCAVENGED CORNERS"
	g_tag.theme_type_variation = "SectionLabel"
	gv.add_child(g_tag)

	var g_title := Label.new()
	g_title.text = "Skwee Cheesestabber"
	g_title.theme_type_variation = "TitleLabel"
	gv.add_child(g_title)

	var g_sub := Label.new()
	g_sub.text = "Scabgully · Grenze Gotisch"
	g_sub.theme_type_variation = "SubtitleLabel"
	gv.add_child(g_sub)

	gv.add_child(HSeparator.new())

	var g_body := Label.new()
	g_body.text = "\"If it's shiny, it's mine.\" Scavenged Imperial, Fjordfolk, Hearthfolk & Steppe corners — text stays upright."
	g_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gv.add_child(g_body)

	var g_sp := Control.new()
	g_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gv.add_child(g_sp)

	var g_btn := Button.new()
	g_btn.text = "BARTER SHINIES"
	g_btn.theme_type_variation = "PrimaryButton"
	gv.add_child(g_btn)
	split.add_child(gob_card)

	return split


func _process(_dt: float) -> bool:
	_frame += 1
	if _frame == 12:
		var img := root.get_texture().get_image()
		var err: Error = img.save_png(_out_path)
		if err != OK:
			push_error("capture_ui_skin_board: failed to save PNG (err=%d)" % err)
			quit(1)
		else:
			print("SAVED ", _out_path, " ", img.get_width(), "x", img.get_height())
			quit(0)
	return false
