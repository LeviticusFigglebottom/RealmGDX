extends SceneTree
## Integrated Headless Gate Suite for Craft Guild Halls, Apprenticeships, Masterwork Trials,
## Trade Monopolies & Guild Charter Politics (`game/crafting/guilds/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crafting/guilds/tests/test_craft_guilds_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7373737373737373  # > 2^52, exercises lossless $i64

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX CRAFT GUILD HALLS, MASTERWORK TRIALS & CHARTER POLITICS GATE SUITE ===")

	CraftGuildSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_6_guilds_and_heraldry()
	_gate_g3_rank_ladder_and_masterwork_trial()
	_gate_g4_apprentices_monopoly_tariff_and_2p_isolation()
	_gate_g5_format3_save_roundtrip_i64_and_tamper()
	_gate_g6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CRAFT GUILDS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 91) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _masterwork_blade_spec() -> Dictionary:
	return {
		"base": "wpn.blade.long",
		"inputs": [
			{"material": "ferrous.bloom", "share": 0.6875},
			{"material": "ferrous.deep", "share": 0.125},
			{"material": "add.carbon", "share": 0.125},
			{"material": "add.lime", "share": 0.0625},
		],
		"process": {
			"hs": "hs.coal",
			"bellows": true,
			"quench": "q.brine",
			"temper": "t.straw",
			"folds": 8,
			"skill": 88,
			"tool_q": 0.90,
			"station": "st.guild_forge",
		},
		"technique": "pattern_weld",
		"culture": "forgefolk",
	}


