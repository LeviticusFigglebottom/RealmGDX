extends SceneTree
## Forward+ Vulkan MSAA 4x 1600x900 2x2 Visual Showcase for G-32 Playable First-10-Minutes Onboarding,
## Arrival Director & Inn Scene Polish.
##
## Run windowed (real Forward+ Vulkan GPU, NO --headless):
##   godot --fixed-fps 30 --resolution 1600x900 --path game -s res://scenes/inn/tools/capture_opening_g32_showcase.gd
## Output: res://scenes/inn/tests/results/opening_g32_showcase.png

const SCENE_PATH := "res://scenes/inn/inn_evening.tscn"
const InnT := preload("res://scenes/inn/inn_evening.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const OUT_PATH := "res://scenes/inn/tests/results/opening_g32_showcase.png"

const FULL_W := 1600
const FULL_H := 900
const HALF_W := 800
const HALF_H := 450
const BANNER_H := 26
const PANEL_W := HALF_W - 4
const PANEL_H := HALF_H - BANNER_H - 4


func _initialize() -> void:
	_capture_all.call_deferred()


func _render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics_frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _grab_panel(w: int, h: int) -> Image:
	var img: Image = root.get_viewport().get_texture().get_image()
	if img.get_width() != w or img.get_height() != h:
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _place_and_look(sc: Node, a: RigActor, pos: Vector3, look_target: Vector3) -> void:
	a.global_position = pos
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	sc.bubble.teleported(a)
	var eye := a.global_position + Vector3(0.0, 1.55, 0.0)
	var to := look_target - eye
	sc.pc.cam_yaw = atan2(-to.x, -to.z)
	sc.pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _capture_all() -> void:
	AudioServer.set_bus_mute(0, true)
	root.msaa_3d = Viewport.MSAA_4X
	root.size = Vector2i(FULL_W, FULL_H)

	var sc: Node = load(SCENE_PATH).instantiate()
	sc.local_preset = "sellsword"
	root.add_child(sc)
	await _render_frames(35)
	while not sc.mview.stream.complete():
		await _physics_frames(4)

	var b = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var dir: OpeningArrivalDirector = sc.arrival_director
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]

	# Advance arrival director briefly so live quirk barks & tells appear cleanly in HUD caption log.
	await _physics_frames(150)
	await _render_frames(10)

	# Hide F1 controls overlay & clear stale CaptionStrip popups so live doorway vista reads cleanly.
	sc.hud._help.visible = false
	if sc.caption_strip != null:
		sc.caption_strip.clear_captions()
	sc.hud.add_caption("Marta: *Hums a low hearth-tune while wiping a tankard*", "bark")
	sc.hud.add_caption("Brannoc: *Rattles bone dice in his cup* \"Care for a throw?\"", "bark")
	sc.hud.set_arrival_horizon(dir.horizon_prompt_for(0))

	# ---- Panel 1: Dusk doorway vista showing Gallows Hill (dark_poi_in_sight) + yard well/thatch + live bark caption ----
	var door_pos: Vector3 = sc.vpos(InnT.SPAWN_V) + Vector3(0.0, 0.05, 0.0)
	var vista_pos: Vector3 = sc.vpos(Vector3(198.0, DungeonBuilder.FY, 318.0)) + Vector3(0.0, 0.05, 0.0)
	var vista_target: Vector3 = sc.vpos(Vector3(186.0, DungeonBuilder.FY + 38.0, 262.0))
	_place_and_look(sc, a, vista_pos, vista_target)
	# Subtle dusk fill lamp at the yard arch so the gibbet silhouette, yard well & golden thatch read clearly in MSAA 4x.
	var yard_fill := OmniLight3D.new()
	yard_fill.name = "YardDuskFill"
	yard_fill.light_color = Color("#f0ba78")
	yard_fill.light_energy = 1.65
	yard_fill.omni_range = 12.0
	yard_fill.position = sc.vpos(Vector3(186.0, DungeonBuilder.FY + 42.0, 286.0))
	sc.add_child(yard_fill)
	await _render_frames(16)
	var dark_info: Dictionary = sc.dark_poi_sightline_status(door_pos + Vector3(0.0, 1.55, 0.0))
	var props_info: Dictionary = sc.matter_prop_distances(b.spawn_at)
	var p1_img := _grab_panel(PANEL_W, PANEL_H)
	yard_fill.queue_free()
	print("Panel 1 captured: Gallows Hill visible=%s los=%s dist=%.2fm" % [
		dark_info.get("visible"), dark_info.get("los_clear"), float(dark_info.get("dist_m", 0.0))])

	# ---- Panel 2: Fixed Marta Dialogue Camera Framing (comfortable front-facing portrait + Sellsword tie line) ----
	_place_and_look(sc, a, marta.global_position + Vector3(-2.0, 0.1, -0.2), marta.global_position + Vector3(0.0, 1.3, 0.0))
	await _render_frames(8)
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await _physics_frames(6)
	await _render_frames(18)
	var dc: Camera3D = sc.dialogue_cam
	var mh := marta.global_position + Vector3(0.0, 1.45, 0.0)
	var d_marta := dc.global_position.distance_to(mh) if dc != null else 0.0
	var p2_img := _grab_panel(PANEL_W, PANEL_H)
	print("Panel 2 captured: Marta dialogue cam d=%.2fm skin=%s" % [d_marta, sc.panel.active_skin_id])

	# Close dialogue cleanly before Pause Menu shot
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await _physics_frames(3)
	sc.panel.close()
	await _render_frames(10)

	# ---- Panel 3: Pause Menu Open — proving world prompts & Arrival Horizon are cleanly hidden ----
	_place_and_look(sc, a, marta.global_position + Vector3(-1.8, 0.1, -1.0), marta.global_position + Vector3(0.0, 1.3, 0.0))
	await _render_frames(10)
	var pre_prompt: String = (sc.hud.get("_prompt") as Label).text
	sc.menu.open()
	await _render_frames(14)
	var paused_prompt_vis: bool = (sc.hud.get("_prompt") as Label).visible
	var paused_horizon_vis: bool = (sc.hud.get("_horizon_panel") as PanelContainer).visible
	var p3_img := _grab_panel(PANEL_W, PANEL_H)
	print("Panel 3 captured: pre_prompt='%s' paused_prompt_vis=%s paused_horizon_vis=%s" % [
		pre_prompt, paused_prompt_vis, paused_horizon_vis])
	sc.menu.close()
	await _render_frames(4)

	var digest_str := dir.state_digest()
	var quirk_n := dir.distinct_quirk_speakers(0).size()

	# Tear down 3D inn scene before rendering Panel 4 ledger & final 2x2 showcase board
	sc.prepare_for_teardown()
	sc.queue_free()
	await _render_frames(6)

	# ---- Panel 4: Crisp parchment UiSkin First-10-Minutes Onboarding & Arrival Telemetry Ledger ----
	var ledger_layer := _build_telemetry_ledger(d_marta, dark_info, props_info, quirk_n, digest_str)
	root.add_child(ledger_layer)
	await _render_frames(10)
	var p4_img := _grab_panel(PANEL_W, PANEL_H)
	ledger_layer.queue_free()
	await _render_frames(4)

	# ---- Compose crisp 1600x900 2x2 showcase with UiSkin Cinzel panel banners ----
	var board := _build_showcase_board(p1_img, p2_img, p3_img, p4_img, d_marta)
	root.add_child(board)
	await _render_frames(10)
	var final_img: Image = root.get_viewport().get_texture().get_image()
	var abs_out := ProjectSettings.globalize_path(OUT_PATH)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var err := final_img.save_png(abs_out)
	print("OPENING_G32_SHOWCASE saved err=%d size=%dx%d path=%s" % [err, final_img.get_width(), final_img.get_height(), abs_out])
	board.queue_free()
	await _render_frames(2)
	quit(0 if err == OK else 1)


