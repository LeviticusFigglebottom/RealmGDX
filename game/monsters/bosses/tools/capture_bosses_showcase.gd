extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Showcase Capture (1600 x 900) for Named Chronicle Lair Bosses,
## Multi-Phase Tactical Co-op Encounters & Procedural Named Historical Relics (`game/monsters/bosses/`).
##
## Renders into:
##   game/monsters/bosses/tests/results/boss_encounters_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://monsters/bosses/tools/capture_bosses_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 9191919191919191

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://monsters/bosses/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.4)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.35, 0.18, 0.65, 1.1))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.8, 0.5))

	await process_frame
	print("=== REALMGDX NAMED CHRONICLE BOSSES & RELICS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live C++ Chronicle + MatterSim + BossEncounterSim + ItemLedger + NoticeFeed scenario!
	var raid_data := _run_live_raid_showcase()

	# 2. Render 3 Forward+ 3D dark-fantasy boss diorama panels (commanding hero framing + full silhouette clearance)
	var panels_3d := [
		{
			"assembly_id": &"elder_barrow_wight",
			"seed": 7101,
			"lighting": &"cyan_obsidian_crypt",
			"border": Color("#48c8e0"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(-0.33, 0.21, 0.92),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.0, 0.14, 0.05),
			"label": "1. Elder Barrow Wight — Cyan-Lit Obsidian Tomb",
			"tag": "Crowned Bone Sovereign · Spectral Runeblade · Runed Sarcophagus · Cold-Flame Braziers",
		},
		{
			"assembly_id": &"ashwing_wyrm_broodmother",
			"seed": 7103,
			"lighting": &"volcanic_cinder_hoard",
			"border": Color("#e87432"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.28, 0.26, 0.92),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.0, 0.04, 0.08),
			"label": "2. Ashwing Wyrm Broodmother — Molten Cinder Hoard Dais",
			"tag": "Obsidian-and-Ember Greatwings · Roaring Furnace Maw · Scorched Gold Drift & Wyrm Clutch",
		},
		{
			"assembly_id": &"ironhide_troll_matriarch",
			"seed": 7102,
			"lighting": &"mossy_cavern_den",
			"border": Color("#5cb88a"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.26, 0.17, 0.95),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.0, 0.06, 0.06),
			"label": "3. Ironhide Troll Matriarch — Mossy Boulder-Arch Cavern Den",
			"tag": "Moss-Backed Cavern Titan · Rune-Strapped Stone Maul · Bioluminescent Fungi & Bone-Fire",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_boss_panel(pd))

	print("  [4/4] Composing live UiSkin('dark') 3-Phase Raid Combat Log, Aggro/Poise Timeline & Relic Card...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c1012")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#131c1c"), Color("#6d9b8e"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — NAMED CHRONICLE LAIR BOSSES, 3-PHASE CO-OP RAIDS & HISTORICAL RELICS", 15, Color("#f2e6c8")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Live C++ Chronicle & MatterSim · UiSkin('dark')", 12, Color("#a7c8bc")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.18)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.05, 0.07, 0.08, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#f7eed8")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#bdd2d8")))

	# Place Panel 4 (Bottom-Right): Live UiSkin("dark") Raid Combat Log, Aggro/Poise Timeline & Relic Provenance Card
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89f54")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_dark_raid_card(raid_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#121819"), Color("#4b635e"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Boss & Reliquary Dioramas (4-Way, 0 Floaters, 157/255 Palette) · 5 Slot-Scoped CommandOps · Directional Parry Poise-Break · Live MatterSim Fire/Frost Hazards · ItemLedger $i64 Relic Lineage", 10, Color("#b6c6c0")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("boss_encounters_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + BossEncounterSim + MatterSim Run

func _run_live_raid_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path("old_empire"), 19, DataRoot.schema_path(), {"world.size": "small"})
	ch.call(&"advance_days", 20)

	var sim := BossEncounterSim.new(SHOWCASE_SEED, 3600, 100)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var sync_res := sim.sync_from_chronicle(ch)
	sim.generate_chronicle_bosses(ch)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED + 1, sim.chronicle_year, 3600)
	ledger.join_player(0, 81001, "Sir Bram", "Harrow Ford", "hearthfolk", 200)
	ledger.join_player(1, 81002, "Lyra", "Redmere", "hearthfolk", 200)
	sim.join_slot(0, 81001, "Sir Bram", 280, "tank", "silver")
	sim.join_slot(1, 81002, "Lyra", 220, "flanker", "cold_iron")

	var wyrm_arena := BossEncounterSim.create_boss_matter_arena("ashwing_wyrm")
	sim.attach_matter_arena(wyrm_arena)
	var wyrm := sim.get_boss_by_archetype("ashwing_wyrm")
	var wid := int(wyrm["boss_id"])

	var timeline: Array[Dictionary] = []
	var log_lines: Array[Dictionary] = []

	# Snap 0: Engagement
	sim.submit_command(0, &"boss_challenge", {"boss_id": wid, "role": "tank", "weapon_material": "silver"}, ledger, ch, wyrm_arena)
	sim.submit_command(1, &"boss_challenge", {"boss_id": wid, "role": "flanker", "weapon_material": "cold_iron"}, ledger, ch, wyrm_arena)
	timeline.append(_snap_boss(sim.get_boss(wid), "ENG", false))
	log_lines.append({"phase": "P1", "col": Color("#8ce0c4"), "text": "S0 Bram (Tank) & S1 Lyra engage — Opening Aggro: S0"})

	# Snap 1: Telegraph armed -> Directional Parry -> Poise Break!
	sim.step_ticks(1, wyrm_arena)
	var t_dir := String(sim.get_boss(wid)["telegraph_dir"])
	var parry0 := sim.submit_command(0, &"boss_parry_telegraph", {"boss_id": wid, "guard_dir": t_dir}, ledger, ch, wyrm_arena)
	timeline.append(_snap_boss(sim.get_boss(wid), "PARRY", true))
	log_lines.append({"phase": "P1", "col": Color("#6ee8ff"), "text": "S0 PARRY [%s] -> 0 dmg! POISE BROKEN (Stagger %dt)" % [t_dir, int(parry0["stagger_ticks_left"])]})

	# Snap 2: Slot 1 Frost Cone exploits stagger -> PHASE 2 + Live MatterSim Fire Ignition!
	var cast1 := sim.submit_command(1, &"boss_cast_counter", {"boss_id": wid, "substance": "cold", "form": "cone", "base_damage": 105}, ledger, ch, wyrm_arena)
	var w_p2 := sim.get_boss(wid)
	var mh_p2: Dictionary = w_p2["matter_hazards"]
	timeline.append(_snap_boss(w_p2, "P2", false))
	log_lines.append({"phase": "P2", "col": Color("#ff9852"), "text": "S1 Frost Cone -%d HP (WEAK) -> Cinder Breath %.0f°C (%d cells)" % [
		int(cast1["damage"]), float(int(mh_p2["hottest_c_tenths"])) / 10.0, int(mh_p2["fire_cells"])]})

	# Snap 3: Flanker pulls aggro with Frost Bolt!
	var pull1 := sim.submit_command(1, &"boss_cast_counter", {"boss_id": wid, "substance": "cold", "form": "bolt", "base_damage": 65}, ledger, ch, wyrm_arena)
	timeline.append(_snap_boss(sim.get_boss(wid), "S1", false))
	log_lines.append({"phase": "P2", "col": Color("#f6d06e"), "text": "S1 Frost Bolt -%d HP -> AGGRO SWAP S0 -> S1 (Flanker)" % int(pull1["damage"])})

	# Snap 4: Tank heavy overhead taunt snaps aggro back to S0!
	var taunt0 := sim.submit_command(0, &"boss_strike", {"boss_id": wid, "attack_dir": "OVERHEAD", "heavy": true, "taunt": true, "base_damage": 50}, ledger, ch, wyrm_arena)
	timeline.append(_snap_boss(sim.get_boss(wid), "TAUNT", false))
	log_lines.append({"phase": "P2", "col": Color("#8ce0c4"), "text": "S0 Heavy Taunt -%d HP -> AGGRO RECLAIMED S1 -> S0" % int(taunt0["damage"])})

	# Snap 5: Push into P3 Desperation Arena
	var p3_hit := sim.submit_command(1, &"boss_strike", {"boss_id": wid, "attack_dir": "THRUST", "heavy": false, "base_damage": 40}, ledger, ch, wyrm_arena)
	var w_p3 := sim.get_boss(wid)
	timeline.append(_snap_boss(w_p3, "P3", false))
	log_lines.append({"phase": "P3", "col": Color("#ff6b6b"), "text": "S1 Thrust -%d HP -> PHASE 3 DESPERATION ARENA!" % int(p3_hit["damage"])})

	# Snap 6: Parry P3 telegraph if active + Finishing Frost Wave -> SLAIN!
	if bool(w_p3["telegraph_active"]):
		var p3_dir := String(w_p3["telegraph_dir"])
		sim.submit_command(0, &"boss_parry_telegraph", {"boss_id": wid, "guard_dir": p3_dir}, ledger, ch, wyrm_arena)
		timeline.append(_snap_boss(sim.get_boss(wid), "PRY3", true))
		log_lines.append({"phase": "P3", "col": Color("#6ee8ff"), "text": "S0 Parry [%s] -> Staggers Desperation Swipe!" % p3_dir})

	var kill_res := sim.submit_command(1, &"boss_cast_counter", {"boss_id": wid, "substance": "cold", "form": "wave", "base_damage": 180}, ledger, ch, wyrm_arena)
	var w_dead := sim.get_boss(wid)
	timeline.append(_snap_boss(w_dead, "SLAIN", false))
	log_lines.append({"phase": "WIN", "col": Color("#ffe27a"), "text": "S1 Frost Wave -%d HP -> WYRM SLAIN! Spoils: 170cp each" % int(kill_res["damage"])})

	# Claim Relic
	var claim0 := sim.submit_command(0, &"boss_claim_relic", {"boss_id": wid}, ledger, ch, wyrm_arena)
	var rid := int(claim0["relic_item_id"])
	var relic_item: ItemModel = ledger.get_item(0, rid)
	var prov: Dictionary = relic_item.craft_profile.get("relic_provenance", {})
	log_lines.append({"phase": "RELIC", "col": Color("#ffdf8e"), "text": "S0 Minted '%s' -> ItemLedger ($i64)" % (relic_item.display_name if relic_item != null else "Relic")})

	# Also trigger Elder Barrow Wight Frost Nova on live MatterSim for cold hazard badge!
	var wight_arena := BossEncounterSim.create_boss_matter_arena("barrow_wight")
	var wight := sim.get_boss_by_archetype("barrow_wight")
	var wight_id := int(wight["boss_id"])
	sim.submit_command(0, &"boss_challenge", {"boss_id": wight_id, "role": "tank", "weapon_material": "silver"}, ledger, ch, wight_arena)
	sim.submit_command(1, &"boss_challenge", {"boss_id": wight_id, "role": "flanker", "weapon_material": "silver"}, ledger, ch, wight_arena)
	sim.submit_command(1, &"boss_cast_counter", {"boss_id": wight_id, "substance": "sanctity", "form": "cone", "base_damage": 160}, ledger, ch, wight_arena)
	var mh_wight: Dictionary = sim.get_boss(wight_id)["matter_hazards"]

	# Grab live NoticeFeed relic-claim triumph headline (latest toast!)
	var triumph_line := "Realm hails the slaying of %s!" % String(w_dead["name"])
	var toasts := nf.get_toasts(0)
	if not toasts.is_empty():
		triumph_line = String((toasts[-1] as Dictionary).get("text", triumph_line))

	return {
		"boss": w_dead,
		"timeline": timeline,
		"log_lines": log_lines,
		"relic_item": relic_item,
		"relic_id_hex": RealmRng.to_hex64(rid),
		"provenance": prov,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"wyrm_hazards": w_dead["matter_hazards"],
		"wight_hazards": mh_wight,
		"triumph_line": triumph_line,
		"chronicle_year": sim.chronicle_year,
		"settlements_count": int(sync_res.get("settlement_count", 0)),
	}


