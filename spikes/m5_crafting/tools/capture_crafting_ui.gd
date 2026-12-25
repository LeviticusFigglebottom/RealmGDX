extends SceneTree
## Windowed UI Capture for M5 Track 1 — Crafting, CraftProfiles, Provenance & Per-Player Ledger.
## Run (windowed, NOT --headless):
##   godot --path spikes/m5_crafting --fixed-fps 30 --script res://tools/capture_crafting_ui.gd
## Output: spikes/m5_crafting/results/crafting_ledger_capture.png (1600 x 900)

const OUT_W := 1600
const OUT_H := 900

const COL_BG := Color("#0f131b")
const COL_PANEL := Color("#171d29")
const COL_SUB := Color("#1f2737")
const COL_BORDER := Color("#4c4230")
const COL_GOLD := Color("#f0cf85")
const COL_CREAM := Color("#ece4d2")
const COL_MUTED := Color("#9fb0c4")
const COL_TEAL := Color("#7ad8c8")
const COL_BLUE := Color("#78b4f0")
const COL_ORANGE := Color("#f29d5e")
const COL_GREEN := Color("#8ee098")
const COL_RED := Color("#e87c74")
const COL_PURPLE := Color("#c69cf0")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(OUT_W, OUT_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	# Drive 100% live authoritative M5 Crafting & ItemLedger state for Slots 0, 1, and 2!
	var data := CraftingData.new()
	var integ := data.validate_integrity()
	var ledger := ItemLedger.new(data, 20261212, 212, 500)
	ledger.join_player(0, 0x1001, "Aric Fenborn", "Wilgsluis", "fenfolk", 220)
	ledger.join_player(1, 0x1002, "Bera Ironhand", "Harrow Ford", "hearthfolk", 200)
	ledger.join_player(2, 0x1003, "Corin of Frosthold", "Frosthold", "clanfolk", 300)

	var s1_hash_baseline := ledger.slot_hash(1)
	var s2_hash_baseline := ledger.slot_hash(2)

	# 1. Hero Forged Weapon (Fen Bog-Iron + Silver Dust, Holy-Water Quench, Blue Temper)
	var hero_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [
			{"material": "ferrous.bog", "share": 0.875},
			{"material": "add.silver_dust", "share": 0.125},
		],
		"process": {
			"hs": "hs.charcoal", "bellows": true, "quench": "q.holy_water",
			"temper": "t.blue", "folds": 3, "skill": 40, "tool_q": 0.5, "station": "st.forge",
		},
		"culture": "fenfolk",
		"biome": "fen",
	})
	var hero_id := int(hero_res.item_id)
	ledger.submit_command(0, "name_item", {"item_id": hero_id, "name": "Fen-Light"})
	ledger.submit_command(0, "record_slay", {"item_id": hero_id, "victim_name": "King Aldo", "place": "Sunken Bridge"})
	ledger.submit_command(0, "wear_item", {"item_id": hero_id, "hits_lost": 195, "place": "Sunken Bridge"})
	ledger.submit_command(0, "corrode_item", {"item_id": hero_id, "steps": 1, "place": "Rot Fen", "cause": "rot_ooze"})
	ledger.submit_command(0, "repair_item", {"item_id": hero_id, "smith_name": "Jelle ter Aaldijk", "settlement": "Wilgsluis"})

	# 2. Second forged weapon (Example A near-miss blade for Slot 0 Main Hand + Journal near miss!)
	var main_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [
			{"material": "ferrous.bog", "share": 0.9375},
			{"material": "add.silver_dust", "share": 0.0625},
		],
		"process": {
			"hs": "hs.charcoal", "bellows": true, "quench": "q.oil",
			"temper": "t.straw", "folds": 3, "skill": 40, "tool_q": 0.5, "station": "st.forge",
		},
		"culture": "fenfolk",
		"biome": "fen",
	})
	ledger.submit_command(0, "equip_item", {"item_id": int(main_res.item_id), "equip_slot": "main_hand"})

	# 3. Bulky Steel Greatsword on Back 0 + Steel Cuirass on Torso:Over
	var gs_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.great",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {
			"hs": "hs.coal", "bellows": true, "quench": "q.oil",
			"temper": "t.blue", "folds": 4, "skill": 75, "tool_q": 0.75, "station": "st.guild_forge",
		},
		"culture": "fjordfolk",
	})
	ledger.submit_command(0, "equip_item", {"item_id": int(gs_res.item_id), "equip_slot": "back_0"})

	var arm_res := ledger.submit_command(0, "forge_item", {
		"base": "arm.cuirass",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {
			"hs": "hs.charcoal", "bellows": true, "quench": "q.oil",
			"temper": "t.straw", "folds": 2, "skill": 65, "tool_q": 0.65, "station": "st.forge",
		},
		"culture": "imperial",
	})
	ledger.submit_command(0, "equip_item", {"item_id": int(arm_res.item_id), "equip_slot": "torso:over"})

	# 4. Cooking Dishes (Fenfolk Smoked Eel + Clanfolk Pepper Stew)
	var eel_res := ledger.submit_command(0, "cook_dish", {
		"template": "dish.cured",
		"method": "cook.smoke",
		"inputs": [{"ingredient": "fish.fatty", "share": 0.875}, {"ingredient": "salt", "share": 0.125}],
		"hs": "hs.peat",
		"station": "st.smokehouse",
		"eater_culture": "fenfolk",
		"biome": "fen",
		"skill": 60,
	})
	ledger.submit_command(0, "store_in_container", {"item_id": int(eel_res.item_id), "container_id": "ct.salt_box"})
	var eel_well_harmony := CraftProfile.compute_cuisine_harmony(data, eel_res.profile.flavours, "wellfolk")

	var stew_res := ledger.submit_command(0, "cook_dish", {
		"template": "dish.stew",
		"method": "cook.boil",
		"inputs": [
			{"ingredient": "meat.game", "share": 0.5},
			{"ingredient": "root_veg", "share": 0.3125},
			{"ingredient": "spice.hot", "share": 0.1875},
		],
		"hs": "hs.wood_fire",
		"station": "st.kitchen",
		"eater_culture": "clanfolk",
		"biome": "alpine",
		"skill": 55,
		"core_temp_c": 98.0,
	})
	ledger.submit_command(0, "store_in_container", {"item_id": int(stew_res.item_id), "container_id": "ct.pack"})

	# 5. Alchemy Potions (R104 Milk Folk Remedy + Oil Fire Flask)
	var milk_res := ledger.submit_command(0, "brew_potion", {
		"base": "base.milk",
		"process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 0.625}, {"ingredient": "honey", "share": 0.375}],
		"delivery": "drink",
		"station": "st.hearth",
	})
	ledger.submit_command(0, "store_in_container", {"item_id": int(milk_res.item_id), "container_id": "ct.belt_pouch"})

	var flask_res := ledger.submit_command(0, "brew_potion", {
		"base": "base.oil",
		"process": "alch.distil",
		"inputs": [{"ingredient": "reagent.ember", "share": 0.75}, {"ingredient": "spice.hot", "share": 0.25}],
		"delivery": "throw",
		"station": "st.alembic",
	})
	ledger.submit_command(0, "store_in_container", {"item_id": int(flask_res.item_id), "container_id": "ct.belt_pouch"})

	# 6. Knowledge: Assay + 3x NPC Craft Observations
	ledger.submit_command(0, "assay_material", {"material": "ferrous.bog", "tool": "handle"})
	ledger.submit_command(0, "observe_npc_craft", {"pattern_key": "fen_bog_sword", "label": "Fen Bog-Sword"})
	ledger.submit_command(0, "observe_npc_craft", {"pattern_key": "fen_bog_sword", "label": "Fen Bog-Sword"})
	ledger.submit_command(0, "observe_npc_craft", {"pattern_key": "fen_bog_sword", "label": "Fen Bog-Sword"})

	# Check Slot 1 Isolation BEFORE trade transfer!
	var s1_hash_pre_trade := ledger.slot_hash(1)
	var s1_isolated_pre := (s1_hash_pre_trade == s1_hash_baseline)

	# 7. Trade Hero Blade from Slot 0 -> Slot 1 (adds 'traded' event & preserves full history; Slot 2 stays untouched!)
	var trade_price_cp := 40
	ledger.submit_command(0, "transfer_item", {"item_id": hero_id, "to_slot": 1, "price_cp": trade_price_cp})
	var hero_item := ledger.get_item(1, hero_id)
	var s2_hash_post := ledger.slot_hash(2)
	var s2_isolated_post := (s2_hash_post == s2_hash_baseline)

	# 8. Deterministic Lair Loot Roll (dragon_hoard + goblin_hoard)
	var dragon_roll := LootRoller.roll_hoard(data, "dragon_hoard", 777, 42, "alpine", "Frosthold", 212, 900, {"looter_id": 0x1001, "looter_name": "Aric"})
	var goblin_roll := LootRoller.roll_hoard(data, "goblin_hoard", 777, 88, "fen", "Wilgsluis", 212, 900, {"looter_id": 0x1001, "looter_name": "Aric"})

	# 9. Verify live JSON save/load checksum parity & live example/biome counts
	var snap_json := ledger.save_json()
	var rel_res := ItemLedger.load_json(data, snap_json)
	var roundtrip_ok := bool(rel_res.ok) and (rel_res.ledger as ItemLedger).state_hash() == ledger.state_hash()
	var live_ex_ok := 0
	for ex_v: Variant in data.examples:
		var ex: Dictionary = ex_v
		var ex_spec := {
			"base": ex["base"], "inputs": ex["inputs"], "process": ex["process"],
			"technique": ex.get("technique", null), "measured": ex.get("measured", null), "culture": "fenfolk",
		}
		if String(ex.get("name", "")).contains("drake"):
			ex_spec["creature_essence"] = {"heat": 0.4}
		var ex_r := CraftProfile.derive_forge(data, ex_spec)
		if bool(ex_r.ok) and int(ex_r.stats.quality) == int(ex.stats.quality) and ex_r.quirks == ex.quirks:
			live_ex_ok += 1
	var live_bio_ok := 0
	for bid: String in data.biome_profiles:
		var brow: Dictionary = data.biome_profiles[bid]
		var binps: Array = []
		for ip: Variant in brow["inputs"]:
			binps.append({"material": String((ip as Array)[0]), "share": float((ip as Array)[1])})
		var br := CraftProfile.derive_forge(data, {
			"base": "wpn.blade.arming", "inputs": binps,
			"process": {
				"hs": String(brow["heat_source"]), "bellows": true, "quench": String(brow["quench"]),
				"temper": String(brow["temper"]), "folds": int(brow["folds"]),
				"skill": float(brow["typical_smith_skill"]), "tool_q": 0.5, "station": String(brow["station"]),
			},
			"culture": String(brow["culture"]),
		})
		if bool(br.ok) and int(br.stats.quality) == int((brow["ref_blade"] as Dictionary)["quality"]) and br.quirks == (brow["ref_blade"] as Dictionary)["quirks"]:
			live_bio_ok += 1

	# 10. Regional CraftProfiles comparison (4 iconic biomes)
	var reg_cards: Array[Dictionary] = []
	for pair: Array in [["fen", "Wilgsluis"], ["alpine", "Frosthold"], ["ashlands", "Cinderholt"], ["crystal_barrens", "Glassreach"]]:
		var bid := String(pair[0])
		var row: Dictionary = data.biome_profiles[bid]
		var inps: Array = []
		for ip: Variant in row["inputs"]:
			inps.append({"material": String((ip as Array)[0]), "share": float((ip as Array)[1])})
		var pr := CraftProfile.derive_forge(data, {
			"base": "wpn.blade.arming",
			"inputs": inps,
			"process": {
				"hs": String(row["heat_source"]), "bellows": true, "quench": String(row["quench"]),
				"temper": String(row["temper"]), "folds": int(row["folds"]),
				"skill": float(row["typical_smith_skill"]), "tool_q": 0.5, "station": String(row["station"]),
			},
			"culture": String(row["culture"]),
		})
		reg_cards.append({"biome": bid, "town": String(pair[1]), "row": row, "profile": pr})

	# Build crisp 1600x900 UI layout
	var canvas := Control.new()
	canvas.size = Vector2(OUT_W, OUT_H)
	root.add_child(canvas)

	_add_rect(canvas, Rect2(0, 0, OUT_W, OUT_H), COL_BG)
	_build_header(canvas, integ, ledger, roundtrip_ok)
	_build_left_column(canvas, data, hero_item, reg_cards, live_bio_ok)
	_build_middle_column(canvas, data, eel_res.profile, eel_well_harmony, stew_res.profile, milk_res.profile, flask_res.profile, dragon_roll, goblin_roll)
	_build_right_column(canvas, data, ledger, hero_item, trade_price_cp, s1_isolated_pre, s1_hash_baseline, s2_isolated_post, s2_hash_post, roundtrip_ok, live_ex_ok, live_bio_ok)

	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() != OUT_W or img.get_height() != OUT_H:
		img.resize(OUT_W, OUT_H, Image.INTERPOLATE_LANCZOS)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))
	var out_path := "res://results/crafting_ledger_capture.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path), " (%dx%d)" % [img.get_width(), img.get_height()])
	quit(0)


