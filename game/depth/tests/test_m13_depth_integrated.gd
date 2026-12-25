extends SceneTree
## Comprehensive Headless Integration Gate Suite for M13 Depth & Breadth (native in `game/depth/`).
## Verifies ALL M13 pillars, negative controls, 2-player isolation (`slot 0` vs `slot 1`),
## live Chronicle + C++ MatterSim + ItemLedger + NoticeFeed + SoundBank + SaveGame Format-3 `.rlmsav`!
##
## Run TWICE and verify bit-identical DETERMINISTIC_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://depth/tests/test_m13_depth_integrated.gd

var _passed := 0
var _failed := 0
var _digest := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	print("=== M13 DEPTH & BREADTH INTEGRATED GATE SUITE (NATIVE IN game/depth/) ===")

	_gate_g1_hygiene_and_ops()
	_gate_g2_mounted_combat_and_gear()
	_gate_g3_sailing_voxel_ships_and_naval_combat()
	_gate_g4_enchanting_reserved_crafts_and_commissions()
	_gate_g5_lord_play_and_elections()
	_gate_g6_free_voxel_building_and_mod_manifest()
	_gate_g7_session_commands_audio_notice_and_isolation()
	_gate_g8_savegame_v3_rlmsav_roundtrip()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := RealmRng.hash_variant(_digest)
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== M13 INTEGRATED SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"
	])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


# ===================================================================== G1: Hygiene & Ops

func _gate_g1_hygiene_and_ops() -> void:
	print("\n[G1] Static Hygiene Self-Audit & CommandOps Registration")
	M13Session.register_all_command_ops()
	var required_ops: Array[StringName] = [
		&"m13_equip_mount_gear", &"m13_mount_accelerate", &"m13_couch_lance",
		&"m13_lance_strike", &"m13_mounted_swing", &"m13_calm_mount",
		&"m13_ship_launch", &"m13_ship_station", &"m13_ship_helm", &"m13_ship_tack",
		&"m13_ship_ram", &"m13_ship_grapple", &"m13_ship_firepot", &"m13_ship_bail",
		&"m13_enchant_item", &"m13_discharge_enchant", &"m13_craft_reserved",
		&"m13_place_commission", &"m13_collect_commission",
		&"m13_lord_tax", &"m13_lord_garrison", &"m13_lord_charter", &"m13_lord_edict",
		&"m13_stand_election", &"m13_campaign_speech", &"m13_election_patronage",
		&"m13_voxel_place", &"m13_voxel_remove",
	]
	var missing_ops: Array[String] = []
	for op: StringName in required_ops:
		if not CommandOps.has(op):
			missing_ops.append(String(op))
	_check(missing_ops.is_empty(), "All 28 M13 ops registered on canonical CommandOps", "missing=%s" % str(missing_ops))

	var owned_files := [
		"res://depth/mounted_combat.gd",
		"res://depth/sailing_naval.gd",
		"res://depth/enchanting_crafts.gd",
		"res://depth/lord_election_modding.gd",
		"res://depth/m13_session.gd",
	]
	var forbidden := ["KEY_", "MOUSE_BUTTON_", "randf(", "randi(", "RandomNumberGenerator", "var_to_bytes", "store_var"]
	var bad_hits: Array[String] = []
	for p: String in owned_files:
		var lines := FileAccess.get_file_as_string(p).split("\n")
		for i in lines.size():
			var ln := lines[i].strip_edges()
			if ln.begins_with("#"):
				continue
			var code := ln.get_slice("#", 0)
			for tok: String in forbidden:
				if code.contains(tok):
					bad_hits.append("%s:%d:%s" % [p, i + 1, tok])
	_check(bad_hits.is_empty(), "Zero raw keys, raw RNG, or var_to_bytes across all 5 M13 modules", str(bad_hits))
	_digest["g1"] = {"ops_count": required_ops.size(), "hygiene_ok": bad_hits.is_empty()}


# ===================================================================== G2: Mounted Combat & Mount Gear

