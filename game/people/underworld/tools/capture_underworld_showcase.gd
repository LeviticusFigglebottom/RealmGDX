extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Underworld Showcase Capture (1600 x 900)
## for Underworld Thieves' Guilds, Smuggling Coves, Fences, Lockpicking & Watchman Heists
## (`game/people/underworld/`).
##
## Renders into:
##   game/people/underworld/tests/results/underworld_heists_showcase.png
##
## Panels:
##   1. Sewer Thieves' Den — Vaulted moss-brick cistern archway, dark canal water, rope-bridge catwalk, hooded lanterns & chalk marks
##   2. Smugglers' Sea Cave — Dark basalt grotto above lapping tidewater, moored tarred skiff, silk/brandy casks, signal beacon & hoist crane
##   3. Noble Vault Heist Chamber — Checkerboard marble gallery, brass pressure-plates, gilded vault grille, velvet reliquary crown & Nightwatch lantern
##   4. UiSkin("dark") Syndicate Casing Blueprint, Watch Heat Meter, Fence Ledger & Hue-and-Cry Board
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://people/underworld/tools/capture_underworld_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 8484848484848484

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://people/underworld/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.30)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX UNDERWORLD THIEVES' GUILDS, SMUGGLING & HEISTS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + UnderworldHeistSim + Astronomy + Weather + Stealth + ItemLedger + Maritime + TrialSim + NoticeFeed scenario!
	var sim_data := _run_live_underworld_showcase_sim()

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x with atmospheric lantern chiaroscuro!
	var panels_3d := [
		{
			"diorama_id": &"sewer_thieves_den",
			"biome": &"underdeep",
			"seed": 8301,
			"lighting": &"sewer_lanterns",
			"border": Color("#c89844"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.40, 0.36, 0.84),
			"cam_zoom": 1.82,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.06, -0.06, 0.08),
			"label": "1. Sewer Thieves' Den — Vaulted Moss-Brick Cistern & Rope-Bridge Catwalk",
			"tag": "Dark Canal Reflections · Hooded Wall Lanterns · Chalk Thieves'-Cant Marks · Lockpick Training Chest & Bounty Board",
		},
		{
			"diorama_id": &"smugglers_sea_cave",
			"biome": &"lakeland",
			"seed": 8338,
			"lighting": &"sea_cave_beacon",
			"border": Color("#4aa6b8"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.32, 0.38, 0.87),
			"cam_zoom": 1.84,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.14, -0.04, 0.08),
			"label": "2. Smugglers' Sea Cave — Basalt Grotto, Tarred Skiff & Signal Beacon",
			"tag": "Moored Smuggler Skiff (Silk & Brandy Casks) · Amber Signal-Lantern Beacon · Block-and-Tackle Hoist Crane · Tidewater",
		},
		{
			"diorama_id": &"noble_vault_heist_chamber",
			"biome": &"temperate_meadow",
			"seed": 8412,
			"lighting": &"noble_vault_nightwatch",
			"border": Color("#d6a846"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.28, 0.36, 0.89),
			"cam_zoom": 1.82,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.02, -0.04, 0.08),
			"label": "3. Noble Vault Heist Chamber — Marble Gallery, Vault Grille & Signet Crown",
			"tag": "Checkerboard Marble & Brass Pressure-Plates · Gilded Iron Grille · Velvet Reliquary Plinth · Hooded Nightwatch Lantern",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_underworld_panel(pd))

	print("  [4/4] Composing UiSkin('dark') Syndicate Casing Blueprint, Watch Heat Meter, Fence Ledger & Hue-and-Cry Board...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0b0f14")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Dark Slate Header Strip
	var hdr := _flat_panel(Color("#121922"), Color("#cfa042"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — UNDERWORLD THIEVES' GUILDS, SMUGGLING COVES, FENCES & WATCHMAN HEISTS", 14, Color("#f5ead4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Astronomy+Weather Stealth · $i64 ItemLedger Hot Goods · Maritime Fog Runs · TrialSim & NoticeFeed", 10, Color("#b8d4dc"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.05, 0.08, 0.11, 0.90), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#f8eed8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#cbd6de"), font_body))

	# Place Panel 4 (Bottom-Right): UiSkin("dark") Syndicate Casing Blueprint, Watch Heat Meter, Fence Ledger & Hue-and-Cry Board
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa042")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_dark_underworld_board(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0f151c"), Color("#4b5f6e"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Underworld Dioramas (16/16 4-Way, 0 Floaters, 178/255 Palette, Matte Cloth §3.4) · 3 Rival Syndicates · 2P Isolated Ghost vs Wanted · Format-3 $i64", 10, Color("#b2c2cc"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("underworld_heists_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Scenario

func _run_live_underworld_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 97, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"run_years", 3)

	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 104, 22 * 60)
	ledger.join_player(0, 98001, "Vesper the Shadow", "Aldermark", "imperial", 2200)
	ledger.join_player(1, 98002, "Knuckles Brann", "Aldermark", "hearthfolk", 2200)

	var astro := AstronomyOmensSim.new(SHOWCASE_SEED, 22 * 60, "fog")
	var wth := WeatherClimateSim.new(SHOWCASE_SEED, "wetland_coastal", 22 * 60)
	var stealth := StealthSim.new(97, 0.25, 0.10)
	stealth.add_observer(901, "Vault Nightwatch Captain", "guard", Vector3(2.2, 0.0, 4.4), Vector3(0.4, 0.0, -0.9))
	var msim := MaritimeShippingSim.new(SHOWCASE_SEED, 22 * 60)
	msim.attach_notice_feed(nf)
	msim.sync_from_chronicle(ch)
	msim.join_slot(0, 98001, "Vesper the Shadow", 2200)
	msim.join_slot(1, 98002, "Knuckles Brann", 2200)

	var sim := UnderworldHeistSim.new(SHOWCASE_SEED, 22 * 60, 104)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_stealth_sim(stealth, null)
	sim.attach_item_ledger(ledger)
	sim.attach_maritime_sim(msim)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 98001, "Vesper the Shadow", 2200, 72, 76)
	sim.join_slot(1, 98002, "Knuckles Brann", 2200, 40, 35)

	var v_royal := sim.get_vault_by_code("royal_signet_vault")
	var v_baron := sim.get_vault_by_code("barons_silver_cellar")
	var royal_vid := int(v_royal["vault_id"])
	var baron_vid := int(v_baron["vault_id"])
	var cove_id := sim.list_cove_ids()[0]

	# Slot 0: Ghost Cat-Burglar — Cases Royal Vault -> buys Masterwork Pick -> strikes on New Moon + Fog -> launders -> sells clean + fog smuggle run!
	wth.set_weather_override("fog", "Autumn", 22)
	sim.set_tick(0 * 1440 + 22 * 60)
	var case0 := sim.submit_command(0, &"underworld_case_vault", {"vault_id": royal_vid})
	var buy_p0 := sim.submit_command(0, &"underworld_pay_tribute", {"syndicate_id": "velvet_hand_ring", "action": "buy_masterwork_pick"})
	var h0 := sim.submit_command(0, &"underworld_execute_heist", {"vault_id": royal_vid, "pick_tier": "masterwork_skeleton_pick"})
	var crown_id := int(h0["extracted_item_id"])
	var laund0 := sim.submit_command(0, &"underworld_fence_goods", {"item_id": crown_id, "channel": "syndicate_fence", "syndicate_id": "velvet_hand_ring", "mode": "launder"})
	var sale0 := sim.submit_command(0, &"underworld_fence_goods", {"item_id": crown_id, "channel": "lawful_merchant"})
	var sm0 := sim.submit_command(0, &"underworld_smuggle_run", {"cove_id": cove_id, "commodity_id": "silk", "qty": 6})
	sim.submit_command(0, &"underworld_pay_tribute", {"syndicate_id": "velvet_hand_ring", "action": "pay_tithe"})

	# Slot 1: Botched Criminal — Lifts Baron's Ewer, gets caught fencing hot goods to lawful merchant, botches Full-Moon Royal Vault with rusty pick, & busted smuggling in clear daylight!
	sim.submit_command(1, &"underworld_case_vault", {"vault_id": baron_vid})
	var h1_baron := sim.submit_command(1, &"underworld_execute_heist", {"vault_id": baron_vid, "pick_tier": "iron_pick"})
	var ewer_id := int(h1_baron["extracted_item_id"])
	var seized1 := sim.submit_command(1, &"underworld_fence_goods", {"item_id": ewer_id, "channel": "lawful_merchant"})

	wth.set_weather_override("clear", "Summer", 22)
	sim.set_tick(14 * 1440 + 22 * 60)
	var h1_royal := sim.submit_command(1, &"underworld_execute_heist", {"vault_id": royal_vid, "pick_tier": "rusty_pick"})

	wth.set_weather_override("clear", "Summer", 12)
	sim.set_tick(14 * 1440 + 12 * 60)
	var sm1 := sim.submit_command(1, &"underworld_smuggle_run", {"cove_id": cove_id, "commodity_id": "brandy", "qty": 6})

	return {
		"vault": sim.get_vault(royal_vid),
		"casing": case0["dossier"],
		"env_dark": h0["environment"],
		"env_bright": h1_royal["environment"],
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"trial0": tsim.get_slot_status(0),
		"trial1": tsim.get_slot_status(1),
		"crown_id": crown_id,
		"pick_id": int(buy_p0["pick_item_id"]),
		"laund0": laund0,
		"sale0": sale0,
		"sm0": sm0,
		"seized1": seized1,
		"h1_royal": h1_royal,
		"sm1": sm1,
		"cove": sim.get_cove(cove_id),
		"syndicates": sim.list_syndicates(),
	}