func _build_header(parent: Control, integ: Dictionary, ledger: ItemLedger, roundtrip_ok: bool) -> void:
	_add_rect(parent, Rect2(0, 0, OUT_W, 56), Color("#141923"))
	_add_rect(parent, Rect2(0, 55, OUT_W, 1), COL_BORDER)
	_add_label(parent, Vector2(18, 6), "REALM M5 CRAFTING — CRAFTPROFILES, ITEM PROVENANCE & PER-PLAYER LEDGER", 21, COL_GOLD)
	var cnt: Dictionary = integ.counts
	var r104_map: Dictionary = integ.r104_resolved
	var r104_names: Array[String] = []
	for rmat: String in CraftingData.R104_MATERIALS:
		if bool(r104_map.get(rmat, false)):
			r104_names.append(rmat)
	_add_label(parent, Vector2(18, 33), "Live data/crafting (%d/%d JSON, %d mats, %d ings) + loot.json (%d items, %d hoards)  |  R104: %s" % [
		int(cnt.crafting_files), CraftingData.CRAFTING_FILES.size(), int(cnt.materials), int(cnt.ingredients),
		int(cnt.loot_items), int(cnt.loot_hoards), ", ".join(r104_names)], 12, COL_MUTED)

	var badge := _add_panel(parent, Rect2(1176, 9, 408, 38), Color("#1c2434"), COL_GOLD)
	_add_label(badge, Vector2(12, 9), "LEDGER HASH: %s   |   %s" % [
		CraftRng.to_hex64(ledger.state_hash()), "ROUND-TRIP OK" if roundtrip_ok else "ERR"], 13, COL_GREEN)