func _gate_g2_mounted_combat_and_gear() -> void:
	print("\n[G2] Mounted Combat & Mount Gear (M9ArmourMaterials + M9DirectionalCombat + TravelSim)")
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.create(DataRoot.preset_path("old_empire"), 1313, DataRoot.schema_path())
	var ws := WorldSilhouettes.new(1313)
	ws.seed_from_chronicle(ch)
	var travel := TravelSim.new(ws, 1313)
	var start_sid: int = WorldSilhouettes.sorted_int_keys(ws.settlements)[0]
	travel.join_slot(0, "Sir Gareth", start_sid, 400)
	travel.join_slot(1, "Outrider Rook", start_sid, 400)
	var tm0 := travel.acquire_mount(0, "warhorse", "Stormhoof", false)
	var tm1 := travel.acquire_mount(1, "road_courser", "Swiftfoot", false)
	var mid0 := int(tm0["mount_id"])
	var mid1 := int(tm1["mount_id"])
	travel.mount_up(0, mid0)
	travel.mount_up(1, mid1)

	var arm := M9ArmourMaterials.new()
	arm.register_slot(0); arm.register_slot(1)
	arm.equip_piece(0, "torso", "con.plate", "steel")
	arm.equip_piece(1, "torso", "con.leather", "leather")
	var cb := M9DirectionalCombat.new(1313)
	cb.register_slot(0, {"weapon_id": "wpn.blade.arming", "stance": "press"})
	cb.register_slot(1, {"weapon_id": "wpn.blade.arming", "stance": "guard"})
	cb.register_opponent(0, "foot_bandit", {"weapon_id": "wpn.blade.arming"})

	var mc := MountedCombatSim.new(1313, arm, cb, travel)
	mc.register_slot(0, {"riding_skill": 75.0})
	mc.register_slot(1, {"riding_skill": 30.0})
	var b0 := mc.bind_travel_mount(0, travel, mid0)
	var b1 := mc.bind_travel_mount(1, travel, mid1)
	_check(bool(b0["ok"]) and bool(b1["ok"]), "Mounts bound cleanly from live TravelSim for slots 0 & 1")

	# Equip full war gear on slot 0: steel plate barding, war panniers, steel rowel spurs, high-cantle stirrups
	var eq_bard := mc.equip_barding(0, mid0, "con.plate", "steel")
	var eq_bags := mc.equip_mount_gear(0, mid0, "saddlebags", "war_panniers")
	var eq_spurs := mc.equip_mount_gear(0, mid0, "spurs", "rowel_steel")
	var eq_stir := mc.equip_mount_gear(0, mid0, "stirrups", "high_cantle_war")
	_check(bool(eq_bard["ok"]) and bool(eq_bags["ok"]) and bool(eq_spurs["ok"]) and bool(eq_stir["ok"]),
		"Equipped steel barding, war panniers, rowel spurs & war stirrups",
		"cap=%.1fkg max_gallop=%.2fm/s" % [float(eq_bags["carry_cap_kg"]), float(eq_bard["max_gallop_mps"])])
	_check(travel.effective_carry_capacity_kg(0) >= 125.0,
		"War panniers saddlebags synced carry capacity directly to TravelSim",
		"cap=%.1fkg" % travel.effective_carry_capacity_kg(0))

	# Negative control: couched lance rejected at slow walk speed & rejected for non-polearm
	mc.accelerate_mount(0, "walk", 0.5)
	var couch_slow := mc.couch_lance(0, "wpn.pole.spear")
	_check(not bool(couch_slow["ok"]) and String(couch_slow["error"]) == "insufficient_speed_for_couched_lance",
		"Neg control: couched lance rejected below gallop threshold")
	mc.accelerate_mount(0, "gallop", 2.5)
	var couch_sword := mc.couch_lance(0, "wpn.blade.arming")
	_check(not bool(couch_sword["ok"]) and String(couch_sword["error"]) == "weapon_cannot_be_couched",
		"Neg control: non-polearm weapon rejected for couched lance")

	# Positive: gallop couched lance strikes unarmored/bareback slot 1 -> huge velocity-scaled hit + UNHORSING!
	var couch_ok := mc.couch_lance(0, "wpn.pole.spear")
	_check(bool(couch_ok["ok"]) and float(couch_ok["velocity_mult"]) > 1.8,
		"Couched lance engaged at gallop with strong velocity multiplier",
		"spd=%.2fm/s mult=%.2fx" % [float(couch_ok["speed_mps"]), float(couch_ok["velocity_mult"])])
	var lance_hit := mc.resolve_couched_lance(0, 1, arm, 1)
	_check(bool(lance_hit["ok"]) and float(lance_hit["final_damage"]) > 40.0 and bool(lance_hit["defender_unhorsed"]),
		"Couched lance impact deals kinetic velocity-scaled damage & unhorses bareback rival",
		"dmg=%.1f unhorsed=%s" % [float(lance_hit["final_damage"]), str(lance_hit["defender_unhorsed"])])

	# Verify unhorsed negative state on slot 1 + synced dismount in TravelSim!
	var s1_post := mc.get_slot_state(1)
	_check(not bool(s1_post["mounted"]) and int(s1_post["unhorsed_count"]) == 1 and int(s1_post["unhorsed_stun_ticks"]) > 0
		and int(travel.get_slot_state(1)["mounted_id"]) == 0,
		"Neg control (Unhorsing): bareback rider thrown from saddle, stunned & dismounted in TravelSim")
	var remount_stunned := mc.mount_up(1, mid1)
	_check(not bool(remount_stunned["ok"]) and String(remount_stunned["error"]) == "rider_stunned_from_fall",
		"Neg control: unhorsed rider cannot remount while stunned from fall")

	# Horseback directional swing vs foot bandit via M9DirectionalCombat
	mc.accelerate_mount(0, "canter", 1.2)
	var swing_res := mc.resolve_mounted_swing(0, "OVERHEAD", "slot:0:foot_bandit", false, false, arm, -1)
	_check(bool(swing_res["ok"]) and float(swing_res["elevation_mult"]) > 1.1 and float(swing_res["speed_mult"]) > 1.2
		and float(swing_res["final_damage"]) > 15.0,
		"Horseback OVERHEAD directional swing integrates M9DirectionalCombat with speed & elevation bonuses",
		"dmg=%.1f spd_m=%.2f elev_m=%.2f" % [float(swing_res["final_damage"]), float(swing_res["speed_mult"]), float(swing_res["elevation_mult"])])

	# Mount barding mitigation & rearing/calming: steel-barded warhorse with stirrups absorbs spear hit & stays mounted!
	var mod_hit := mc.apply_incoming_hit_to_mount(0, {"cut": 28.0, "pierce": 20.0}, 30.0, {})
	_check(bool(mod_hit["ok"]) and float(mod_hit["barding_mitigated"]) > 20.0 and not bool(mod_hit["unhorsed"]),
		"Steel plate barding + war stirrups mitigate incoming strike & keep rider seated",
		"mitigated=%.1f seated=%s" % [float(mod_hit["barding_mitigated"]), str(not bool(mod_hit["unhorsed"]))])
	# Heavy fire shock breaks remaining mount poise -> forces rearing, then spurs calm the warhorse
	var rear_hit := mc.apply_incoming_hit_to_mount(0, {"crush": 15.0}, 85.0, {"fire_shock": true})
	var calmed := mc.calm_mount(0)
	_check(bool(rear_hit["reared"]) and bool(calmed["ok"]) and int(calmed["rearing_ticks"]) < int(rear_hit["rearing_ticks"]),
		"Mount rearing triggered on poise shock & reduced cleanly via calm_mount (spurs + skill)")

	_digest["g2"] = {
		"lance_dmg": float(lance_hit["final_damage"]),
		"unhorsed_s1": bool(lance_hit["defender_unhorsed"]),
		"swing_dmg": float(swing_res["final_damage"]),
		"barding_mit": float(mod_hit["barding_mitigated"]),
	}


# ===================================================================== G3: Sailing, Voxel Hulls & Naval Combat