func _shoddy_knife_spec() -> Dictionary:
	return {
		"base": "wpn.short.knife",
		"inputs": [
			{"material": "ferrous.bog", "share": 1.0},
		],
		"process": {
			"hs": "hs.peat",
			"bellows": false,
			"quench": "q.water",
			"temper": "t.none",
			"folds": 0,
			"skill": 15,
			"tool_q": 0.15,
			"station": "st.bloomery",
		},
		"culture": "fenfolk",
	}


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Craft-Guild Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CraftGuildSim.GUILD_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"guild_submit_masterwork", {"guild_id": 1})
	_check(cmds_ok and CraftGuildSim.GUILD_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Craft Guild CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [CraftGuildSim.GUILD_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in GuildHallVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = GuildHallVoxelBuilder.ALL_ASSEMBLIES[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var plan := GuildHallVoxelBuilder.plan_for({"assembly_id": aid, "seed": 5100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], GuildHallVoxelBuilder.GROUND_PAD_DEPTH)
			var res := GuildHallVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 or int(pa["surface_violations"]) != 0:
				cloth_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := GuildHallVoxelBuilder.plan_for({"assembly_id": aid, "seed": 5100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], GuildHallVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := GuildHallVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], GuildHallVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := GuildHallVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1 4-way %-30s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 guild hall diorama builds verified — palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow, and swaying cloth violation MUST be caught!
	var nc_p := GuildHallVoxelBuilder.plan_for({"assembly_id": &"master_smith_exam_forge", "seed": 5199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], GuildHallVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := GuildHallVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 65, nc_o.y + 68, nc_o.z + 55, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"guild_gules"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.75  # Inject forbidden cloth sway!
	var cloth_neg := GuildHallVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Live C++ Chronicle 6 Guilds + Rule-of-Tincture Heraldry

func _gate_g2_chronicle_6_guilds_and_heraldry() -> void:
	print("\n[Gate G2] All 6 Canonical Craft Guilds Anchored to Live C++ Chronicle & Rule-of-Tincture HeraldryGenerator")
	var ch := _make_live_chronicle(91)
	var sim := CraftGuildSim.new(WORLD_SEED, 2880, 112)
	var anc := sim.anchor_guilds_to_chronicle(ch)
	var gids: Array = anc.get("guild_ids", [])

	var expected_names := [
		"Worshipful Company of Smiths",
		"Masons & Quarrymen",
		"Apothecaries & Alchemists",
		"Goldsmiths & Jewellers",
		"Weavers & Dyers",
		"Shipwrights & Coopers",
	]
	var found_names: Array[String] = []
	var all_i64 := true
	var all_chron := true
	var all_rot := true
	var shield_hashes: Array[String] = []
	var arms_for_chamber: Array = []

	for gid_v in gids:
		var gid := int(gid_v)
		if gid <= RealmRng.MAX_JSON_SAFE_INT:
			all_i64 = false
		var g := sim.get_guild(gid)
		found_names.append(String(g.get("name", "")))
		if int(g.get("chronicle_settlement_id", 0)) == 0 or not bool(g.get("chronicle_bound", false)):
			all_chron = false
		var crest: Dictionary = g.get("crest", {})
		var val := HeraldryGenerator.validate_arms(crest)
		if not bool(val["rule_of_tincture_ok"]) or String(crest.get("blazon", "")).strip_edges() == "":
			all_rot = false
		var sh_img := HeraldryGenerator.render_shield_image(crest, 64, 76)
		shield_hashes.append(HeraldryGenerator.image_sha256(sh_img))
		if arms_for_chamber.size() < 3:
			arms_for_chamber.append(crest)

	var names_match := true
	for en: String in expected_names:
		if not (en in found_names):
			names_match = false

	_check(bool(anc["ok"]) and gids.size() == 6 and names_match and all_i64 and all_chron and all_rot and shield_hashes.size() == 6,
		"G2.1: All 6 canonical medieval Craft Guilds anchored to live Chronicle towns with 100%% RoT HeraldryGenerator crests",
		"guilds=%d all_i64=%s chron=%s rot=%s shields=%d" % [gids.size(), str(all_i64), str(all_chron), str(all_rot), shield_hashes.size()])

	# Verify live 3-crest Guild Charter Council Chamber builds with 0 floaters & matte cloth!
	var cplan := GuildHallVoxelBuilder.plan_for({
		"assembly_id": &"guild_charter_council_chamber",
		"seed": 5412,
		"guild_arms_list": arms_for_chamber,
	})
	var cpad := _make_padded_volume(cplan["lot_size"], GuildHallVoxelBuilder.GROUND_PAD_DEPTH)
	var cres := GuildHallVoxelBuilder.build(cplan, cpad["vol"], cpad["origin"])
	var cflt := _check_floating(cres)
	_check(int(cflt["floating"]) == 0 and bool((cres["palette_audit"] as Dictionary)["ok"]),
		"G2.2: Guild Charter Council Chamber renders live 3-Guild HeraldryGenerator banners with 0 floaters",
		"hash=%s pal=%d/255" % [String(cres["hash"]).substr(0, 16), int(cres["palette_size"])])

	_digest_parts.append(["g2_guilds", gids.size(), shield_hashes, String(cres["hash"]).substr(0, 16)])


# ===================================================================== Gate G3: 4-Tier Rank Ladder & Real ItemLedger Masterwork Trial

func _gate_g3_rank_ladder_and_masterwork_trial() -> void:
	print("\n[Gate G3] APPRENTICE -> JOURNEYMAN -> MASTER -> GUILDMASTER Ladder & Real ItemLedger Masterwork Trial")
	var ch := _make_live_chronicle(91)
	var sim := CraftGuildSim.new(WORLD_SEED + 11, 3600, 115)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.anchor_guilds_to_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 115, 3600)
	ledger.join_player(0, 81001, "Aldric Hammerfall", "Ironhold", "forgefolk", 600)
	sim.join_slot(0, 81001, "Aldric Hammerfall", 600, "forgefolk")

	var smith_gid := sim.get_guild_id_by_slug("smiths")

	# 1. Forge TWO real ItemModels in ItemLedger: a shoddy bog-iron knife & a pattern-welded steel longsword!
	var shoddy_res := ledger.submit_command(0, "forge_item", _shoddy_knife_spec())
	var master_res := ledger.submit_command(0, "forge_item", _masterwork_blade_spec())
	var shoddy_id := int(shoddy_res.get("item_id", 0))
	var master_id := int(master_res.get("item_id", 0))
	var shoddy_item: ItemModel = ledger.get_item(0, shoddy_id)
	var master_item: ItemModel = ledger.get_item(0, master_id)
	_check(bool(shoddy_res["ok"]) and bool(master_res["ok"]) and shoddy_item != null and master_item != null,
		"G3.1: Real shoddy knife & pattern-welded masterwork blade forged in canonical ItemLedger",
		"shoddy_q=%d master_q=%d" % [
			int((shoddy_item.craft_profile.get("stats", {}) as Dictionary).get("quality", 0)),
			int((master_item.craft_profile.get("stats", {}) as Dictionary).get("quality", 0))])

	# 2. Enroll as APPRENTICE (pays tuition!)
	var enr := sim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": smith_gid}, ledger)
	# Negative Control: APPRENTICE cannot submit Masterwork Trial before reaching JOURNEYMAN!
	var nc_rank := sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": master_id}, ledger)
	_check(bool(enr["ok"]) and sim.get_rank(0, smith_gid) == CraftGuildSim.RANK_APPRENTICE \
			and String(nc_rank.get("error", "")) == "rank_too_low_for_masterwork",
		"G3.2: Apprentice enrollment pays tuition & Apprentice Masterwork submission blocked cleanly",
		"tuition=%d err=%s" % [int(enr.get("tuition_paid_cp", 0)), String(nc_rank.get("error", ""))])

	# 3. Complete 3 apprentice tasks -> auto-promotes APPRENTICE -> JOURNEYMAN with workshop access!
	var t1 := sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "forging_hinges"}, ledger)
	var t2 := sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "drawing_tongs"}, ledger)
	var t3 := sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "tempering_billhook"}, ledger)
	_check(bool(t1["ok"]) and bool(t2["ok"]) and bool(t3["ok"]) \
			and sim.get_rank(0, smith_gid) == CraftGuildSim.RANK_JOURNEYMAN \
			and bool(t3.get("workshop_access", false)) and bool(t3.get("commissions_unlocked", false)),
		"G3.3: 3 apprentice tasks promote APPRENTICE -> JOURNEYMAN (workshop access & commissions unlocked)",
		"rank=%s tasks=%d" % [String(t3.get("rank_name", "")), int(t3.get("tasks_completed", 0))])

	# 4. NEGATIVE CONTROL: Submit shoddy bog-iron knife to Masterwork Trial -> rejected with `masterwork_below_standard`!
	var nc_shoddy := sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": shoddy_id}, ledger)
	_check((not bool(nc_shoddy["ok"])) and String(nc_shoddy.get("error", "")) == "masterwork_below_standard" \
			and (not shoddy_item.promoted) and sim.get_rank(0, smith_gid) == CraftGuildSim.RANK_JOURNEYMAN,
		"G3.4 NegControl: Shoddy bog-iron knife cleanly rejected with masterwork_below_standard (not promoted)",
		"score=%d bp defects=%s" % [int(nc_shoddy.get("trial_score_bp", 0)), str(nc_shoddy.get("defects", []))])

	# 5. POSITIVE CONTROL: Submit pattern-welded steel longsword -> Hallmarked Masterwork ($i64 + ItemModel.promoted) + MASTER rank!
	var mw := sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": master_id}, ledger)
	var hm_id := int(mw.get("hallmark_id", 0))
	# Anti-double-hallmark guard
	var nc_dup := sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": master_id}, ledger)
	var has_hm_stamp: bool = master_item.craft_profile.has("guild_hallmark") and ("guild_hallmarked" in master_item.quirks)
	_check(bool(mw["ok"]) and hm_id > RealmRng.MAX_JSON_SAFE_INT and master_item.promoted and has_hm_stamp \
			and sim.get_rank(0, smith_gid) == CraftGuildSim.RANK_MASTER \
			and String(nc_dup.get("error", "")) == "item_already_hallmarked",
		"G3.5: Pattern-welded blade passes Masterwork Trial -> $i64 Hallmarked Masterwork & JOURNEYMAN -> MASTER promotion",
		"stamp=%s score=%d bp dup_err=%s" % [String(mw.get("hallmark_stamp", "")), int(mw.get("trial_score_bp", 0)), String(nc_dup.get("error", ""))])

	_digest_parts.append([
		"g3_masterwork",
		RealmRng.to_hex64(hm_id),
		String(mw.get("hallmark_stamp", "")),
		int(mw.get("trial_score_bp", 0)),
		int(nc_shoddy.get("trial_score_bp", 0)),
		master_item.item_hash(),
	])