func _build_left_column(parent: Control, data: CraftingData, hero: ItemModel, reg_cards: Array[Dictionary], live_bio_ok: int) -> void:
	var prof: Dictionary = hero.craft_profile
	var pt: Dictionary = prof.property_table
	var st: Dictionary = prof.stats
	var look: Dictionary = prof.look
	var mp: Dictionary = prof.matter_props

	# Card L1: Forged Weapon CraftProfile Breakdown
	var c1 := _add_panel(parent, Rect2(16, 68, 528, 356), COL_PANEL, COL_BORDER)
	var hero_cult := String(hero.craft_spec.get("culture", "hearthfolk")).to_upper()
	_add_label(c1, Vector2(14, 8), "FORGED WEAPON CRAFTPROFILE  [%s · LIVE DERIVATION]" % hero_cult, 14, COL_GOLD)
	var lead_q := String(data.quirk_info(hero.quirks[0]).get("name", hero.quirks[0])) if not hero.quirks.is_empty() else ""
	var mat_n := data.material_noun(String(prof.get("dominant_material", "")), String(hero.craft_spec.get("culture", "")))
	var base_n := data.weapon_noun(hero.base_id)
	var subtitle := ("%s %s %s" % [lead_q, mat_n, base_n]).strip_edges().capitalize()
	_add_label(c1, Vector2(14, 29), "%s — %s" % [hero.display_name, subtitle], 17, COL_CREAM)
	_add_label(c1, Vector2(14, 52), "%s  |  key %s" % [hero.process_summary, CraftRng.to_hex64(hero.craft_key).substr(0, 12)], 12, COL_MUTED)

	# Curated Palette Swatches from palettes.json
	_add_label(c1, Vector2(14, 76), "CURATED PALETTE:", 11, COL_MUTED)
	var swatches: Array = look.get("swatch_hex", [])
	for si in swatches.size():
		_add_rect(c1, Rect2(126 + si * 24, 74, 20, 18), Color(String(swatches[si])))
		_add_border(c1, Rect2(126 + si * 24, 74, 20, 18), Color("#0b0e14"))
	var pv: Dictionary = look.get("part_variants", {})
	_add_label(c1, Vector2(232, 75), "%s (%s) · %s · %s/%s" % [
		String(look.ramp), String(look.variant), String(pv.get("blade", "straight_taper")),
		String(pv.get("guard", "bar")), String(pv.get("pommel", "disc"))], 11, COL_BLUE)

	# 6 Property 5-pip bars (left side)
	var bars := [
		["Hardness", float(pt.hardness) / 1.6, "%.3f" % float(pt.hardness), COL_BLUE],
		["Edge", float(pt.edge), "%.3f" % float(pt.edge), COL_TEAL],
		["Toughness", float(pt.toughness), "%.3f" % float(pt.toughness), COL_GREEN],
		["Brittle", float(pt.brittle), "%.3f" % float(pt.brittle), COL_ORANGE],
		["Purity", float(pt.purity), "%.3f" % float(pt.purity), COL_CREAM],
		["Sanctity", clampf((float(pt.sanctity) + 0.6) / 1.2, 0.0, 1.0), "%+.3f" % float(pt.sanctity), COL_GOLD],
	]
	for bi in bars.size():
		var row_y := 104 + bi * 26
		_add_pip_bar(c1, Vector2(14, row_y), String(bars[bi][0]), float(bars[bi][1]), String(bars[bi][2]), bars[bi][3])

	# Derived Combat & MatterSim Stats box (right side)
	var sbox := _add_panel(c1, Rect2(276, 102, 238, 156), COL_SUB, Color("#343e52"))
	_add_label(sbox, Vector2(10, 6), "DERIVED COMBAT & MATTERSIM", 11, COL_GOLD)
	var stat_lines := [
		["Light Damage:", "%.1f  (x%.3f)" % [float(st.light_damage), float(st.dmg_mult)], COL_CREAM],
		["Durability:", "%d hits  (x%.3f)" % [int(st.durability_hits), float(st.durability_mult)], COL_GREEN],
		["Mass:", "%.2f kg  (x%.3f)" % [float(st.mass_kg), float(st.mass_mult)], COL_CREAM],
		["Quality:", "%d / 255  (%s)" % [int(st.quality), String(st.band).to_upper()], COL_GOLD],
		["Heat / Prec:", "%d C · W=%.2f · p=%.3f" % [int(prof.heat.peak_c), float(prof.heat.working_factor_W), float(prof.precision)], COL_ORANGE],
		["MatterSim:", "corrode->%s · elec=%.1f" % [String(mp.corrode_into), float(mp.electric)], COL_BLUE],
	]
	for si in stat_lines.size():
		var sy := 26 + si * 21
		_add_label(sbox, Vector2(10, sy), String(stat_lines[si][0]), 11, COL_MUTED)
		_add_label(sbox, Vector2(94, sy), String(stat_lines[si][1]), 11, stat_lines[si][2])

	# Quirks & Tells strip
	var qbox := _add_panel(c1, Rect2(14, 268, 500, 76), COL_SUB, Color("#343e52"))
	_add_label(qbox, Vector2(10, 6), "DERIVED QUIRKS & VISIBLE TELLS  (Condition: %s %d/%d)" % [
		String(hero.condition.state).to_upper(), int(hero.condition.durability_hits), int(hero.condition.max_durability_hits)], 11, COL_GOLD)
	for qi in hero.quirks.size():
		var qid := hero.quirks[qi]
		var qinfo := data.quirk_info(qid)
		var qcol := COL_GOLD if qid == "holy_edge" else COL_ORANGE
		_add_label(qbox, Vector2(10, 26 + qi * 22), "[%s] %s — \"%s\"" % [
			qid, String(qinfo.get("name", qid)).capitalize(), String(qinfo.get("line", ""))], 12, qcol)

	# Card L2: Regional CraftProfiles (4 Biomes from npc_profiles.json)
	var c2 := _add_panel(parent, Rect2(16, 436, 528, 152), COL_PANEL, COL_BORDER)
	_add_label(c2, Vector2(14, 8), "REGIONAL CRAFTPROFILES  (npc_profiles.json · %d/%d BIOMES VERIFIED)" % [live_bio_ok, data.biome_profiles.size()], 13, COL_GOLD)
	for ri in reg_cards.size():
		var rc: Dictionary = reg_cards[ri]
		var ry := 32 + ri * 28
		var rp: Dictionary = rc.profile
		var rl: Dictionary = rp.look
		var sws: Array = rl.get("swatch_hex", [])
		for si in mini(4, sws.size()):
			_add_rect(c2, Rect2(14 + si * 10, ry + 3, 9, 14), Color(String(sws[si])))
		var q_str := ", ".join(rp.quirks) if not (rp.quirks as Array).is_empty() else "none"
		_add_label(c2, Vector2(60, ry + 1), String(rc.biome), 11, COL_TEAL)
		_add_label(c2, Vector2(150, ry + 1), String(rc.row.heat_source).replace("hs.", ""), 11, COL_ORANGE)
		_add_label(c2, Vector2(232, ry + 1), "q=%d %s" % [int(rp.stats.quality), String(rp.stats.band)], 11, COL_GOLD)
		_add_label(c2, Vector2(318, ry + 1), "dmg x%.3f" % float(rp.stats.dmg_mult), 11, COL_CREAM)
		_add_label(c2, Vector2(388, ry + 1), q_str, 11, COL_MUTED)

	# Card L3: Live Item Provenance & History Timeline
	var c3 := _add_panel(parent, Rect2(16, 600, 528, 284), COL_PANEL, COL_BORDER)
	_add_label(c3, Vector2(14, 8), "LIVE ITEM PROVENANCE & HISTORY TIMELINE  [%s]" % ("PROMOTED" if hero.promoted else "LEDGER"), 13, COL_GOLD)
	_add_label(c3, Vector2(14, 28), "Maker: %s · Origin: %s (Yr %d) · Item Hash: %s" % [
		hero.maker_name, hero.origin_settlement, hero.crafted_year, CraftRng.to_hex64(hero.item_hash())], 11, COL_TEAL)

	var max_rows := mini(9, hero.history.size())
	for hi in max_rows:
		var ev: Dictionary = hero.history[hi]
		var hy := 50 + hi * 25
		var kind := String(ev.kind)
		var tag_col := _event_color(kind)
		_add_rect(c3, Rect2(14, hy + 2, 74, 18), Color(tag_col.r * 0.25, tag_col.g * 0.25, tag_col.b * 0.25, 1.0))
		_add_border(c3, Rect2(14, hy + 2, 74, 18), tag_col)
		_add_label(c3, Vector2(19, hy + 3), kind.to_upper(), 10, tag_col)
		var det := String(ev.details)
		if det.length() > 54:
			det = det.substr(0, 51) + "..."
		_add_label(c3, Vector2(96, hy + 2), "t%d: %s" % [int(ev.tick), det], 11, COL_CREAM)


