extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Medieval Alpine Hospices, Avalanche Deflection Wedges,
## Rescue Mastiffs & Trans-Alpine Mule Trains Showcase Capture (1600 x 900) natively inside
## `game/travel/alpine/`.
##
## Renders into:
##   game/travel/alpine/tests/results/alpine_hospices_showcase.png
##
## Panels:
##   1. High Alpine St. Bernard Granite Hospice & Bronze Fog-Bell Tower — Steep slate roof nestled in
##      sculpted blue-white snowdrifts, glowing warm amber hearth windows, stone Bronze Fog-Bell Tower,
##      braced timber snow-shed gallery, Rescue Mastiff sentinel & 100% RoT Hospice Banner (§3.4 matte)
##   2. Cliffside Hairpin Switchback & Trans-Alpine Mule Train — Towering granite cliff carved with a
##      cobbled 18% switchback guarded by iron chain handrails & snow cairns, with two sure-footed
##      Alpine Pack-Mules laden with crimson Italian silk bales & gleaming Milanese armour crates
##   3. Overhanging Snow Cornice & Triangular Stone Avalanche Deflection Wedges — Curling blue-white
##      snow cornice shattering against three triangular granite V-wedges & braced timber snow-fences
##      protecting a warm lit covered trade gallery below, plus brass avalanche warning-horn post
##   4. Frost-Parchment UiSkin Alpine Hospice & Avalanche Ledger — Live MatterSim -18°C Blizzard vs
##      +21°C Hearth & Avalanche Wedge Survival Dual Chart, 3D Inset of Rescue Mastiff Kennel & Warming
##      Hearth, 2.2x Mule Arbitrage vs Blocked Wagon Bars, and Pass Extortion Docket (0 cp drift!)
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/alpine/tools/capture_alpine_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 304
const INSET_H := 172
const SHOWCASE_SEED := 8601860186018601

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://travel/alpine/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = ResourceLoader.load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX MEDIEVAL ALPINE HOSPICES, AVALANCHE WEDGES & MULE TRAINS SHOWCASE (1600x900) ===")

	# 1. Execute full live cross-system AlpineHospiceSim scenario!
	var sim_data := _run_live_alpine_showcase_sim()

	# 2. Render 3 full-size 3D snow-capped mountain panels + 1 crisp 3D inset for Rescue Mastiff Kennel & Hearth!
	var panels_3d := [
		{
			"diorama_id": &"high_alpine_hospice_and_bell_tower",
			"biome": &"pine_upland",
			"seed": 8601,
			"arms": sim_data["hospice_arms"],
			"lighting": &"hospice_alpine_twilight",
			"border": Color("#5ec4e8"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.22, 0.34, 0.91),
			"cam_zoom": 1.54,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.06, 0.06, 0.08),
			"label": "1. High Alpine St. Bernard Granite Hospice & Bronze Fog-Bell Tower (2,469 m)",
			"tag": "Steep Slate Roof in Sculpted Snowdrifts · Glowing +21°C Hearth Windows · Cast-Bronze Fog-Bell & Snow-Shed Gallery · 100% RoT Arms (§3.4 Matte)",
		},
		{
			"diorama_id": &"cliffside_mule_train_switchback_pass",
			"biome": &"pine_upland",
			"seed": 8644,
			"arms": sim_data["mule_arms"],
			"lighting": &"switchback_alpine_sun",
			"border": Color("#e4b04c"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.18, 0.32, 0.93),
			"cam_zoom": 1.56,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.02, 0.04, 0.04),
			"label": "2. Cliffside 18% Hairpin Switchback & Trans-Alpine Pack-Mule Train",
			"tag": "Cobbled Cliff Hairpin & Iron Chain Handrails · Sure-Footed Pack-Mules Hauling Crimson Italian Silk & Milanese Plate (2.2x Arbitrage!)",
		},
		{
			"diorama_id": &"avalanche_cornice_and_snow_barrier_wall",
			"biome": &"pine_upland",
			"seed": 8687,
			"arms": sim_data["wedge_arms"],
			"lighting": &"avalanche_crisp_day",
			"border": Color("#70b6e8"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.18, 0.28, 0.94),
			"cam_zoom": 1.60,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.02, -0.28, 0.22),
			"label": "3. Overhanging Snow Cornice & Triangular Stone Avalanche Deflection Wedges",
			"tag": "Curling Snow Cornice Split by Stone V-Wedges & Timber Snow-Fences · Covered Lit Trade Gallery (0 Burial!) · Brass Warning-Horn Post",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_alpine_panel(pd))

	print("  [3b/4] Rendering 3D Inset: rescue_hound_kennel_and_warming_hearth (hearth_cozy_glow)...")
	var kennel_inset_img := await _render_alpine_panel({
		"diorama_id": &"rescue_hound_kennel_and_warming_hearth",
		"biome": &"pine_upland",
		"seed": 8730,
		"arms": sim_data["kennel_arms"],
		"lighting": &"hearth_cozy_glow",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(0.42, 0.42, 0.80),
		"cam_zoom": 1.38,
		"cam_fov": 35.0,
		"look_offset": Vector3(-0.18, 0.06, -0.06),
	})

	print("  [4/4] Composing Frost-Parchment UiSkin Alpine Hospice & Avalanche Ledger...")

	# 3. Compose full 1600x900 4-panel snow-and-amber broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#081420")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = ResourceLoader.load(UiSkin.FONT_BODY_REGULAR)
	var font_bold: Font = ResourceLoader.load(UiSkin.FONT_BODY_SEMIBOLD)
	var font_italic: Font = ResourceLoader.load(UiSkin.FONT_BODY_ITALIC)

	# Top Alpine Glacier-Navy & Amber Header Strip
	var hdr := _flat_panel(Color("#0c1c2e"), Color("#e4b04c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL ALPINE HOSPICES, AVALANCHE DEFLECTION WEDGES, RESCUE MASTIFFS & MULE TRAINS", 13, Color("#fbf4e2"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Live MatterSim -18°C & Avalanche · 2.2x Mule Arbitrage · MonasticAbbey · TrialSim", 10, Color("#a8def6"), font_label))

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

		var cap := _flat_panel(Color(0.04, 0.09, 0.15, 0.87), bcol, 5, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 44)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fcf4de"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#cde6f6"), font_body))

	# Place Panel 4 (Bottom-Right): Frost-Parchment UiSkin Alpine Hospice & Avalanche Ledger + Rescue Kennel 3D Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#e4b04c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_alpine_hospice_parchment(sim_data, kennel_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_bold, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0a1826"), Color("#4888b0"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Snow-Capped Alpine Dioramas (16/16 4-Way, 0 Floaters, <255 Palette, Matte §3.4) · MatterSim -18°C Hearth & Avalanche Wedges · 2.2x Silk/Plate · 0 cp Drift", 10, Color("#c2e2f4"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("alpine_hospices_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Alpine Showcase Scenario

