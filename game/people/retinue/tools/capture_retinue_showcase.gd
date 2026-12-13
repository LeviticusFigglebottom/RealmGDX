extends SceneTree
## Windowed Forward+ Vulkan 1920x1080 Showcase Capture for Companion Campfire Relationships,
## Sworn Retinue Loyalty Arcs & Tactical Formation Morale (`game/people/retinue/`).
##
## Renders into:
##   game/people/retinue/tests/results/companion_retinue_tactics_showcase.png
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://people/retinue/tools/capture_retinue_showcase.gd

const CAP_W := 1920
const CAP_H := 1080
const HDR_H := 46
const GAP := 10
const PAD := 12

const VIEW_W := 1396
const VIEW_H := 740
const SIDE_W := 490
const SIDE_H := 740
const BOT_H := 264

var _font_title: Font
var _font_label: Font
var _font_body: Font
var _font_semi: Font


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("capture_retinue_showcase: VoxelVolume GDExtension unavailable. Run --headless --import first.")
		quit(1)
		return

	var out_dir := ProjectSettings.globalize_path("res://people/retinue/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.85, 0.25, 0.45, 1.15))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.45, 0.25))

	_font_title = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	_font_label = UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 1)
	_font_body = UiSkin.load_font(UiSkin.FONT_BODY_REGULAR)
	_font_semi = UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

	await process_frame
	print("=== REALMGDX COMPANION RETINUE & TACTICAL FORMATION SHOWCASE (1920x1080 Forward+) ===")

	# 1. Run deterministic live retinue loyalty, campfire friction & tactical morale scenario
	var scen := _run_retinue_scenario()

	# 2. Render panoramic 1396x740 dusk hilltop war-council diorama in Forward+ Vulkan MSAA 4x
	print("  [1/2] Rendering dusk hilltop war-council, heraldic banner, lantern map-table & 5-companion SHIELD_WALL...")
	var council_img := await _render_council_viewport(scen)

	# 3. Compose full 1920x1080 obsidian-and-gold UiSkin telemetry showcase
	print("  [2/2] Composing 1920x1080 obsidian-and-gold UiSkin roster, tactical matrix, morale & CaptionStrip HUD...")
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var ui_theme: Theme = UiSkin.build_theme("dark", 0.90, CAP_H)
	var bg := ColorRect.new()
	bg.color = Color("#0b0d14")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# --- Top Obsidian & Gold Header Bar ---
	var hdr := _styled_panel(Color("#12141e"), Color("#b89146"), 10, 0, 1)
	hdr.theme = ui_theme
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALM: LIVING WORLD — SWORN RETINUE LOYALTY ARCS, CAMPFIRE BONDS & TACTICAL FORMATIONS", 16, Color("#f6dfa6"), _font_title))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(hsp)
	hhb.add_child(_lbl("1920x1080 Forward+ MSAA 4x  ·  6 Medieval Archetypes  ·  5 Formations  ·  $i64 Morale  ·  G-33 Emblems  ·  146 Verified SFX", 11, Color("#cbb88f"), _font_semi))

	# --- Main Panoramic 3D Dusk Hilltop Viewport Frame ---
	var vx := float(PAD)
	var vy := float(HDR_H + 8)
	var vframe := ColorRect.new()
	vframe.color = Color("#a8833e")
	vframe.position = Vector2(vx - 1, vy - 1)
	vframe.size = Vector2(VIEW_W + 2, VIEW_H + 2)
	ui_svp.add_child(vframe)

	var vtex := TextureRect.new()
	vtex.texture = ImageTexture.create_from_image(council_img)
	vtex.position = Vector2(vx, vy)
	vtex.size = Vector2(VIEW_W, VIEW_H)
	ui_svp.add_child(vtex)

	# Sleek top-left dusk war-council banner pill inside viewport
	var top_badge := _styled_panel(Color(0.06, 0.06, 0.10, 0.86), Color("#c99e4c"), 8, 4, 1)
	top_badge.position = Vector2(vx + 14, vy + 12)
	ui_svp.add_child(top_badge)
	var tb_vb := VBoxContainer.new()
	tb_vb.add_theme_constant_override(&"separation", 2)
	top_badge.add_child(tb_vb)
	tb_vb.add_child(_lbl("ASHFORD RIDGE WAR-COUNCIL  ·  DUSK OVERLOOK  ·  FORMATION: SHIELD WALL (ACTIVE)", 12, Color("#ffd878"), _font_label))
	tb_vb.add_child(_lbl("Crimson-Gold War-Banner Standard  ·  Brass Lantern Campaign Map-Table  ·  5 Articulated Barony Companions + G-33 Emblems", 11, Color("#eee3c8"), _font_body))

	# Compact bottom-left spatial callout legend strip inside viewport
	var bot_badge := _styled_panel(Color(0.06, 0.06, 0.10, 0.84), Color("#8c7344"), 7, 4, 1)
	bot_badge.position = Vector2(vx + 14, vy + VIEW_H - 36)
	ui_svp.add_child(bot_badge)
	bot_badge.add_child(_lbl("LEFT -> RIGHT:  Corvin (Poacher Longbow)  ·  Bramwell (Chirurgeon Satchel)  ·  Aldric (Veteran Tower Shield)  ·  Oswin (Friar Censer)  ·  Maren (Artificer Hammer)", 11, Color("#ebdcb8"), _font_semi))

	# --- Right Obsidian & Gold Telemetry Sidebar (6-Companion Roster + Morale & Rally Gauge) ---
	var sx := vx + VIEW_W + GAP
	var sframe := ColorRect.new()
	sframe.color = Color("#a8833e")
	sframe.position = Vector2(sx - 1, vy - 1)
	sframe.size = Vector2(SIDE_W + 2, SIDE_H + 2)
	ui_svp.add_child(sframe)
	var sidebar := _build_telemetry_sidebar(scen, ui_theme, SIDE_W, SIDE_H)
	sidebar.position = Vector2(sx, vy)
	ui_svp.add_child(sidebar)

	# --- Bottom Obsidian & Gold Tactical Deck (3 Zero-Overlap Cards) ---
	var by := vy + VIEW_H + GAP
	var bw := CAP_W - PAD * 2
	var bframe := ColorRect.new()
	bframe.color = Color("#a8833e")
	bframe.position = Vector2(vx - 1, by - 1)
	bframe.size = Vector2(bw + 2, BOT_H + 2)
	ui_svp.add_child(bframe)
	var bottom_deck := _build_bottom_tactical_deck(scen, ui_theme, bw, BOT_H)
	bottom_deck.position = Vector2(vx, by)
	ui_svp.add_child(bottom_deck)

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("companion_retinue_tactics_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Deterministic Retinue Scenario

func _run_retinue_scenario() -> Dictionary:
	var slots := PlayerSlots.new()
	slots.join(7101, 0, 0)
	slots.join(7102, 0, 1)

	var sim := CompanionRetinueSim.new(20261213, slots)
	sim.set_slot_prefs(0, {"colour_blind_cues": "shapes", "subtitles": true})
	sim.set_slot_prefs(1, {"colour_blind_cues": "deuteranopia", "subtitles": true})

	# Slot 0: Heroic War-Council Campaign showcasing full loyalty tier spectrum
	# (`BLOOD OATH` Veteran, `SWORN SHIELD` Friar & Chirurgeon, `TRUSTED` Poacher & Scholar, `HIRED` Artificer!)
	sim.apply_player_deed(0, "rescue_traveller")
	sim.apply_player_deed(0, "honour_duel")
	sim.apply_player_deed(0, "mercy_spared")
	sim.apply_player_deed(0, "honour_duel")
	sim.apply_player_deed(0, "rescue_traveller")
	# Campfire friction & reconciliation between Friar & Poacher, plus Veteran vs Artificer banter
	sim.trigger_campfire_banter(0, "veteran_vs_artificer")
	sim.trigger_campfire_banter(0, "friar_vs_poacher")
	sim.reconcile_campfire_friction(0, "friar_vs_poacher", "shared_cup")

	# Lock SHIELD_WALL & survive a dusk ridge ambush + War-Banner steady recovery (~84% STEADY morale!)
	sim.set_formation(0, "shield_wall")
	sim.set_war_banner_proximity(0, true)
	sim.apply_morale_shock(0, "flank_ambush", 1450)
	sim.restore_morale(0, "war_banner_proximity")
	sim.trigger_campfire_banter(0, "friar_vs_poacher")

	# Slot 1: Contrasting independent outlaw retinue (zero bleed verification!)
	sim.apply_player_deed(1, "theft_pilfer")
	sim.apply_player_deed(1, "oath_broken")
	sim.set_formation(1, "skirmish_loose")
	sim.apply_morale_shock(1, "night_starvation", 1100)

	var all_formations: Array[Dictionary] = []
	for fid: String in CompanionRetinueSim.FORMATION_ORDER:
		all_formations.append(sim.compute_formation_tactics(0, fid))

	var s0 := sim.get_slot_state(0)
	var s1 := sim.get_slot_state(1)
	var audio_audit := sim.verify_audio_catalog("res://audio/sounds.json")

	return {
		"sim": sim,
		"digest": sim.state_digest(),
		"slot0": s0,
		"slot1": s1,
		"formations": all_formations,
		"active_tactics": sim.compute_formation_tactics(0),
		"audio_audit": audio_audit,
		"captions": sim.get_slot_captions(0),
		"audio_queue": sim.get_slot_audio_queue(0),
	}


# ===================================================================== Forward+ 3D Dusk Hilltop War-Council Render

func _render_council_viewport(_scen: Dictionary) -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(VIEW_W, VIEW_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	# Dramatic Dusk Amber/Violet Highland Sky with golden sunset horizon & deep twilight zenith
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#130e2b")
	sky_mat.sky_horizon_color = Color("#df7436")
	sky_mat.sky_curve = 0.24
	sky_mat.ground_bottom_color = Color("#0c0a14")
	sky_mat.ground_horizon_color = Color("#5e3438")
	sky_mat.sun_angle_max = 26.0
	sky_mat.sun_curve = 0.14

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("#4a334e")
	env.fog_light_energy = 0.80
	env.fog_density = 0.010
	env.fog_sky_affect = 0.16

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.24, -0.87).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.11, 0.08, 0.24))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.44, 0.22))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.72, 0.42, 0.92))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)

	# Warm golden-amber low dusk sun key light (front-right-high -> crisp companion armour & shield relief!)
	var dusk_sun := DirectionalLight3D.new()
	dusk_sun.light_color = Color("#ffb366")
	dusk_sun.light_energy = 1.48
	dusk_sun.rotation_degrees = Vector3(-24.0, 32.0, 0.0)
	dusk_sun.shadow_enabled = true
	dusk_sun.shadow_bias = 0.04
	svp.add_child(dusk_sun)

	# Cool twilight violet-indigo rim/fill light from rear-left for warm-vs-cool museum contrast
	var violet_fill := DirectionalLight3D.new()
	violet_fill.light_color = Color("#8884d8")
	violet_fill.light_energy = 0.58
	violet_fill.rotation_degrees = Vector3(-18.0, -142.0, 0.0)
	violet_fill.shadow_enabled = false
	svp.add_child(violet_fill)

	# Build 3D dusk hilltop war-council diorama
	var builder := RetinueWarCouncilBuilder.new()
	svp.add_child(builder)
	var bres := builder.build_council({"seed": 20261213, "formation_id": "shield_wall"})
	print("    Built dusk hilltop council: chunks=%d comps=%d emblems=%d pal=%d floating=%d" % [
		int(bres["chunk_meshes"]), int(bres["companion_count"]), int(bres["emblem_count"]),
		int(bres["palette_entries"]), int(bres["rig_floating_voxels"]),
	])

	# Heroic elevated panoramic camera framing ALL 5 companions, glowing SHIELD_WALL arc & chevrons,
	# lantern-lit parchment campaign map-table, watch-fire, and the FULL crimson-and-gold war-banner!
	var cam := Camera3D.new()
	cam.fov = 44.0
	cam.near = 0.1
	cam.far = 140.0
	svp.add_child(cam)
	cam.look_at_from_position(Vector3(6.85, 6.05, 14.95), Vector3(6.50, 3.18, 5.55), Vector3.UP)
	cam.current = true

	for _f in 12:
		await process_frame

	var img := svp.get_texture().get_image()
	svp.queue_free()
	await process_frame
	return img