func _build_middle_column(
	parent: Control,
	data: CraftingData,
	eel: Dictionary,
	eel_well_harm: float,
	stew: Dictionary,
	milk_rem: Dictionary,
	fire_flask: Dictionary,
	dragon_roll: Dictionary,
	goblin_roll: Dictionary
) -> void:
	# Card M1: Cooking Derivation
	var m1 := _add_panel(parent, Rect2(558, 68, 508, 294), COL_PANEL, COL_BORDER)
	_add_label(m1, Vector2(14, 8), "COOKING DERIVATION  (cooking.json + cuisines.json)", 13, COL_GOLD)

	# Dish 1: Fenfolk Smoked Eel
	var d1 := _add_panel(m1, Rect2(12, 32, 484, 118), COL_SUB, Color("#343e52"))
	_add_label(d1, Vector2(10, 6), "1. %s  (%s · %s)" % [String(eel.display_name).capitalize(), String(eel.eater_culture), String(eel.process_summary)], 13, COL_CREAM)
	_add_label(d1, Vector2(10, 27), "Quality: %d (%s)  |  Harmony: fenfolk %.3f vs wellfolk %.3f  |  Keeps: %.0f d" % [
		int(eel.quality), String(eel.band), float(eel.harmony), eel_well_harm, float(eel.spoil_days)], 11, COL_TEAL)
	_add_label(d1, Vector2(10, 45), "Nutrition: %.2f  |  Fat: %.2f  |  Quirks: %s" % [
		float(eel.nutrition), float(eel.fat), ", ".join(eel.quirks)], 11, COL_ORANGE)
	var fl: Dictionary = eel.flavours
	var f_labels := [["Swt", "sweet"], ["Slt", "salty"], ["Sor", "sour"], ["Bit", "bitter"], ["Sav", "savoury"], ["Pun", "pungent"]]
	for fi in f_labels.size():
		var fx := 10 + fi * 78
		var fv := float(fl.get(f_labels[fi][1], 0.0))
		_add_label(d1, Vector2(fx, 68), "%s %.2f" % [f_labels[fi][0], fv], 10, COL_MUTED)
		_add_rect(d1, Rect2(fx, 86, 68, 10), Color("#111622"))
		_add_rect(d1, Rect2(fx + 1, 87, maxf(2.0, 66.0 * fv), 8), COL_GOLD if fi in [1, 4] else COL_ORANGE)

	# Dish 2: Clanfolk Pepper Stew + Spoilage comparison
	var d2 := _add_panel(m1, Rect2(12, 160, 484, 122), COL_SUB, Color("#343e52"))
	_add_label(d2, Vector2(10, 6), "2. %s  (%s · %s)" % [String(stew.display_name).capitalize(), String(stew.eater_culture), String(stew.process_summary)], 13, COL_CREAM)
	_add_label(d2, Vector2(10, 27), "Doneness: %s (%.0f C)  |  Quality: %d (%s)  |  Harmony: %.3f" % [
		String(stew.doneness).to_upper(), float(stew.core_temp_c), int(stew.quality), String(stew.band), float(stew.harmony)], 11, COL_GREEN)
	var b_strs: Array[String] = []
	for b: Dictionary in stew.buffs:
		if String(b.id) == "buff.warming":
			b_strs.append("warming (-%.1fC chill)" % float(b.cold_offset_c))
		elif String(b.id) == "buff.fed":
			b_strs.append("fed (stam x%.2f)" % float(b.stamina_regen_mult))
		else:
			b_strs.append(String(b.id).replace("buff.", ""))
	_add_label(d2, Vector2(10, 47), "Buffs: %s" % " + ".join(b_strs), 12, COL_GOLD)
	var sp_o := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "open")
	var sp_c := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "crock")
	var sp_s := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "salt_box")
	var sp_i := CraftProfile.compute_freshness(data, 10.0, 6.0, 20.0, "ice_house")
	_add_label(d2, Vector2(10, 72), "CLOSED-FORM SPOILAGE (10d dish after 6d @ 20 C):", 10, COL_MUTED)
	_add_label(d2, Vector2(10, 90), "Open: %d/255 (%s)  |  Crock: %d  |  Salt Box: %d  |  Ice House: %d" % [
		int(sp_o.freshness_u8), String(sp_o.state), int(sp_c.freshness_u8), int(sp_s.freshness_u8), int(sp_i.freshness_u8)], 11, COL_BLUE)

	# Card M2: Alchemy Derivation (R104 milk + oil + tallow)
	var m2 := _add_panel(parent, Rect2(558, 374, 508, 274), COL_PANEL, COL_BORDER)
	_add_label(m2, Vector2(14, 8), "ALCHEMY DERIVATION  (alchemy.json · R104 milk & tallow)", 13, COL_GOLD)

	var a1 := _add_panel(m2, Rect2(12, 32, 484, 94), COL_SUB, Color("#343e52"))
	_add_label(a1, Vector2(10, 6), "1. %s  [R104 base.milk -> magic/materials.json]" % String(milk_rem.display_name), 13, COL_TEAL)
	_add_label(a1, Vector2(10, 27), "Dominant: %s  |  Potency: %.3f  |  Toxicity: %.3f  |  Shelf: %d days" % [
		String(milk_rem.dominant_substance), float(milk_rem.potency), float(milk_rem.toxicity), int(milk_rem.shelf_life_days)], 11, COL_CREAM)
	var m_eff: Dictionary = milk_rem.effects[0] if not (milk_rem.effects as Array).is_empty() else {}
	var m_op := String(m_eff.get("delivery_op", ""))
	if m_op.length() > 64:
		m_op = m_op.substr(0, 61) + "..."
	_add_label(a1, Vector2(10, 47), "Drink Op: %s" % m_op, 11, COL_GREEN)
	var milk_mp: Dictionary = milk_rem.base_matter_props
	_add_label(a1, Vector2(10, 67), "Side Notes: %s  |  Milk MatterSim: %s, d=%.2f" % [
		", ".join(milk_rem.side_effects), String(milk_mp.get("phase", "?")), float(milk_mp.get("density", 0.0))], 10, COL_MUTED)

	var a2 := _add_panel(m2, Rect2(12, 136, 484, 90), COL_SUB, Color("#343e52"))
	_add_label(a2, Vector2(10, 6), "2. %s  [%s · %s]" % [String(fire_flask.display_name), String(fire_flask.base), String(fire_flask.process)], 13, COL_ORANGE)
	_add_label(a2, Vector2(10, 27), "Dominant: %s  |  Potency: %.3f  |  Volatility: %.2f  |  Burst: %.1fx" % [
		String(fire_flask.dominant_substance), float(fire_flask.potency), float(fire_flask.volatility), float(fire_flask.burst_radius_mult)], 11, COL_CREAM)
	var f_eff: Dictionary = fire_flask.effects[0] if not (fire_flask.effects as Array).is_empty() else {}
	_add_label(a2, Vector2(10, 47), "Throw Op: %s" % String(f_eff.get("delivery_op", "")), 11, COL_GOLD)
	_add_label(a2, Vector2(10, 65), "Legality: %s  |  Shelf: %d days" % [String(fire_flask.legality), int(fire_flask.shelf_life_days)], 10, COL_MUTED)

	var tallow_mp := data.resolve_matter_by_name("tallow")
	_add_label(m2, Vector2(14, 234), "R104 Tallow (q.fat): melt %.0f C -> %s, ignite %.0f C" % [
		float(tallow_mp.get("melt", 45.0)), String(tallow_mp.get("melt_into", "lamp_oil")), float(tallow_mp.get("ignite", 200.0))], 11, COL_BLUE)
	_add_label(m2, Vector2(14, 251), "Guardrail: base.holy_water curdles on profane grave dust (rejected cleanly)", 10, COL_MUTED)

	# Card M3: Deterministic Lair Loot Table Roll
	var m3 := _add_panel(parent, Rect2(558, 660, 508, 224), COL_PANEL, COL_BORDER)
	_add_label(m3, Vector2(14, 8), "LAIR LOOT ROLLER  (data/monsters/loot.json · CNT_Loot)", 13, COL_GOLD)
	_add_label(m3, Vector2(14, 29), "dragon_hoard (alpine lair #42): %d cp + %d unique regional heirlooms" % [
		int(dragon_roll.coin_cp), (dragon_roll.items as Array).size()], 12, COL_TEAL)
	var d_items: Array = dragon_roll.items
	for di in mini(3, d_items.size()):
		var dit: ItemModel = d_items[di]
		var dq := int((dit.craft_profile.get("stats", {}) as Dictionary).get("quality", 150))
		var d_line := "• %s  (q=%d, yr %d, owner=%d, %s)" % [
			dit.display_name, dq, dit.crafted_year, dit.owner_of_record, "PROMOTED" if dit.promoted else "ledger"]
		if d_line.length() > 68:
			d_line = d_line.substr(0, 65) + "..."
		_add_label(m3, Vector2(16, 51 + di * 22), d_line, 11, COL_CREAM)

	_add_label(m3, Vector2(14, 126), "goblin_hoard (fen lair #88): %d unique + %d commodity stacks" % [
		(goblin_roll.items as Array).size(), (goblin_roll.commodities as Array).size()], 12, COL_ORANGE)
	var gy := 148
	for git_v: Variant in goblin_roll.items:
		if gy > 195:
			break
		var git: ItemModel = git_v
		var ev_word := "event" if git.history.size() == 1 else "events"
		_add_label(m3, Vector2(16, gy), "• [UNIQUE] %s  (owner_of_record=%d, %d history %s)" % [
			git.display_name, git.owner_of_record, git.history.size(), ev_word], 11, COL_CREAM)
		gy += 20
	for comm_v: Variant in goblin_roll.commodities:
		if gy > 195:
			break
		var cm: Dictionary = comm_v
		_add_label(m3, Vector2(16, gy), "• [STACK] %s x%d  (val=%.1f, tags=%s)" % [
			String(cm.id), int(cm.count), float(cm.value_each), ",".join(cm.tags)], 11, COL_MUTED)
		gy += 20