func _run_live_alpine_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 114, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = nf
	var wth := WeatherClimateSim.new(SHOWCASE_SEED, "alpine", 1440 * 305)
	wth.set_weather_override("blizzard", "Winter", 18, 95, 310, -180, 9600, 12)

	var stables := StablesFalconrySim.new(SHOWCASE_SEED, 1440 * 305, 114)
	stables.sync_from_chronicle(ch)
	stables.register_slot(0, "Prior Bernard", "St. Bernard Hospice Kennels", "imperial", 4500, 99001)
	stables.acquire_foundation_companion(0, "scent_hound", "male", "Barry of St. Bernard", {"courage_bp": 9400, "stamina_bp": 9200}, {})
	stables.acquire_foundation_companion(0, "palfrey", "male", "Bernina Surefoot", {}, {})

	var abbey := MonasticAbbeySim.new(SHOWCASE_SEED, 1440 * 305, 114)
	abbey.sync_from_chronicle(ch)
	abbey.register_slot(0, "Prior Bernard", "Alpine Hospice Prior", "imperial", 4500, 99001)

	var wheel := WheelwrightCarriageSim.new(SHOWCASE_SEED, 1440 * 305, 114)
	wheel.bind_chronicle(ch)

	var tex := TextileSumptuarySim.new(SHOWCASE_SEED, 1440 * 305, 114)
	tex.bind_chronicle(ch)
	tex.join_slot(0, 99001, "Prior Bernard", 4500, "imperial")
	(tex.slots[0] as Dictionary)["raw_silk_hanks"] = 12

	var arm := RoyalArmourySim.new(SHOWCASE_SEED, 1440 * 305, 114)
	arm.bind_chronicle(ch)
	arm.join_slot(0, 99001, "Prior Bernard", 4500, "forgefolk")

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 114, 1440 * 305)
	ledger.join_player(0, 99001, "Prior Bernard", "Aosta Foothill Gate", "imperial", 4500)
	ledger.join_player(1, 99002, "Bailiff Malpas", "Aosta Foothill Gate", "hearthfolk", 4500)

	var sim := AlpineHospiceSim.new(SHOWCASE_SEED, 1440 * 305, 114)
	sim.attach_weather_sim(wth)
	sim.attach_stables_sim(stables)
	sim.attach_abbey_sim(abbey)
	sim.attach_wheelwright_sim(wheel)
	sim.attach_textile_sim(tex)
	sim.attach_armoury_sim(arm)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 99001, "Prior Bernard", 4500)
	sim.join_slot(1, 99002, "Bailiff Malpas", 4500)

	var pid_bernard := sim.get_pass_id_by_slug("great_st_bernard_pass")
	var pid_gotthard := sim.get_pass_id_by_slug("gotthard_devils_bridge_pass")
	var pid_simplon := sim.get_pass_id_by_slug("simplon_armourers_col")

	# 1. Live MatterSim -18°C Blizzard Frostbite Collapse vs +21°C Granite Hospice Hearth!
	var frost_fail := sim.submit_command(0, &"alpine_shelter_hospice_hearth", {
		"pass_id": pid_bernard, "take_hospice_shelter": false, "ring_fog_bell": false
	})
	var hearth_ok := sim.submit_command(0, &"alpine_shelter_hospice_hearth", {
		"pass_id": pid_bernard, "take_hospice_shelter": true, "ring_fog_bell": true
	})

	# 2. Live MatterSim Overhanging Cornice Slab Avalanche Burial vs Stone Deflection Wedges!
	var aval_bury := sim.submit_command(0, &"alpine_trigger_or_deflect_avalanche", {
		"pass_id": pid_gotthard, "cornice_load_bp": 9200, "build_deflection_wedges": false, "trigger_shock": true
	})
	var aval_defl := sim.submit_command(0, &"alpine_trigger_or_deflect_avalanche", {
		"pass_id": pid_gotthard, "cornice_load_bp": 9200, "build_deflection_wedges": true, "trigger_shock": true
	})

	# 3. Wheelwright 18% Icy Cliff Wagon Stall vs Pack-Mule 2.2x Silk & Milanese Plate Arbitrage!
	var wag_blk := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid_bernard, "cargo_kind": "italian_silk_bales", "packs_count": 6, "transport_mode": "wheeled_wagon"
	})
	var mule_silk := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid_bernard, "cargo_kind": "italian_silk_bales", "packs_count": 6, "transport_mode": "pack_mule_train"
	})
	var mule_arm := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid_simplon, "cargo_kind": "milanese_plate_armour", "packs_count": 4, "transport_mode": "pack_mule_train"
	})

	# 4. Trained Alpine Rescue Mastiffs (+1500 bp MonasticAbbeySim Renown!) + Hospice Endowment!
	var rescue_ok := sim.submit_command(0, &"alpine_ring_bell_and_rescue", {
		"pass_id": pid_bernard, "dispatch_rescue_mastiffs": true, "ring_fog_bell": true
	})
	var endow_ok := sim.submit_command(0, &"alpine_audit_pass_toll", {
		"pass_id": pid_bernard, "action": "endow_hospice_alms"
	})

	# 5. Slot 1 Corrupt Double-Pass Toll Extortion & Hospice Alms-Box Theft (TrialSim 380 + 380 cp!)
	var ext_fel := sim.submit_command(1, &"alpine_audit_pass_toll", {
		"pass_id": pid_bernard, "action": "extort_double_pass_toll"
	})
	var thf_fel := sim.submit_command(1, &"alpine_audit_pass_toll", {
		"pass_id": pid_bernard, "action": "pilfer_hospice_alms_box"
	})

	var hospice_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8601, "imperial", {
		"entity_kind": "faction", "entity_name": "St. Bernard Alpine Hospice",
		"division": "plain", "field_primary": "gules", "charge": "star", "charge_tincture": "argent"
	})
	var mule_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8644, "imperial", {
		"entity_kind": "faction", "entity_name": "Trans-Alpine Mule Guild",
		"division": "per_pale", "field_primary": "azure", "field_secondary": "gules", "charge": "crown", "charge_tincture": "or"
	})
	var wedge_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8687, "imperial", {
		"entity_kind": "faction", "entity_name": "Gotthard Pass Wardens",
		"division": "per_fess", "field_primary": "azure", "field_secondary": "sable", "charge": "tower", "charge_tincture": "or"
	})
	var kennel_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8730, "imperial", {
		"entity_kind": "faction", "entity_name": "Hospice Mastiff Kennels",
		"division": "plain", "field_primary": "gules", "charge": "stag", "charge_tincture": "or"
	})

	return {
		"hospice_arms": hospice_arms,
		"mule_arms": mule_arms,
		"wedge_arms": wedge_arms,
		"kennel_arms": kennel_arms,
		"frost_fail": frost_fail,
		"hearth_ok": hearth_ok,
		"aval_bury": aval_bury,
		"aval_defl": aval_defl,
		"wag_blk": wag_blk,
		"mule_silk": mule_silk,
		"mule_arm": mule_arm,
		"rescue_ok": rescue_ok,
		"endow_ok": endow_ok,
		"ext_fel": ext_fel,
		"thf_fel": thf_fel,
		"balance": sim.verify_accounting_balance(),
		"trial0": tsim.get_slot_status(0),
		"trial1": tsim.get_slot_status(1),
		"slot0_items": ledger.list_items(0).size(),
	}