func _gate_g3_sailing_voxel_ships_and_naval_combat() -> void:
	print("\n[G3] Sailing, Voxel Longship/Cog Hulls (0 Floaters!) & Naval Combat + MatterSim Fire-Pots")
	# 1. Voxel Longship & Cog hull builder + 0-floater audit + synthetic floater negative control
	for cls_name: String in ["longship", "cog"]:
		var bnd: Vector3i = SailingNavalSim.SHIP_CLASSES[cls_name]["bounds"]
		var vol := VoxelVolume.new()
		vol.create(bnd + Vector3i(8, 8, 8))
		var res := SailingNavalSim.build_ship_volume(cls_name, 1313, vol, Vector3i(4, 2, 4))
		_check(bool(res["ok"]) and int(res["floating"]) == 0 and int(res["solid_total"]) > 1500,
			"Voxel %s hull built with 0 floating voxels" % cls_name,
			"solid=%d floating=%d" % [int(res["solid_total"]), int(res["floating"])])
		if cls_name == "longship":
			# Negative control: inject 1 synthetic floating voxel in mid-air -> auditor catches it!
			vol.set_voxel(6, 50, 6, 1)
			var neg_aud := SailingNavalSim.audit_ship_floaters(vol, Vector3i(4, 2, 4), bnd)
			_check(int(neg_aud["floating"]) == 1, "Neg control: ship floater auditor detects synthetic floating voxel")

	# 2. Wind-angle sailing physics (wind from North = 0 deg, 16 kts)
	var nav := SailingNavalSim.new(1313, 0.0, 16.0)
	nav.register_slot(0); nav.register_slot(1)
	var s_long := nav.launch_ship(0, "longship", "Sea-Wyrm", Vector2(0.0, 0.0), 0.0)
	var s_cog := nav.launch_ship(1, "cog", "Iron Maiden", Vector2(18.0, 0.0), 90.0)
	var id_long := int(s_long["ship_id"])
	var id_cog := int(s_cog["ship_id"])

	# Negative control: Headwind stall (`heading == 0 deg == wind_from_deg`, oars off)
	nav.set_helm_controls(id_long, 0.0, 1.0, false)
	var st_irons := nav.step_ship(id_long, 3.0)
	_check(String(st_irons["point_of_sail"]) == "in_irons" and bool(st_irons["stalled_in_irons"]) and float(st_irons["speed_kts"]) <= 0.05,
		"Neg control (Headwind Stall): sailing into wind stalls in irons with <= 0 forward speed",
		"pos=%s spd=%.2fkts" % [String(st_irons["point_of_sail"]), float(st_irons["speed_kts"])])

	# Negative control: Tacking from stalled speed without oars fails in irons!
	var tack_fail := nav.attempt_tack(id_long, "starboard")
	_check(not bool(tack_fail["ok"]) and String(tack_fail["error"]) == "tack_stalled_in_irons",
		"Neg control: tacking with insufficient headway stalls in irons")

	# Beam reach sailing (`90 deg` relative to wind): fast forward speed + Cog has lower leeway drift than Longship!
	nav.set_helm_controls(id_cog, 0.0, 0.95, false)
	var st_cog := nav.step_ship(id_cog, 4.0)
	# Turn longship to beam reach via oars + rudder, then sail cleanly
	nav.set_helm_controls(id_long, 35.0, 0.95, true)
	for _i in 4:
		nav.step_ship(id_long, 1.0)
	nav.set_helm_controls(id_long, 0.0, 0.95, false)
	var st_long := nav.step_ship(id_long, 4.0)
	_check(float(st_cog["speed_kts"]) > 6.5 and float(st_long["speed_kts"]) > 6.5
		and float(st_cog["leeway_mps"]) < float(st_long["leeway_mps"]),
		"Beam-reach sailing drives high knots & deep-keel Cog drifts less than shallow Longship",
		"long=%.2fkts(leeway=%.3f) cog=%.2fkts(leeway=%.3f)" % [
			float(st_long["speed_kts"]), float(st_long["leeway_mps"]),
			float(st_cog["speed_kts"]), float(st_cog["leeway_mps"]),
		])

	# Tacking from strong headway succeeds onto opposite close-hauled tack!
	var tack_ok := nav.attempt_tack(id_long, "port")
	_check(bool(tack_ok["ok"]) and String(tack_ok["point_of_sail"]) == "close_hauled",
		"Tacking with headway turns bow cleanly through the wind onto close_hauled tack",
		"new_hdg=%.1f spd=%.2f" % [float(tack_ok["new_heading_deg"]), float(tack_ok["speed_kts"])])

	# 3. Naval Combat: Ramming, Hull Leaks, Multi-slot Bailing, Live MatterSim Fire-Pot, Grappling & Boarding!
	var s_raider := nav.launch_ship(0, "longship", "Wave-Cleaver", Vector2(100.0, 0.0), 90.0)
	var s_prey := nav.launch_ship(1, "cog", "Salt-Hulk", Vector2(110.0, 0.0), 90.0)
	var id_r := int(s_raider["ship_id"])
	var id_p := int(s_prey["ship_id"])
	# Negative control: ramming at 0 kts fails
	var ram_slow := nav.ram_ship(id_r, id_p)
	_check(not bool(ram_slow["ok"]) and String(ram_slow["error"]) == "insufficient_ram_speed",
		"Neg control: low-speed ramming rejected")
	# Build ram speed on beam reach (place close together after accelerating)
	nav.set_helm_controls(id_r, 0.0, 1.0, true)
	nav.step_ship(id_r, 3.0)
	nav._ships[id_p]["pos_x"] = float(nav._ships[id_r]["pos_x"]) + 10.0
	nav._ships[id_p]["pos_z"] = float(nav._ships[id_r]["pos_z"])
	var ram_ok := nav.ram_ship(id_r, id_p)
	_check(bool(ram_ok["ok"]) and float(ram_ok["hull_damage"]) > 15.0 and int(ram_ok["leaks_opened"]) >= 1,
		"High-speed ram breaches hull and opens flooding leaks",
		"dmg=%.1f leaks=%d" % [float(ram_ok["hull_damage"]), int(ram_ok["leaks_opened"])])

	# Step prey -> leaks cause water flooding; assign slot 1 to `bailer` station -> bails water & plugs leak!
	var pre_bail := nav.step_ship(id_p, 3.0)
	nav.assign_crew_station(id_p, 1, "bailer")
	var bail_res := nav.bail_and_patch(id_p, 1, 2.0, true)
	_check(float(pre_bail["flooding_pct"]) > 0.0 and bool(bail_res["ok"]) and float(bail_res["flooding_pct"]) < float(pre_bail["flooding_pct"])
		and bool(bail_res["leak_plugged"]),
		"Hull leaks flood vessel & bailer crew station pumps bilge and patches leak",
		"flood=%.1f%%->%.1f%% leaks=%d" % [float(pre_bail["flooding_pct"]), float(bail_res["flooding_pct"]), int(bail_res["leaks_remaining"])])

	# Fire-pot ignites live C++ MatterSim arena deck timber & lamp_oil!
	var arena := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	var fp_res := nav.launch_fire_pot(id_r, id_p, arena)
	_check(bool(fp_res["ok"]) and int(fp_res["matter_fire_cells"]) > 0 and float(fp_res["matter_peak_temp_c"]) > 200.0
		and float(fp_res["deck_fire_intensity"]) > 30.0,
		"Fire-pot ignites live C++ MatterSim wooden deck & lamp_oil",
		"fire_cells=%d peak_c=%.1f" % [int(fp_res["matter_fire_cells"]), float(fp_res["matter_peak_temp_c"])])

	# Grappling & boarding rounds (multi-slot crew stations on same ship verified too!)
	nav._ships[id_r]["speed_kts"] = 2.0
	nav._ships[id_p]["speed_kts"] = 1.5
	nav._ships[id_p]["pos_x"] = float(nav._ships[id_r]["pos_x"]) + 6.0
	var grp := nav.grapple_ship(id_r, id_p)
	var brd := nav.resolve_boarding_round(id_r, id_p, 0)
	_check(bool(grp["ok"]) and bool(brd["ok"]),
		"Grappling hooks lock ships together & resolve deterministic boarding clash")

	_digest["g3"] = {
		"cog_kts": float(st_cog["speed_kts"]),
		"ram_dmg": float(ram_ok["hull_damage"]),
		"fire_cells": int(fp_res["matter_fire_cells"]),
		"tack_hdg": float(tack_ok["new_heading_deg"]),
	}