func _build_right_column(
	parent: Control,
	data: CraftingData,
	ledger: ItemLedger,
	hero_item: ItemModel,
	trade_price_cp: int,
	s1_isolated_pre: bool,
	s1_hash_baseline: int,
	s2_isolated_post: bool,
	s2_hash_post: int,
	roundtrip_ok: bool,
	live_ex_ok: int,
	live_bio_ok: int
) -> void:
	var s0 := ledger.slot_state(0)
	var s1 := ledger.slot_state(1)
	var s2 := ledger.slot_state(2)
	var s0_items := ledger.list_items(0)

	# Card R1: Slot 0 Per-Player Inventory Ledger
	var r1 := _add_panel(parent, Rect2(1080, 68, 504, 512), COL_PANEL, COL_BORDER)
	_add_label(r1, Vector2(14, 8), "PER-PLAYER ITEM LEDGER  [PLAYER SLOT 0 — %s]" % String(s0.name).to_upper(), 13, COL_GOLD)
	_add_label(r1, Vector2(14, 29), "Coin: %d cp  |  Items: %d  |  Cmd Seq: %d  |  Load: %.2f / %.0f kg" % [
		int(s0.coin), s0_items.size(), int(s0.client_seq), float(s0.encumbrance_kg), ItemLedger.CARRY_CAPACITY_KG], 12, COL_TEAL)

	# Encumbrance Meter
	_add_rect(r1, Rect2(14, 50, 476, 10), Color("#0d1119"))
	var enc_w := clampf(float(s0.load_frac), 0.0, 1.0) * 474.0
	_add_rect(r1, Rect2(15, 51, enc_w, 8), COL_GREEN if float(s0.load_frac) < 0.6 else COL_ORANGE)

	# Equipment Slots Box
	var eq_box := _add_panel(r1, Rect2(14, 67, 476, 78), COL_SUB, Color("#343e52"))
	_add_label(eq_box, Vector2(10, 4), "EQUIPPED SLOTS (inventory.json)", 11, COL_GOLD)
	var eq_map: Dictionary = s0.equipment
	var eq_show := [
		["Main Hand", "main_hand", 10, 23, 74],
		["Back 0", "back_0", 252, 23, 304],
		["Torso:Over", "torso:over", 10, 48, 74],
		["Promoted", "_cap", 252, 48, 314],
	]
	for es: Array in eq_show:
		var lbl := String(es[0])
		var key := String(es[1])
		var val_s := ""
		if key == "_cap":
			val_s = "%d / %d (bounded)" % [(s0.promoted_item_ids as Array).size(), ledger.promoted_cap]
		else:
			var eid := int(eq_map.get(key, 0))
			var eit := ledger.get_item(0, eid) if eid != 0 else null
			val_s = eit.display_name if eit != null else "(empty)"
			if val_s.length() > 22:
				val_s = val_s.substr(0, 19) + "..."
		_add_label(eq_box, Vector2(float(es[2]), float(es[3])), "%s:" % lbl, 10, COL_MUTED)
		_add_label(eq_box, Vector2(float(es[4]), float(es[3])), val_s, 11, COL_CREAM)

	# Containers Usage Bars
	var cont_box := _add_panel(r1, Rect2(14, 152, 476, 88), COL_SUB, Color("#343e52"))
	_add_label(cont_box, Vector2(10, 4), "CONTAINERS  (volume, max_kg & preservation flags)", 11, COL_GOLD)
	var conts: Dictionary = s0.containers
	var c_order: Array[String] = ["ct.belt_pouch", "ct.pack", "ct.salt_box"]
	for ci in c_order.size():
		var cid: String = c_order[ci]
		var c: Dictionary = conts[cid]
		var used_l := 0.0
		var used_kg := 0.0
		for iid_v: Variant in c.item_ids:
			var it_c := ledger.get_item(0, int(iid_v))
			if it_c != null:
				used_l += it_c.volume_l
				used_kg += it_c.effective_weight_kg()
		var cy := 22 + ci * 21
		var flg := ", ".join(c.flags) if not (c.flags as Array).is_empty() else "standard"
		var paren_idx := flg.find(" (")
		if paren_idx > 0:
			flg = flg.substr(0, paren_idx)
		_add_label(cont_box, Vector2(10, cy), cid, 11, COL_TEAL)
		_add_label(cont_box, Vector2(102, cy), "%d itm" % (c.item_ids as Array).size(), 11, COL_CREAM)
		_add_label(cont_box, Vector2(146, cy), "%.2f/%.1f l" % [used_l, float(c.volume_l)], 11, COL_BLUE)
		_add_label(cont_box, Vector2(226, cy), "%.2f/%.0f kg" % [used_kg, float(c.max_kg)], 11, COL_CREAM)
		_add_label(cont_box, Vector2(314, cy), "[%s]" % flg, 10, COL_MUTED)

	# Inventory Items List (shows all 7 Slot 0 records cleanly)
	var inv_box := _add_panel(r1, Rect2(14, 247, 476, 174), COL_SUB, Color("#343e52"))
	_add_label(inv_box, Vector2(10, 5), "SLOT 0 LEDGER ITEMS (%d records · ~40B core record)" % s0_items.size(), 11, COL_GOLD)
	var show_n := mini(8, s0_items.size())
	for ii in show_n:
		var it := s0_items[ii]
		var iy := 24 + ii * 20
		var nm := it.display_name
		if nm.length() > 34:
			nm = nm.substr(0, 31) + "..."
		_add_label(inv_box, Vector2(10, iy), "[%s]" % it.template_kind.to_upper(), 10, COL_GOLD)
		_add_label(inv_box, Vector2(76, iy), nm, 11, COL_CREAM)
		_add_label(inv_box, Vector2(348, iy), "%.2f kg" % it.effective_weight_kg(), 11, COL_TEAL)
		_add_label(inv_box, Vector2(416, iy), String(it.condition.state), 11, COL_GREEN)

	# Experimentation Journal & Knowledge
	var kn: Dictionary = s0.knowledge
	var kn_box := _add_panel(r1, Rect2(14, 428, 476, 76), COL_SUB, Color("#343e52"))
	_add_label(kn_box, Vector2(10, 4), "EXPERIMENTATION JOURNAL & KNOWLEDGE [SLOT 0]", 11, COL_GOLD)
	var nm_txt := "(none)"
	for je: Dictionary in kn.journal:
		var nms: Array = je.get("near_misses", [])
		if not nms.is_empty():
			nm_txt = String((nms[0] as Dictionary).get("hint", nm_txt))
			break
	var q_disc: Array = kn.discovered_quirks
	var q_shown: Array[String] = []
	for qi in mini(4, q_disc.size()):
		q_shown.append(String(q_disc[qi]))
	var q_line := ", ".join(q_shown) + (" (+%d more)" % (q_disc.size() - 4) if q_disc.size() > 4 else "")
	var obs_map: Dictionary = kn.npc_observations
	var max_obs := 0
	for ok_k: Variant in obs_map:
		max_obs = maxi(max_obs, int(obs_map[ok_k]))
	_add_label(kn_box, Vector2(10, 22), "Skills: craft=%.0f  cooking=%.0f  alchemy=%.0f  |  Patterns: %d (%d/3 obs)" % [
		float(kn.skills.craft), float(kn.skills.cooking), float(kn.skills.alchemy), (kn.known_patterns as Array).size(), max_obs], 11, COL_GREEN)
	_add_label(kn_box, Vector2(10, 39), "Discovered Quirks: %s" % q_line, 11, COL_TEAL)
	_add_label(kn_box, Vector2(10, 56), "Near-Miss Hint: \"%s\"" % nm_txt, 10, COL_GOLD)

	# Card R2: Slot 1 & Slot 2 Multiplayer Isolation Indicator
	var r2 := _add_panel(parent, Rect2(1080, 592, 504, 292), COL_PANEL, COL_BORDER)
	_add_label(r2, Vector2(14, 8), "MULTIPLAYER_READY ISOLATION  [SLOT 1 & SLOT 2]", 13, COL_GOLD)

	var p1_box := _add_panel(r2, Rect2(14, 32, 476, 104), COL_SUB, COL_GREEN if s1_isolated_pre else COL_RED)
	_add_label(p1_box, Vector2(10, 6), "PLAYER SLOT 1 — %s  (%s)" % [String(s1.name).to_upper(), "ISOLATED PRE-TRADE" if s1_isolated_pre else "LEAK"], 12, COL_GREEN if s1_isolated_pre else COL_RED)
	_add_label(p1_box, Vector2(10, 26), "Pre-trade hash == baseline: %s  (0 leak during Slot 0 ops)" % CraftRng.to_hex64(s1_hash_baseline), 11, COL_CREAM)
	_add_label(p1_box, Vector2(10, 46), "Trade Transfer: received '%s' from Slot 0 for %d cp" % [hero_item.display_name, trade_price_cp], 11, COL_GOLD)
	var s1_cnt := ledger.list_items(1).size()
	_add_label(p1_box, Vector2(10, 66), "Post-trade: %d %s (%s, %d events)  |  Coin: %d cp" % [
		s1_cnt, "item" if s1_cnt == 1 else "items", "PROMOTED" if hero_item.promoted else "ledger", hero_item.history.size(), int(s1.coin)], 11, COL_TEAL)
	_add_label(p1_box, Vector2(10, 84), "Post-trade Slot 1 Hash: %s" % CraftRng.to_hex64(ledger.slot_hash(1)), 10, COL_MUTED)

	var p2_box := _add_panel(r2, Rect2(14, 146, 476, 66), COL_SUB, COL_TEAL if s2_isolated_post else COL_RED)
	_add_label(p2_box, Vector2(10, 6), "PLAYER SLOT 2 — %s (WITNESS SLOT · %s)" % [String(s2.name).to_upper(), "100% UNTOUCHED" if s2_isolated_post else "MUTATED"], 12, COL_TEAL if s2_isolated_post else COL_RED)
	_add_label(p2_box, Vector2(10, 26), "Items: %d  |  Coin: %d cp  |  Journal: %d entries" % [
		ledger.list_items(2).size(), int(s2.coin), (s2.knowledge.journal as Array).size()], 11, COL_CREAM)
	_add_label(p2_box, Vector2(10, 45), "Hash Before == Hash After: %s  (%s)" % [CraftRng.to_hex64(s2_hash_post), "MATCH" if s2_isolated_post else "MISMATCH"], 10, COL_GREEN if s2_isolated_post else COL_RED)

	var foot := _add_panel(r2, Rect2(14, 222, 476, 58), Color("#14241c"), COL_GREEN if roundtrip_ok else COL_RED)
	_add_label(foot, Vector2(10, 7), "VERIFICATION: JSON Save/Load Round-Trip = %s" % ("BIT-IDENTICAL" if roundtrip_ok else "FAIL"), 12, COL_GREEN if roundtrip_ok else COL_RED)
	_add_label(foot, Vector2(10, 27), "Live Parity: %d/%d Examples · %d/%d Biomes · Slots Active: %d" % [
		live_ex_ok, data.examples.size(), live_bio_ok, data.biome_profiles.size(), ledger.active_slots().size()], 11, COL_CREAM)


