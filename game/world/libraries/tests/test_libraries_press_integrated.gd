extends SceneTree
## Integrated Headless Gate Suite for Great Library, Chronicle Printing Press,
## Illuminated Manuscripts, Scholarly Treatises & Censorship (`game/world/libraries/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/libraries/tests/test_libraries_press_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 5151515151515151  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 94) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX GREAT LIBRARY, PRINTING PRESS, ILLUMINATED MANUSCRIPTS & CENSORSHIP GATE SUITE ===")

	LibraryPressSim.ensure_commands_registered()

	_gate_l1_commands_and_16_library_dioramas()
	_gate_l2_chronicle_authorship_manuscript_vs_press_and_schism()
	_gate_l3_study_progression_codex_and_antigrind()
	_gate_l4_censorship_underground_press_and_2p_isolation()
	_gate_l5_format3_save_roundtrip_i64_and_tamper()
	_gate_l6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== LIBRARIES & PRESS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate L1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_l1_commands_and_16_library_dioramas() -> void:
	print("\n[Gate L1] Slot-Scoped CommandOps & 4 Scholarly Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in LibraryPressSim.LIB_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"lib_print_edition", {"book_id": 123})
	var bad_type := CommandOps.check_args(&"lib_print_edition", {"book_id": 123, "copies": "two_hundred"})
	_check(cmds_ok and LibraryPressSim.LIB_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"L1.1: All 5 slot-scoped Library/Press CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [LibraryPressSim.LIB_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	for i in LibraryPressVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = LibraryPressVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := LibraryPressVoxelBuilder.plan_for({"diorama_id": did, "seed": 5101 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], LibraryPressVoxelBuilder.GROUND_PAD_DEPTH)
			var res := LibraryPressVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]):
				all_pal_audit_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["l1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability with identical seed -> bit-identical hash
		var p_a := LibraryPressVoxelBuilder.plan_for({"diorama_id": did, "seed": 5101 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], LibraryPressVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := LibraryPressVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], LibraryPressVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := LibraryPressVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "L1 4-way %-30s" % did,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok,
		"L1.6: All 16 scholarly voxel builds verified — palette < 255 & matte non-swaying cloth",
		"builds=%d max_pal=%d/255 cloth_audit=%s" % [total_builds, max_pal, str(all_pal_audit_ok)])

	# Negative Controls: injected floater, lot overflow, and cloth sway violation MUST be caught!
	var nc_p := LibraryPressVoxelBuilder.plan_for({"diorama_id": &"gutenberg_wooden_press", "seed": 5199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], LibraryPressVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := LibraryPressVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var oak_id: int = pal.groups[&"oak"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 10, nc_o.y + 78, nc_o.z + 10, oak_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "L1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 18, oak_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "L1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"parchment"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.65
	var bad_audit := LibraryPressVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"L1.9 NegControl: swaying cloth/parchment palette violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate L2: Live Chronicle Authorship, Manuscript vs 250-Copy Press & Schism

func _gate_l2_chronicle_authorship_manuscript_vs_press_and_schism() -> void:
	print("\n[Gate L2] Live C++ Chronicle Authorship (5 Genres), Gold-Leaf Manuscript vs 250-Copy Press & Religion Schism")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var rel := ReligionMythsSim.new(WORLD_SEED, nf)
	rel.register_slot(0)
	rel.register_slot(1)
	var rel_seed := rel.seed_from_chronicle(ch)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 12)
	ledger.join_player(0, 80001, "Arch-Scholar Cedric", "Harrow Ford", "imperial", 6000)
	ledger.join_player(1, 80002, "Pamphleteer Margot", "Harrow Ford", "hearthfolk", 6000)

	var sim := LibraryPressSim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_religion_sim(rel)
	var sync_r := sim.sync_from_chronicle(ch, rel)
	sim.register_slot(0, "Arch-Scholar Cedric", "Royal Scholar", "imperial", 9000, 80001)
	sim.register_slot(1, "Pamphleteer Margot", "Dissident Pamphleteer", "hearthfolk", 9000, 80002)

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["settlement_count"]) >= 4 \
		and int(rel_seed["count"]) >= 1 and int(sync_r["myth_anchor_count"]) >= 1,
		"L2.1: Bound live C++ Chronicle settlements, realms, notables, events & ReligionMythsSim faiths/myths",
		"setls=%d realms=%d notables=%d events=%d faiths=%d" % [
			int(sync_r["settlement_count"]), int(sync_r["realm_count"]),
			int(sync_r["notable_count"]), int(sync_r["event_count"]), int(sync_r["myth_anchor_count"])])

	# Compose treatises across ALL 5 genres anchored to live Chronicle history!
	var titles := {
		"chronicle_history": "Annals of the Crown & Frontier Wars",
		"martial_manual": "Fechtbuch of the Longsword & Pike",
		"alchemical_treatise": "Compendium of Vitriol & Golden Aqua",
		"religious_tract": "Ninety-Five Theses Against the Tithe-Reliquaries",
		"satirical_pamphlet": "The Tax-Gatherer's Donkey: A Broadside",
	}
	var book_ids := {}
	var all_5_ok := true
	for g: String in LibraryPressSim.VALID_GENRES:
		var slot_use := 0 if (g != "satirical_pamphlet" and g != "religious_tract") else 1
		var cr := sim.submit_command(slot_use, &"lib_compose_treatise", {"genre": g, "title": titles[g]})
		if not bool(cr["ok"]):
			all_5_ok = false
		else:
			var bid := int(cr["book_id"])
			book_ids[g] = bid
			var bk: Dictionary = cr["book"]
			var anc: Dictionary = bk["anchor"]
			if int(anc["settlement_id"]) == 0 or String(anc["settlement_name"]).is_empty() or String(anc["epigraph"]).is_empty():
				all_5_ok = false

	var bad_genre := sim.submit_command(0, &"lib_compose_treatise", {"genre": "sci_fi_novel", "title": "Invalid"})
	_check(all_5_ok and book_ids.size() == 5 and (not bool(bad_genre["ok"])),
		"L2.2: Composed Chronicle-anchored treatises across all 5 genres (+ invalid genre rejected)",
		"genres=%d/5 bad_genre_err=%s" % [book_ids.size(), String(bad_genre["error"])])

	# Hand-Illuminated Gold-Leaf Manuscript (1 copy) vs 250-Copy Movable-Type Print Run!
	var hist_id := int(book_ids["chronicle_history"])
	var ms_res := sim.submit_command(0, &"lib_bind_manuscript", {"book_id": hist_id})
	var ms_item_id := int(ms_res.get("ledger_item_id", 0))
	var ms_item: ItemModel = ledger.get_item(0, ms_item_id)

	var home_sid := int(sim.get_slot_state(0)["home_settlement_id"])
	var lit_before := int(sim.get_settlement_state(home_sid)["literacy_bps"])
	var ord_before := int(sim.get_settlement_state(home_sid)["civic_order_bps"])

	var pr_res := sim.submit_command(0, &"lib_print_edition", {"book_id": hist_id, "copies": 250})
	var pr_item_id := int(pr_res.get("ledger_item_id", 0))
	var pr_item: ItemModel = ledger.get_item(0, pr_item_id)
	var lit_after := int(sim.get_settlement_state(home_sid)["literacy_bps"])
	var ord_after := int(sim.get_settlement_state(home_sid)["civic_order_bps"])
	var spread_sids: Array = pr_res.get("spread_settlement_ids", [])

	var bad_small := sim.submit_command(0, &"lib_print_edition", {"book_id": hist_id, "copies": 10})
	var bad_huge := sim.submit_command(0, &"lib_print_edition", {"book_id": hist_id, "copies": 900})

	var econ_ok := bool(ms_res["ok"]) and ms_item != null and ms_item.promoted and ms_item_id > (1 << 53) \
		and int(ms_res["study_xp_mult_bps"]) == 12500 \
		and bool(pr_res["ok"]) and pr_item != null and pr_item_id > (1 << 53) \
		and int(ms_res["unit_price_cp"]) > int(pr_res["unit_price_cp"]) * 50 \
		and spread_sids.size() >= 4 \
		and lit_after > lit_before and ord_after > ord_before \
		and (not bool(bad_small["ok"])) and (not bool(bad_huge["ok"]))
	_check(econ_ok, "L2.3: Illuminated $i64 Folio (%d cp, +25%% XP) vs 250-Copy Press (%d cp/copy, %d towns, lit %d->%d)" % [
		int(ms_res["unit_price_cp"]), int(pr_res["unit_price_cp"]), spread_sids.size(), lit_before, lit_after],
		"ms_promoted=%s order=%d->%d range_guards=%s/%s" % [
			str(ms_item != null and ms_item.promoted), ord_before, ord_after,
			String(bad_small["error"]), String(bad_huge["error"])])

	# Mass-printed Religious Tract sparks real ReligionMythsSim zeal/schism & NoticeFeed broadside debates!
	var tract_id := int(book_ids["religious_tract"])
	var faiths_before := rel.faiths.size()
	var tr_res := sim.submit_command(1, &"lib_print_edition", {"book_id": tract_id, "copies": 250})
	var faiths_after := rel.faiths.size()
	var schism_ok := bool(tr_res["ok"]) and bool(tr_res["schism_triggered"]) \
		and int(tr_res["rival_faith_id"]) > (1 << 53) \
		and faiths_after == faiths_before + 1 \
		and not sim.broadside_log.is_empty() \
		and not nf.get_toasts(1).is_empty()
	_check(schism_ok, "L2.4: 250-Copy Religious Tract triggers live ReligionMythsSim sectarian schism & NoticeFeed broadside",
		"faiths=%d->%d rival_faith=%s toasts_s1=%d" % [
			faiths_before, faiths_after, RealmRng.to_hex64(int(tr_res["rival_faith_id"])), nf.get_toasts(1).size()])

	_digest_parts.append(["l2_press", sim.state_hash(), int(ms_res["unit_price_cp"]), int(pr_res["unit_price_cp"]),
		spread_sids.size(), faiths_after, RealmRng.to_hex64(ms_item_id), RealmRng.to_hex64(pr_item_id)])