# ===================================================================== Panel 4: UiSkin("dark") Underworld Tactical Board

func _build_uiskin_dark_underworld_board(
	data: Dictionary,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("dark", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#e6e0d4"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#9ab0bc"))
	var teal: Color = Color("#6be0c8")
	var gold: Color = Color("#ecc258")
	var crimson: Color = Color("#ec5256")
	var amber: Color = Color("#f0a444")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	outer.custom_minimum_size = Vector2(w, h)
	outer.clip_contents = true
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 12
		custom_sb.content_margin_right = 12
		custom_sb.content_margin_top = 8
		custom_sb.content_margin_bottom = 8
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# Title Strip
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. SYNDICATE CASING BLUEPRINT, WATCH HEAT METER, FENCE LEDGER & HUE-AND-CRY", 11, gold, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("UiSkin Dark · 2P Isolated", 10, teal, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#3f5866")
	root_vb.add_child(rule)

	# ---- UPPER HALF: Left = Syndicate Vault Casing Blueprint; Right = Watch Heat Meter & Stolen Crest ----
	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_stretch_ratio = 1.45
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	# Upper-Left: Custom Architectural Vault Casing Blueprint Canvas
	var bp_box := _flat_panel(Color("#0d1720"), Color("#3e6478"), 6, 4, 1)
	bp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bp_box.size_flags_stretch_ratio = 1.14
	top_hb.add_child(bp_box)
	var bp_vb := VBoxContainer.new()
	bp_vb.add_theme_constant_override(&"separation", 2)
	bp_box.add_child(bp_vb)

	var bph := HBoxContainer.new()
	bp_vb.add_child(bph)
	bph.add_child(_lbl("SYNDICATE VAULT CASING BLUEPRINT (GRADE IV)", 9, teal, font_label))
	var bpsp := Control.new()
	bpsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bph.add_child(bpsp)
	bph.add_child(_lbl("New Moon + Fog · 0% Risk", 9, gold, font_body))

	var bp_canvas := _VaultCasingBlueprintCanvas.new(data, font_label, font_body)
	bp_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bp_canvas.custom_minimum_size = Vector2(360, 184)
	bp_vb.add_child(bp_canvas)

	# Upper-Right: Watch Heat Meter + Stolen Royal Crest Medallion (Slot 0 Clean vs Slot 1 Wanted!)
	var heat_box := _flat_panel(Color("#191319"), Color("#b83a40"), 7, 4, 1)
	heat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heat_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	heat_box.size_flags_stretch_ratio = 0.86
	top_hb.add_child(heat_box)
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override(&"separation", 5)
	heat_box.add_child(hvb)

	var hhdr := HBoxContainer.new()
	hvb.add_child(hhdr)
	hhdr.add_child(_lbl("WATCH HEAT METER (2P CO-OP)", 9, crimson, font_label))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhdr.add_child(hsp)
	hhdr.add_child(_lbl("ZERO BLEED", 8, teal, font_label))

	# Crest + Target Vault header row
	var vault_d: Dictionary = data["vault"]
	var crest_row := HBoxContainer.new()
	crest_row.add_theme_constant_override(&"separation", 8)
	hvb.add_child(crest_row)
	var crest_pad := _flat_panel(Color("#321218"), Color("#d6a642"), 3, 5, 1)
	crest_row.add_child(crest_pad)
	var sh_img := HeraldryGenerator.render_shield_image(vault_d["house_arms"] as Dictionary, 76, 90)
	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(sh_img)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_tr.custom_minimum_size = Vector2(46, 54)
	crest_pad.add_child(sh_tr)

	var vinfo := VBoxContainer.new()
	vinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vinfo.add_theme_constant_override(&"separation", 1)
	crest_row.add_child(vinfo)
	vinfo.add_child(_lbl(String(vault_d["settlement_name"]) + " Royal Vault", 10, ink, font_label))
	vinfo.add_child(_lbl(String(vault_d["heirloom_name"]), 10, gold, font_body))
	var blz := _lbl("“%s”" % String(vault_d["house_blazon"]), 9, muted, font_italic)
	blz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vinfo.add_child(blz)

	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]
	var h0_pct := int(s0["watch_heat_bps"]) / 100
	var h1_pct := int(s1["watch_heat_bps"]) / 100

	# Slot 0 Heat Bar (0% Ghost!)
	hvb.add_child(_make_heat_bar("SLOT 0 · VESPER (GHOST)", h0_pct, "CLEAN · 0 cp BOUNTY", teal, Color("#173634"), font_label, font_body))
	# Slot 1 Heat Bar (High Wanted!)
	hvb.add_child(_make_heat_bar("SLOT 1 · BRANN (WANTED)", h1_pct, "LOCKDOWN · %d cp" % int(s1["bounty_cp"]), crimson, Color("#3a161a"), font_label, font_body))

	var ed: Dictionary = data["env_dark"]
	var eb: Dictionary = data["env_bright"]
	hvb.add_child(_lbl("Stealth Exposure: New Moon+Fog %d%% vs Full Moon+Clear %d%%" % [
		int(ed["stealth_exposure_bp"]) / 100, int(eb["stealth_exposure_bp"]) / 100
	], 9, Color("#cad8e0"), font_body))

	var syn_rule := ColorRect.new()
	syn_rule.custom_minimum_size = Vector2(0, 1)
	syn_rule.color = Color("#4a2a32")
	hvb.add_child(syn_rule)
	hvb.add_child(_lbl("3 CHRONICLE SYNDICATES: Gutter Crowns (20%) · Salt-Fog (22%) · Velvet Hand (16%)", 8, Color("#d4bc94"), font_body))

	# ---- LOWER HALF: Left = Syndicate Fence Ledger & Sea-Cave Smuggling; Right = Hue-and-Cry Watch Board ----
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_stretch_ratio = 0.84
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	var laund0: Dictionary = data["laund0"]
	var sale0: Dictionary = data["sale0"]
	var sm0: Dictionary = data["sm0"]
	var seized1: Dictionary = data["seized1"]
	var sm1: Dictionary = data["sm1"]
	var t1: Dictionary = data["trial1"]
	var crown_hex := RealmRng.to_hex64(int(data["crown_id"]))
	var cert_hex := RealmRng.to_hex64(int(laund0["forged_cert_id"]))

	# Bottom-Left: SYNDICATE FENCE LEDGER & FOG SMUGGLING
	var fl_box := _flat_panel(Color("#121a18"), Color("#4ea88e"), 7, 4, 1)
	fl_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fl_box.clip_contents = true
	bot_hb.add_child(fl_box)
	var fl_vb := VBoxContainer.new()
	fl_vb.add_theme_constant_override(&"separation", 3)
	fl_box.add_child(fl_vb)
	var fl_hdr := HBoxContainer.new()
	fl_vb.add_child(fl_hdr)
	fl_hdr.add_child(_lbl("FENCE LEDGER & SEA-CAVE SMUGGLING (SLOT 0)", 9, teal, font_label))
	var fl_sp := Control.new()
	fl_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl_hdr.add_child(fl_sp)
	fl_hdr.add_child(_lbl("GHOST · 0 ALARM", 8, gold, font_label))
	fl_vb.add_child(_lbl("Crown $i64 0x%s..%s: Heat 88%% -> 0%% (Cut %d%% / %d cp)" % [
		crown_hex.substr(0, 4), crown_hex.substr(10, 6),
		int(laund0["fence_cut_bp"]) / 100,
		int(laund0["fence_fee_cp"])
	], 10, ink, font_body))
	fl_vb.add_child(_lbl("Forged Cert 0x%s..%s -> Clean Lawful Sale: +%d cp" % [
		cert_hex.substr(0, 4), cert_hex.substr(10, 6),
		int(sale0["payout_cp"])
	], 10, gold, font_body))
	fl_vb.add_child(_lbl("Fog Sea-Cave Run (Silk x6): Customs Evaded · +%d cp Profit" % [
		int(sm0["net_profit_cp"])
	], 10, Color("#98e0d0"), font_body))
	fl_vb.add_child(_lbl("Velvet Hand Tithe Paid · Masterwork Pick Wear 80->72 · Net +%d cp" % [
		int(sale0["payout_cp"]) - int(laund0["fence_fee_cp"]) + int(sm0["net_profit_cp"])
	], 9, muted, font_italic))

	# Bottom-Right: WATCHMAN HUE-AND-CRY BOARD (SLOT 1 CRACKDOWN)
	var hc_box := _flat_panel(Color("#1f1215"), Color("#d64246"), 7, 4, 1)
	hc_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hc_box.clip_contents = true
	bot_hb.add_child(hc_box)
	var hc_vb := VBoxContainer.new()
	hc_vb.add_theme_constant_override(&"separation", 3)
	hc_box.add_child(hc_vb)
	var hc_hdr := HBoxContainer.new()
	hc_vb.add_child(hc_hdr)
	hc_hdr.add_child(_lbl("WATCHMAN HUE-AND-CRY BOARD (SLOT 1)", 9, crimson, font_label))
	var hc_sp := Control.new()
	hc_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc_hdr.add_child(hc_sp)
	hc_hdr.add_child(_lbl("WANTED · LOCKDOWN", 8, amber, font_label))
	hc_vb.add_child(_lbl("Lawful Fence Bust: hot_goods_seized · Confiscated (+%d cp)" % [
		int(seized1["bounty_added_cp"])
	], 10, Color("#ffb2b4"), font_body))
	hc_vb.add_child(_lbl("Full-Moon Break-In: Rusty Pick Snapped · Pressure-Plate Alarm!" , 10, amber, font_body))
	hc_vb.add_child(_lbl("Clear-Day Cove Bust: Customs Cutter Seized Brandy (+%d cp)" % [
		int(sm1["bounty_added_cp"])
	], 10, ink, font_body))
	hc_vb.add_child(_lbl("TrialSim Docket: %d cp Bounty · %d Active Charges · NoticeFeed" % [
		int(t1["bounty_cp"]), int(t1["active_crime_count"])
	], 9, gold, font_italic))

	return outer