# ===================================================================== Right Sidebar: 6-Companion Roster & Morale Gauge

func _build_telemetry_sidebar(scen: Dictionary, ui_theme: Theme, w: int, h: int) -> Control:
	var panel := _styled_panel(Color("#10121b"), Color("#56482b"), 10, 0, 0)
	panel.theme = ui_theme
	panel.size = Vector2(w, h)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	panel.add_child(vb)

	# Section 1: 6-Companion Loyalty & Sworn-Oath Roster
	var hdr1 := HBoxContainer.new()
	vb.add_child(hdr1)
	hdr1.add_child(_lbl("6-COMPANION SWORN RETINUE ROSTER", 13, Color("#f2d48c"), _font_label))
	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr1.add_child(sp1)
	hdr1.add_child(_pill("SLOT 0 · HOST", Color("#2a2214"), Color("#ffd97a")))

	var s0: Dictionary = scen["slot0"]
	var comps: Dictionary = s0["companions"]
	var roster_ctrl := _CompanionRosterCanvas.new(comps, _font_semi, _font_body)
	roster_ctrl.custom_minimum_size = Vector2(w - 22, 468)
	vb.add_child(roster_ctrl)

	# Subtle divider
	var div := ColorRect.new()
	div.color = Color("#3e3422")
	div.custom_minimum_size = Vector2(w - 22, 1)
	vb.add_child(div)

	# Section 2: Battle Morale & Rally Gauge
	var hdr2 := HBoxContainer.new()
	vb.add_child(hdr2)
	hdr2.add_child(_lbl("BATTLE MORALE & RALLY GAUGE ($i64)", 12, Color("#f2d48c"), _font_label))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr2.add_child(sp2)
	var m_state := String(s0["morale_state"]).to_upper()
	hdr2.add_child(_pill(m_state, Color("#183226"), Color("#72f0ae")))

	var morale_ctrl := _MoraleGaugeCanvas.new(s0, scen["active_tactics"] as Dictionary, _font_semi, _font_body)
	morale_ctrl.custom_minimum_size = Vector2(w - 22, 186)
	vb.add_child(morale_ctrl)

	return panel