# ===================================================================== Gate L3: ProgressionWorld XP + WorldCodexModel Unlock + Anti-Grind

func _gate_l3_study_progression_codex_and_antigrind() -> void:
	print("\n[Gate L3] Scholarly Study -> Live ProgressionWorld XP, WorldCodexModel Unlock & Anti-Grind Guard")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var prog := ProgressionWorld.new(WORLD_SEED)
	prog.bind_chronicle(ch)
	prog.attach_notice_feed(nf)
	var first_prog_sid := int((prog.faction_ledger.settlements.keys())[0])
	prog.join_player(0, "Arch-Scholar Cedric", 2000, first_prog_sid, 80001)
	prog.join_player(1, "Pamphleteer Margot", 2000, first_prog_sid, 80002)

	var codex := WorldCodexModel.new(WORLD_SEED, ch, true)
	codex.register_slot(0)
	codex.register_slot(1)

	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 12)
	ledger.join_player(0, 80001, "Arch-Scholar Cedric", "Harrow Ford", "imperial", 5000)
	ledger.join_player(1, 80002, "Pamphleteer Margot", "Harrow Ford", "hearthfolk", 5000)

	var sim := LibraryPressSim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_progression_world(prog)
	sim.attach_codex_model(codex)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Arch-Scholar Cedric", "Royal Scholar", "imperial", 8000, 80001)
	sim.register_slot(1, "Pamphleteer Margot", "Dissident Pamphleteer", "hearthfolk", 8000, 80002)

	var cr := sim.submit_command(0, &"lib_compose_treatise", {"genre": "martial_manual", "title": "Treatise of the Sun-Blade"})
	var bid := int(cr["book_id"])
	var ms := sim.submit_command(0, &"lib_bind_manuscript", {"book_id": bid})
	var pr := sim.submit_command(0, &"lib_print_edition", {"book_id": bid, "copies": 100})
	var pr_eid := int(pr["edition_id"])

	# Negative control 1: Slot 1 does NOT own a copy yet -> book_not_owned_by_slot!
	var unowned := sim.submit_command(1, &"lib_study_book", {"book_id": bid})

	# Slot 0 studies its Gold-Leaf Illuminated Manuscript -> +25% bonus XP (120 * 1.25 = 150) + Codex unlock!
	var blade_xp_before := int(prog.weapon_skills.get_skill(0, "blade")["xp"])
	var st0 := sim.submit_command(0, &"lib_study_book", {"book_id": bid})
	var blade_xp_after := int(prog.weapon_skills.get_skill(0, "blade")["xp"])
	var blade_lvl_after := int(prog.weapon_skills.get_skill(0, "blade")["level"])
	var codex_eid := String(st0.get("codex_entry_id", ""))

	# Negative control 2: Anti-grind repeat-read guard -> already_studied_by_slot (0 extra XP)!
	var repeat := sim.submit_command(0, &"lib_study_book", {"book_id": bid})
	var blade_xp_repeat := int(prog.weapon_skills.get_skill(0, "blade")["xp"])

	# Slot 1 receives a Printed copy (NOT illuminated!) -> earns exact base 120 XP (not 150!) & unlocks Codex for slot 1!
	sim.grant_copy_to_slot(1, pr_eid)
	var s1_before_codex := codex.is_discovered(1, codex_eid)
	var st1 := sim.submit_command(1, &"lib_study_book", {"book_id": bid})
	var s1_blade_xp := int(prog.weapon_skills.get_skill(1, "blade")["xp"])
	var s1_after_codex := codex.is_discovered(1, codex_eid)

	# Also verify Alchemical Treatise bumps ItemLedger alchemy knowledge & unlocks Arcana/Biomes Codex!
	var alc_cr := sim.submit_command(0, &"lib_compose_treatise", {"genre": "alchemical_treatise", "title": "On Philosophical Mercury"})
	var alc_bid := int(alc_cr["book_id"])
	sim.submit_command(0, &"lib_bind_manuscript", {"book_id": alc_bid})
	var alch_skill_before := float((ledger.slot_state(0)["knowledge"]["skills"] as Dictionary)["alchemy"])
	var alc_st := sim.submit_command(0, &"lib_study_book", {"book_id": alc_bid})
	var alch_skill_after := float((ledger.slot_state(0)["knowledge"]["skills"] as Dictionary)["alchemy"])

	_check(bool(ms["ok"]) and bool(st0["ok"]) and bool(st0["illuminated_bonus_applied"]) \
		and int(st0["xp_gained"]) == 150 and (blade_xp_after - blade_xp_before) == 150 and blade_lvl_after >= 5 \
		and bool(st0["codex_unlocked"]) and codex.is_discovered(0, codex_eid) and (not s1_before_codex),
		"L3.1: Illuminated manuscript study grants +25% XP (150) into ProgressionWorld & unlocks WorldCodexModel",
		"blade_xp=%d->%d (lvl %d) codex=%s (s0=true s1_before=false)" % [blade_xp_before, blade_xp_after, blade_lvl_after, codex_eid])

	_check((not bool(repeat["ok"])) and String(repeat["error"]) == "already_studied_by_slot" \
		and blade_xp_repeat == blade_xp_after \
		and (not bool(unowned["ok"])) and String(unowned["error"]) == "book_not_owned_by_slot",
		"L3.2 NegControl: Anti-grind repeat-read rejected (already_studied_by_slot) & unowned book blocked",
		"repeat_err=%s xp_unchanged=%s unowned_err=%s" % [String(repeat["error"]), str(blade_xp_repeat == blade_xp_after), String(unowned["error"])])

	_check(bool(st1["ok"]) and (not bool(st1["illuminated_bonus_applied"])) and int(st1["xp_gained"]) == 120 \
		and s1_blade_xp == 120 and s1_after_codex \
		and bool(alc_st["ok"]) and alch_skill_after > alch_skill_before,
		"L3.3: Printed edition grants exact base XP (120) independently to Slot 1 + Alchemical Treatise trains alchemy",
		"s1_xp=%d s1_codex=%s alchemy=%.1f->%.1f" % [s1_blade_xp, str(s1_after_codex), alch_skill_before, alch_skill_after])

	_digest_parts.append(["l3_study", sim.state_hash(), blade_xp_after, s1_blade_xp, codex_eid, String(alc_st["codex_entry_id"])])