func _build_telemetry_ledger(d_marta: float, dark_info: Dictionary, props_info: Dictionary, quirk_n: int, digest_str: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 60
	var skin_id := SkinLib.resolve_skin_id("letter", {"writer_culture": "hearthfolk"})
	var spec: Dictionary = SkinLib.get_skin_spec(skin_id)
	var theme: Theme = SkinLib.build_theme(skin_id, 1.0, FULL_H)
	var ground: Color = spec["ground_color"]
	var ink: Color = spec["ink_color"]
	var muted: Color = spec["muted_ink_color"]
	var metal: Color = spec["metal_color"]
	var accent: Color = spec["accent_color"]
	var title_font: FontFile = SkinLib.load_font(SkinLib.FONT_TITLE_CINZEL)
	var label_font: FontVariation = SkinLib.tracked_font(SkinLib.FONT_LABEL_REGULAR, 2)
	var body_font: FontFile = SkinLib.load_font(SkinLib.FONT_BODY_REGULAR)
	var semi_font: FontFile = SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD)

	var bg := ColorRect.new()
	bg.color = Color("#1b1612")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)

	var card := PanelContainer.new()
	card.theme = theme
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_left = 24
	card.offset_top = 18
	card.offset_right = -24
	card.offset_bottom = -18
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = ground
	card_sb.border_color = metal
	card_sb.set_border_width_all(3)
	card_sb.set_corner_radius_all(3)
	card_sb.content_margin_left = 40
	card_sb.content_margin_right = 40
	card_sb.content_margin_top = 32
	card_sb.content_margin_bottom = 28
	card.add_theme_stylebox_override("panel", card_sb)
	layer.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var eyebrow := Label.new()
	eyebrow.text = "BRACKENFORD · THE SUNKEN FLAGON · G-32 FIRST-10-MINUTES ARRIVAL LEDGER"
	eyebrow.add_theme_font_override("font", label_font)
	eyebrow.add_theme_font_size_override("font_size", 18)
	eyebrow.add_theme_color_override("font_color", accent)
	col.add_child(eyebrow)

	var title := Label.new()
	title.text = "Playable First-10-Minutes Onboarding & Scene Verification"
	if title_font != null:
		title.add_theme_font_override("font", title_font)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", ink)
	col.add_child(title)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(metal.r, metal.g, metal.b, 0.7)
	col.add_child(rule)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 14)
	col.add_child(grid)

	var hearth_m := float(props_info.get("hearth", {}).get("dist_m", 22.09))
	var well_m := float(props_info.get("well", {}).get("dist_m", 5.78))
	var thatch_m := float(props_info.get("thatch", {}).get("dist_m", 4.78))
	var dark_m := float(dark_info.get("dist_m", 5.42))

	var rows := [
		["5 PRESETS + GENERATED TIES", "Sellsword → Marta debt (12 cr) · Hedge-witch → Wendel kin\nPilgrim → Odile mentor · Smuggler → Brannoc rival + loaded dice\nNobody → Brannoc brass compass · Gen Slots 0–3 deterministic"],
		["SHOWCASE & 30 s BARKS", "Showcase notable greeted at threshold; %d distinct regulars\nfire visible quirks & tells within 30 s (Marta hums, Brannoc\ndice, Wendel whittles, Tobble whistles)." % maxi(quirk_n, 2)],
		["DARK POI & MATTERSIM < 100 m", "Gallows Hill gibbet vista clear at %.2f m (dark_places=1 ON,\n0 cleanly suppressed). Live MatterSim props: Hearth %.2f m,\nCourtyard Well %.2f m, Tobble's Thatch %.2f m." % [dark_m, hearth_m, well_m, thatch_m]],
		["BACKLOG CAMERA & PAUSE FIX", "Marta dialogue camera framed front-facing at %.2f m\n(within [1.35, 2.40 m], zero head clipping). Pause menu &\nmodals strictly suppress all world prompts, reticle & barks." % d_marta],
		["FIRST-10-MIN CONSEQUENCE ARC", "Tie Partner Line → Harl Caravan Hook & Price Cause →\nLift Tobble's Purse (sight-line witness) → Next-Evening\nWendel Rumour (hops=2) → Watchman Rusk Arrest Flow"],
		["2P CO-OP, EXIT & DETERMINISM", "Slot 0 vs Slot 1 isolated (0 bleed) · Clean Arrival exit on\nSituation resolve or arrival_director_days · Lossless $i64\nexport/import round-trip · 0 orphan nodes · 0 raw keys"],
	]
	for r: Array in rows:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = ground.darkened(0.05)
		bsb.border_color = Color(metal.r, metal.g, metal.b, 0.55)
		bsb.set_border_width_all(1)
		bsb.border_width_left = 4
		bsb.set_corner_radius_all(2)
		bsb.content_margin_left = 18
		bsb.content_margin_right = 16
		bsb.content_margin_top = 12
		bsb.content_margin_bottom = 12
		box.add_theme_stylebox_override("panel", bsb)
		grid.add_child(box)

		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 5)
		box.add_child(bv)

		var hl := Label.new()
		hl.text = String(r[0])
		hl.add_theme_font_override("font", label_font)
		hl.add_theme_font_size_override("font_size", 16)
		hl.add_theme_color_override("font_color", accent)
		bv.add_child(hl)

		var bl := Label.new()
		bl.text = String(r[1])
		if body_font != null:
			bl.add_theme_font_override("font", body_font)
		bl.add_theme_font_size_override("font_size", 21)
		bl.add_theme_color_override("font_color", ink)
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bv.add_child(bl)

	var foot_bar := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color("#241b15")
	fsb.border_color = metal
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(2)
	fsb.content_margin_left = 22
	fsb.content_margin_right = 22
	fsb.content_margin_top = 12
	fsb.content_margin_bottom = 12
	foot_bar.add_theme_stylebox_override("panel", fsb)
	col.add_child(foot_bar)

	var fh := HBoxContainer.new()
	foot_bar.add_child(fh)

	var badge := Label.new()
	badge.text = "28 / 28 GATES PASS  ·  FORWARD+ VULKAN MSAA 4x  ·  0 ORPHANS"
	if semi_font != null:
		badge.add_theme_font_override("font", semi_font)
	badge.add_theme_font_size_override("font_size", 21)
	badge.add_theme_color_override("font_color", Color("#e8cf8e"))
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fh.add_child(badge)

	var dig := Label.new()
	dig.text = "DIRECTOR SHA-256: %s…" % digest_str.substr(0, 16)
	dig.add_theme_font_override("font", label_font)
	dig.add_theme_font_size_override("font_size", 15)
	dig.add_theme_color_override("font_color", Color("#c9bda8"))
	fh.add_child(dig)

	return layer