# ===================================================================== Bottom Tactical Deck (3 Zero-Overlap Cards)

func _build_bottom_tactical_deck(scen: Dictionary, ui_theme: Theme, w: int, h: int) -> Control:
	var panel := _styled_panel(Color("#10121b"), Color("#56482b"), 10, 0, 0)
	panel.theme = ui_theme
	panel.size = Vector2(w, h)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 10)
	panel.add_child(hb)

	# Card 1: Active Formation Tactical Matrix (all 5 formations)
	var c1 := _styled_panel(Color("#151824"), Color("#6e5932"), 8, 4, 1)
	c1.custom_minimum_size = Vector2(640, h - 20)
	hb.add_child(c1)
	var f_canvas := _FormationMatrixCanvas.new(scen["formations"] as Array, String((scen["slot0"] as Dictionary)["active_formation"]), _font_label, _font_semi, _font_body)
	f_canvas.custom_minimum_size = Vector2(620, h - 38)
	c1.add_child(f_canvas)

	# Card 2: G-33 Colour-Blind Role Emblem Legend & Campfire Pair Bonds
	var c2 := _styled_panel(Color("#151824"), Color("#6e5932"), 8, 4, 1)
	c2.custom_minimum_size = Vector2(560, h - 20)
	hb.add_child(c2)
	var g_canvas := _EmblemAndBondsCanvas.new((scen["slot0"] as Dictionary)["pair_rapport"] as Dictionary, _font_label, _font_semi, _font_body)
	g_canvas.custom_minimum_size = Vector2(540, h - 38)
	c2.add_child(g_canvas)

	# Card 3: Live CaptionStrip Banter, Slot Isolation & Verified 146-SFX Queue
	var c3 := _styled_panel(Color("#151824"), Color("#6e5932"), 8, 4, 1)
	c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c3.custom_minimum_size = Vector2(640, h - 20)
	hb.add_child(c3)

	var c3_vb := VBoxContainer.new()
	c3_vb.add_theme_constant_override(&"separation", 5)
	c3.add_child(c3_vb)

	var c3_hdr := HBoxContainer.new()
	c3_vb.add_child(c3_hdr)
	c3_hdr.add_child(_lbl("LIVE CAPTIONSTRIP BANTER & VERIFIED 146-SFX QUEUE", 11, Color("#f2d48c"), _font_label))
	var sp3 := Control.new()
	sp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c3_hdr.add_child(sp3)
	var aud: Dictionary = scen["audio_audit"]
	c3_hdr.add_child(_pill("SFX %d/%d OK" % [int(aud["retinue_cues_checked"]), int(aud["catalog_total_assets"])], Color("#173228"), Color("#72f0ae")))

	# Show last 4 crisp CaptionStrip companion lines
	var caps: Array = scen["captions"]
	var show_caps: Array[Dictionary] = []
	var start_idx := maxi(0, caps.size() - 4)
	for i in range(start_idx, caps.size()):
		show_caps.append(caps[i] as Dictionary)

	var cap_box := _styled_panel(Color("#0c0f17"), Color("#3e3526"), 6, 3, 1)
	c3_vb.add_child(cap_box)
	var cap_vb := VBoxContainer.new()
	cap_vb.add_theme_constant_override(&"separation", 3)
	cap_box.add_child(cap_vb)
	for rec: Dictionary in show_caps:
		var spk := String(rec["speaker"])
		var txt := String(rec["raw_text"])
		if txt.length() > 92:
			txt = txt.substr(0, 89) + "..."
		var line_col := Color("#f4e8ce") if bool(rec["is_dialogue"]) else Color("#b8c8d4")
		cap_vb.add_child(_lbl("[%s]  %s" % [spk, txt], 11, line_col, _font_body))

	# Verified Audio Cue Pills row
	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override(&"separation", 5)
	c3_vb.add_child(sfx_row)
	sfx_row.add_child(_lbl("SFX:", 10, Color("#c9b07a"), _font_label))
	var shown_cues: Dictionary = {}
	var aq: Array = scen["audio_queue"]
	for i in range(aq.size() - 1, -1, -1):
		var cname := String((aq[i] as Dictionary)["cue_name"])
		if shown_cues.has(cname):
			continue
		shown_cues[cname] = true
		sfx_row.add_child(_pill(cname, Color("#1f2433"), Color("#9cd4f5")))
		if shown_cues.size() >= 6:
			break

	# Multi-Slot PlayerSlots Isolation + RETINUE_DIGEST footer row
	var s1: Dictionary = scen["slot1"]
	var s1_vet: Dictionary = (s1["companions"] as Dictionary)["shieldbearer_veteran"]
	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override(&"separation", 8)
	c3_vb.add_child(foot_hb)
	foot_hb.add_child(_pill("SLOT 1 ISOLATED: %s · Vet %d (%s)" % [
		String(s1["active_formation"]).to_upper(),
		int(s1_vet["approval"]),
		String(s1_vet["loyalty_tier"]).to_upper(),
	], Color("#2b1c20"), Color("#f2a898")))
	var sp_f := Control.new()
	sp_f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_hb.add_child(sp_f)
	foot_hb.add_child(_lbl("DIGEST %s" % String(scen["digest"]).substr(0, 14), 10, Color("#98a8b8"), _font_semi))

	return panel