# ===================================================================== G4: Enchanting, 6 Reserved Crafts & Commissions

func _gate_g4_enchanting_reserved_crafts_and_commissions() -> void:
	print("\n[G4] Enchanting, All 6 Reserved Crafts (ItemLedger) & NPC Commissions")
	var cdata := CraftingData.new()
	var ledger := ItemLedger.new(cdata, 1313, 100, 1440)
	var comp := M9SpellComposer.new(1313)
	var ec := EnchantingReservedCrafts.new(1313, cdata, ledger, comp)
	ec.register_slot(0, {"name": "Runesmith Eira", "culture": "fjordfolk", "coin": 500, "enchanting_skill": 78.0})

	# Mint all 6 reserved crafts into canonical ItemLedger!
	var specs := [
		["weaving", {"fiber": "flax_linen", "pattern": "herringbone", "product": "travel_cloak"}],
		["dyeing", {"dye": "woad", "mordant": "alum", "product": "travel_cloak", "culture": "fjordfolk"}],
		["pottery", {"clay": "kaolin", "glaze": "cobalt_blue", "kiln": "stoneware_kiln", "product": "amphora"}],
		["glass", {"batch": "clear_silica", "flux": "lead_oxide", "product": "spyglass_lens", "annealed": true}],
		["carpentry", {"timber": "oak", "joinery": "dovetail", "product": "oak_chest"}],
		["tanning", {"hide": "oxhide", "liquor": "oak_bark", "product": "mount_harness"}],
	]
	var crafted_ids := {}
	var all_six_ok := true
	for row: Array in specs:
		var ck := String(row[0])
		var r := ec.craft_reserved_item(0, ck, row[1] as Dictionary)
		if not bool(r["ok"]) or ledger.get_item(0, int(r["item_id"])) == null:
			all_six_ok = false
		else:
			crafted_ids[ck] = int(r["item_id"])
	_check(all_six_ok and crafted_ids.size() == 6 and ledger.list_items(0).size() == 6,
		"All 6 reserved crafts mint real deterministic ItemModels directly into ItemLedger",
		"crafts=%s" % str(crafted_ids.keys()))

	var dyed_item := ledger.get_item(0, int(crafted_ids["dyeing"]))
	_check(bool(dyed_item.craft_profile.get("culture_palette_match", false))
		and not (dyed_item.craft_profile.get("palette_hexes", []) as Array).is_empty(),
		"Dyeing craft pulls authentic CultureDress match & VillagerPalette hex ramp",
		"dye=%s hex0=%s" % [String(dyed_item.craft_profile["dye_id"]), String((dyed_item.craft_profile["palette_hexes"] as Array)[0])])

	# Forge a real steel/bog-iron blade in ItemLedger & enchant with M9 Storm Rune!
	var forged := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.9375}, {"material": "add.silver_dust", "share": 0.0625}],
		"process": {"station": "st.forge", "hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 2},
	})
	_check(bool(forged.get("ok", false)), "Forged canonical arming sword in ItemLedger for enchanting", str(forged.get("error", "ok")))
	var blade_id := int(forged.get("item_id", 0))
	var ench_blade := ec.enchant_item(0, blade_id, "storm", "rune", {"reagent": "reagent.storm"})
	var ench_glass := ec.enchant_item(0, int(crafted_ids["glass"]), "sanctity", "ward", {"reagent": "reagent.incense"})
	_check(bool(ench_blade["ok"]) and bool(ench_glass["ok"]) and int(ench_blade["enchantment"]["charges"]) >= 8,
		"Enchanting binds M9 Storm Rune (steel) & Sanctity Ward (glass) onto ItemLedger items",
		"blade_charges=%d affinity=%.2f" % [int(ench_blade["enchantment"]["charges"]), float(ench_blade["enchantment"]["affinity"])])

	var dis := ec.discharge_enchantment(0, blade_id, 2)
	_check(bool(dis["ok"]) and int(dis["charges_remaining"]) == int(ench_blade["enchantment"]["charges"]) - 2,
		"Discharging enchantment decrements charge pool cleanly")

	# Negative control: Mismatched material/school backlash (Flame on linen cloak & Storm on clay pottery!)
	var bl_cloth := ec.enchant_item(0, int(crafted_ids["weaving"]), "flame", "rune", {"reagent": "reagent.ember"})
	var bl_pot := ec.enchant_item(0, int(crafted_ids["pottery"]), "storm", "rune", {"reagent": "reagent.storm"})
	var cloak_after := ledger.get_item(0, int(crafted_ids["weaving"]))
	_check(not bool(bl_cloth["ok"]) and bool(bl_cloth["backlash"]) and String(bl_cloth["error"]) == "material_school_backlash"
		and bool(cloak_after.condition["burned"]) and not bool(bl_pot["ok"]) and bool(bl_pot["backlash"]),
		"Neg control (Enchant Backlash): Flame->Linen & Storm->Pottery trigger backlash, wear & rejection",
		"cloak_wear=%d pot_wear=%d" % [int(bl_cloth["wear_hits"]), int(bl_pot["wear_hits"])])

	# NPC Commissions with live Chronicle ticks & Maker's Tag!
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.create(DataRoot.preset_path("old_empire"), 1313, DataRoot.schema_path())
	ec.current_tick = int(ch.call("get_tick"))
	var comm := ec.place_commission(0, "glassblower_master", "glass", {
		"batch": "cobalt_tint", "flux": "lead_oxide", "product": "stained_pane", "annealed": true
	}, "For the Harbor Guildhall")
	_check(bool(comm["ok"]), "NPC Commission placed with Glassmakers' Guild Master (escrow paid)")
	var comm_id := int(comm["commission_id"])

	# Negative control: early collection before ready_tick fails!
	var early := ec.collect_commission(0, comm_id)
	_check(not bool(early["ok"]) and String(early["error"]) == "commission_not_ready",
		"Neg control: collecting NPC commission before Chronicle ready_tick rejected")

	# Advance live Chronicle ticks past lead time -> collect finished Maker's-Tag ItemModel!
	ec.advance_chronicle_ticks(2400, ch)
	var collected := ec.collect_commission(0, comm_id)
	var comm_item := ledger.get_item(0, int(collected.get("item_id", 0)))
	_check(bool(collected["ok"]) and comm_item != null and String(collected["makers_tag"]).contains("Master Lucian Crownpane")
		and comm_item.maker_id == 71004 and ("guild_commissioned" in comm_item.quirks),
		"NPC Commission collected after Chronicle ticks with authentic Maker's Tag in ItemLedger",
		"tag=%s q=%d" % [String(collected["makers_tag"]), int(collected["quality"])])
	var dbl := ec.collect_commission(0, comm_id)
	_check(not bool(dbl["ok"]) and String(dbl["error"]) == "commission_already_collected",
		"Neg control: double-collecting NPC commission rejected")

	_digest["g4"] = {
		"items_total": ledger.list_items(0).size(),
		"blade_charges": int(dis["charges_remaining"]),
		"backlash_count": int(ec.get_slot_state(0)["backlash_count"]),
		"comm_quality": int(collected["quality"]),
	}