func _make_heat_bar(title: String, pct: int, badge: String, fill_col: Color, track_col: Color, font_label: Font, font_body: Font) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	hb.add_child(_lbl(title, 8, Color("#e8e2d6"), font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_lbl("%d%% · %s" % [pct, badge], 8, fill_col, font_body))

	var trk := ColorRect.new()
	trk.color = track_col
	trk.custom_minimum_size = Vector2(80, 10)
	trk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(trk)

	var fill := ColorRect.new()
	fill.color = fill_col
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(float(pct) / 100.0, 0.02, 1.0)
	trk.add_child(fill)
	return vb


# ===================================================================== Custom Architectural Vault Casing Blueprint Control

class _VaultCasingBlueprintCanvas extends Control:
	var _data: Dictionary
	var _font_label: Font
	var _font_body: Font

	func _init(p_data: Dictionary, p_fl: Font, p_fb: Font) -> void:
		_data = p_data
		_font_label = p_fl
		_font_body = p_fb

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 20.0 or h < 20.0:
			return

		# Blueprint slate drafting grid
		var gcol := Color(0.24, 0.44, 0.56, 0.22)
		for gx in range(20, int(w), 24):
			draw_line(Vector2(gx, 2), Vector2(gx, h - 2), gcol, 1.0)
		for gy in range(20, int(h), 24):
			draw_line(Vector2(2, gy), Vector2(w - 2, gy), gcol, 1.0)

		# Left Side (62% width): Architectural Vault Chamber Floorplan Schematic
		var rx0 := 14.0
		var ry0 := 10.0
		var rw := w * 0.58
		var rh := h - 22.0
		var room := Rect2(rx0, ry0, rw, rh)
		draw_rect(room, Color(0.08, 0.14, 0.20, 0.85), true)
		draw_rect(room, Color("#6ec2d8"), false, 1.8)

		# Inner Vault Grille dividing top sanctuary (38%) from checkerboard gallery (62%)
		var grille_y := ry0 + rh * 0.40
		draw_line(Vector2(rx0, grille_y), Vector2(rx0 + rw * 0.42, grille_y), Color("#e6b84c"), 2.5)
		draw_line(Vector2(rx0 + rw * 0.58, grille_y), Vector2(rx0 + rw, grille_y), Color("#e6b84c"), 2.5)
		# Ajar Vault Gate door leaf swung inward
		draw_line(Vector2(rx0 + rw * 0.58, grille_y), Vector2(rx0 + rw * 0.48, grille_y + 16.0), Color("#f6d674"), 2.4)

		# Royal Signet Crown Plinth (top center of sanctuary)
		var crown_p := Vector2(rx0 + rw * 0.50, ry0 + rh * 0.19)
		draw_rect(Rect2(crown_p - Vector2(22, 11), Vector2(44, 22)), Color("#6a1620"), true)
		draw_rect(Rect2(crown_p - Vector2(22, 11), Vector2(44, 22)), Color("#f2c852"), false, 1.5)
		draw_string(_font_label, Vector2(crown_p.x - 24, crown_p.y + 3), "CROWN", HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color("#fff2b4"))

		# 3x2 Brass Pressure-Plate Trap Grid in central gallery
		for row_i in 2:
			for col_i in 3:
				var px := rx0 + rw * (0.36 + float(col_i) * 0.14)
				var py := grille_y + 22.0 + float(row_i) * 20.0
				var pr := Rect2(px - 8, py - 6, 16, 12)
				draw_rect(pr, Color(0.55, 0.34, 0.12, 0.42), true)
				draw_rect(pr, Color("#e4a63a"), false, 1.1)

		# Nightwatch Lantern Patrol Cone (warm amber sweep from bottom-left guard pedestal)
		var guard_p := Vector2(rx0 + rw * 0.18, ry0 + rh * 0.78)
		var cone_pts := PackedVector2Array([
			guard_p,
			Vector2(rx0 + rw * 0.44, grille_y + 10.0),
			Vector2(rx0 + rw * 0.52, ry0 + rh * 0.82),
		])
		draw_colored_polygon(cone_pts, Color(0.95, 0.72, 0.24, 0.22))
		draw_circle(guard_p, 5.5, Color("#f2c248"))
		draw_string(_font_body, Vector2(guard_p.x - 16, guard_p.y + 15), "Watch", HORIZONTAL_ALIGNMENT_CENTER, 32, 8, Color("#f4d482"))

		# Ghost Cat-Burglar Stealth Bypass Path (dashed bright teal skirting around pressure plates!)
		var path_pts: Array[Vector2] = [
			Vector2(rx0 + rw * 0.84, ry0 + rh - 6.0),
			Vector2(rx0 + rw * 0.84, grille_y + 14.0),
			Vector2(rx0 + rw * 0.52, grille_y + 6.0),
			Vector2(crown_p.x + 12.0, crown_p.y + 14.0),
		]
		for pi in range(path_pts.size() - 1):
			_draw_dashed(path_pts[pi], path_pts[pi + 1], Color("#5ef0d0"), 2.0, 5.0, 3.0)
		draw_string(_font_body, Vector2(rx0 + rw * 0.56, ry0 + rh - 6.0), "Ghost Route", HORIZONTAL_ALIGNMENT_LEFT, 72, 8, Color("#7ef6dc"))

		# Right Side (38% width): Grade-IV Tumbler Lock Pin Diagram & Casing Telemetry
		var tx0 := rx0 + rw + 12.0
		var tw := w - tx0 - 8.0
		draw_rect(Rect2(tx0, ry0, tw, 78.0), Color(0.07, 0.12, 0.18, 0.90), true)
		draw_rect(Rect2(tx0, ry0, tw, 78.0), Color("#cfa042"), false, 1.2)
		draw_string(_font_label, Vector2(tx0 + 4, ry0 + 13), "GRADE-IV TUMBLERS", HORIZONTAL_ALIGNMENT_CENTER, tw - 8, 8, Color("#f0c858"))
		# Shear line + 4 aligned golden pins + skeleton pick profile
		var shear_y := ry0 + 46.0
		draw_line(Vector2(tx0 + 10, shear_y), Vector2(tx0 + tw - 10, shear_y), Color("#5ef0d0"), 1.2)
		var pin_hs := [18.0, 24.0, 15.0, 22.0]
		for k in 4:
			var px := tx0 + 18.0 + float(k) * ((tw - 36.0) / 3.0)
			var ph: float = pin_hs[k]
			draw_rect(Rect2(px - 4, shear_y - ph, 8, ph - 1.5), Color("#d8aa38"), true)
			draw_rect(Rect2(px - 4, shear_y + 1.5, 8, 12.0), Color("#8ea0b0"), true)
		draw_string(_font_body, Vector2(tx0 + 4, ry0 + 72), "Masterwork Pick: SET", HORIZONTAL_ALIGNMENT_CENTER, tw - 8, 8, Color("#7ef6dc"))

		# Lower-Right: Casing Intel Telemetry Box
		var iy0 := ry0 + 84.0
		var ih := rh - 84.0
		draw_rect(Rect2(tx0, iy0, tw, ih), Color(0.08, 0.13, 0.18, 0.90), true)
		draw_rect(Rect2(tx0, iy0, tw, ih), Color("#466c80"), false, 1.0)
		var cas: Dictionary = _data["casing"]
		draw_string(_font_label, Vector2(tx0 + 6, iy0 + 14), "CASING INTEL", HORIZONTAL_ALIGNMENT_LEFT, tw - 12, 8, Color("#98d2e4"))
		draw_string(_font_body, Vector2(tx0 + 6, iy0 + 28), "Patrol Gap: %d ticks" % int(cas["patrol_interval_ticks"]), HORIZONTAL_ALIGNMENT_LEFT, tw - 12, 9, Color("#e4dfd4"))
		draw_string(_font_body, Vector2(tx0 + 6, iy0 + 41), "Casing Bonus: -22% Det", HORIZONTAL_ALIGNMENT_LEFT, tw - 12, 9, Color("#7ef6dc"))
		draw_string(_font_body, Vector2(tx0 + 6, iy0 + 54), "Cant: Split Coin", HORIZONTAL_ALIGNMENT_LEFT, tw - 12, 9, Color("#f0c858"))
		draw_string(_font_body, Vector2(tx0 + 6, iy0 + 67), "Window: New Moon+Fog", HORIZONTAL_ALIGNMENT_LEFT, tw - 12, 9, Color("#b6ccd8"))

	func _draw_dashed(a: Vector2, b: Vector2, col: Color, width: float, dash: float, gap: float) -> void:
		var delta := b - a
		var dist := delta.length()
		if dist < 1.0:
			return
		var dir := delta / dist
		var t := 0.0
		while t < dist:
			var t2 := minf(dist, t + dash)
			draw_line(a + dir * t, a + dir * t2, col, width, true)
			t += dash + gap


# ===================================================================== Forward+ 3D Underworld Diorama Renderer

func _render_underworld_panel(pd: Dictionary) -> Image:
	var plan := UnderworldVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, UnderworldVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + UnderworldVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := UnderworldVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	var bmin := Vector3i(origin.x + lot.x, origin.y + lot.y, origin.z + lot.z)
	var bmax := Vector3i(origin.x, origin.y, origin.z)
	var data := vol.get_data()
	var vsz := vol.get_size()
	var sx := vsz.x
	var szz := vsz.z
	for y in range(origin.y, origin.y + lot.y):
		var yb := y * szz
		for z in range(origin.z, origin.z + lot.z):
			var row := sx * (z + yb)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row] != 0:
					bmin.x = mini(bmin.x, x)
					bmin.y = mini(bmin.y, y)
					bmin.z = mini(bmin.z, z)
					bmax.x = maxi(bmax.x, x)
					bmax.y = maxi(bmax.y, y)
					bmax.z = maxi(bmax.z, z)
	if bmin.x > bmax.x:
		bmin = origin
		bmax = origin + lot

	var svp := SubViewport.new()
	svp.size = Vector2i(PANEL_W, PANEL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var lmode: StringName = pd["lighting"]
	var sky_mat := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"sewer_lanterns":
		# Subterranean vaulted moss-brick cistern with warm golden lantern pools & damp canal sheen
		sky_mat.sky_top_color = Color("#071015")
		sky_mat.sky_horizon_color = Color("#16282e")
		sky_mat.sky_curve = 0.28
		sky_mat.ground_bottom_color = Color("#060b0d")
		sky_mat.ground_horizon_color = Color("#121e22")
		sun.light_color = Color("#94c2c8")
		sun.light_energy = 0.50
		sun.rotation_degrees = Vector3(-40.0, 26.0, 0.0)
		env.ambient_light_energy = 0.36
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.48
		env.glow_bloom = 0.05
		omni_scale = 0.78
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.64, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.06, 0.12, 0.16))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.28, 0.32))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.70, 0.86, 0.88, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.54)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.32)
	elif lmode == &"sea_cave_beacon":
		# Moody moonlit coastal sea-fog grotto with blazing warm amber signal-beacon across emerald tidewater!
		sky_mat.sky_top_color = Color("#081420")
		sky_mat.sky_horizon_color = Color("#1c3648")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#081018")
		sky_mat.ground_horizon_color = Color("#142836")
		sun.light_color = Color("#9ec8ec")
		sun.light_energy = 0.62
		sun.rotation_degrees = Vector3(-38.0, -24.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 1.00
		env.glow_intensity = 0.52
		env.glow_bloom = 0.06
		omni_scale = 0.84
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.62, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.06, 0.12, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.32, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.72, 0.86, 1.0, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.48)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	else:
		# Royal Vault Heist Chamber — deep sapphire moonlight chiaroscuro vs warm Nightwatch lantern & crimson velvet crown!
		sky_mat.sky_top_color = Color("#090d1a")
		sky_mat.sky_horizon_color = Color("#1c2236")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#090a10")
		sky_mat.ground_horizon_color = Color("#161824")
		sun.light_color = Color("#b0c4ea")
		sun.light_energy = 0.44
		sun.rotation_degrees = Vector3(-36.0, 28.0, 0.0)
		env.ambient_light_energy = 0.30
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.44
		env.glow_bloom = 0.04
		omni_scale = 0.66
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.60, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.06, 0.08, 0.18))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.20, 0.32))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.76, 0.82, 0.98, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.56)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.28)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	for ld: Dictionary in res["lights"]:
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"FIRE":
			ol.light_color = Color("#ff8a28")
			ol.light_energy = float(ld.get("energy", 2.6)) * omni_scale
		elif lkind == &"MOON":
			ol.light_color = Color("#88bce8")
			ol.light_energy = float(ld.get("energy", 1.0)) * omni_scale
		else:
			ol.light_color = Color("#ffcb72")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 9.5))
		ol.shadow_enabled = (lkind == &"FIRE" or lkind == &"LAMP")
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.4)
	var cam := Camera3D.new()
	cam.fov = float(pd.get("cam_fov", 35.0))
	cam.near = 0.1
	cam.far = 300.0
	var cdir: Vector3 = (pd["cam_dir"] as Vector3).normalized()
	var czoom: float = float(pd["cam_zoom"])
	var loff: Vector3 = pd["look_offset"]
	cam.position = ctr + loff + cdir * (radius * czoom)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(ctr + loff, Vector3.UP)

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


func _flat_panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