# ===================================================================== Custom Vector Canvases (Zero Overlap)

class _EmblemPainter:
	static func draw_emblem(ctrl: CanvasItem, c: Vector2, emblem_id: String, col: Color, r: float = 9.0) -> void:
		match emblem_id:
			"shield_hexagon":
				var pts := PackedVector2Array()
				for k in 7:
					var a := (float(k) / 6.0) * TAU - PI * 0.5
					pts.append(c + Vector2(cos(a) * r, sin(a) * r))
				ctrl.draw_polyline(pts, col, 2.0, true)
				ctrl.draw_line(c + Vector2(0, -r * 0.65), c + Vector2(0, r * 0.65), col, 2.0, true)
			"cross_chalice":
				ctrl.draw_line(c + Vector2(0, -r * 0.85), c + Vector2(0, r * 0.55), col, 2.2, true)
				ctrl.draw_line(c + Vector2(-r * 0.72, -r * 0.25), c + Vector2(r * 0.72, -r * 0.25), col, 2.2, true)
				ctrl.draw_line(c + Vector2(-r * 0.65, r * 0.75), c + Vector2(r * 0.65, r * 0.75), col, 2.0, true)
			"scroll_diamond":
				var pts := PackedVector2Array([
					c + Vector2(0, -r), c + Vector2(r * 0.88, 0), c + Vector2(0, r), c + Vector2(-r * 0.88, 0), c + Vector2(0, -r)
				])
				ctrl.draw_polyline(pts, col, 2.0, true)
				ctrl.draw_line(c + Vector2(-r * 0.45, 0), c + Vector2(r * 0.45, 0), col, 1.8, true)
			"arrow_chevron":
				ctrl.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.72, 1.0), c + Vector2(0, -r * 0.78), c + Vector2(r * 0.72, 1.0)]), col, 2.0, true)
				ctrl.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.72, r * 0.72), c + Vector2(0, -r * 0.10), c + Vector2(r * 0.72, r * 0.72)]), col, 2.0, true)
			"lantern_circle":
				ctrl.draw_arc(c, r * 0.86, 0.0, TAU, 20, col, 2.0, true)
				ctrl.draw_circle(c, r * 0.30, col)
			"gear_octagon":
				var pts := PackedVector2Array()
				for k in 9:
					var a := (float(k) / 8.0) * TAU + PI / 8.0
					pts.append(c + Vector2(cos(a) * r * 0.74, sin(a) * r * 0.74))
				ctrl.draw_polyline(pts, col, 2.0, true)
				for k in 8:
					var a := (float(k) / 8.0) * TAU
					ctrl.draw_line(c + Vector2(cos(a) * r * 0.70, sin(a) * r * 0.70), c + Vector2(cos(a) * r * 1.04, sin(a) * r * 1.04), col, 2.0, true)


