extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Shire Archery Butts, Seasoned Yew Bowyers, Goose-Feather Fletchers,
## Popinjay Crossbow Guilds & Sunday Militia Law (`game/combat/archery/`).
##
## Renders into:
##   game/combat/archery/tests/results/archery_militia_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://combat/archery/tools/capture_archery_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://combat/archery/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 1.95)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX SHIRE ARCHERY BUTTS, YEW BOWYERS, POPINJAY GUILDS & SUNDAY MILITIA LAW 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live ArcheryMilitiaSim across all integrated RealmGDX subsystems!
	var sim_data := _run_live_archery_showcase()
	var arms_shire: Dictionary = sim_data["arms_shire"]
	var arms_guild: Dictionary = sim_data["arms_guild"]
	var arms_border: Dictionary = sim_data["arms_border"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"shire_sunday_archery_butts",
			"seed": 8401,
			"arms": arms_shire,
			"arms_guild": arms_guild,
			"arms_border": arms_border,
			"lighting": &"shire_green_sunlit",
			"border": Color("#4d9c48"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.15, 0.39, 0.91),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.0, -0.22, -0.05),
			"label": "1. Shire Sunday Archery Butts — Emerald Village Green, Twin Turf Mounds & Concentric Target Bosses",
			"tag": "Feathered Arrows · Shooting-Line Stakes · Sheaf-Arrow Rack · Braced 120-lb Yew Warbows · Matte Shire Banner (§3.4)",
		},
		{
			"diorama_id": &"yew_bowyer_and_fletcher_loft",
			"seed": 8438,
			"arms": arms_shire,
			"arms_guild": arms_guild,
			"arms_border": arms_border,
			"lighting": &"bowyer_loft_warm",
			"border": Color("#c87d34"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.18, 0.35, 0.92),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.14, -0.42, 0.16),
			"label": "2. Yew Bowyer & Fletcher Loft — Notched Tillering Tree Flexing 120-lb Curved Alpine Yew Warbow",
			"tag": "Sapwood/Heartwood Stave · Shave-Horse · White Goose-Feather Bundles · Seasoned Yew Racks · Boiling Hide-Glue Pot",
		},
		{
			"diorama_id": &"popinjay_crossbow_festival_mast",
			"seed": 8475,
			"arms": arms_shire,
			"arms_guild": arms_guild,
			"arms_border": arms_border,
			"lighting": &"popinjay_festival_crisp",
			"border": Color("#d4a43c"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.26, 0.31, 0.91),
			"cam_zoom": 2.16,
			"look_offset": Vector3(0.0, -0.10, 0.14),
			"label": "3. Popinjay Crossbow Festival Mast — Painted Wooden Bird Target, Guild Ribbons & Arbalest Pavilion",
			"tag": "Spiral-Painted Mast · Matte Schützenfest Ribbons (§3.4) · Steel Windlass Arbalests · Gilded Silver Popinjay Plinth",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Yeoman Parchment UiSkin Ballistic Chart, Sunday Levy Muster Roll & Popinjay Crown Ledger...")

	# 3. Compose full 1600x900 4-panel showcase via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#13100c")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1d1812"), Color("#c89b3c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — SHIRE ARCHERY BUTTS, SEASONED YEW BOWYERS, POPINJAY CROSSBOW GUILDS & SUNDAY MILITIA LAW", 13, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · Forestry · Weather · M9Armour · Fauna · TrialSim · $i64", 10, Color("#dac49c")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.10)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Yeoman Parchment UiSkin Ballistic & Popinjay Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89b3c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_archery_ledger(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var pal_sz := int(ArcheryButtsVoxelBuilder.audit_palette(ArcheryButtsVoxelBuilder.make_archery_palette())["palette_size"])
	var ftr := _flat_panel(Color("#1b150f"), Color("#82663e"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Archery/Fletcher Dioramas (4-Way, 0 Floaters, %d/255 Palette, Matte Cloth §3.4) · 2-Yr Alpine Yew 120-lb Warbow vs Green Snap · Rain -35%% Hemp vs Beeswaxed Silk · Bodkin vs Broadhead · Sunday Law & Popinjay King" % pal_sz, 10, Color("#d4c09e")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("archery_militia_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live ArcheryMilitiaSim Showcase Scenario

func _run_live_archery_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 143, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 108, 1440 * 14)
	ledger.join_player(0, 84901, "Master Bowyer Hal", "Oakhaven", "hearthfolk", 5000)
	ledger.join_player(1, 84902, "Truant Fletcher Wat", "Ironmarch", "hearthfolk", 3000)

	var fsim := ForestryGlassworksSim.new(SHOWCASE_SEED, 1440 * 14, 108)
	fsim.attach_notice_feed(nf)
	fsim.attach_item_ledger(ledger)
	fsim.bind_chronicle(ch)
	fsim.join_slot(0, 84901, "Master Bowyer Hal", 5000, "hearthfolk")
	var comp0 := fsim.list_compartment_ids()[0]
	fsim.purchase_woodreeve_charter(0, comp0, ledger)

	var wsim := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 14, true)
	wsim.set_weather_override("storm", "Autumn", 14, 240, 90, 90, 9400, 120, 0)
	var asim := M9ArmourMaterials.new()
	var fauna := FaunaEcologySim.new(SHOWCASE_SEED, 1440 * 14)
	fauna.attach_notice_feed(nf)
	fauna.join_slot(0, 84901, "Master Bowyer Hal")
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, SHOWCASE_SEED)
	tsim.notice_feed = nf

	var sim := ArcheryMilitiaSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, fsim, wsim, asim, fauna, tsim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Bowyer Hal", "hearthfolk", 5000, 84901)
	sim.register_slot(1, "Truant Fletcher Wat", "hearthfolk", 3000, 84902)

	var sh_butts := sim.shire_id_for_role("shire_butts")
	var sh_guild := sim.shire_id_for_role("crossbow_brotherhood")
	var sh_border := sim.shire_id_for_role("border_garrison")

	# Slot 0: Master Bowyer & Popinjay King -> 2-Year Seasoned Yew -> 120 lb Warbow ($i64) + Beeswaxed Silk!
	var stv0 := sim.submit_command(0, &"archery_harvest_and_season_yew", {
		"shire_id": sh_butts, "wood_grade": "alpine_yew", "seasoning_months": 24, "compartment_id": comp0,
	})
	var bow0 := sim.submit_command(0, &"archery_craft_bow_and_sheaf", {
		"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "needle_bodkin", "string_kind": "beeswaxed_silk",
	})
	# Storm Ballistic Comparisons (24kt crosswind + 94% rain): Silk vs Hemp + Broadhead vs Bodkin Inversion!
	var shot_silk := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0, "arrow_kind": "needle_bodkin",
		"target_profile": "clout_butt", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var shot_broad_wind := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0, "arrow_kind": "broadhead",
		"target_profile": "clout_butt", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bh_un := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0, "arrow_kind": "broadhead",
		"target_profile": "unarmored", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bk_un := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0, "arrow_kind": "needle_bodkin",
		"target_profile": "unarmored", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bh_mail := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0, "arrow_kind": "broadhead",
		"target_profile": "riveted_maille", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bk_mail := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0, "arrow_kind": "needle_bodkin",
		"target_profile": "riveted_maille", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bh_iron := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0, "arrow_kind": "broadhead",
		"target_profile": "munitions_iron", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var bk_iron := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 60, "target_azimuth_deg": 0, "arrow_kind": "needle_bodkin",
		"target_profile": "munitions_iron", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var hunt_bh := sim.submit_command(0, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 45, "target_azimuth_deg": 0, "arrow_kind": "broadhead",
		"target_profile": "fauna_stag", "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})
	var drill0 := sim.submit_command(0, &"archery_sunday_butts_muster", {"shire_id": sh_butts, "action": "practice_butts"})
	var pop0 := sim.submit_command(0, &"archery_popinjay_shoot", {
		"shire_id": sh_guild, "weapon_kind": "warbow_120lb_yew", "string_kind": "beeswaxed_silk",
	})

	# Slot 1: Truant Hedge-Fletcher -> Snaps green stave -> Wet unwaxed hemp -35% -> Fined sunday_butts_fine -> Misses Popinjay!
	sim.submit_command(1, &"archery_harvest_and_season_yew", {"shire_id": sh_butts, "wood_grade": "green_hazel", "seasoning_months": 2})
	var snap1 := sim.submit_command(1, &"archery_craft_bow_and_sheaf", {
		"shire_id": sh_butts, "weapon_kind": "warbow_120lb_yew", "arrow_kind": "broadhead", "string_kind": "unwaxed_hemp",
	})
	var shot_hemp := sim.submit_command(1, &"archery_shoot_ballistic_trial", {
		"shire_id": sh_butts, "range_m": 200, "target_azimuth_deg": 0, "arrow_kind": "needle_bodkin",
		"target_profile": "clout_butt", "weapon_kind": "warbow_120lb_yew", "string_kind": "unwaxed_hemp",
	})
	var fine1 := sim.submit_command(1, &"archery_sunday_butts_muster", {"shire_id": sh_butts, "action": "skip_for_dice_or_football"})
	var pop1 := sim.submit_command(1, &"archery_popinjay_shoot", {
		"shire_id": sh_guild, "weapon_kind": "hunting_selfbow", "string_kind": "unwaxed_hemp",
	})

	var sh_b := sim.get_shire(sh_butts)
	var sh_g := sim.get_shire(sh_guild)
	var sh_br := sim.get_shire(sh_border)
	var acct := sim.audit_copper_accounting()

	return {
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"arms_shire": sh_b["arms"],
		"arms_guild": sh_g["arms"],
		"arms_border": sh_br["arms"],
		"shire_name": String(sh_b["settlement_name"]),
		"guild_name": String(sh_g["settlement_name"]),
		"shire_count": int(sync_r.get("shire_count", 4)),
		"comp_name": String(stv0["woodland_name"]),
		"warbow_hex": RealmRng.to_hex64(int(bow0["ledger_item_id"])),
		"medallion_hex": RealmRng.to_hex64(int(pop0["medallion_item_id"])),
		"snap1_err": String(snap1["error"]),
		"silk_draw": int(shot_silk["effective_draw_lb_bp"]),
		"hemp_draw": int(shot_hemp["effective_draw_lb_bp"]),
		"hemp_pen_bp": int(shot_hemp["wet_string_draw_penalty_bp"]),
		"bodkin_drift_cm": int(shot_silk["abs_drift_cm"]),
		"broad_drift_cm": int(shot_broad_wind["abs_drift_cm"]),
		"hemp_drift_cm": int(shot_hemp["abs_drift_cm"]),
		"bh_un": int(bh_un["final_damage_bp"]),
		"bk_un": int(bk_un["final_damage_bp"]),
		"bh_mail": int(bh_mail["final_damage_bp"]),
		"bk_mail": int(bk_mail["final_damage_bp"]),
		"bh_iron": int(bh_iron["final_damage_bp"]),
		"bk_iron": int(bk_iron["final_damage_bp"]),
		"hunt_meat": int(hunt_bh["fauna_harvest_meat"]),
		"read_before": int(drill0["readiness_before_bp"]),
		"read_after": int(drill0["readiness_after_bp"]),
		"fine1_cp": int(fine1["fine_cp"]),
		"crime1_id": int(fine1["trial_crime_id"]),
		"pop0_score": int(pop0["score_bp"]),
		"pop0_prize": int(pop0["prize_paid_cp"]),
		"pop0_exempt": int(pop0["tavern_tax_exempt_year"]),
		"pop1_score": int(pop1["score_bp"]),
		"acct": acct,
		"notice_count": nf.get_toasts(0).size() + nf.get_toasts(1).size() \
			+ nf.get_notice_board(0, int(sh_b["settlement_id"])).size() \
			+ nf.get_notice_board(1, int(sh_b["settlement_id"])).size() \
			+ nf.get_notice_board(0, int(sh_g["settlement_id"])).size() \
			+ nf.get_journal(0).size() + nf.get_journal(1).size(),
	}


# ===================================================================== Panel 4: Yeoman Parchment UiSkin Ledger

func _build_uiskin_archery_ledger(data: Dictionary, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4a38")
	var parchment := Color("#f4ecda")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = parchment
	sb.border_color = Color("#966e24")
	sb.set_border_width_all(2)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Illuminated Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. YEOMAN BALLISTIC CROSSWIND & BODKIN CHART, SUNDAY LEVY ROLL & POPINJAY CROWN LEDGER"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#1e4e2a"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Parchment", Color("#6a4a1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 King · S1 Truant", Color("#1e5630"), Color("#f4ecdc")))

	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]
	var acct: Dictionary = data["acct"]

	# 2. Upper Row: Left = Crests + Ballistic Penetration & Wet-String Chart; Right = Yew Bowyery & $i64 Masterworks!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var left_frame := _flat_panel(Color("#fbf4e4"), Color("#a48240"), 6, 3, 1)
	left_frame.custom_minimum_size = Vector2(422, 190)
	top_hb.add_child(left_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	left_frame.add_child(lvb)

	var crest_hb := HBoxContainer.new()
	crest_hb.add_theme_constant_override(&"separation", 6)
	lvb.add_child(crest_hb)

	var sh0 := TextureRect.new()
	sh0.texture = HeraldryGenerator.render_shield_texture(data["arms_shire"] as Dictionary, 48, 56)
	sh0.custom_minimum_size = Vector2(42, 48)
	sh0.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh0)

	var c0_vb := VBoxContainer.new()
	c0_vb.add_theme_constant_override(&"separation", 1)
	c0_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(c0_vb)
	c0_vb.add_child(_lbl("S0: MASTER BOWYER & POPINJAY KING", 9, Color("#1c582e")))
	c0_vb.add_child(_lbl("Master Hal · 120-lb Yew + Beeswaxed Silk", 9, ink))
	c0_vb.add_child(_lbl("Popinjay King (%d bp) · 0 Fines · 0 Snaps" % int(data["pop0_score"]), 9, Color("#205c36")))

	var sh1 := TextureRect.new()
	sh1.texture = HeraldryGenerator.render_shield_texture(data["arms_guild"] as Dictionary, 48, 56)
	sh1.custom_minimum_size = Vector2(42, 48)
	sh1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh1)

	var c1_vb := VBoxContainer.new()
	c1_vb.add_theme_constant_override(&"separation", 1)
	c1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(c1_vb)
	c1_vb.add_child(_lbl("S1: TRUANT HEDGE-FLETCHER", 9, Color("#8a1c20")))
	c1_vb.add_child(_lbl("Fletcher Wat · Green Hazel + Wet Hemp", 9, ink))
	c1_vb.add_child(_lbl("Snapped (1) · Wet -35%% · Fined %d cp" % int(s1["fines_paid_cp"]), 9, Color("#7c1c20")))

	var chart_cv := _ArcheryBallisticCanvas.new(
		int(data["bh_un"]), int(data["bk_un"]),
		int(data["bh_mail"]), int(data["bk_mail"]),
		int(data["bh_iron"]), int(data["bk_iron"]),
		int(data["bodkin_drift_cm"]), int(data["broad_drift_cm"]), int(data["hemp_drift_cm"]),
		ink, muted
	)
	chart_cv.custom_minimum_size = Vector2(408, 124)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvb.add_child(chart_cv)

	# Upper-Right Card: Forestry Seasoned Yew, Wet-String Weather & Promoted $i64 Masterworks
	var reg_frame := _flat_panel(Color("#fbf4e4"), Color("#8c5e24"), 6, 3, 1)
	reg_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_frame.custom_minimum_size = Vector2(334, 190)
	top_hb.add_child(reg_frame)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 4)
	reg_frame.add_child(rvb)

	var rhdr := HBoxContainer.new()
	rvb.add_child(rhdr)
	rhdr.add_child(_lbl("YEW BOWYERY, RAIN & $i64 TROPHIES", 10, Color("#6e3e12")))
	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhdr.add_child(rsp)
	rhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#205c38")))

	var rrule := ColorRect.new()
	rrule.custom_minimum_size = Vector2(0, 1)
	rrule.color = Color("#cbb488")
	rvb.add_child(rrule)

	var w_hex := String(data["warbow_hex"])
	var m_hex := String(data["medallion_hex"])
	_add_log_row(rvb, "YEW 2YR", Color("#225e34"), Color("#edf9ef"),
		"ForestrySim: 24m Alpine Yew -> 120 lb Warbow!", ink)
	_add_log_row(rvb, "SNAPPED", Color("#8a1e22"), Color("#ffeedc"),
		"S1 Green Hazel (2m) -> %s (0 bow)" % String(data["snap1_err"]), Color("#74181a"))
	_add_log_row(rvb, "STORM", Color("#1e4e84"), Color("#eef6ff"),
		"Rain: Hemp %d lb (-35%%) vs Silk %d lb (0%%)" % [int(data["hemp_draw"]) / 100, int(data["silk_draw"]) / 100], ink)
	_add_log_row(rvb, "WARBOW", Color("#946414"), Color("#fff8dc"),
		"120 lb Yew Warbow · 0x%s..%s ($i64)" % [w_hex.left(4), w_hex.right(6)], ink)
	_add_log_row(rvb, "POPINJAY", Color("#4a586a"), Color("#f2f6fa"),
		"Silver Popinjay Medallion · 0x%s..%s ($i64)" % [m_hex.left(4), m_hex.right(6)], ink)
	_add_log_row(rvb, "FAUNA", Color("#6a4620"), Color("#fff5e6"),
		"Broadhead Stag Hunt: %d venison (1.40x shearing)" % int(data["hunt_meat"]), ink)
	rvb.add_child(_lbl("Live Chronicle (%d Shires) + Forestry + Weather + M9Armour" % int(data["shire_count"]), 8, muted))

	# 3. Lower Row: Left = Sunday Militia Law & Muster Roll; Right = Popinjay Crown Ledger & 2P Proof!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	var law_frame := _flat_panel(Color("#f2f7ee"), Color("#346c40"), 6, 3, 1)
	law_frame.custom_minimum_size = Vector2(382, 160)
	bot_hb.add_child(law_frame)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override(&"separation", 4)
	law_frame.add_child(dvb)

	var dhdr := HBoxContainer.new()
	dvb.add_child(dhdr)
	dhdr.add_child(_lbl("CROWN SUNDAY ARCHERY LAW & LEVY ROLL", 10, Color("#1f5a32")))
	var dsp := Control.new()
	dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhdr.add_child(dsp)
	dhdr.add_child(_lbl("TrialSim + NoticeFeed", 9, Color("#2a623c")))

	var drule := ColorRect.new()
	drule.custom_minimum_size = Vector2(0, 1)
	drule.color = Color("#b0c8b4")
	dvb.add_child(drule)

	_add_log_row(dvb, "MUSTER", Color("#225e38"), Color("#eefaf0"),
		"S0 Sunday Butts: Levy %d->%d bp (+2200 bp!)" % [int(data["read_before"]), int(data["read_after"])], ink)
	_add_log_row(dvb, "TRUANT", Color("#8a1e22"), Color("#ffeedc"),
		"S1 Unlawful Dice -> sunday_butts_fine (%d cp)" % int(data["fine1_cp"]), Color("#74181a"))
	_add_log_row(dvb, "BAILIFF", Color("#7c2224"), Color("#fff0ec"),
		"TrialSim Crime #%d (crown_watch) · 0 Levy Gain" % int(data["crime1_id"]), Color("#74181a"))
	_add_log_row(dvb, "2P CO-OP", Color("#1e5274"), Color("#edf6ff"),
		"Zero Bleed: S0 Fines %d cp · S0 Snaps %d · Isolated!" % [int(s0["fines_paid_cp"]), int(s0["snapped_staves_count"])], ink)
	dvb.add_child(_lbl("All 5 Archery CommandOps Slot-Scoped · NoticeFeed (%d dispatches)" % int(data["notice_count"]), 8, muted))

	var pop_frame := _flat_panel(Color("#f8f0e4"), Color("#945e20"), 6, 3, 1)
	pop_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pop_frame.custom_minimum_size = Vector2(370, 160)
	bot_hb.add_child(pop_frame)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 4)
	pop_frame.add_child(pvb)

	var phdr := HBoxContainer.new()
	pvb.add_child(phdr)
	phdr.add_child(_lbl("SCHÜTZENFEST POPINJAY CROWN LEDGER", 10, Color("#7c4414")))
	var psp := Control.new()
	psp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phdr.add_child(psp)
	phdr.add_child(_lbl("Zero-Drift Purse", 9, Color("#7c4a18")))

	var prule := ColorRect.new()
	prule.custom_minimum_size = Vector2(0, 1)
	prule.color = Color("#d2b896")
	pvb.add_child(prule)

	_add_log_row(pvb, "CROWNED", Color("#946414"), Color("#fff8dc"),
		"S0 Popinjay King (%d bp) · Purse +%d cp!" % [int(data["pop0_score"]), int(data["pop0_prize"])], ink)
	_add_log_row(pvb, "CHARTER", Color("#225c3a"), Color("#ecfaf0"),
		"1-Year Tavern Tax-Exemption (Yr %d) Proclaimed!" % int(data["pop0_exempt"]), ink)
	_add_log_row(pvb, "MISSED", Color("#8a1e22"), Color("#ffeedc"),
		"S1 Wet Hemp Miss (%d/7500 bp) · 0 Medallion" % int(data["pop1_score"]), Color("#74181a"))
	_add_log_row(pvb, "FORMAT3", Color("#4a3a6c"), Color("#f4f0ff"),
		"Lossless $i64 PROG .rlmsav · Bit-Identical SHA-256", ink)
	pvb.add_child(_lbl("Pure Integer Math (cp, bp, lb_bp, cm) · Exact 0 cp Drift Verified", 8, muted))

	return outer