# ===================================================================== Gate L4: Censorship vs Underground Press & 2P Isolation

func _gate_l4_censorship_underground_press_and_2p_isolation() -> void:
	print("\n[Gate L4] State Censorship (Index of Forbidden Books) vs Underground Press (3x Margin) & 2P Isolation")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var sim := LibraryPressSim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Arch-Scholar Cedric", "Royal Scholar", "imperial", 10000, 80001)
	sim.register_slot(1, "Pamphleteer Margot", "Dissident Pamphleteer", "hearthfolk", 10000, 80002)

	# Slot 1 composes biting satirical pamphlet
	var sat := sim.submit_command(1, &"lib_compose_treatise", {
		"genre": "satirical_pamphlet",
		"title": "The Gilded Parasites of the Tax-Court",
	})
	var sat_id := int(sat["book_id"])

	# Slot 0 (Royal Authority) bans the satirical pamphlet onto the Index of Forbidden Books!
	var ban_r := sim.submit_command(0, &"lib_ban_pamphlet", {
		"book_id": sat_id,
		"reason": "Seditious libel against the Crown Exchequer",
	})
	var ban_dup := sim.submit_command(0, &"lib_ban_pamphlet", {"book_id": sat_id, "reason": "Duplicate ban"})

	# Legal print run MUST be refused with `title_censored_banned`!
	var legal_try_s0 := sim.submit_command(0, &"lib_print_edition", {"book_id": sat_id, "copies": 200})
	var legal_try_s1 := sim.submit_command(1, &"lib_print_edition", {"book_id": sat_id, "copies": 200, "underground": false})

	_check(bool(ban_r["ok"]) and (not bool(ban_dup["ok"])) and String(ban_dup["error"]) == "already_banned" \
		and (not bool(legal_try_s0["ok"])) and String(legal_try_s0["error"]) == "title_censored_banned" \
		and (not bool(legal_try_s1["ok"])) and String(legal_try_s1["error"]) == "title_censored_banned",
		"L4.1 NegControl: Banned pamphlet blocks legal press runs (title_censored_banned) & double-ban rejected",
		"edict=%s s0_err=%s s1_err=%s" % [
			RealmRng.to_hex64(int(ban_r["edict_id"])), String(legal_try_s0["error"]), String(legal_try_s1["error"])])

	# Snapshot Slot 0 hash BEFORE Slot 1 executes clandestine underground press runs!
	var s0_hash_before := sim.slot_hash(0)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	# Slot 1 prints 250 banned copies on an underground press via GameCommand (`execute_command`)!
	var ug_cmd := GameCommand.new()
	ug_cmd.slot = 1
	ug_cmd.op = &"lib_print_edition"
	ug_cmd.args = {"book_id": sat_id, "copies": 250, "underground": true}
	var ug_r := sim.execute_command(ug_cmd)
	var ug_r2 := sim.submit_command(1, &"lib_print_edition", {"book_id": sat_id, "copies": 300, "underground": true})

	var s0_hash_after := sim.slot_hash(0)
	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)

	var saw_warrant_toast := false
	for tr: Dictionary in nf.get_toasts(1):
		if String(tr.get("text", "")).contains("SEDITION WARRANT"):
			saw_warrant_toast = true

	var ug_ok := bool(ug_r["ok"]) and bool(ug_r2["ok"]) \
		and int(ug_r["black_market_mult_bps"]) == 30000 \
		and int(ug_r["unit_price_cp"]) == int(ug_r["legal_unit_price_cp"]) * 3 \
		and int(st1["sedition_heat_bps"]) > 4000 \
		and int(st1["warrants_issued"]) == 2 \
		and int(st1["black_market_revenue_cp"]) > 0 \
		and not sim.raid_log.is_empty() \
		and saw_warrant_toast
	_check(ug_ok, "L4.2: Underground press prints banned title at 3x black-market price (%d vs %d cp), spikes sedition heat & NoticeFeed warrant" % [
		int(ug_r["unit_price_cp"]), int(ug_r["legal_unit_price_cp"])],
		"heat=%dbp warrants=%d bm_rev=%dcp raided_run2=%s" % [
			int(st1["sedition_heat_bps"]), int(st1["warrants_issued"]),
			int(st1["black_market_revenue_cp"]), str(ug_r2["watch_raided"])])

	var iso_ok := s0_hash_before == s0_hash_after \
		and int(st0["coin_cp"]) == s0_coin_before \
		and int(st0["sedition_heat_bps"]) == 0 \
		and int(st0["warrants_issued"]) == 0 \
		and int(st0["underground_runs"]) == 0 \
		and int(st1["bans_decreed_ids"].size()) == 0 \
		and int(st0["bans_decreed_ids"].size()) == 1 \
		and sim.slot_hash(0) != sim.slot_hash(1)
	_check(iso_ok, "L4.3: Strict 2-Player isolation verified (Slot 0 Royal Scholar 100% untouched by Slot 1 Underground Press)",
		"s0_heat=%d s1_heat=%d s0_hash_stable=%s" % [int(st0["sedition_heat_bps"]), int(st1["sedition_heat_bps"]), str(s0_hash_before == s0_hash_after)])

	_digest_parts.append(["l4_censor", sim.state_hash(), sim.slot_hash(0), sim.slot_hash(1),
		int(ug_r["unit_price_cp"]), int(st1["sedition_heat_bps"]), int(st1["black_market_revenue_cp"])])