class _CompanionRosterCanvas extends Control:
	var _comps: Dictionary
	var _fsemi: Font
	var _fbody: Font

	func _init(p_comps: Dictionary, p_fsemi: Font, p_fbody: Font) -> void:
		_comps = p_comps
		_fsemi = p_fsemi
		_fbody = p_fbody

	func _draw() -> void:
		var w := size.x
		var row_h := 76.0
		var y := 2.0
		for arch_id: String in CompanionRetinueSim.ARCHETYPE_ORDER:
			var c: Dictionary = _comps[arch_id]
			var emb_id := String(c["role_emblem"])
			var emb_spec: Dictionary = CompanionRetinueSim.ROLE_EMBLEMS[emb_id]
			var col := Color.html(String(emb_spec["accent_hex"]))
			var tier := String(c["loyalty_tier"])
			var app := int(c["approval"])

			# Card surface
			var bg_col := Color("#1a1d2a") if tier in ["blood_oath", "sworn_shield"] else Color("#141722")
			var bdr_col := Color("#d4a84e") if tier == "blood_oath" else (Color("#789e8c") if tier == "sworn_shield" else Color("#34394a"))
			draw_rect(Rect2(0, y, w, row_h - 5.0), bg_col, true)
			draw_rect(Rect2(0, y, w, row_h - 5.0), bdr_col, false, 1.2)

			# Left G-33 emblem icon medallion
			var ec := Vector2(24.0, y + 24.0)
			draw_circle(ec, 15.0, Color("#0c0f16"))
			draw_arc(ec, 15.0, 0.0, TAU, 22, col.darkened(0.2), 1.2, true)
			_EmblemPainter.draw_emblem(self, ec, emb_id, col, 9.5)

			# Companion Name & Archetype Title
			draw_string(_fsemi, Vector2(48, y + 18), String(c["display_name"]), HORIZONTAL_ALIGNMENT_LEFT, 240, 14, Color("#f5ead0"))
			draw_string(_fbody, Vector2(48, y + 34), "%s  ·  %s" % [String(c["title"]), String(c["temperament"])], HORIZONTAL_ALIGNMENT_LEFT, 275, 11, Color("#b6becc"))

			# Tier Badge Pill (top-right)
			var tier_lbl := tier.replace("_", " ").to_upper()
			var t_bg := Color("#3d2a10")
			var t_fg := Color("#ffd966")
			match tier:
				"blood_oath":
					t_bg = Color("#4a1c1c")
					t_fg = Color("#ffcf68")
				"sworn_shield":
					t_bg = Color("#18342a")
					t_fg = Color("#74f2b0")
				"trusted_companion":
					t_bg = Color("#1c2b40")
					t_fg = Color("#88ccff")
					tier_lbl = "TRUSTED"
				"hired_hand":
					t_bg = Color("#242632")
					t_fg = Color("#c8cdd8")
			var pill_w := 112.0
			var pill_x := w - pill_w - 8.0
			draw_rect(Rect2(pill_x, y + 6, pill_w, 19), t_bg, true)
			draw_rect(Rect2(pill_x, y + 6, pill_w, 19), t_fg.darkened(0.25), false, 1.0)
			draw_string(_fsemi, Vector2(pill_x, y + 19), tier_lbl, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 10, t_fg)

			# Approval bar (-1000..+1000 mapped 0..1 with center tick at 0)
			var bx := 48.0
			var by := y + 41.0
			var bw := w - 122.0
			var bh := 8.0
			draw_rect(Rect2(bx, by, bw, bh), Color("#0d1018"), true)
			var frac := clampf(float(app + 1000) / 2000.0, 0.0, 1.0)
			var zero_x := bx + bw * 0.5
			var val_x := bx + bw * frac
			if val_x >= zero_x:
				draw_rect(Rect2(zero_x, by, val_x - zero_x, bh), col, true)
			else:
				draw_rect(Rect2(val_x, by, zero_x - val_x, bh), Color("#e65848"), true)
			draw_line(Vector2(zero_x, by - 1), Vector2(zero_x, by + bh + 1), Color("#8c96a8"), 1.0)
			draw_rect(Rect2(bx, by, bw, bh), Color("#464d60"), false, 1.0)

			var app_str := "+%d" % app if app >= 0 else "%d" % app
			draw_string(_fsemi, Vector2(bx + bw + 8, by + 8), app_str, HORIZONTAL_ALIGNMENT_LEFT, 58, 11, col.lightened(0.18))

			# Bottom line: Perk / Quest Hook status
			var hook_txt := ""
			if bool(c["last_stand_immune"]):
				hook_txt = "OATH PERK: %s  [UNBREAKABLE]" % String(c["perk_label"])
			elif bool(c["perk_unlocked"]):
				hook_txt = "PERK ACTIVE: %s" % String(c["perk_label"])
			else:
				hook_txt = "QUEST HOOK: %s" % String(c["quest_title"])
			draw_string(_fbody, Vector2(48, y + 63), hook_txt, HORIZONTAL_ALIGNMENT_LEFT, w - 58.0, 10, Color("#d4c8a6") if bool(c["perk_unlocked"]) else Color("#8f9aa8"))

			y += row_h