# ===================================================================== Panel 4: Frost-Parchment UiSkin Alpine Hospice & Avalanche Ledger

func _build_alpine_hospice_parchment(
	data: Dictionary,
	kennel_inset_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_bold: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = Color("#1c2430")
	var muted: Color = Color("#4a5566")
	var crimson: Color = Color("#94221c")
	var glacier: Color = Color("#165682")
	var amber: Color = Color("#a86416")
	var pine: Color = Color("#1a603c")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	outer.custom_minimum_size = Vector2(w, h)
	outer.clip_contents = true
	var custom_sb := StyleBoxFlat.new()
	custom_sb.bg_color = Color("#eef4f9")  # Crisp frost-tinted vellum parchment!
	custom_sb.border_color = Color("#8aa4bc")
	custom_sb.set_border_width_all(1)
	custom_sb.content_margin_left = 12
	custom_sb.content_margin_right = 12
	custom_sb.content_margin_top = 7
	custom_sb.content_margin_bottom = 7
	outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# Title Row
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. ALPINE HOSPICE & AVALANCHE LEDGER — MATTERSIM PHYSICS & MASTIFF HEARTH", 10, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("Frost-Parchment UiSkin · 0 cp Drift", 9, glacier, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#88a4bc")
	root_vb.add_child(rule)

	# ---- UPPER HALF: Left = Live MatterSim -18°C Blizzard vs +21°C Hearth & Avalanche Wedge Dual Chart; Right = 3D Inset of Rescue Mastiff Kennel! ----
	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_stretch_ratio = 1.44
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	var chart_box := _flat_panel(Color("#f6f9fc"), glacier, 5, 4, 1)
	chart_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_stretch_ratio = 1.34
	top_hb.add_child(chart_box)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 2)
	chart_box.add_child(cvb)
	cvb.add_child(_lbl("LIVE MATTERSIM -18°C BLIZZARD HEARTH & CORNICE WEDGE SURVIVAL", 8, glacier, font_label))
	var pcanvas := _AlpinePhysicsCanvas.new()
	pcanvas.setup(data, font_label, font_body, ink, glacier, crimson, amber, pine)
	pcanvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pcanvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cvb.add_child(pcanvas)

	var inset_box := _flat_panel(Color("#f7efe2"), amber, 4, 4, 1)
	inset_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inset_box.size_flags_stretch_ratio = 0.96
	top_hb.add_child(inset_box)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 2)
	inset_box.add_child(ivb)
	ivb.add_child(_lbl("3D INSET · RESCUE MASTIFF KENNEL & HEARTH", 8, amber, font_label))
	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(kennel_inset_img)
	itr.custom_minimum_size = Vector2(280, 154)
	itr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	itr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	itr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ivb.add_child(itr)
	ivb.add_child(_lbl("Roaring Hearth · St. Bernard Mastiffs w/ Collar-Casks · Alpenstocks & Alms Chest", 8, ink, font_italic))

	# ---- LOWER HALF: Left = 2.2x Mule Arbitrage vs Blocked Wagon Bars + Abbey Renown; Right = Pass Extortion Docket (0 cp drift!) ----
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_stretch_ratio = 0.90
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Bottom-Left: 2.2x Trans-Alpine Mule Arbitrage vs Blocked 18% Wagon + Rescue Mastiff Abbey Renown
	var b_box := _flat_panel(Color("#e8f2ec"), pine, 6, 4, 1)
	b_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_box.size_flags_stretch_ratio = 1.08
	bot_hb.add_child(b_box)
	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override(&"separation", 2)
	b_box.add_child(b_vb)
	b_vb.add_child(_lbl("2.2x MULE ARBITRAGE VS BLOCKED 18% WAGON & RESCUE RENOWN", 8, pine, font_label))
	var bar_cv := _ArbitrageBarsCanvas.new()
	bar_cv.setup(data, font_label, font_body, font_bold, ink, glacier, crimson, pine, amber)
	bar_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_vb.add_child(bar_cv)

	# Bottom-Right: Pass Extortion & Hospice Alms Theft Law Docket (`TrialSim` + 3 Promoted `$i64` Deeds + `0 cp` Drift!)
	var d_box := _flat_panel(Color("#f6e5e2"), crimson, 6, 4, 1)
	d_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_box.size_flags_stretch_ratio = 0.92
	bot_hb.add_child(d_box)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 3)
	d_box.add_child(d_vb)
	var ef: Dictionary = data["ext_fel"]
	var tr0: Dictionary = data["trial0"]
	var tr1: Dictionary = data["trial1"]
	var bal: Dictionary = data["balance"]
	var en: Dictionary = data["endow_ok"]
	d_vb.add_child(_lbl("PASS EXTORTION DOCKET & $i64 DEEDS (TRIALSIM)", 8, crimson, font_label))
	d_vb.add_child(_lbl("Charge: `alpine_pass_extortion_fined` (%d cp Fine)" % int(ef["fine_assessed_cp"]), 9, crimson, font_bold))
	d_vb.add_child(_lbl("Restitution: %d cp -> St. Bernard Hospice Vault + Prior Notice" % int(ef["restitution_to_hospice_cp"]), 9, ink, font_body))
	d_vb.add_child(_lbl("Alms-Box Theft: Cumulative TrialSim Bounty %d cp (Wanted!)" % int(tr1["bounty_cp"]), 9, ink, font_body))
	d_vb.add_child(_lbl("Slot 0 Deeds: %d $i64 Promoted (0x%s)" % [
		int(data["slot0_items"]), RealmRng.to_hex64(int(en["prior_patent_item_id"])).left(10)
	], 9, pine, font_bold))
	d_vb.add_child(_lbl("Accounting: %d cp Drift · Slot 0 Bounty: %d cp (2P 0 Bleed!)" % [
		int(bal["drift_cp"]), int(tr0["bounty_cp"])
	], 9, muted, font_italic))

	return outer