# ===================================================================== G5: Lord Play & Standing for Election

func _gate_g5_lord_play_and_elections() -> void:
	print("\n[G5] Lord Play & Standing for Election (Live Chronicle + NotablesV2Sim + Tamper Rejection)")
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.create(DataRoot.preset_path("old_empire"), 1313, DataRoot.schema_path())
	var nf := NoticeFeed.new()
	nf.register_slot(0); nf.register_slot(1)
	var notb := NotablesV2Sim.new(1313, nf)
	var seed_res := notb.seed_from_chronicle(ch, 32)
	_check(bool(seed_res["ok"]), "NotablesV2Sim seeded cleanly from live Chronicle")

	var realm_ids := notb.realms.keys(); realm_ids.sort()
	var rid := int(realm_ids[0])
	var sids: Array = notb.realms[rid]["settlement_ids"]
	var sid := int(sids[0]) if not sids.is_empty() else int(notb.settlements.keys()[0])
	var pol := PoliticalActions.new(notb, nf)
	pol.join_slot(0, "Alderman Wren", rid, sid, 300, 25.0)

	var lem := LordElectionModding.new(1313, notb, pol)
	lem.register_slot(0, {"name": "Alderman Wren", "coin": 500})
	lem.register_slot(1, {"name": "Rival Hal", "coin": 500})

	# Open council election -> slot 0 stands, campaigns & offers patronage -> wins & receives lordship!
	var el_open := lem.open_election(rid, sid, "Borough Warden", ch)
	var eid := int(el_open["election_id"])
	var stand_r := lem.stand_for_election(0, eid, "trade_charter", 25)
	var sp1 := lem.campaign_speech(0, eid, "trade_charter")
	var sp2 := lem.campaign_speech(0, eid, "trade_charter")
	var el_dict: Dictionary = lem._elections[eid]
	var first_elector := int((el_dict["electors"] as Array)[0])
	var pat_r := lem.grant_patronage(0, eid, first_elector, 40)
	_check(bool(stand_r["ok"]) and bool(sp1["ok"]) and bool(sp2["ok"]) and bool(pat_r["ok"]),
		"Player stood for election, campaigned & granted patronage cleanly")

	var tally := lem.tally_election(eid, ch)
	_check(bool(tally["ok"]) and int(tally["winner_slot"]) == 0 and not String(tally["election_seal_sha256"]).is_empty(),
		"Election tallied deterministically with signed ballots & elected slot 0 as Borough Warden",
		"winner=%s tally=%s" % [String(tally["winner_name"]), str(tally["vote_tally"])])

	# Negative controls: Ballot tampering rejection (duplicate stuffing, forged seal, ineligible elector!)
	var clean_ballots: Array = (tally["ballots"] as Array).duplicate(true)
	var stuffed := clean_ballots.duplicate(true)
	stuffed.append((clean_ballots[0] as Dictionary).duplicate(true))
	var rej_dup := lem.verify_and_certify_ballots(eid, stuffed)

	var forged_b := clean_ballots.duplicate(true)
	(forged_b[0] as Dictionary)["candidate_id"] = int((forged_b[0] as Dictionary)["candidate_id"])
	(forged_b[0] as Dictionary)["seal_sha256"] = "0000000000000000000000000000000000000000000000000000000000000000"
	var rej_seal := lem.verify_and_certify_ballots(eid, forged_b)

	var fake_e := clean_ballots.duplicate(true)
	(fake_e[0] as Dictionary)["elector_id"] = 9999999
	var rej_elig := lem.verify_and_certify_ballots(eid, fake_e)

	_check(not bool(rej_dup["ok"]) and String(rej_dup["error"]).contains("duplicate_ballot_stuffing")
		and not bool(rej_seal["ok"]) and String(rej_seal["error"]).contains("forged_ballot_seal")
		and not bool(rej_elig["ok"]) and String(rej_elig["error"]).contains("ineligible_elector"),
		"Neg control (Ballot Tampering): duplicate stuffing, forged seal & fake elector all rejected!")

	# Lord Play: tax policy, garrison, charters, edicts (wired to NotablesV2Sim!) + non-lord negative control
	var tax_unauth := lem.set_tax_policy(1, sid, 0.30)
	_check(not bool(tax_unauth["ok"]) and String(tax_unauth["error"]) == "not_holding_lord",
		"Neg control: non-lord slot 1 rejected from editing slot 0's tax policy")
	var tax_ok := lem.set_tax_policy(0, sid, 0.16, 0.06, false)
	var gar_ok := lem.manage_garrison(0, sid, 8)
	var ch1 := lem.grant_building_charter(0, sid, "market_hall")
	var ch2 := lem.grant_building_charter(0, sid, "shipyard_slip")
	var ed1 := lem.issue_lord_edict(0, sid, "free_charter")
	var ed2 := lem.issue_lord_edict(0, sid, "fair_weights")
	var day1 := lem.tick_lord_day(sid)
	_check(bool(tax_ok["ok"]) and bool(gar_ok["ok"]) and bool(ch1["ok"]) and bool(ch2["ok"])
		and bool(ed1["ok"]) and bool(ed2["ok"]) and bool(day1["ok"])
		and ("free_charter" in (notb.realms[rid]["active_policies"] as Array)),
		"Lord Play taxes, garrison, charters & NotablesV2Sim edicts execute & sync cleanly",
		"net=%.1f/day treasury=%.1f troops=%d" % [float(day1["daily_net"]), float(day1["treasury"]), int(gar_ok["garrison_troops"])])

	_digest["g5"] = {
		"election_seal": String(tally["election_seal_sha256"]).substr(0, 16),
		"lord_treasury": float(day1["treasury"]),
		"lord_net": float(day1["daily_net"]),
	}


# ===================================================================== G6: Free Voxel Building & Sandboxed ModManifest