class _MoraleGaugeCanvas extends Control:
	var _slot: Dictionary
	var _tactics: Dictionary
	var _fsemi: Font
	var _fbody: Font

	func _init(p_slot: Dictionary, p_tactics: Dictionary, p_fsemi: Font, p_fbody: Font) -> void:
		_slot = p_slot
		_tactics = p_tactics
		_fsemi = p_fsemi
		_fbody = p_fbody

	func _draw() -> void:
		var w := size.x
		var morale := int(_slot["morale_milli"])
		var frac := clampf(float(morale) / 100000.0, 0.0, 1.0)

		draw_rect(Rect2(0, 0, w, size.y), Color("#141722"), true)
		draw_rect(Rect2(0, 0, w, size.y), Color("#5a4a2c"), false, 1.0)

		# Large numeric readout + active rally aura chips
		draw_string(_fsemi, Vector2(12, 24), "COMPANY RESOLVE: %d / 100,000" % morale, HORIZONTAL_ALIGNMENT_LEFT, 310, 14, Color("#f7e3ae"))
		draw_string(_fsemi, Vector2(w - 132, 24), "%d%% STEADY" % int(round(frac * 100.0)), HORIZONTAL_ALIGNMENT_RIGHT, 120, 13, Color("#76f0b0"))

		# Segmented morale bar with ROUTED (15%) / WAVERING (40%) / SHAKEN (70%) / STEADY zone bands
		var bx := 12.0
		var by := 36.0
		var bw := w - 24.0
		var bh := 22.0
		draw_rect(Rect2(bx, by, bw * 0.15, bh), Color("#3a181c"), true)
		draw_rect(Rect2(bx + bw * 0.15, by, bw * 0.25, bh), Color("#3a2816"), true)
		draw_rect(Rect2(bx + bw * 0.40, by, bw * 0.30, bh), Color("#2e301a"), true)
		draw_rect(Rect2(bx + bw * 0.70, by, bw * 0.30, bh), Color("#183024"), true)

		# Filled current morale bar
		var fill_col := Color("#5ee6a2") if frac >= 0.70 else (Color("#ffd15c") if frac >= 0.40 else Color("#f06854"))
		draw_rect(Rect2(bx + 1, by + 3, maxf(0.0, (bw - 2.0) * frac), bh - 6.0), fill_col, true)
		# Threshold tick marks
		for pct: float in [0.15, 0.40, 0.70]:
			var tx := bx + bw * pct
			draw_line(Vector2(tx, by), Vector2(tx, by + bh), Color("#d6ccb2"), 1.4)
		draw_rect(Rect2(bx, by, bw, bh), Color("#98824e"), false, 1.2)

		# Zone labels below bar
		draw_string(_fbody, Vector2(bx + 2, by + 36), "ROUTED", HORIZONTAL_ALIGNMENT_LEFT, 68, 10, Color("#f08878"))
		draw_string(_fbody, Vector2(bx + bw * 0.17, by + 36), "WAVERING", HORIZONTAL_ALIGNMENT_LEFT, 90, 10, Color("#e8b472"))
		draw_string(_fbody, Vector2(bx + bw * 0.43, by + 36), "SHAKEN", HORIZONTAL_ALIGNMENT_LEFT, 90, 10, Color("#e0d680"))
		draw_string(_fbody, Vector2(bx + bw * 0.73, by + 36), "STEADY (>=70k)", HORIZONTAL_ALIGNMENT_LEFT, 120, 10, Color("#76f0b0"))

		# Active Morale Modifiers & Blood-Oath Last-Stand summary boxes (2x2 clean grid)
		var cards := [
			["WAR-BANNER NEAR", "+12% Shock Resist · +14k Aura", Color("#ffd15c")],
			["BLOOD-OATH IMMUNITY", "%d Sworn Unbreakable Last-Stand" % int(_tactics["blood_oath_count"]), Color("#ff9c6e")],
			["FRIAR VESPER CHANT", "+28k Morale Restore · Undead Ward", Color("#72f0ae")],
			["ACTIVE SWORN PERKS", "%d Perks Stacked into Shield Wall" % (_tactics["active_perks"] as Array).size(), Color("#7cc8ff")],
		]
		var cw := (w - 32.0) * 0.5
		var ch := 44.0
		for idx in cards.size():
			var row := int(idx / 2)
			var col_i := idx % 2
			var cx := 12.0 + float(col_i) * (cw + 8.0)
			var cy := 84.0 + float(row) * (ch + 6.0)
			var cd: Array = cards[idx]
			draw_rect(Rect2(cx, cy, cw, ch), Color("#1b1f2e"), true)
			draw_rect(Rect2(cx, cy, cw, ch), (cd[2] as Color).darkened(0.38), false, 1.0)
			draw_string(_fsemi, Vector2(cx + 8, cy + 16), String(cd[0]), HORIZONTAL_ALIGNMENT_LEFT, cw - 14.0, 10, cd[2] as Color)
			draw_string(_fbody, Vector2(cx + 8, cy + 34), String(cd[1]), HORIZONTAL_ALIGNMENT_LEFT, cw - 14.0, 11, Color("#e4dcc8"))