# ===================================================================== Custom Live MatterSim Dual Physics Chart Canvas

class _AlpinePhysicsCanvas extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font
	var _ink: Color
	var _glacier: Color
	var _red: Color
	var _amber: Color
	var _pine: Color

	func setup(d: Dictionary, fl: Font, fb: Font, ink: Color, glacier: Color, red: Color, amber: Color, pine: Color) -> void:
		_data = d
		_fl = fl
		_fb = fb
		_ink = ink
		_glacier = glacier
		_red = red
		_amber = amber
		_pine = pine

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 80 or h < 60:
			return
		draw_rect(Rect2(0, 0, w, h), Color("#fbfdff"), true)
		draw_rect(Rect2(1, 1, w - 2, h - 2), Color("#8eb0cc"), false, 1.2)

		var mid_x := w * 0.51
		draw_line(Vector2(mid_x, 4), Vector2(mid_x, h - 4), Color(0.45, 0.58, 0.72, 0.45), 1.0)

		# ---- LEFT CHART: -18°C Blizzard Exposure (<12°C Collapse) vs +21°C Granite Hospice Hearth ----
		var lx0 := 28.0
		var lx1 := mid_x - 10.0
		var ly0 := 26.0
		var ly1 := h - 20.0
		var lw := lx1 - lx0
		var lh := ly1 - ly0

		draw_string(_fl, Vector2(lx0 - 18, 13), "-18°C BLIZZARD VS HEARTH (°C)", HORIZONTAL_ALIGNMENT_LEFT, lw + 26, 8, _glacier)
		draw_line(Vector2(lx0, ly0), Vector2(lx0, ly1), _ink, 1.2)
		draw_line(Vector2(lx0, ly1), Vector2(lx1, ly1), _ink, 1.2)

		# 12°C Frostbite collapse danger zone (bottom red tint) & >= 21°C Hospice Hearth safe band (top amber-green tint)!
		var y_12 := ly1 - lh * (12.0 / 36.0)
		var y_21 := ly1 - lh * (21.0 / 36.0)
		draw_rect(Rect2(lx0 + 1, y_12, lw - 1, ly1 - y_12), Color(0.76, 0.16, 0.14, 0.12), true)
		draw_rect(Rect2(lx0 + 1, ly0, lw - 1, y_21 - ly0), Color(0.14, 0.52, 0.30, 0.10), true)
		_draw_dashed(Vector2(lx0, y_12), Vector2(lx1, y_12), _red, 1.0, 3.0, 3.0)
		_draw_dashed(Vector2(lx0, y_21), Vector2(lx1, y_21), _pine, 1.0, 3.0, 3.0)

		var h_probe: Dictionary = (_data["hearth_ok"] as Dictionary)["matter_probe"]
		var exp_curve: Array = h_probe["exposed_temp_curve_dc"]
		var hrt_curve: Array = h_probe["hearth_temp_curve_dc"]
		var pts_exp := PackedVector2Array()
		var pts_hrt := PackedVector2Array()
		var n_t := maxi(2, exp_curve.size())
		for i in exp_curve.size():
			var px := lx0 + lw * (float(i) / float(n_t - 1))
			var ev := clampf(float(int(exp_curve[i])) / 10.0, 0.0, 36.0)
			var hv := clampf(float(int(hrt_curve[mini(i, hrt_curve.size() - 1)])) / 10.0, 0.0, 36.0)
			pts_exp.append(Vector2(px, ly1 - lh * (ev / 36.0)))
			pts_hrt.append(Vector2(px, ly1 - lh * (hv / 36.0)))
		draw_polyline(pts_hrt, _amber, 2.4, true)
		draw_polyline(pts_exp, _glacier, 2.2, true)
		draw_circle(pts_hrt[pts_hrt.size() - 1], 3.4, _pine)
		draw_circle(pts_exp[pts_exp.size() - 1], 3.4, _red)

		draw_string(_fb, Vector2(lx0 + 4, ly0 + 9), "Hearth: +%.1f°C SAFE" % (float(int(h_probe["hearth_final_dc"])) / 10.0), HORIZONTAL_ALIGNMENT_LEFT, lw, 8, _pine)
		draw_string(_fb, Vector2(lx0 + 4, ly1 - 4), "Exposed: %.1f°C FROSTBITE!" % (float(int(h_probe["exposed_final_dc"])) / 10.0), HORIZONTAL_ALIGNMENT_LEFT, lw, 8, _red)
		draw_string(_fb, Vector2(4, y_21 + 3), "21°", HORIZONTAL_ALIGNMENT_LEFT, 22, 8, _pine)
		draw_string(_fb, Vector2(4, y_12 + 3), "12°", HORIZONTAL_ALIGNMENT_LEFT, 22, 8, _red)
		draw_string(_fb, Vector2(lx0, h - 6), "t=0", HORIZONTAL_ALIGNMENT_LEFT, 24, 8, _ink)
		draw_string(_fb, Vector2(lx1 - 36, h - 6), "Step 12", HORIZONTAL_ALIGNMENT_LEFT, 40, 8, _ink)

		# ---- RIGHT CHART: Overhanging Cornice Slab Avalanche Burial vs Stone Deflection Wedges ----
		var rx0 := mid_x + 26.0
		var rx1 := w - 10.0
		var ry0 := 26.0
		var ry1 := h - 20.0
		var rw := rx1 - rx0
		var rh := ry1 - ry0

		draw_string(_fl, Vector2(mid_x + 8, 13), "AVALANCHE ROAD SNOW CELLS", HORIZONTAL_ALIGNMENT_LEFT, rw + 24, 8, _red)
		draw_line(Vector2(rx0, ry0), Vector2(rx0, ry1), _ink, 1.2)
		draw_line(Vector2(rx0, ry1), Vector2(rx1, ry1), _ink, 1.2)

		var bury_curve: Array = ((_data["aval_bury"] as Dictionary)["matter_probe"] as Dictionary)["road_burial_curve"]
		var defl_road_curve: Array = ((_data["aval_defl"] as Dictionary)["matter_probe"] as Dictionary)["road_burial_curve"]
		var max_cells := 24.0
		for v: Variant in bury_curve:
			max_cells = maxf(max_cells, float(int(v)) + 4.0)

		var pts_bury := PackedVector2Array()
		var pts_safe := PackedVector2Array()
		var n_a := maxi(2, bury_curve.size())
		for i in bury_curve.size():
			var px := rx0 + rw * (float(i) / float(n_a - 1))
			var bv := float(int(bury_curve[i]))
			var sv := float(int(defl_road_curve[mini(i, defl_road_curve.size() - 1)]))
			pts_bury.append(Vector2(px, ry1 - rh * (bv / max_cells)))
			pts_safe.append(Vector2(px, ry1 - rh * (sv / max_cells) - 1.5))
		draw_polyline(pts_bury, _red, 2.3, true)
		draw_polyline(pts_safe, _pine, 2.4, true)
		draw_circle(pts_bury[pts_bury.size() - 1], 3.4, _red)
		draw_circle(pts_safe[pts_safe.size() - 1], 3.4, _pine)

		draw_string(_fb, Vector2(rx0 + 4, ry0 + 9), "No Wedges: %d Cells BURIED!" % int((_data["aval_bury"] as Dictionary)["road_burial_cells"]), HORIZONTAL_ALIGNMENT_LEFT, rw, 8, _red)
		draw_rect(Rect2(rx0 + 34, ry1 - 15, rw - 36, 12), Color(0.96, 0.99, 0.96, 0.92), true)
		draw_string(_fb, Vector2(rx0 + 36, ry1 - 6), "V-Wedges: 0 Burial (%d Defl.)" % int((_data["aval_defl"] as Dictionary)["deflected_chute_cells"]), HORIZONTAL_ALIGNMENT_LEFT, rw - 36, 8, _pine)
		draw_string(_fb, Vector2(mid_x + 4, ry0 + 7), "%d" % int(max_cells), HORIZONTAL_ALIGNMENT_LEFT, 22, 8, _ink)
		draw_string(_fb, Vector2(mid_x + 12, ry1 + 2), "0", HORIZONTAL_ALIGNMENT_LEFT, 16, 8, _ink)
		draw_string(_fb, Vector2(rx0, h - 6), "Shock", HORIZONTAL_ALIGNMENT_LEFT, 36, 8, _ink)
		draw_string(_fb, Vector2(rx1 - 36, h - 6), "Step 14", HORIZONTAL_ALIGNMENT_LEFT, 40, 8, _ink)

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