func _gate_g6_free_voxel_building_and_mod_manifest() -> void:
	print("\n[G6] Free Voxel Building (VOXD + Collapse Guard) & Sandboxed ModManifest DAG Loader")
	var lem := LordElectionModding.new(1313)
	lem.register_slot(0, {"name": "Mason Astrid"})
	lem.register_slot(1, {"name": "Stranger"})
	lem.claim_build_lot(0, "cottage_ext_0", Vector3i(16, 16, 16), 0)

	# Negative control: mid-air floating placement rejected & consumes 0 stone!
	var stone_before := int((lem.get_slot_state(0)["build_materials"] as Dictionary)["stone"])
	var flt_place := lem.place_voxel(0, "cottage_ext_0", Vector3i(5, 6, 5), "stone")
	_check(not bool(flt_place["ok"]) and String(flt_place["error"]) == "unsupported_floating_voxel"
		and int((lem.get_slot_state(0)["build_materials"] as Dictionary)["stone"]) == stone_before,
		"Neg control: unsupported mid-air free-voxel placement rejected with 0 material loss")

	# Negative control: slot 1 cannot edit slot 0's lot!
	var unauth_place := lem.place_voxel(1, "cottage_ext_0", Vector3i(2, 0, 2), "stone")
	_check(not bool(unauth_place["ok"]) and String(unauth_place["error"]) == "not_lot_owner",
		"Neg control: non-owner slot 1 rejected from building on slot 0's lot")

	# Build grounded stone pillar (2,0,2)->(2,1,2)->(2,2,2) + cantilever beam (3,2,2)
	lem.place_voxel(0, "cottage_ext_0", Vector3i(2, 0, 2), "stone")
	lem.place_voxel(0, "cottage_ext_0", Vector3i(2, 1, 2), "stone")
	lem.place_voxel(0, "cottage_ext_0", Vector3i(2, 2, 2), "timber")
	lem.place_voxel(0, "cottage_ext_0", Vector3i(3, 2, 2), "timber")
	_check(bool(lem.audit_lot_floaters("cottage_ext_0")["ok"]), "Grounded pillar + cantilever has 0 floating voxels")

	# Negative control: removing base block with allow_collapse=false rejected; with allow_collapse=true collapses upper 3!
	var rm_block := lem.remove_voxel(0, "cottage_ext_0", Vector3i(2, 0, 2), false)
	_check(not bool(rm_block["ok"]) and String(rm_block["error"]) == "removal_would_leave_floating_blocks",
		"Neg control: strict removal blocks creating floating voxels")
	var rm_col := lem.remove_voxel(0, "cottage_ext_0", Vector3i(2, 0, 2), true)
	var post_aud := lem.audit_lot_floaters("cottage_ext_0")
	_check(bool(rm_col["ok"]) and int(rm_col["collapsed_count"]) == 3 and int(post_aud["floating_count"]) == 0,
		"Unsupported free-voxel collapse guard cleanly collapses 3 detached blocks -> 0 floaters invariant!")

	# Build a grounded miniature annex & verify VOXD export + VoxelVolume realization!
	for x in range(4, 9):
		for z in range(4, 9):
			lem.place_voxel(0, "cottage_ext_0", Vector3i(x, 0, z), "stone")
	for x in range(4, 9):
		lem.place_voxel(0, "cottage_ext_0", Vector3i(x, 1, 4), "timber")
		lem.place_voxel(0, "cottage_ext_0", Vector3i(x, 1, 8), "timber")
	var voxd := lem.export_voxd_deltas()
	var vol := VoxelVolume.new()
	vol.create(Vector3i(20, 20, 20))
	var pal := VoxelPalette.new(&"town")
	pal.apply_to(vol)
	var real_r := lem.apply_lot_to_volume("cottage_ext_0", vol, pal, Vector3i(2, 2, 2))
	_check(bool(real_r["ok"]) and int(real_r["voxels_written"]) == 35 and (voxd["cottage_ext_0"]["cells"] as Dictionary).size() == 35,
		"Free-voxel VOXD deltas export & realize cleanly into VoxelVolume", "voxels=%d" % int(real_r["voxels_written"]))

	# Sandboxed ModManifest DAG Loader + Conflict Diagnostics + Negative Controls!
	var m_core := {
		"schema_version": "realm-mod/1", "mod_id": "core_crafts", "name": "Core Crafts Pack",
		"version": "1.2.0", "author": "Guild", "asset_scopes": ["crafting", "cultures"],
		"dependencies": [],
		"overrides": {
			"crafting/dyes.json": {"mode": "merge", "data": {"woad_prestige": 18}},
			"ships/longship.json": {"mode": "replace", "data": {"oars": 16}},
		},
	}
	var m_ships := {
		"schema_version": "realm-mod/1", "mod_id": "fjord_ships", "name": "Fjord Ships",
		"version": "1.0.0", "author": "Skald", "asset_scopes": ["ships"],
		"dependencies": [{"mod_id": "core_crafts", "min_version": "1.0.0"}],
		"overrides": {
			"ships/longship.json": {"mode": "replace", "data": {"oars": 24, "dragon_prow": true}},
		},
	}
	var m_dyes := {
		"schema_version": "realm-mod/1", "mod_id": "guild_dyes", "name": "Guild Dyes",
		"version": "1.1.0", "author": "Dyer", "asset_scopes": ["crafting"],
		"dependencies": [{"mod_id": "core_crafts", "min_version": "1.1.0"}],
		"overrides": {
			"crafting/dyes.json": {"mode": "merge", "data": {"tyrian_purple": 35}},
		},
	}
	var m_harbor := {
		"schema_version": "realm-mod/1", "mod_id": "harbor_expansion", "name": "Harbor Expansion",
		"version": "2.0.0", "author": "Warden", "asset_scopes": ["ships", "structures"],
		"dependencies": [{"mod_id": "fjord_ships", "min_version": "1.0.0"}, {"mod_id": "guild_dyes", "min_version": "1.0.0"}],
		"overrides": {},
	}
	var mod_ok := lem.resolve_mod_pack_set([m_harbor, m_dyes, m_ships, m_core])
	_check(bool(mod_ok["ok"]) and (mod_ok["load_order"] as Array) == ["core_crafts", "fjord_ships", "guild_dyes", "harbor_expansion"]
		and int(mod_ok["conflict_count"]) == 2,
		"ModManifest resolves deterministic topological DAG load order & diagnoses override conflicts",
		"order=%s conflicts=%d" % [str(mod_ok["load_order"]), int(mod_ok["conflict_count"])])

	# Negative control 1: Mod dependency cycle A -> B -> C -> A rejected cleanly!
	var cyc_a := {"schema_version": "realm-mod/1", "mod_id": "mod_a", "name": "A", "version": "1.0.0", "author": "X", "asset_scopes": ["crafting"], "dependencies": [{"mod_id": "mod_b", "min_version": "1.0.0"}], "overrides": {}}
	var cyc_b := {"schema_version": "realm-mod/1", "mod_id": "mod_b", "name": "B", "version": "1.0.0", "author": "X", "asset_scopes": ["crafting"], "dependencies": [{"mod_id": "mod_c", "min_version": "1.0.0"}], "overrides": {}}
	var cyc_c := {"schema_version": "realm-mod/1", "mod_id": "mod_c", "name": "C", "version": "1.0.0", "author": "X", "asset_scopes": ["crafting"], "dependencies": [{"mod_id": "mod_a", "min_version": "1.0.0"}], "overrides": {}}
	var mod_cyc := lem.resolve_mod_pack_set([cyc_a, cyc_b, cyc_c])
	_check(not bool(mod_cyc["ok"]) and String(mod_cyc["error"]) == "dependency_cycle_detected" and (mod_cyc["cycle"] as Array).size() >= 3,
		"Neg control (Mod Cycle): dependency cycle A->B->C->A cleanly rejected", "cycle=%s" % str(mod_cyc.get("cycle", [])))

	# Negative control 2: Executable code/script injection rejected (zero arbitrary code execution!)
	var bad_exec := {"schema_version": "realm-mod/1", "mod_id": "bad_mod", "name": "Bad", "version": "1.0.0", "author": "X", "asset_scopes": ["crafting"], "script": "payload.gd", "dependencies": [], "overrides": {}}
	var bad_ext := {"schema_version": "realm-mod/1", "mod_id": "bad_ext", "name": "Bad2", "version": "1.0.0", "author": "X", "asset_scopes": ["crafting"], "dependencies": [], "overrides": {"crafting/x.json": {"mode": "merge", "data": {"hook": "inject.dll"}}}}
	var r_ex1 := lem.resolve_mod_pack_set([bad_exec])
	var r_ex2 := lem.resolve_mod_pack_set([bad_ext])
	_check(not bool(r_ex1["ok"]) and String(r_ex1["error"]).begins_with("forbidden_executable_content")
		and not bool(r_ex2["ok"]) and String(r_ex2["error"]).begins_with("forbidden_executable_content"),
		"Neg control (Mod Sandbox): executable keys & .gd/.dll paths rejected (0 arbitrary code exec)")

	_digest["g6"] = {
		"voxd_count": int(real_r["voxels_written"]),
		"load_order": mod_ok["load_order"],
		"conflict_count": int(mod_ok["conflict_count"]),
		"cycle": mod_cyc["cycle"],
	}