class _FormationMatrixCanvas extends Control:
	var _formations: Array
	var _active_id: String
	var _flbl: Font
	var _fsemi: Font
	var _fbody: Font

	func _init(p_forms: Array, p_active: String, p_flbl: Font, p_fsemi: Font, p_fbody: Font) -> void:
		_formations = p_forms
		_active_id = p_active
		_flbl = p_flbl
		_fsemi = p_fsemi
		_fbody = p_fbody

	func _draw() -> void:
		var w := size.x
		draw_string(_flbl, Vector2(4, 14), "ACTIVE FORMATION TACTICAL MATRIX ($i64 MILLI-MULTIPLIERS)", HORIZONTAL_ALIGNMENT_LEFT, w - 8.0, 11, Color("#f2d48c"))

		var cols := [
			{"label": "FRONT DEF", "key": "frontal_defence_milli", "x": 182.0, "invert": false},
			{"label": "FLANK RISK", "key": "flank_vulnerability_milli", "x": 270.0, "invert": true},
			{"label": "MISSILE EVD", "key": "missile_evasion_milli", "x": 358.0, "invert": false},
			{"label": "HEAL COVER", "key": "healer_cover_milli", "x": 446.0, "invert": false},
			{"label": "CHG SHOCK", "key": "charge_shock_milli", "x": 534.0, "invert": false},
		]
		draw_string(_fsemi, Vector2(6, 36), "FORMATION", HORIZONTAL_ALIGNMENT_LEFT, 168, 10, Color("#a8b4c4"))
		for cd: Dictionary in cols:
			draw_string(_fsemi, Vector2(float(cd["x"]), 36), String(cd["label"]), HORIZONTAL_ALIGNMENT_CENTER, 82, 9, Color("#a8b4c4"))

		var y := 44.0
		var rh := 34.0
		for fd_v: Variant in _formations:
			var fd: Dictionary = fd_v
			var fid := String(fd["formation_id"])
			var is_act := (fid == _active_id)
			draw_rect(Rect2(2, y, w - 4, rh - 4), Color("#2a2416") if is_act else Color("#121520"), true)
			draw_rect(Rect2(2, y, w - 4, rh - 4), Color("#e6bc58") if is_act else Color("#282e3e"), false, 1.3 if is_act else 1.0)

			var fname := String(fd["display_name"])
			if is_act:
				fname = "★ " + fname.to_upper()
			draw_string(_fsemi, Vector2(10, y + 19), fname, HORIZONTAL_ALIGNMENT_LEFT, 168, 11, Color("#ffe082") if is_act else Color("#d8dce6"))

			for cd: Dictionary in cols:
				var val := int(fd[String(cd["key"])])
				var inv := bool(cd["invert"])
				var x0 := float(cd["x"]) + 4.0
				var bw := 74.0
				var pct := clampf(float(val) / 2200.0, 0.08, 1.0)
				var good := (val <= 950) if inv else (val >= 1200)
				var warn := (val >= 1250) if inv else (val <= 850)
				var bar_c := Color("#5ee6a2") if good else (Color("#f07058") if warn else Color("#7cb8e8"))
				draw_rect(Rect2(x0, y + 18, bw, 6), Color("#0c0f16"), true)
				draw_rect(Rect2(x0, y + 18, bw * pct, 6), bar_c, true)
				draw_string(_fbody, Vector2(x0, y + 14), "%.2fx" % (float(val) / 1000.0), HORIZONTAL_ALIGNMENT_CENTER, bw, 11, bar_c.lightened(0.2))
			y += rh