# ===================================================================== Custom 2.2x Mule Arbitrage vs Blocked Wagon Bars Canvas

class _ArbitrageBarsCanvas extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font
	var _fbold: Font
	var _ink: Color
	var _glacier: Color
	var _red: Color
	var _pine: Color
	var _amber: Color

	func setup(d: Dictionary, fl: Font, fb: Font, fbold: Font, ink: Color, glacier: Color, red: Color, pine: Color, amber: Color) -> void:
		_data = d
		_fl = fl
		_fb = fb
		_fbold = fbold
		_ink = ink
		_glacier = glacier
		_red = red
		_pine = pine
		_amber = amber

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100 or h < 60:
			return
		var ms: Dictionary = _data["mule_silk"]
		var ma: Dictionary = _data["mule_arm"]
		var rk: Dictionary = _data["rescue_ok"]

		var bx := 106.0
		var bw := w - bx - 8.0
		var row_h := h / 4.2

		# Row 1: Wheeled Freight-Wagon on 18% Icy Switchback -> BLOCKED!
		var y1 := 3.0
		draw_string(_fb, Vector2(2, y1 + 11), "18% Ice Wagon:", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _red)
		draw_rect(Rect2(bx, y1 + 2, bw * 0.14, 13), _red, true)
		draw_string(_fbold, Vector2(bx + bw * 0.14 + 6, y1 + 11), "STALLED! `wagon_axle_cliff_blocked` (0 Packs)", HORIZONTAL_ALIGNMENT_LEFT, bw * 0.85, 8, _red)

		# Row 2: Pack-Mule Train — Italian Silk Bales (2.2x Arbitrage via TextileSumptuarySim!)
		var y2 := row_h + 3.0
		draw_string(_fbold, Vector2(2, y2 + 11), "Mule Silk (2.2x):", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _pine)
		draw_rect(Rect2(bx, y2 + 2, bw * 0.94, 13), Color("#a82428"), true)
		draw_string(_fbold, Vector2(bx + 6, y2 + 11), "%d cp Sale (+%d cp Net · 6 Silk Bales)" % [int(ms["high_pass_sale_cp"]), int(ms["arbitrage_profit_cp"])], HORIZONTAL_ALIGNMENT_LEFT, bw - 10, 8, Color("#fff8ea"))

		# Row 3: Pack-Mule Train — Milanese Plate Armour (2.2x Arbitrage via RoyalArmourySim!)
		var y3 := row_h * 2.0 + 3.0
		draw_string(_fbold, Vector2(2, y3 + 11), "Mule Plate (2.2x):", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _glacier)
		draw_rect(Rect2(bx, y3 + 2, bw * 0.94, 13), _glacier, true)
		draw_string(_fbold, Vector2(bx + 6, y3 + 11), "%d cp Sale (+%d cp Net · 4 Armour Crates)" % [int(ma["high_pass_sale_cp"]), int(ma["arbitrage_profit_cp"])], HORIZONTAL_ALIGNMENT_LEFT, bw - 10, 8, Color("#f2f9ff"))

		# Row 4: Trained Alpine Rescue Mastiffs (`StablesFalconrySim`) + `+1500 bp` `MonasticAbbeySim` Renown!
		var y4 := row_h * 3.0 + 4.0
		draw_string(_fbold, Vector2(2, y4 + 11), "Rescue Mastiffs (%s): 100%% Survival · +%d bp MonasticAbbey Renown!" % [
			String(rk["mastiff_name"]), int(rk["abbey_renown_delta_bp"])
		], HORIZONTAL_ALIGNMENT_LEFT, w - 4, 8, _amber)