# ===================================================================== Gate L5: Format-3 .rlmsav Lossless $i64 Round-Trip & Tamper

func _gate_l5_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate L5] SaveGame Format-3 .rlmsav Lossless $i64 Persistence & Tamper Rejection")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var sim := LibraryPressSim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Arch-Scholar Cedric", "Royal Scholar", "imperial", 9000, 80001)
	sim.register_slot(1, "Pamphleteer Margot", "Dissident Pamphleteer", "hearthfolk", 9000, 80002)

	var b0 := sim.submit_command(0, &"lib_compose_treatise", {"genre": "chronicle_history", "title": "Royal Chronicle of Old Empire"})
	var bid0 := int(b0["book_id"])
	var ms0 := sim.submit_command(0, &"lib_bind_manuscript", {"book_id": bid0})
	var eid_ms := int(ms0["edition_id"])
	sim.submit_command(0, &"lib_study_book", {"book_id": bid0})

	var b1 := sim.submit_command(1, &"lib_compose_treatise", {"genre": "satirical_pamphlet", "title": "The Crown's Empty Coffer"})
	var bid1 := int(b1["book_id"])
	var ban1 := sim.submit_command(0, &"lib_ban_pamphlet", {"book_id": bid1, "reason": "Mockery of royal tax"})
	var edict_id := int(ban1["edict_id"])
	var ug1 := sim.submit_command(1, &"lib_print_edition", {"book_id": bid1, "copies": 250, "underground": true})
	var eid_ug := int(ug1["edition_id"])
	var raid_id := int((sim.raid_log[0] as Dictionary)["raid_id"])
	var orig_hash := sim.state_hash()

	# 1. Direct export_state_dict / import_state_dict + tampered checksum rejection
	var snap := sim.export_state_dict(true)
	var sim_direct := LibraryPressSim.new(1)
	var imp_ok := sim_direct.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = int(tampered["current_tick"]) + 777
	var imp_bad := LibraryPressSim.new(1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_direct.state_hash() == orig_hash \
		and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"L5.1: export_state_dict / import_state_dict lossless & rejects tampered checksum",
		"hash=%s tamper_err=%s" % [orig_hash.substr(0, 16), String(imp_bad["error"])])

	# 2. SaveGame Format-3 .rlmsav pack -> disk write -> raw $i64 marker check -> unpack -> exact 64-bit ID match!
	var env_res := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = env_res["bytes"]
	var save_path := "user://libraries_press_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var unp := LibraryPressSim.unpack_format3_envelope(disk_bytes)
	var sim_rt: LibraryPressSim = unp.get("sim", null)
	var i64_exact := sim_rt != null \
		and sim_rt.world_seed == WORLD_SEED \
		and sim_rt.books.has(bid0) and sim_rt.books.has(bid1) \
		and sim_rt.editions.has(eid_ms) and sim_rt.editions.has(eid_ug) \
		and sim_rt.forbidden_index.has(bid1) and int((sim_rt.forbidden_index[bid1] as Dictionary)["edict_id"]) == edict_id \
		and not sim_rt.raid_log.is_empty() and int((sim_rt.raid_log[0] as Dictionary)["raid_id"]) == raid_id \
		and sim_rt.state_hash() == orig_hash

	# Bad-magic & Bad-CRC tamper negative controls
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := LibraryPressSim.unpack_format3_envelope(bad_magic)
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := LibraryPressSim.unpack_format3_envelope(bad_crc)

	_check(bool(env_res["ok"]) and found_i64 and bool(unp["ok"]) and i64_exact \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"L5.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic & bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["l5_format3", orig_hash, env_bytes.size(),
		RealmRng.to_hex64(bid0), RealmRng.to_hex64(eid_ms), RealmRng.to_hex64(edict_id), RealmRng.to_hex64(raid_id)])


# ===================================================================== Gate L6: Static Hygiene Lint

func _gate_l6_static_hygiene_scan() -> void:
	print("\n[Gate L6] Static Hygiene Scan Across game/world/libraries/**")
	var files := _list_gd_files("res://world/libraries")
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
		"L6.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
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
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