class _EmblemAndBondsCanvas extends Control:
	var _pairs: Dictionary
	var _flbl: Font
	var _fsemi: Font
	var _fbody: Font

	func _init(p_pairs: Dictionary, p_flbl: Font, p_fsemi: Font, p_fbody: Font) -> void:
		_pairs = p_pairs
		_flbl = p_flbl
		_fsemi = p_fsemi
		_fbody = p_fbody

	func _draw() -> void:
		var w := size.x
		draw_string(_flbl, Vector2(4, 14), "G-33 COLOUR-BLIND ROLE EMBLEMS (SHAPE + TOKEN)", HORIZONTAL_ALIGNMENT_LEFT, w - 8.0, 11, Color("#f2d48c"))

		var order: Array[String] = ["shield_hexagon", "cross_chalice", "scroll_diamond", "arrow_chevron", "lantern_circle", "gear_octagon"]
		var cw := (w - 14.0) * 0.5
		var ch := 34.0
		for i in order.size():
			var eid := order[i]
			var spec: Dictionary = CompanionRetinueSim.ROLE_EMBLEMS[eid]
			var col := Color.html(String(spec["accent_hex"]))
			var r_i := int(i / 2)
			var c_i := i % 2
			var x0 := 4.0 + float(c_i) * (cw + 6.0)
			var y0 := 24.0 + float(r_i) * (ch + 5.0)
			draw_rect(Rect2(x0, y0, cw, ch), Color("#10131e"), true)
			draw_rect(Rect2(x0, y0, cw, ch), col.darkened(0.45), false, 1.0)
			_EmblemPainter.draw_emblem(self, Vector2(x0 + 18.0, y0 + 17.0), eid, col, 8.5)
			draw_string(_fsemi, Vector2(x0 + 36.0, y0 + 14.0), "%s  %s" % [String(spec["badge_token"]), eid], HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 10, col.lightened(0.16))
			draw_string(_fbody, Vector2(x0 + 36.0, y0 + 28.0), String(spec["label"]), HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 10, Color("#cfd5e0"))

		# Campfire Companion Pair Bonds strip along bottom
		var py := 146.0
		draw_string(_flbl, Vector2(4, py + 11), "CAMPFIRE PAIR BONDS & FRICTION STATUS", HORIZONTAL_ALIGNMENT_LEFT, w - 8.0, 10, Color("#f2d48c"))
		var p_order := [
			["friar_vs_poacher", "Friar <-> Poacher"],
			["veteran_vs_artificer", "Veteran <-> Artificer"],
			["chirurgeon_vs_scholar", "Chirurgeon <-> Scholar"],
		]
		var pw := (w - 16.0) / 3.0
		for j in p_order.size():
			var pid := String(p_order[j][0])
			var plbl := String(p_order[j][1])
			var pst: Dictionary = _pairs[pid]
			var rap := int(pst["rapport"])
			var rec := bool(pst["reconciled"])
			var px := 4.0 + float(j) * (pw + 4.0)
			var pcol := Color("#6ef0a8") if rec else Color("#f2a868")
			draw_rect(Rect2(px, py + 18.0, pw, 54.0), Color("#10131e"), true)
			draw_rect(Rect2(px, py + 18.0, pw, 54.0), pcol.darkened(0.4), false, 1.0)
			draw_string(_fsemi, Vector2(px + 6, py + 34), plbl, HORIZONTAL_ALIGNMENT_LEFT, pw - 10, 10, Color("#efe4cc"))
			var st_txt := "RECONCILED (%+d)" % rap if rec else "FRICTION (%+d)" % rap
			draw_string(_fsemi, Vector2(px + 6, py + 50), st_txt, HORIZONTAL_ALIGNMENT_LEFT, pw - 10, 10, pcol)
			draw_string(_fbody, Vector2(px + 6, py + 64), "Banter: %d · Campfire" % int(pst["banter_count"]), HORIZONTAL_ALIGNMENT_LEFT, pw - 10, 9, Color("#9aa6b8"))


# ===================================================================== UI Helper Primitives

func _styled_panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl(text, 9, fg, _font_semi))
	return pc


func _lbl(text: String, sz: int, col: Color, fnt: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	return l