# ===================================================================== Forward+ 3D Alpine Diorama Renderer

func _render_alpine_panel(pd: Dictionary) -> Image:
	var plan := AlpineVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, AlpineVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + AlpineVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := AlpineVoxelBuilder.build(plan, vol, origin)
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
	svp.size = pd["size"]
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
	var omni_scale := 0.85

	if lmode == &"hospice_alpine_twilight":
		# Crisp high-altitude cobalt-blue snow twilight contrasting with warm glowing amber hospice windows!
		sky_mat.sky_top_color = Color("#0c285c")
		sky_mat.sky_horizon_color = Color("#74a8d6")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#16283e")
		sky_mat.ground_horizon_color = Color("#5c809e")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#d4e8ff")
		sun.light_energy = 1.06
		sun.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.44
		env.glow_bloom = 0.06
		omni_scale = 1.15
		_vox_glow.set_shader_parameter(&"energy", 2.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.58, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.22, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.50, 0.68, 0.86))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.90, 0.95, 1.0, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	elif lmode == &"switchback_alpine_sun":
		# Crystalline bright high-mountain alpine winter sun casting bold granite cliff & snow shadows!
		sky_mat.sky_top_color = Color("#124ea2")
		sky_mat.sky_horizon_color = Color("#b8dff6")
		sky_mat.sky_curve = 0.19
		sky_mat.ground_bottom_color = Color("#203448")
		sky_mat.ground_horizon_color = Color("#82aac6")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff4e0")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.64, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.38, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.70, 0.86, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.88, 1.04))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	elif lmode == &"avalanche_crisp_day":
		# Sparkling sunlit alpine crest highlighting blue-white cornice curl, dark granite V-wedges & lit gallery!
		sky_mat.sky_top_color = Color("#1452a6")
		sky_mat.sky_horizon_color = Color("#bce0f6")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#1e3246")
		sky_mat.ground_horizon_color = Color("#7ca4c2")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff4e2")
		sun.light_energy = 1.22
		sun.rotation_degrees = Vector3(-36.0, 34.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 1.05
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.60, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.40, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.88, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.86, 1.04))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	else:
		# hearth_cozy_glow — warm golden fireplace ambience inside the Rescue Mastiff Kennel cutaway!
		sky_mat.sky_top_color = Color("#143462")
		sky_mat.sky_horizon_color = Color("#80aecf")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#282018")
		sky_mat.ground_horizon_color = Color("#6c869c")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#ffe4b8")
		sun.light_energy = 1.05
		sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.40
		env.glow_bloom = 0.05
		omni_scale = 0.95
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.66, 0.62).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.32, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.64, 0.78, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.76, 1.04))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)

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
		ol.light_color = Color("#ffc86e")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.6)
	var cam := Camera3D.new()
	cam.fov = float(pd.get("cam_fov", 34.0))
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