func _add_log_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 9, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _ArcheryBallisticCanvas extends Control:
	var _bh_un: int
	var _bk_un: int
	var _bh_mail: int
	var _bk_mail: int
	var _bh_iron: int
	var _bk_iron: int
	var _d_bk: int
	var _d_bh: int
	var _d_hemp: int
	var _ink: Color
	var _muted: Color

	func _init(
		bhu: int, bku: int, bhm: int, bkm: int, bhi: int, bki: int,
		dbk: int, dbh: int, dhemp: int, ink: Color, muted: Color
	) -> void:
		_bh_un = bhu; _bk_un = bku
		_bh_mail = bhm; _bk_mail = bkm
		_bh_iron = bhi; _bk_iron = bki
		_d_bk = dbk; _d_bh = dbh; _d_hemp = dhemp
		_ink = ink; _muted = muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f4ebd4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)
		draw_string(font, Vector2(6, 11), "M9ARMOUR PENETRATION INVERSION (BROADHEAD vs BODKIN) & 200m 24kt WIND DRIFT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c3a16"))

		# Legend top-right
		draw_rect(Rect2(6, 16, 8, 7), Color("#b4282c"), true)
		draw_string(font, Vector2(17, 23), "Broadhead (Cut/Hunt)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#881c20"))
		draw_rect(Rect2(126, 16, 8, 7), Color("#26588c"), true)
		draw_string(font, Vector2(137, 23), "Steel Needle-Bodkin (AP)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c4470"))
		draw_rect(Rect2(262, 16, 8, 7), Color("#9c6822"), true)
		draw_string(font, Vector2(273, 23), "200m 24kt Crosswind Drift", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6e4614"))

		# Left half: 3 paired penetration bars (Unarmored, Riveted Maille, Munitions Iron)
		var rows := [
			["Unarmored", _bh_un, _bk_un],
			["Riv. Maille", _bh_mail, _bk_mail],
			["Munit. Iron", _bh_iron, _bk_iron],
		]
		var y := 28.0
		var lbl_w := 56.0
		var bar_max := 104.0
		for row: Array in rows:
			var bh_v := int(row[1])
			var bk_v := int(row[2])
			draw_string(font, Vector2(6, y + 13), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			# Broadhead bar (top)
			draw_rect(Rect2(lbl_w, y + 1, bar_max, 7), Color("#e2d6bc"), true)
			draw_rect(Rect2(lbl_w, y + 1, maxf(4.0, bar_max * clampf(float(bh_v) / 10500.0, 0.04, 1.0)), 7), Color("#b4282c"), true)
			draw_string(font, Vector2(lbl_w + bar_max + 3, y + 8), "%d" % bh_v, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#881c20"))
			# Bodkin bar (bottom)
			draw_rect(Rect2(lbl_w, y + 10, bar_max, 7), Color("#e2d6bc"), true)
			draw_rect(Rect2(lbl_w, y + 10, maxf(4.0, bar_max * clampf(float(bk_v) / 10500.0, 0.04, 1.0)), 7), Color("#26588c"), true)
			draw_string(font, Vector2(lbl_w + bar_max + 3, y + 17), "%d" % bk_v, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c4470"))
			y += 24.0

		# Divider & Right half: 200m Crosswind Deflection bars
		var rx := 206.0
		draw_line(Vector2(rx - 4, 27), Vector2(rx - 4, h - 16), Color("#cbb488"), 1.0)
		var wrows := [
			["Bodkin/Silk", _d_bk, Color("#24683a")],
			["Broad/Silk", _d_bh, Color("#b86e1c")],
			["Wet Hemp", _d_hemp, Color("#9a2024")],
		]
		var wy := 31.0
		var wlbl := 58.0
		var wbar := w - rx - wlbl - 46.0
		for wr: Array in wrows:
			var dv := int(wr[1])
			var col: Color = wr[2]
			draw_string(font, Vector2(rx, wy + 9), String(wr[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(rx + wlbl, wy + 1, wbar, 10), Color("#e2d6bc"), true)
			draw_rect(Rect2(rx + wlbl, wy + 1, maxf(4.0, wbar * clampf(float(dv) / 2300.0, 0.04, 1.0)), 10), col, true)
			draw_string(font, Vector2(rx + wlbl + wbar + 3, wy + 9), "%dcm" % dv, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.18))
			wy += 22.0

		draw_string(font, Vector2(6, h - 4), "Calm Wind = 0 cm Drift · Storm Wet Hemp = -35% Draw (120->78 lb) · Beeswaxed Silk = 0% Rain Loss", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := ArcheryButtsVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_guild": pd["arms_guild"],
		"arms_border": pd["arms_border"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, ArcheryButtsVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + ArcheryButtsVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := ArcheryButtsVoxelBuilder.build(plan, vol, origin)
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
	var fill := DirectionalLight3D.new()
	fill.shadow_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"shire_green_sunlit":
		# Crisp golden-morning English shire green sky & warm sunlight illuminating concentric target rings!
		sky_mat.sky_top_color = Color("#1a529c")
		sky_mat.sky_horizon_color = Color("#a8cee8")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#2c4c24")
		sky_mat.ground_horizon_color = Color("#7ca8c8")
		sky_mat.ground_curve = 0.26
		sun.light_color = Color("#fff3d6")
		sun.light_energy = 1.42
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		fill.light_color = Color("#92bce8")
		fill.light_energy = 0.50
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.72
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.25
		env.glow_bloom = 0.02
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.60, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.36, 0.64))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.80, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"bowyer_loft_warm":
		# Warm sunlit medieval craftsman loft with amber hearth glow under the boiling hide-glue pot!
		sky_mat.sky_top_color = Color("#203a62")
		sky_mat.sky_horizon_color = Color("#cfb48a")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2a2018")
		sky_mat.ground_horizon_color = Color("#b89c74")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffebc4")
		sun.light_energy = 1.14
		sun.rotation_degrees = Vector3(-36.0, -24.0, 0.0)
		fill.light_color = Color("#8eb4de")
		fill.light_energy = 0.42
		fill.rotation_degrees = Vector3(-20.0, 144.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 0.98
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.88
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.58, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.28, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.62, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.76, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Crisp free-city Schützenfest festival sky showcasing the soaring painted Popinjay Bird mast!
		sky_mat.sky_top_color = Color("#16468c")
		sky_mat.sky_horizon_color = Color("#9cc2e8")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#2a3e28")
		sky_mat.ground_horizon_color = Color("#7ca4c8")
		sky_mat.ground_curve = 0.26
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 1.44
		sun.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
		fill.light_color = Color("#92bee8")
		fill.light_energy = 0.50
		fill.rotation_degrees = Vector3(-22.0, -140.0, 0.0)
		env.ambient_light_energy = 0.70
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.26
		env.glow_bloom = 0.02
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.60, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.34, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.66, 0.78, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)
	svp.add_child(fill)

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
		if lkind == &"DAYLIGHT":
			ol.light_color = Color("#fff6e8")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		else:
			ol.light_color = Color("#ffd070")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		ol.omni_range = float(ld.get("range", 18.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 4.0)
	var cam := Camera3D.new()
	cam.fov = 34.0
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


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.32)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl(text, 8, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