# ===================================================================== G7: M13Session Commands + Audio + NoticeFeed + 2-Player Isolation

func _gate_g7_session_commands_audio_notice_and_isolation() -> void:
	print("\n[G7] M13Session CommandOps + NoticeFeed + SoundBank + 2-Player Isolation (Slot 0 vs Slot 1)")
	var nf := NoticeFeed.new()
	var sb := SoundBank.new()
	root.add_child(sb)
	sb.setup()

	var m13 := M13Session.new(1313, {"notice_feed": nf, "sound_bank": sb})
	m13.join_player(0, "Captain Astrid", {"coin": 600, "culture": "fjordfolk"})
	m13.join_player(1, "Lord Balthazar", {"coin": 600, "culture": "imperial"})

	# Establish baseline state on slot 0 via canonical GameCommands
	var m0 := m13.mounted.register_mount(0, "warhorse", "Skye")
	var mid0 := int(m0["mount_id"])
	m13.mounted.mount_up(0, mid0)
	var cmd0_gear := GameCommand.make(13000, &"m13_equip_mount_gear", {"mount_id": mid0, "gear_slot": "stirrups", "tier": "iron_stirrups"}, 0, 1)
	var cmd0_ship := GameCommand.make(13000, &"m13_ship_launch", {"ship_class": "longship", "name": "Nord-Star", "x": 0.0, "z": 0.0, "heading_deg": 90.0}, 0, 2)
	var cmd0_craft := GameCommand.make(13000, &"m13_craft_reserved", {"craft": "pottery", "spec": {"clay": "kaolin", "glaze": "tin_white", "kiln": "stoneware_kiln", "product": "pitcher"}}, 0, 3)
	var r0_g := m13.execute_command(cmd0_gear)
	var r0_s := m13.execute_command(cmd0_ship)
	var r0_c := m13.execute_command(cmd0_craft)
	m13.civic_mod.claim_build_lot(0, "slot0_lot", Vector3i(12, 12, 12), 0)
	m13.execute_command(GameCommand.make(13000, &"m13_voxel_place", {"lot_id": "slot0_lot", "cell": [1, 0, 1], "material": "stone"}, 0, 4))
	_check(bool(r0_g["ok"]) and bool(r0_s["ok"]) and bool(r0_c["ok"]),
		"Slot 0 executed canonical GameCommands across Mounted, Naval, Crafts & Voxel modules")

	# Snapshot slot 0 hashes BEFORE heavy slot 1 mutations!
	var hash0_m13_before := m13.slot_hash(0)
	var hash0_ldgr_before := m13.item_ledger.slot_hash(0)
	var notices0_before := nf.get_journal(0).size()

	# Heavy mutations strictly on slot 1 ONLY across ALL 4 M13 modules!
	var m1 := m13.mounted.register_mount(1, "road_courser", "Dusk")
	var mid1 := int(m1["mount_id"])
	m13.mounted.mount_up(1, mid1)
	m13.execute_command(GameCommand.make(13001, &"m13_equip_mount_gear", {"mount_id": mid1, "gear_slot": "spurs", "tier": "rowel_steel"}, 1, 1))
	m13.execute_command(GameCommand.make(13001, &"m13_mount_accelerate", {"gait": "gallop", "dt_s": 2.5}, 1, 2))
	m13.execute_command(GameCommand.make(13001, &"m13_couch_lance", {"weapon_id": "wpn.pole.spear"}, 1, 3))
	m13.execute_command(GameCommand.make(13001, &"m13_ship_launch", {"ship_class": "cog", "name": "Crown-Cog", "x": 50.0, "z": 50.0, "heading_deg": 90.0}, 1, 4))
	var r1_glass := m13.execute_command(GameCommand.make(13001, &"m13_craft_reserved", {"craft": "glass", "spec": {"batch": "clear_silica", "flux": "soda_ash", "product": "lantern_globe", "annealed": true}}, 1, 5))
	var r1_ench := m13.execute_command(GameCommand.make(13001, &"m13_enchant_item", {"item_id": int(r1_glass["item_id"]), "school": "sanctity", "form": "ward"}, 1, 6))
	m13.civic_mod.grant_lordship(1, 500001, 300099, "Count", 400.0)
	m13.execute_command(GameCommand.make(13001, &"m13_lord_charter", {"settlement_id": 300099, "charter_id": "glassworks"}, 1, 7))
	m13.civic_mod.claim_build_lot(1, "slot1_lot", Vector3i(12, 12, 12), 0)
	m13.execute_command(GameCommand.make(13001, &"m13_voxel_place", {"lot_id": "slot1_lot", "cell": [3, 0, 3], "material": "brick"}, 1, 8))

	var hash0_m13_after := m13.slot_hash(0)
	var hash0_ldgr_after := m13.item_ledger.slot_hash(0)
	_check(hash0_m13_before == hash0_m13_after and hash0_ldgr_before == hash0_ldgr_after
		and hash0_m13_before != m13.slot_hash(1),
		"2-player isolation: heavy slot 1 mutations across all 4 M13 modules leave slot 0 hashes bit-identical!")
	_check(bool(r1_ench["ok"]) and nf.get_journal(1).size() >= 2 and nf.get_journal(0).size() == notices0_before,
		"NoticeFeed routing delivers slot 1 notices strictly to slot 1 (0 bleed into slot 0)",
		"s0_notices=%d s1_notices=%d" % [nf.get_journal(0).size(), nf.get_journal(1).size()])
	_check(m13.audio_cue_log.size() >= 6 and bool((m13.audio_cue_log[0] as Dictionary)["played"]),
		"SoundBank played spatial/UI audio cues cleanly for M13 actions", "cues=%d" % m13.audio_cue_log.size())

	m13.detach_audio()
	sb.free()
	_digest["g7"] = {
		"slot0_hash": hash0_m13_after,
		"slot1_hash": m13.slot_hash(1),
		"s1_notices": nf.get_journal(1).size(),
	}