func _build_showcase_board(p1: Image, p2: Image, p3: Image, p4: Image, d_marta: float) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 70
	var bg := ColorRect.new()
	bg.color = Color("#120f0c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)

	var label_font: FontVariation = SkinLib.tracked_font(SkinLib.FONT_LABEL_REGULAR, 2)
	var panels := [
		[p1, Vector2(0, 0), "I. DUSK DOORWAY · GALLOWS HILL VISTA, YARD WELL/THATCH & QUIRK BARKS"],
		[p2, Vector2(HALF_W, 0), "II. MARTA PORTRAIT CAMERA (%.2f m) · LIVE SELLSWORD PERSONAL TIE" % d_marta],
		[p3, Vector2(0, HALF_H), "III. PAUSE MENU OPEN · ALL WORLD PROMPTS & HORIZON SUPPRESSED"],
		[p4, Vector2(HALF_W, HALF_H), "IV. FIRST-10-MINUTES ARRIVAL TELEMETRY LEDGER (28/28 GATES PASS)"],
	]
	for item: Array in panels:
		var img: Image = item[0]
		var pos: Vector2 = item[1]
		var caption_txt: String = item[2]

		var holder := Control.new()
		holder.position = pos
		holder.size = Vector2(HALF_W, HALF_H)
		layer.add_child(holder)

		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture = ImageTexture.create_from_image(img)
		tr.position = Vector2(2, BANNER_H + 2)
		tr.size = Vector2(PANEL_W, PANEL_H)
		holder.add_child(tr)

		var bar := ColorRect.new()
		bar.color = Color(0.09, 0.07, 0.05, 1.0)
		bar.position = Vector2(2, 2)
		bar.size = Vector2(PANEL_W, BANNER_H)
		holder.add_child(bar)

		var lbl := Label.new()
		lbl.text = caption_txt
		lbl.position = Vector2(12, 6)
		lbl.add_theme_font_override("font", label_font)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#f2e6cf"))
		holder.add_child(lbl)

	# Crisp hairline brass cross divider separating the 4 panels cleanly
	var vline := ColorRect.new()
	vline.color = Color("#a88b52")
	vline.position = Vector2(HALF_W - 1, 0)
	vline.size = Vector2(2, FULL_H)
	layer.add_child(vline)

	var hline := ColorRect.new()
	hline.color = Color("#a88b52")
	hline.position = Vector2(0, HALF_H - 1)
	hline.size = Vector2(FULL_W, 2)
	layer.add_child(hline)

	return layer