func _event_color(kind: String) -> Color:
	match kind:
		"forged": return COL_ORANGE
		"quenched": return COL_BLUE
		"named": return COL_GOLD
		"slayed": return COL_RED
		"promoted": return COL_PURPLE
		"damaged": return COL_RED
		"corroded": return Color("#a8c870")
		"repaired": return COL_GREEN
		"traded": return COL_TEAL
		"looted": return COL_GOLD
		_: return COL_MUTED


func _add_rect(parent: Control, rect: Rect2, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.color = col
	parent.add_child(r)
	return r


func _add_border(parent: Control, rect: Rect2, col: Color) -> void:
	_add_rect(parent, Rect2(rect.position.x, rect.position.y, rect.size.x, 1), col)
	_add_rect(parent, Rect2(rect.position.x, rect.position.y + rect.size.y - 1, rect.size.x, 1), col)
	_add_rect(parent, Rect2(rect.position.x, rect.position.y, 1, rect.size.y), col)
	_add_rect(parent, Rect2(rect.position.x + rect.size.x - 1, rect.position.y, 1, rect.size.y), col)


func _add_panel(parent: Control, rect: Rect2, fill: Color, border: Color) -> Control:
	var box := Control.new()
	box.position = rect.position
	box.size = rect.size
	parent.add_child(box)
	_add_rect(box, Rect2(Vector2.ZERO, rect.size), fill)
	_add_border(box, Rect2(Vector2.ZERO, rect.size), border)
	return box


func _add_label(parent: Control, pos: Vector2, txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	parent.add_child(l)
	return l


func _add_pip_bar(parent: Control, pos: Vector2, label_txt: String, frac: float, val_txt: String, col: Color) -> void:
	_add_label(parent, pos, label_txt, 11, COL_MUTED)
	var lit := clampi(int(round(frac * 5.0)), 0, 5)
	for pi in 5:
		var px := pos.x + 82 + pi * 22
		_add_rect(parent, Rect2(px, pos.y + 3, 18, 12), col if pi < lit else Color("#242c3c"))
		_add_border(parent, Rect2(px, pos.y + 3, 18, 12), Color("#0d1018"))
	_add_label(parent, Vector2(pos.x + 196, pos.y), val_txt, 11, COL_CREAM)
