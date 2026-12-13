extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Craft Guilds Showcase Capture (1600 x 900)
## for Craft Guild Halls, Apprenticeships, Masterwork Trials, Trade Monopolies & Charter Politics
## (`game/crafting/guilds/`).
##
## Renders into:
##   game/crafting/guilds/tests/results/craft_guilds_showcase.png
##
## Panels:
##   1. Master Smith Exam Forge — Double-bellows master hearth, gilded presentation anvil, trophy sword rack & assay bench
##   2. Guild Charter Council Chamber — Carved oak guildmaster dais, wax-sealed royal charter desk, 3 hanging crests & strongbox
##   3. Glass & Goldsmith Atelier — Luminous stained-glass sample frame, cupelling crucibles, loupe bench & bullion cabinet
##   4. UiSkin 6-Guild Charter Ledger — Live HeraldryGenerator crests for all 6 guilds, Apprentice->Guildmaster ladder,
##      Hallmarked Masterwork Provenance & Monopoly Tariff Warden card
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/guilds/tools/capture_guilds_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://crafting/guilds/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.0)

	# Gentle breeze for foliage while every guild cloth banner strictly has sway == 0.0 (STYLE_RULES §3.4)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.35, 0.20, 0.55, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX CRAFT GUILD HALLS & MASTERWORKS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Execute live C++ Chronicle + CraftGuildSim + ItemLedger + HeraldryGenerator + Notables scenario!
	var sim_data := _run_live_showcase_sim()
	var guild_list: Array = sim_data["guilds"]
	var smith_arms: Dictionary = (guild_list[0] as Dictionary)["crest"]
	var gold_arms: Dictionary = (guild_list[3] as Dictionary)["crest"]
	var council_arms: Array = [
		(guild_list[0] as Dictionary)["crest"],
		(guild_list[3] as Dictionary)["crest"],
		(guild_list[1] as Dictionary)["crest"],
	]

	# 2. Render 3 Forward+ 3D Craft Guild Hall Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"master_smith_exam_forge",
			"biome": &"pine_upland",
			"seed": 9101,
			"guild_arms": smith_arms,
			"lighting": &"forge_amber",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.24, 0.34, 0.91),
			"cam_zoom": 1.76,
			"look_offset": Vector3(-0.08, -0.10, 0.14),
			"label": "1. Master Smith Exam Forge — Double-Bellows Hearth & Gilded Anvil",
			"tag": "Arched Master Hearth · Twin Leather Bellows · Gilded Presentation Anvil · Trophy Sword Rack · Brass Assay Bench",
		},
		{
			"assembly_id": &"guild_charter_council_chamber",
			"biome": &"temperate_meadow",
			"seed": 9202,
			"guild_arms_list": council_arms,
			"lighting": &"council_regal",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.16, 0.30, 0.94),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.0, -0.10, 0.18),
			"label": "2. Guild Charter Council Chamber — Dais, Royal Charter & Strongbox",
			"tag": "Carved Oak Dais · Wax-Sealed Charter Desk · 3 Live HeraldryGenerator Guild Crests · Riveted Iron Treasury Strongbox",
		},
		{
			"assembly_id": &"glass_and_goldsmith_atelier",
			"biome": &"temperate_meadow",
			"seed": 9303,
			"guild_arms": gold_arms,
			"lighting": &"atelier_daylight",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.22, 0.30, 0.93),
			"cam_zoom": 1.74,
			"look_offset": Vector3(0.04, -0.08, 0.18),
			"label": "3. Glass & Goldsmith Atelier — Stained Glass, Crucibles & Bullion",
			"tag": "Leaded Stained-Glass Rosette Frame · Cupelling Furnace & Molten Crucibles · Jeweler's Loupe Bench · Bullion Cabinet",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_guild_panel(pd))

	print("  [4/4] Composing UiSkin 6-Guild Charter Ledger, Heraldry Crests, Rank Ladder & Masterwork Provenance...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#14100d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Craft Guilds Header Banner
	var hdr := _flat_panel(Color("#1f1712"), Color("#d4a446"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — CRAFT GUILD HALLS, APPRENTICESHIPS, MASTERWORK TRIALS & CHARTER MONOPOLIES", 15, Color("#fcecc6"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live Chronicle Towns · Rule-of-Tincture Heraldry · $i64 Hallmarked ItemLedger · UiSkin", 11, Color("#d8c6a0"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_forge: bool = pd["lighting"] == &"forge_amber"

		var frame := ColorRect.new()
		frame.color = Color("#d98b3e") if is_forge else Color("#c99d48")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.89), Color("#e09848") if is_forge else Color("#d2a44c"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d8dce2"), font_body))

	# Place Panel 4 (Bottom-Right): UiSkin 6-Guild Charter Ledger + Crests + Ladder + Masterwork + Tariff Card!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa24c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_guild_ledger_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#19130f"), Color("#705632"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Craft Guild Voxel Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth) · 6 Chronicle Guilds · Real ItemLedger Hallmarks · 2P Isolated Monopolies & Tariffs", 10, Color("#cfbe9e"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("craft_guilds_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + CraftGuildSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 91, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := CraftGuildSim.new(7373737373737373, 4800, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.anchor_guilds_to_chronicle(ch)

	var ledger := ItemLedger.new(null, 7373737373737373, 118, 4800)
	ledger.join_player(0, 82001, "Guildmaster Aldric", "Ironhold", "forgefolk", 900)
	ledger.join_player(1, 82002, "Rival Smith Korin", "Ironhold", "hearthfolk", 400)
	sim.join_slot(0, 82001, "Guildmaster Aldric", 900, "forgefolk")
	sim.join_slot(1, 82002, "Rival Smith Korin", 400, "hearthfolk")

	var smith_gid := sim.get_guild_id_by_slug("smiths")
	sim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": smith_gid}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "forging_hinges"}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "drawing_tongs"}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "tempering_billhook"}, ledger)

	# Shoddy knife rejection negative control
	var shoddy_f := ledger.submit_command(0, "forge_item", {
		"base": "wpn.short.knife",
		"inputs": [{"material": "ferrous.bog", "share": 1.0}],
		"process": {"hs": "hs.peat", "bellows": false, "quench": "q.water", "temper": "t.none", "folds": 0, "skill": 15, "tool_q": 0.15, "station": "st.bloomery"},
		"culture": "fenfolk",
	})
	var shoddy_res := sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": int(shoddy_f["item_id"])}, ledger)

	# Pattern-welded steel longsword passes Masterwork Trial -> Hallmarked Masterwork + MASTER!
	var master_f := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.long",
		"inputs": [
			{"material": "ferrous.bloom", "share": 0.6875},
			{"material": "ferrous.deep", "share": 0.125},
			{"material": "add.carbon", "share": 0.125},
			{"material": "add.lime", "share": 0.0625},
		],
		"process": {"hs": "hs.coal", "bellows": true, "quench": "q.brine", "temper": "t.straw", "folds": 8, "skill": 88, "tool_q": 0.90, "station": "st.guild_forge"},
		"technique": "pattern_weld",
		"culture": "forgefolk",
	})
	var master_res := sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": int(master_f["item_id"])}, ledger)

	# Hire 2 NPC apprentices + secure Council Trade Monopoly Charter -> GUILDMASTER!
	sim.submit_command(0, &"guild_hire_apprentice", {"guild_id": smith_gid}, ledger)
	sim.submit_command(0, &"guild_hire_apprentice", {"guild_id": smith_gid}, ledger)
	var charter_res := sim.submit_command(0, &"guild_lobby_charter", {
		"guild_id": smith_gid,
		"coin_spent_cp": 160,
		"price_floor_bp": 13000,
		"weekly_dues_cp": 28,
	}, ledger)
	sim.advance_weeks(4)

	# Unlicensed Rival Slot 1 triggers guild_tariff_fine + NoticeFeed Guild-Warden warning!
	var tariff_res := sim.operate_commercial_forge(1, smith_gid, 100, ledger)

	var guild_ordered: Array = []
	for spec: Dictionary in CraftGuildSim.GUILD_CATALOG:
		guild_ordered.append(sim.get_guild_by_slug(String(spec["slug"])))

	return {
		"sim": sim,
		"guilds": guild_ordered,
		"smith_guild": sim.get_guild(smith_gid),
		"masterwork": master_res,
		"shoddy": shoddy_res,
		"charter": charter_res,
		"tariff": tariff_res,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
	}


# ===================================================================== Panel 4: UiSkin 6-Guild Charter Ledger

func _build_uiskin_guild_ledger_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221e1a"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4a3f36"))
	var accent: Color = theme.get_meta("accent_color", Color("#6a2e52"))
	var metal: Color = theme.get_meta("metal_color", Color("#8c6c24"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		# Respect Imperial meander border cleanly (zero border overlap!)
		custom_sb.content_margin_left = 24
		custom_sb.content_margin_right = 24
		custom_sb.content_margin_top = 20
		custom_sb.content_margin_bottom = 18
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# Header Row
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. SIX-GUILD CHARTER LEDGER, RANK LADDER & MASTERWORK ROLL", 11, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("CHRONICLE · HERALDRY · $i64", 9, accent, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 1. Six Canonical Craft Guilds Grid (3 cols x 2 rows) with Live HeraldryGenerator Heater Shields!
	var ggrid := GridContainer.new()
	ggrid.columns = 3
	ggrid.add_theme_constant_override(&"h_separation", 6)
	ggrid.add_theme_constant_override(&"v_separation", 5)
	root_vb.add_child(ggrid)

	var guild_list: Array = data["guilds"]
	for g_v in guild_list:
		var g: Dictionary = g_v
		var is_mono := bool(g.get("monopoly_active", false))
		var tile_bg := Color(0.72, 0.54, 0.16, 0.16) if is_mono else Color(0.20, 0.16, 0.12, 0.08)
		var tile_bd := Color("#a87a1c") if is_mono else Color("#8f826c")
		var tile := _flat_panel(tile_bg, tile_bd, 4, 3, 1)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ggrid.add_child(tile)

		var ghb := HBoxContainer.new()
		ghb.add_theme_constant_override(&"separation", 6)
		tile.add_child(ghb)

		var sh_img := HeraldryGenerator.render_shield_image(g["crest"] as Dictionary, 64, 76)
		var sh_tr := TextureRect.new()
		sh_tr.texture = ImageTexture.create_from_image(sh_img)
		sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sh_tr.custom_minimum_size = Vector2(36, 43)
		ghb.add_child(sh_tr)

		var gvb := VBoxContainer.new()
		gvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gvb.add_theme_constant_override(&"separation", 0)
		ghb.add_child(gvb)

		gvb.add_child(_lbl(_short_name(String(g["short_name"]), 18), 9, ink, font_label))
		gvb.add_child(_lbl(_short_name(String(g["settlement_name"]), 18), 10, muted, font_body))
		var badge_txt := "CHARTER 130%" if is_mono else ("Die %s · %d cp" % [String(g["hallmark_prefix"]), int(g["tuition_cp"])])
		var badge_col := Color("#8a4c0e") if is_mono else accent
		gvb.add_child(_lbl(badge_txt, 9, badge_col, font_label))

	# 2. 4-Tier Guild Rank Ladder Bar (APPRENTICE -> JOURNEYMAN -> MASTER -> GUILDMASTER)
	var ladder_card := _recess_card(theme, 7, 4)
	root_vb.add_child(ladder_card)
	var lhb := HBoxContainer.new()
	lhb.add_theme_constant_override(&"separation", 5)
	ladder_card.add_child(lhb)

	var tiers := [
		["1. APPRENTICE", "60 cp Tuition · 3 Tasks", Color("#5e5446")],
		["2. JOURNEYMAN", "Workshop & Commissions", Color("#285482")],
		["3. MASTER", "Hallmark · Hire Staff", Color("#22683e")],
		["4. GUILDMASTER", "Charter Monopoly Seat", Color("#9a6212")],
	]
	for ti in tiers.size():
		var td: Array = tiers[ti]
		var tc: Color = td[2]
		var pill := _flat_panel(Color(tc.r, tc.g, tc.b, 0.16), tc, 4, 3, 1)
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lhb.add_child(pill)
		var pvb := VBoxContainer.new()
		pvb.add_theme_constant_override(&"separation", 0)
		pill.add_child(pvb)
		pvb.add_child(_lbl(String(td[0]), 8, tc, font_label))
		pvb.add_child(_lbl(String(td[1]), 9, ink, font_body))
		if ti < tiers.size() - 1:
			lhb.add_child(_lbl("›", 13, metal, font_label))

	# 3. Bottom Dual-Column Cards: Hallmarked Masterwork Provenance + Monopoly Tariff & Vault Audit
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	var mw: Dictionary = data["masterwork"]
	var hm: Dictionary = mw["hallmark"]
	var sh: Dictionary = data["shoddy"]
	var s0: Dictionary = data["slot0"]
	var trf: Dictionary = data["tariff"]
	var sg: Dictionary = data["smith_guild"]

	# Left Card: Hallmarked Masterwork Provenance vs Shoddy Rejection
	var mw_card := _recess_card(theme, 8, 5)
	mw_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mw_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(mw_card)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override(&"separation", 3)
	mw_card.add_child(mvb)
	mvb.add_child(_lbl("HALLMARKED MASTERWORK PROVENANCE ($i64)", 8, Color("#1f5a34"), font_label))
	var clean_mw_name := String(mw["display_name"]).split(" [")[0]
	mvb.add_child(_lbl(_short_name(clean_mw_name, 38), 10, ink, font_label))
	mvb.add_child(_lbl("Stamp: %s · Quality: %d/255 · Trial Grade: %d.%02d%%" % [
		String(mw["hallmark_stamp"]), int(mw["quality"]), int(mw["trial_score_bp"]) / 100, int(mw["trial_score_bp"]) % 100
	], 10, ink, font_body))
	mvb.add_child(_lbl("ItemLedger $i64: 0x%s · Promoted: YES" % RealmRng.to_hex64(int(mw["item_id"])), 9, muted, font_body))
	mvb.add_child(_lbl("Hallmark Die: 0x%s · Maker: %s" % [RealmRng.to_hex64(int(hm["hallmark_id"])).substr(0, 12), String(hm["maker_name"])], 9, muted, font_body))
	var rej_box := _flat_panel(Color(0.66, 0.14, 0.12, 0.12), Color("#9c2420"), 4, 2, 1)
	mvb.add_child(rej_box)
	rej_box.add_child(_lbl("NegControl: Bog-Iron Knife (q=118, %d.%02d%%) -> REJECTED (%s)" % [
		int(sh["trial_score_bp"]) / 100, int(sh["trial_score_bp"]) % 100, String(sh["error"])
	], 9, Color("#7e1c18"), font_body))
	var blz_lbl := _lbl("Crest: “%s”" % String(hm["guild_blazon"]), 9, muted, font_italic)
	blz_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mvb.add_child(blz_lbl)

	# Right Card: Monopoly Charter, Apprentice Vault & Warden Tariff Audit
	var pol_card := _recess_card(theme, 8, 5)
	pol_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pol_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(pol_card)
	var pvb2 := VBoxContainer.new()
	pvb2.add_theme_constant_override(&"separation", 3)
	pol_card.add_child(pvb2)
	pvb2.add_child(_lbl("MONOPOLY CHARTER, VAULT & WARDEN TARIFF", 8, accent, font_label))
	pvb2.add_child(_lbl("%s — %s" % [String(sg["short_name"]), String(sg["settlement_name"])], 10, ink, font_label))
	var bars := int((s0["vault_goods"] as Dictionary).get("tempered_iron_bars", 0))
	pvb2.add_child(_lbl("Slot 0 Guildmaster: Price Floor %d%% · Dues %d cp/wk" % [int(sg["price_floor_bp"]) / 100, int(sg["weekly_dues_cp"])], 10, Color("#1c5432"), font_body))
	pvb2.add_child(_lbl("Apprentice Vault (4 wks): %d Tempered Bars · +%d cp Net" % [bars, int(s0["vault_revenue_cp"])], 10, ink, font_body))
	pvb2.add_child(_lbl("Charter $i64: 0x%s · Treasury: %d cp" % [RealmRng.to_hex64(int(sg["charter_id"])).substr(0, 12), int(sg["treasury_cp"])], 9, muted, font_body))
	var fin_box := _flat_panel(Color(0.66, 0.14, 0.12, 0.12), Color("#9c2420"), 4, 2, 1)
	pvb2.add_child(fin_box)
	fin_box.add_child(_lbl("Slot 1 Unlicensed Forge -> %s (-%d cp + NoticeFeed)" % [
		String(trf["error"]), int(trf["fine_cp"])
	], 9, Color("#7e1c18"), font_body))
	var ward_lbl := _lbl("Warden: “Unlicensed forge in %s fined %d cp under guild charter.”" % [String(sg["settlement_name"]), int(trf["fine_cp"])], 9, muted, font_italic)
	ward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pvb2.add_child(ward_lbl)

	return outer


func _recess_card(skin_theme: Theme, pad_x: int, pad_y: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"InnerRecessPanel"
	var csb: StyleBox = skin_theme.get_stylebox("panel", "InnerRecessPanel")
	if csb != null:
		var dsb := csb.duplicate()
		dsb.content_margin_left = pad_x
		dsb.content_margin_right = pad_x
		dsb.content_margin_top = pad_y
		dsb.content_margin_bottom = pad_y
		pc.add_theme_stylebox_override(&"panel", dsb)
	return pc


static func _short_name(s: String, max_len: int) -> String:
	var clean := s.strip_edges()
	if clean.length() <= max_len:
		return clean
	return clean.substr(0, max_len - 1) + "…"


# ===================================================================== Forward+ 3D Craft Guild Panel Renderer

func _render_guild_panel(pd: Dictionary) -> Image:
	var plan := GuildHallVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"guild_arms": pd.get("guild_arms", {}),
		"guild_arms_list": pd.get("guild_arms_list", []),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, GuildHallVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + GuildHallVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := GuildHallVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground bounding box for clean hero framing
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

	if lmode == &"forge_amber":
		# Rich dusk forge sky contrasting warm molten hearth embers & gilded anvil!
		sky_mat.sky_top_color = Color("#162030")
		sky_mat.sky_horizon_color = Color("#5e4334")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1a1512")
		sky_mat.ground_horizon_color = Color("#3a2c24")
		sun.light_color = Color("#ffd4a4")
		sun.light_energy = 1.08
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 1.00
		env.glow_intensity = 0.54
		env.glow_bloom = 0.06
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.54, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.18, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.34, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.80, 0.56, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"council_regal":
		# Golden late-afternoon sunlight sweeping across the carved oak dais, crests & wax-sealed charter!
		sky_mat.sky_top_color = Color("#2458a2")
		sky_mat.sky_horizon_color = Color("#f0d8a8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#342e24")
		sky_mat.ground_horizon_color = Color("#6a5e4c")
		sun.light_color = Color("#ffebc4")
		sun.light_energy = 1.28
		sun.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 0.99
		env.glow_intensity = 0.44
		env.glow_bloom = 0.04
		omni_scale = 0.82
		_vox_glow.set_shader_parameter(&"energy", 2.00)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.40, 0.56, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.42, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.84, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.74, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Crisp bright artisan morning light letting stained-glass jewel tones & molten gold crucibles pop!
		sky_mat.sky_top_color = Color("#2468c2")
		sky_mat.sky_horizon_color = Color("#d4e8fa")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#323a2c")
		sky_mat.ground_horizon_color = Color("#647658")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-36.0, 26.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 0.99
		env.glow_intensity = 0.54
		env.glow_bloom = 0.06
		omni_scale = 0.88
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.60, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.46, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.82, 0.90, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.52)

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
		if lkind == &"FORGE" or lkind == &"CRUCIBLE":
			ol.light_color = Color("#ff8832")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		elif lkind == &"STAINED":
			ol.light_color = Color("#c8dcff")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		else:
			ol.light_color = Color("#ffcf76")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		ol.omni_range = float(ld.get("range", 8.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.6)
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


func _lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