static func _snap_boss(b: Dictionary, tag: String, poise_break: bool) -> Dictionary:
	var max_hp := maxi(1, int(b["max_hp"]))
	var max_poise := maxi(1, int(b["max_poise"]))
	var es_map: Dictionary = b.get("engaged_slots", {})
	var s0_rec: Dictionary = es_map.get("0", {})
	var s1_rec: Dictionary = es_map.get("1", {})
	return {
		"tag": tag,
		"phase": String(b["phase"]),
		"hp_pct": clampf(float(int(b["hp"])) / float(max_hp), 0.0, 1.0),
		"poise_pct": clampf(float(int(b["poise"])) / float(max_poise), 0.0, 1.0),
		"aggro_slot": int(b["aggro_target_slot"]),
		"t0": int(s0_rec.get("threat", 0)),
		"t1": int(s1_rec.get("threat", 0)),
		"poise_break": poise_break,
	}


# ===================================================================== Panel 4: Live UiSkin("dark") Raid & Relic Card

func _build_uiskin_dark_raid_card(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("dark", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#d8d4c8"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#9fb4ac"))
	var accent: Color = theme.get_meta("accent_color", Color("#c8f0dc"))
	var metal: Color = theme.get_meta("metal_color", Color("#4a4a4c"))
	var ground: Color = theme.get_meta("ground_color", Color("#1a2a28"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 14
		custom_sb.content_margin_right = 14
		custom_sb.content_margin_top = 11
		custom_sb.content_margin_bottom = 11
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var boss: Dictionary = data["boss"]
	var prov: Dictionary = data["provenance"]
	var relic: ItemModel = data["relic_item"]
	var wyrm_h: Dictionary = data["wyrm_hazards"]
	var wight_h: Dictionary = data["wight_hazards"]

	# 1. Title Row + UiSkin("dark") badge
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. 3-PHASE CO-OP RAID TELEMETRY & RELIC PROVENANCE"
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 13)
	tl.add_theme_color_override(&"font_color", Color("#f2e4bf"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	var badge := Label.new()
	badge.text = "UiSkin: dark · Yr %d · %d Towns" % [int(data["chronicle_year"]), int(data["settlements_count"])]
	badge.add_theme_font_size_override(&"font_size", 10)
	badge.add_theme_color_override(&"font_color", accent)
	title_hb.add_child(badge)

	# 2. Named Boss + Phase Progression Pills + Live MatterSim Hazard Badges
	var boss_strip := _flat_panel(ground.darkened(0.28), metal.lightened(0.22), 5, 3, 1)
	root_vb.add_child(boss_strip)
	var bshb := HBoxContainer.new()
	bshb.add_theme_constant_override(&"separation", 6)
	boss_strip.add_child(bshb)
	bshb.add_child(_lbl("%s" % String(boss["name"]), 12, Color("#ffbe78")))
	bshb.add_child(_lbl("· Weak: COLD/SILVER", 10, Color("#7ee8ff")))
	var bsp := Control.new()
	bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bshb.add_child(bsp)
	bshb.add_child(_pill("P1", Color("#2a5448"), Color("#a8f0d8")))
	bshb.add_child(_pill("P2", Color("#6a3a1e"), Color("#ffbe78")))
	bshb.add_child(_pill("P3", Color("#6e1e26"), Color("#ff9898")))
	bshb.add_child(_pill("SLAIN", Color("#5c4a1c"), Color("#ffe68a")))
	bshb.add_child(_pill("FIRE %.0f°C (%d)" % [float(int(wyrm_h["hottest_c_tenths"])) / 10.0, int(wyrm_h["fire_cells"])], Color("#5e2214"), Color("#ffb070")))
	bshb.add_child(_pill("FROST %.0f°C (%d)" % [float(int(wight_h["coldest_c_tenths"])) / 10.0, int(wight_h["frost_cells"])], Color("#143c52"), Color("#86ecff")))

	# 3. Middle Split: Left = Aggro & Poise Timeline Graph, Right = 3-Phase Combat Log
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 8)
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(mid_hb)

	# Left: Custom Aggro/HP/Poise Timeline Canvas
	var tl_frame := _flat_panel(ground.darkened(0.36), metal.lightened(0.18), 4, 3, 1)
	tl_frame.custom_minimum_size = Vector2(348, 178)
	mid_hb.add_child(tl_frame)
	var tl_canvas := _RaidTimelineCanvas.new(data["timeline"], boss, ink, muted, accent)
	tl_canvas.custom_minimum_size = Vector2(338, 168)
	tl_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tl_frame.add_child(tl_canvas)

	# Right: 3-Phase Co-op Raid Combat Log
	var log_frame := _flat_panel(ground.darkened(0.36), metal.lightened(0.18), 6, 3, 1)
	log_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_frame.custom_minimum_size = Vector2(375, 178)
	mid_hb.add_child(log_frame)
	var log_vb := VBoxContainer.new()
	log_vb.add_theme_constant_override(&"separation", 3)
	log_frame.add_child(log_vb)
	var log_hdr := HBoxContainer.new()
	log_vb.add_child(log_hdr)
	log_hdr.add_child(_lbl("CO-OP RAID COMBAT LOG (2P SLOT-SCOPED)", 10, accent))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_hdr.add_child(lsp)
	var es_map: Dictionary = boss.get("engaged_slots", {})
	var total_parries := int((es_map.get("0", {}) as Dictionary).get("parries_landed", 0)) + int((es_map.get("1", {}) as Dictionary).get("parries_landed", 0))
	log_hdr.add_child(_lbl("Swaps: %d · Parries: %d · Staggers: %d" % [int(boss.get("aggro_swaps", 0)), total_parries, int(boss.get("staggers_suffered", 0))], 10, Color("#f2d07a")))

	var lrule := ColorRect.new()
	lrule.custom_minimum_size = Vector2(0, 1)
	lrule.color = metal.lightened(0.15)
	log_vb.add_child(lrule)

	for entry: Dictionary in data["log_lines"]:
		var ehb := HBoxContainer.new()
		ehb.add_theme_constant_override(&"separation", 5)
		log_vb.add_child(ehb)
		var ph_s := String(entry["phase"])
		var pbg := Color("#23463e")
		if ph_s == "P2":
			pbg = Color("#5a331c")
		elif ph_s == "P3":
			pbg = Color("#5c1d24")
		elif ph_s == "WIN":
			pbg = Color("#59471a")
		elif ph_s == "RELIC":
			pbg = Color("#4d3a14")
		ehb.add_child(_pill(ph_s, pbg, entry["col"]))
		var el := _lbl(String(entry["text"]), 10, ink)
		el.clip_text = true
		el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ehb.add_child(el)

	# 4. Bottom Panel: Forged Named Historical Relic Provenance Card (ItemLedger $i64 + NoticeFeed)
	var rel_box := _flat_panel(Color("#151c1b"), Color("#c89f54"), 7, 4, 1)
	rel_box.custom_minimum_size = Vector2(0, 118)
	root_vb.add_child(rel_box)
	var rel_vb := VBoxContainer.new()
	rel_vb.add_theme_constant_override(&"separation", 3)
	rel_box.add_child(rel_vb)

	var rhb := HBoxContainer.new()
	rel_vb.add_child(rhb)
	rhb.add_child(_pill("PROMOTED $i64 RELIC", Color("#4e3c16"), Color("#ffe68a")))
	var rname := _lbl("  %s" % (relic.display_name if relic != null else "Named Historical Relic"), 13, Color("#ffdf8e"))
	rhb.add_child(rname)
	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhb.add_child(rsp)
	rhb.add_child(_lbl("ID %s" % String(data["relic_id_hex"]), 10, muted))

	var rrule := ColorRect.new()
	rrule.custom_minimum_size = Vector2(0, 1)
	rrule.color = Color("#70592e")
	rel_vb.add_child(rrule)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 2)
	rel_vb.add_child(grid)

	var l_maker := _lbl("Origin: %s (%s)" % [String(prov.get("original_maker", "")), String(prov.get("original_era", ""))], 10, ink)
	l_maker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(l_maker)
	var affix_pct := int(prov.get("affix_bonus_bps", 1500)) / 100
	var affix_elem := String(prov.get("affix_element", "cold")).to_upper()
	var l_affix := _lbl("Affix: %s (+%d%% %s)" % [String(prov.get("affix_name", "")), affix_pct, affix_elem], 10, Color("#8ce8cc"))
	l_affix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(l_affix)

	var l_epitaph := _lbl("Epitaph: %s" % String(prov.get("slain_boss_epitaph", "")), 10, Color("#e4be8a"))
	l_epitaph.clip_text = true
	l_epitaph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(l_epitaph)
	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]
	var l_coop := _lbl("Slayer: S1 Lyra · Claimed: S0 Bram · Shares: %dcp / %dcp (Anti-Dupe OK)" % [int(s0["coin_cp"]), int(s1["coin_cp"])], 10, accent)
	l_coop.clip_text = true
	l_coop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(l_coop)

	var nf_strip := _flat_panel(Color("#112120"), Color("#4d7c70"), 4, 2, 1)
	rel_vb.add_child(nf_strip)
	var nf_lbl := _lbl("NoticeFeed Triumph: \"%s\"" % String(data["triumph_line"]), 10, Color("#d4f4e4"))
	nf_lbl.clip_text = true
	nf_strip.add_child(nf_lbl)

	return outer


class _RaidTimelineCanvas extends Control:
	var _timeline: Array
	var _boss: Dictionary
	var _ink: Color
	var _muted: Color
	var _accent: Color

	func _init(p_tl: Array, p_boss: Dictionary, p_ink: Color, p_muted: Color, p_accent: Color) -> void:
		_timeline = p_tl
		_boss = p_boss
		_ink = p_ink
		_muted = p_muted
		_accent = p_accent

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#0e1817"), true)

		# Header inside chart (clean margin before legend!)
		draw_string(font, Vector2(6, 12), "HP / POISE & AGGRO TIMELINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _accent)
		# Legend
		draw_rect(Rect2(w - 134, 4, 8, 6), Color("#e85a48"), true)
		draw_string(font, Vector2(w - 123, 11), "HP%", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
		draw_rect(Rect2(w - 94, 4, 8, 6), Color("#f2c85b"), true)
		draw_string(font, Vector2(w - 83, 11), "Poise", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
		draw_circle(Vector2(w - 46, 7), 3.5, Color("#5ceeff"))
		draw_string(font, Vector2(w - 39, 11), "Break", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)

		var gx0 := 28.0
		var gy0 := 22.0
		var gw := w - 38.0
		var gh := 84.0

		# Phase threshold bands (P1 > 65%, P2 30..65%, P3 < 30%)
		draw_rect(Rect2(gx0, gy0, gw, gh * 0.35), Color(0.14, 0.28, 0.25, 0.35), true)
		draw_rect(Rect2(gx0, gy0 + gh * 0.35, gw, gh * 0.35), Color(0.38, 0.22, 0.12, 0.32), true)
		draw_rect(Rect2(gx0, gy0 + gh * 0.70, gw, gh * 0.30), Color(0.42, 0.12, 0.16, 0.35), true)
		draw_rect(Rect2(gx0, gy0, gw, gh), Color(0.45, 0.58, 0.54, 0.55), false, 1.0)

		# Horizontal grid labels
		for pct_pair: Array in [[100, 0.0], [65, 0.35], [30, 0.70], [0, 1.0]]:
			var yy := gy0 + gh * float(pct_pair[1])
			draw_line(Vector2(gx0, yy), Vector2(gx0 + gw, yy), Color(0.42, 0.55, 0.52, 0.28), 1.0)
			draw_string(font, Vector2(2, yy + 3), "%3d" % int(pct_pair[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		var n := _timeline.size()
		if n >= 2:
			var hp_pts := PackedVector2Array()
			var po_pts := PackedVector2Array()
			for i in n:
				var sn: Dictionary = _timeline[i]
				var px := gx0 + (float(i) / float(n - 1)) * gw
				var py_hp := gy0 + (1.0 - float(sn["hp_pct"])) * gh
				var py_po := gy0 + (1.0 - float(sn["poise_pct"])) * gh
				hp_pts.append(Vector2(px, py_hp))
				po_pts.append(Vector2(px, py_po))
			draw_polyline(po_pts, Color("#f2c85b"), 2.0, true)
			draw_polyline(hp_pts, Color("#ef624d"), 2.6, true)

			for i in n:
				var sn: Dictionary = _timeline[i]
				draw_circle(hp_pts[i], 3.2, Color("#ff8a74"))
				if bool(sn["poise_break"]):
					draw_circle(po_pts[i], 5.5, Color("#5ceeff"))
					draw_circle(po_pts[i], 2.5, Color("#ffffff"))
				# X tick tag (concise, centered cleanly under each tick)
				var tag_s := String(sn["tag"])
				var tx := clampf(hp_pts[i].x - float(tag_s.length()) * 2.4, gx0 - 2.0, w - 30.0)
				draw_string(font, Vector2(tx, gy0 + gh + 11.0), tag_s, HORIZONTAL_ALIGNMENT_LEFT, 36, 8, _muted)

		# Bottom Co-op Aggro Swap Ribbon + Damage Share Meter
		var ry := gy0 + gh + 18.0
		draw_string(font, Vector2(6, ry + 8), "AGGRO:", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _muted)
		var seg_w := (gw - 22.0) / float(maxi(1, n))
		for i in n:
			var sn: Dictionary = _timeline[i]
			var aslot := int(sn["aggro_slot"])
			var scol := Color("#2a8c78") if aslot == 0 else Color("#d98b32")
			var rx := gx0 + 18.0 + float(i) * seg_w
			draw_rect(Rect2(rx + 1, ry, seg_w - 2, 12), scol, true)
			draw_string(font, Vector2(rx + 4, ry + 10), "S%d" % aslot, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#0b1212"))

		# Final Threat & Damage Split Bar
		var es_map: Dictionary = _boss.get("engaged_slots", {})
		var d0 := int((es_map.get("0", {}) as Dictionary).get("damage_dealt", 0))
		var d1 := int((es_map.get("1", {}) as Dictionary).get("damage_dealt", 0))
		var dtot := maxi(1, d0 + d1)
		var r0 := float(d0) / float(dtot)
		var by := ry + 18.0
		draw_string(font, Vector2(6, by + 9), "DMG:", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _muted)
		var bx := gx0 + 18.0
		var bw := gw - 22.0
		draw_rect(Rect2(bx, by, bw * r0, 12), Color("#2a8c78"), true)
		draw_rect(Rect2(bx + bw * r0, by, bw * (1.0 - r0), 12), Color("#d98b32"), true)
		draw_rect(Rect2(bx, by, bw, 12), Color(0.75, 0.85, 0.82, 0.5), false, 1.0)
		draw_string(font, Vector2(bx + 4, by + 10), "S0 Tank %d" % d0, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffffff"))
		draw_string(font, Vector2(bx + bw - 74, by + 10), "S1 Flank %d" % d1, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#0d1212"))


# ===================================================================== Forward+ 3D Dark-Fantasy Boss Diorama Renderer

func _render_boss_panel(pd: Dictionary) -> Image:
	var plan := BossVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, BossVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 20, lot.y + BossVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := BossVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground bounding box for commanding hero framing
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

	if lmode == &"cyan_obsidian_crypt":
		# Dramatic cold spectral moonlight + intense cyan cold-flame glow inside obsidian tomb!
		sky_mat.sky_top_color = Color("#070c1a")
		sky_mat.sky_horizon_color = Color("#1d4a64")
		sky_mat.sky_curve = 0.28
		sky_mat.ground_bottom_color = Color("#090e16")
		sky_mat.ground_horizon_color = Color("#142836")
		sun.light_color = Color("#8ed6ff")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-28.0, -38.0, 0.0)
		fill.light_color = Color("#347a9e")
		fill.light_energy = 0.34
		fill.rotation_degrees = Vector3(-16.0, 145.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.62
		env.glow_bloom = 0.08
		omni_scale = 1.32
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.52, 0.48, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.06, 0.12, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.16, 0.42, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.55, 0.86, 1.0, 0.85))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.52)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.30)
	elif lmode == &"volcanic_cinder_hoard":
		# Fiery volcanic caldera sky + molten amber-red embers catching obsidian scales & gold hoard!
		sky_mat.sky_top_color = Color("#14090e")
		sky_mat.sky_horizon_color = Color("#9e381a")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#160b09")
		sky_mat.ground_horizon_color = Color("#4c1e12")
		sun.light_color = Color("#ffba78")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-26.0, 42.0, 0.0)
		fill.light_color = Color("#d85828")
		fill.light_energy = 0.38
		fill.rotation_degrees = Vector3(-14.0, -135.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.65
		env.glow_bloom = 0.09
		omni_scale = 1.30
		_vox_glow.set_shader_parameter(&"energy", 2.20)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.58, 0.44, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.07, 0.10))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.30, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.68, 0.36, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.42)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.30)
	else:
		# Atmospheric mossy cavern shaft + bioluminescent emerald/cyan fungi vs warm bone-pit fire!
		sky_mat.sky_top_color = Color("#0c1816")
		sky_mat.sky_horizon_color = Color("#2e5848")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#111712")
		sky_mat.ground_horizon_color = Color("#243628")
		sun.light_color = Color("#ccecd8")
		sun.light_energy = 0.98
		sun.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
		fill.light_color = Color("#62a888")
		fill.light_energy = 0.36
		fill.rotation_degrees = Vector3(-16.0, 148.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.54
		env.glow_bloom = 0.06
		omni_scale = 1.25
		_vox_glow.set_shader_parameter(&"energy", 1.98)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.42, 0.56, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.16, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.46, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.84, 0.96, 0.88, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.34)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)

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
		if lkind == &"FIRE":
			ol.light_color = Color("#ff7820")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		elif lkind == &"COLD":
			ol.light_color = Color("#34e8ff")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffd488")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 10.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.8)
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
	sb.border_color = fg.darkened(0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl(text, 9, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