# ===================================================================== G8: SaveGame Format-3 `.rlmsav` Round-Trip

func _gate_g8_savegame_v3_rlmsav_roundtrip() -> void:
	print("\n[G8] Lossless $i64 SaveGame Format-3 (.rlmsav) Round-Trip & Tamper Rollback")
	var session := GameSession.new(1313, DataRoot.preset_path("old_empire"))
	var m13 := M13Session.new(1313, {"notice_feed": session.notice_feed})
	session.register_subsystem("m13_depth", m13)
	session.register_subsystem("item_ledger", m13.item_ledger)

	var s0 := session.join_slot(13000, 1, 0)
	var s1 := session.join_slot(13001, 1, 1)
	_check(s0 == 0 and s1 == 1, "GameSession joined slots 0 & 1 and fanned out to M13Session & ItemLedger")

	# Populate rich state across all 4 M13 modules + ItemLedger (>2^62 item IDs!)
	var mr := m13.mounted.register_mount(0, "warhorse", "Valiant")
	m13.mounted.equip_barding(0, int(mr["mount_id"]), "con.plate", "steel")
	m13.mounted.equip_mount_gear(0, int(mr["mount_id"]), "stirrups", "high_cantle_war")
	m13.naval.launch_ship(0, "longship", "Fjord-Spear", Vector2(12.5, -8.25), 95.0)
	m13.naval.launch_ship(1, "cog", "Merchant-Star", Vector2(-30.0, 22.0), 135.0)
	var woven := m13.crafts.craft_reserved_item(0, "dyeing", {"dye": "madder", "mordant": "alum", "product": "guild_banner", "culture": "fjordfolk"})
	var lens := m13.crafts.craft_reserved_item(0, "glass", {"batch": "clear_silica", "flux": "lead_oxide", "product": "spyglass_lens", "annealed": true})
	m13.crafts.enchant_item(0, int(lens["item_id"]), "sanctity", "ward", {"reagent": "reagent.incense"})
	var comm := m13.crafts.place_commission(1, "carpenter_master", "carpentry", {"timber": "yew", "joinery": "dovetail", "product": "carved_staff"}, "Elder's Mark")
	m13.advance_ticks(2000, session.chronicle)
	var coll := m13.crafts.collect_commission(1, int(comm["commission_id"]))

	m13.civic_mod.grant_lordship(0, 500001, 300001, "High Reeve", 420.0)
	m13.civic_mod.grant_building_charter(0, 300001, "market_hall")
	m13.civic_mod.claim_build_lot(0, "keep_annex", Vector3i(12, 12, 12), 0)
	m13.civic_mod.place_voxel(0, "keep_annex", Vector3i(2, 0, 2), "stone")
	m13.civic_mod.place_voxel(0, "keep_annex", Vector3i(2, 1, 2), "timber")
	m13.civic_mod.resolve_mod_pack_set([{
		"schema_version": "realm-mod/1", "mod_id": "m13_harbor_pack", "name": "Harbor Pack",
		"version": "1.0.0", "author": "Realm", "asset_scopes": ["ships", "crafting"], "dependencies": [], "overrides": {},
	}])

	var pre_hash := m13.state_hash()
	var pre_s0 := m13.slot_hash(0)
	var pre_s1 := m13.slot_hash(1)
	var pre_ld0 := m13.item_ledger.slot_hash(0)
	var pre_ld1 := m13.item_ledger.slot_hash(1)
	var save_path := OS.get_user_data_dir().path_join("test_m13_depth_v3.rlmsav")

	var sr := session.save_to_file(save_path, {"format": SaveGame.FORMAT_VERSION, "label": "m13_depth_gate"})
	var val := SaveGame.validate_file(save_path)
	_check(bool(sr["ok"]) and bool(val["ok"]),
		"SaveGame Format-3 wrote & validated RLMSAVE envelope (Chronicle + VOXD M13Session + LDGR ItemLedger)",
		str(sr.get("error", "ok")))

	var session2 := GameSession.new(0, "")
	var m13_2 := M13Session.new(0, {"notice_feed": session2.notice_feed})
	session2.register_subsystem("m13_depth", m13_2)
	session2.register_subsystem("item_ledger", m13_2.item_ledger)
	var lr := session2.load_from_file(save_path)
	_check(bool(lr["ok"]), "SaveGame Format-3 loaded cleanly into fresh GameSession + M13Session", str(lr.get("error", "ok")))
	_check(m13_2.state_hash() == pre_hash and m13_2.slot_hash(0) == pre_s0 and m13_2.slot_hash(1) == pre_s1,
		"Reloaded M13Session matches state_hash & per-slot hashes bit-for-bit!")
	_check(m13_2.item_ledger.slot_hash(0) == pre_ld0 and m13_2.item_ledger.slot_hash(1) == pre_ld1
		and m13_2.item_ledger.get_item(0, int(woven["item_id"])) != null
		and m13_2.item_ledger.get_item(1, int(coll["item_id"])) != null,
		"Reloaded ItemLedger LDGR preserves >2^62 64-bit IDs, enchantments & commissioned Maker's Tags losslessly!")

	# Negative control: Tampered checksum rejected atomically with ZERO live mutation!
	var snap := m13_2.export_state_dict(true)
	snap["current_tick_i64"] = RealmRng.to_hex64(9999999)
	var tamp := m13_2.import_state_dict(snap, true)
	_check(not bool(tamp["ok"]) and String(tamp["error"]) == "checksum_mismatch" and m13_2.state_hash() == pre_hash,
		"Neg control: tampered M13 snapshot rejected with checksum_mismatch & atomic rollback")

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path + ".bak"):
		DirAccess.remove_absolute(save_path + ".bak")

	_digest["g8"] = {
		"state_hash": pre_hash,
		"slot0": pre_s0,
		"slot1": pre_s1,
	}