# ===================================================================== Gate G4: Apprentices, Council Monopoly, Tariff Fine & 2P Isolation

func _gate_g4_apprentices_monopoly_tariff_and_2p_isolation() -> void:
	print("\n[Gate G4] NPC Apprentices, Council Charter Monopoly, Unlicensed Forge Tariff Fine & 2-Player Isolation")
	var ch := _make_live_chronicle(91)
	var sim := CraftGuildSim.new(WORLD_SEED + 23, 4800, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.anchor_guilds_to_chronicle(ch)

	# Wire live NotablesV2Sim + PoliticalActions council bridge anchored directly to the same Chronicle!
	var nsim := NotablesV2Sim.new(WORLD_SEED + 23, nf)
	nsim.seed_from_chronicle(ch)
	var pa := PoliticalActions.new(nsim, nf)
	var pa_rkeys: Array = nsim.realms.keys()
	pa_rkeys.sort()
	var pa_skeys: Array = nsim.settlements.keys()
	pa_skeys.sort()
	var pa_realm := int(pa_rkeys[0])
	var pa_setl := int(pa_skeys[0])
	pa.join_slot(0, "Guildmaster Aldric", pa_realm, pa_setl, 500, 30.0)
	pa.join_slot(1, "Rival Smith Korin", pa_realm, pa_setl, 500, 20.0)

	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 118, 4800)
	ledger.join_player(0, 82001, "Guildmaster Aldric", "Ironhold", "forgefolk", 900)
	ledger.join_player(1, 82002, "Rival Smith Korin", "Ironhold", "hearthfolk", 400)
	sim.join_slot(0, 82001, "Guildmaster Aldric", 900, "forgefolk")
	sim.join_slot(1, 82002, "Rival Smith Korin", 400, "hearthfolk")

	var smith_gid := sim.get_guild_id_by_slug("smiths")
	var gold_gid := sim.get_guild_id_by_slug("goldsmiths")

	# Slot 0 climbs full ladder to MASTER in Smiths
	sim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": smith_gid}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "forging_hinges"}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "drawing_tongs"}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "tempering_billhook"}, ledger)
	var f0 := ledger.submit_command(0, "forge_item", _masterwork_blade_spec())
	sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": int(f0["item_id"])}, ledger)

	# Slot 1 enrolls ONLY in Goldsmiths as APPRENTICE (unlicensed in Smiths!)
	sim.submit_command(1, &"guild_enroll_apprentice", {"guild_id": gold_gid}, ledger)

	# Negative Controls: Slot 1 (APPRENTICE) cannot hire apprentice or lobby charter!
	var nc_hire := sim.submit_command(1, &"guild_hire_apprentice", {"guild_id": gold_gid}, ledger)
	var nc_charter := sim.submit_command(1, &"guild_lobby_charter", {"guild_id": gold_gid, "coin_spent_cp": 100}, ledger, pa)
	_check(String(nc_hire.get("error", "")) == "rank_too_low_for_apprentice" \
			and String(nc_charter.get("error", "")) == "rank_too_low_for_charter",
		"G4.1 NegControls: Apprentice slot blocked from hiring apprentices & lobbying charters",
		"hire_err=%s charter_err=%s" % [String(nc_hire.get("error", "")), String(nc_charter.get("error", ""))])

	# Slot 0 hires 2 NPC Apprentices & lobbies Council for Trade Monopoly Charter (elevating MASTER -> GUILDMASTER!)
	var h1 := sim.submit_command(0, &"guild_hire_apprentice", {"guild_id": smith_gid}, ledger)
	var h2 := sim.submit_command(0, &"guild_hire_apprentice", {"guild_id": smith_gid}, ledger)
	var lob := sim.submit_command(0, &"guild_lobby_charter", {
		"guild_id": smith_gid,
		"coin_spent_cp": 160,
		"price_floor_bp": 13000,
		"weekly_dues_cp": 28,
	}, ledger, pa)
	var g_after := sim.get_guild(smith_gid)

	_check(bool(h1["ok"]) and bool(h2["ok"]) and bool(lob["ok"]) and bool(lob.get("charter_granted", false)) \
			and bool(lob.get("notables_synced", false)) and bool(g_after.get("monopoly_active", false)) \
			and sim.get_rank(0, smith_gid) == CraftGuildSim.RANK_GUILDMASTER \
			and int(g_after.get("price_floor_bp", 0)) == 13000,
		"G4.2: Slot 0 hires 2 NPC apprentices & secures Council Trade Monopoly Charter -> MASTER -> GUILDMASTER (+ Notables sync)",
		"charter_id=0x%s floor=%d bp notables=%s" % [
			RealmRng.to_hex64(int(lob.get("charter_id", 0))), int(g_after["price_floor_bp"]), str(lob["notables_synced"])])

	# Advance 4 weeks -> Slot 0's NPC apprentices passively produce goods into Slot 0's guild vault (Slot 1 vault stays 0!)
	var adv := sim.advance_weeks(4)
	var s0_st := sim.get_slot_state(0)
	var s1_st := sim.get_slot_state(1)
	var s0_bars := int((s0_st["vault_goods"] as Dictionary).get("tempered_iron_bars", 0))
	var s1_bars := int((s1_st["vault_goods"] as Dictionary).get("tempered_iron_bars", 0))
	_check(bool(adv["ok"]) and s0_bars >= 16 and int(s0_st["vault_revenue_cp"]) > 0 and s1_bars == 0 and int(s1_st["vault_revenue_cp"]) == 0,
		"G4.3: 4 weeks of passive NPC apprentice output fills Slot 0 vault while Slot 1 stays 100%% isolated",
		"slot0_bars=%d slot0_rev=%d cp slot1_bars=%d" % [s0_bars, int(s0_st["vault_revenue_cp"]), s1_bars])

	# NEGATIVE CONTROL: Slot 1 operates an unlicensed commercial forge in Slot 0's Smiths monopoly town -> guild_tariff_fine + NoticeFeed warning!
	var s1_coin_before := int(sim.get_slot_state(1)["coin_cp"])
	var fine_r := sim.operate_commercial_forge(1, smith_gid, 100, ledger)
	var s1_coin_after := int(sim.get_slot_state(1)["coin_cp"])
	var s1_toasts := nf.get_toasts(1)
	var s0_toasts := nf.get_toasts(0)
	var s1_board := nf.get_notice_board(1, int(g_after["chronicle_settlement_id"]))

	# POSITIVE CONTROL: Chartered Guildmaster Slot 0 operates commercial forge cleanly at 130% price floor (0 fine!)
	var lic_r := sim.operate_commercial_forge(0, smith_gid, 100, ledger)

	_check((not bool(fine_r["ok"])) and String(fine_r.get("error", "")) == "guild_tariff_fine" \
			and (s1_coin_before - s1_coin_after) == int(g_after["tariff_fine_cp"]) \
			and s1_toasts.size() >= 1 and s1_board.size() >= 1 and s0_toasts.is_empty() \
			and bool(lic_r["ok"]) and int(lic_r.get("fine_cp", -1)) == 0 and int(lic_r.get("revenue_cp", 0)) == 130 \
			and sim.get_rank(1, smith_gid) == CraftGuildSim.RANK_OUTSIDER \
			and int(sim.get_slot_state(0)["tariff_violations"]) == 0 and int(sim.get_slot_state(1)["tariff_violations"]) == 1,
		"G4.4 NegControl + 2P Isolation: Unlicensed Slot 1 hit with guild_tariff_fine & NoticeFeed Warden warning; Chartered Slot 0 earns 130 cp (0 fine)",
		"fine=%d cp s1_toasts=%d s1_board=%d s0_rev=%d cp" % [
			int(fine_r.get("fine_cp", 0)), s1_toasts.size(), s1_board.size(), int(lic_r.get("revenue_cp", 0))])

	_digest_parts.append([
		"g4_politics",
		sim.state_hash(),
		s0_bars,
		int(s0_st["vault_revenue_cp"]),
		int(fine_r.get("fine_cp", 0)),
		int(lic_r.get("revenue_cp", 0)),
	])


# ===================================================================== Gate G5: Lossless $i64 & SaveGame Format-3 .rlmsav Round-Trip + Tamper Rejection

func _gate_g5_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate G5] Lossless $i64 Persistence & SaveGame Format-3 .rlmsav Round-Trip + Tamper Rejection")
	var ch := _make_live_chronicle(91)
	var sim := CraftGuildSim.new(WORLD_SEED + 37, 6200, 120)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.anchor_guilds_to_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 37, 120, 6200)
	ledger.join_player(0, 83001, "Master Brunhild", "Ironhold", "forgefolk", 800)
	ledger.join_player(1, 83002, "Smith Torin", "Ironhold", "hearthfolk", 400)
	sim.join_slot(0, 83001, "Master Brunhild", 800, "forgefolk")
	sim.join_slot(1, 83002, "Smith Torin", 400, "hearthfolk")

	var smith_gid := sim.get_guild_id_by_slug("smiths")
	sim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": smith_gid}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "forging_hinges"}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "drawing_tongs"}, ledger)
	sim.submit_command(0, &"guild_complete_task", {"guild_id": smith_gid, "task_id": "tempering_billhook"}, ledger)
	var forged := ledger.submit_command(0, "forge_item", _masterwork_blade_spec())
	var item_id := int(forged["item_id"])
	var mw := sim.submit_command(0, &"guild_submit_masterwork", {"guild_id": smith_gid, "item_id": item_id}, ledger)
	var hm_id := int(mw["hallmark_id"])
	var app := sim.submit_command(0, &"guild_hire_apprentice", {"guild_id": smith_gid}, ledger)
	var app_id := int(app["apprentice_id"])
	var lob := sim.submit_command(0, &"guild_lobby_charter", {"guild_id": smith_gid, "coin_spent_cp": 180}, ledger)
	var ch_id := int(lob["charter_id"])
	sim.advance_weeks(3)
	sim.operate_commercial_forge(1, smith_gid, 100, ledger)  # Trigger tariff fine on Slot 1

	# 1. Direct export_state_dict() / import_state_dict() lossless JSON round-trip
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := CraftGuildSim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 37 \
			and sim_json.guilds.has(smith_gid) and sim_json.hallmarked_works.has(hm_id) \
			and sim_json.apprentices.has(app_id) and sim_json.charters.has(ch_id),
		"G5.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical",
		"hash=%s i64_tags=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. Full SaveGame Format-3 .rlmsav binary envelope + atomic file write + LDGR restoration + tamper rejection!
	var env_res := sim.pack_format3_envelope(ledger, "craft_guilds_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())

	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_craft_guilds_test.rlmsav")
	if tmp_path == "realmgdx_craft_guilds_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://craft_guilds_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 37, 120, 6200)
	var unp := CraftGuildSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: CraftGuildSim = unp.get("sim", null)
	var item_rt: ItemModel = restored_ledger.get_item(0, item_id)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := CraftGuildSim.unpack_format3_envelope(bad_magic)
	var r_bc := CraftGuildSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and sim_rt.state_hash() == orig_hash \
		and sim_rt.world_seed == WORLD_SEED + 37 \
		and sim_rt.guilds.has(smith_gid) and sim_rt.hallmarked_works.has(hm_id) \
		and sim_rt.apprentices.has(app_id) and sim_rt.charters.has(ch_id) \
		and item_rt != null and item_rt.promoted and item_rt.item_id == item_id \
		and int((item_rt.craft_profile.get("guild_hallmark", {}) as Dictionary).get("hallmark_id", 0)) == hm_id \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G5.2: SaveGame Format-3 .rlmsav lossless $i64 + ECON + LDGR round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append([
		"g5_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(hm_id),
		RealmRng.to_hex64(ch_id),
		RealmRng.to_hex64(item_id),
	])


# ===================================================================== Gate G6: Static Hygiene Lint

func _gate_g6_static_hygiene_scan() -> void:
	print("\n[Gate G6] Static Hygiene Scan Across game/crafting/guilds/**")
	var files := _list_gd_files("res://crafting/guilds")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0].strip_edges()
			if code_part == "":
				continue
			if rx_rng.search(code_part) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), li + 1])
			if rx_raw.search(code_part) != null:
				hits.append("raw_key:%s:%d" % [fp.get_file(), li + 1])
			if rx_ser.search(code_part) != null:
				hits.append("var_to_bytes:%s:%d" % [fp.get_file(), li + 1])
			if rx_sing.search(code_part) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), li + 1])
			if rx_tdf.search(code_part) != null:
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


# ===================================================================== Shared Verification Helpers

func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var origin := Vector3i(LOT_MARGIN, pad_depth + 4, LOT_MARGIN)
	var vsize := Vector3i(lot_size.x + LOT_MARGIN * 2, lot_size.y + pad_depth + 10, lot_size.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					nz += 1
	return nz


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	for y in range(sz.y):
		var y_in := y >= y0 and y < y1
		var vy := y * szz
		for z in range(sz.z):
			var yz_in := y_in and z >= z0 and z < z1
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x0):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x1, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var cur := q[head]
		head += 1
		var rem := cur
		var cy := rem / stride_y
		rem -= cy * stride_y
		var cz := rem / stride_z
		var cx := rem - cz * stride_z

		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surfs := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null:
			surfs += m.get_surface_count()
	return {"ok": surfs > 0, "surfaces": surfs, "chunks": chunks.size()}
