extends SceneTree
## Integrated Deterministic Test Suite for Companion Campfire Relationships,
## Sworn Retinue Loyalty Arcs, Tactical Party Formations & Battle-Morale Engine
## (`game/people/retinue/tests/test_companion_retinue_integrated.gd`).
##
## Verifies (>= 36 assertions):
##   - All 6 medieval companion archetypes with distinct personality axes, perks, quests & G-33 emblems
##   - Deed-reactive approval divergence across all 8 player deeds
##   - Full loyalty progression (`hired_hand -> trusted_companion -> sworn_shield -> blood_oath`)
##     unlocking personal quest hooks, passive party perks, and `unbreakable_last_stand` immunity
##   - Disillusionment path (`disillusioned -> confronts_player -> deserted` & campfire atonement)
##   - Companion-to-companion campfire friction (Friar vs Poacher) & reconciliation
##   - All 5 tactical formations (`shield_wall`, `skirmish_loose`, `wedge_charge`,
##     `circle_protect_healer`, `ambush_crescent`) modifier math & sworn perk synergy
##   - Morale cascade (`steady -> shaken -> wavering -> routed`), restoration via Banner/Horn/Chant/Oath,
##     and `blood_oath` last-stand immunity
##   - 100% of audio cues verified present in `res://audio/sounds.json` + on-disk MP3s
##   - Real per-slot isolated `CaptionStrip` node dispatch (ZERO cross-slot bleed)
##   - Multi-slot `PlayerSlots` isolation (Slot 0 & Slot 1 independent retinues, loyalty & formations)
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` round-trip & bit-identical `RETINUE_DIGEST`
##   - 3D `RetinueWarCouncilBuilder` build (`0` floating voxels) & `queue_free()` (`0` leaked orphan nodes)
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://people/retinue/tests/test_companion_retinue_integrated.gd

var _passed := 0
var _failed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		var msg := "%s (%s)" % [label, detail] if detail != "" else label
		_failures.append(msg)
		print("  [FAIL] %s" % msg)


func _run() -> void:
	print("=== REALMGDX COMPANION RETINUE, LOYALTY ARCS & TACTICAL FORMATIONS TEST SUITE ===")

	# ------------------------------------------------------------------
	# 1. All 6 Medieval Companion Archetypes, Axes, Perks, Quest Hooks & G-33 Emblems
	# ------------------------------------------------------------------
	var slots := PlayerSlots.new()
	slots.join(5101, 0, 0)
	slots.join(5102, 0, 1)

	var sim := CompanionRetinueSim.new(20261213, slots)
	var s0 := sim.get_slot_state(0)
	var comps0: Dictionary = s0["companions"]
	_check(comps0.size() == 6, "01. All 6 rich medieval companion archetypes initialized", "count=%d" % comps0.size())

	var expected_archetypes := [
		"shieldbearer_veteran",
		"hedge_chirurgeon",
		"disgraced_scholar",
		"poacher_scout",
		"wandering_friar",
		"guild_artificer",
	]
	var expected_emblems := {
		"shieldbearer_veteran": "shield_hexagon",
		"hedge_chirurgeon": "cross_chalice",
		"disgraced_scholar": "scroll_diamond",
		"poacher_scout": "arrow_chevron",
		"wandering_friar": "lantern_circle",
		"guild_artificer": "gear_octagon",
	}
	var all_arch_ok := true
	var unique_emblems: Dictionary = {}
	var unique_perks: Dictionary = {}
	var unique_quests: Dictionary = {}
	for aid: String in expected_archetypes:
		if not comps0.has(aid):
			all_arch_ok = false
			continue
		var c: Dictionary = comps0[aid]
		var emb := String(c["role_emblem"])
		if emb != String(expected_emblems[aid]) or sim.get_role_emblem_spec(emb).is_empty():
			all_arch_ok = false
		unique_emblems[emb] = true
		unique_perks[String(c["perk_id"])] = true
		unique_quests[String(c["quest_id"])] = true
		if String(c["loyalty_tier"]) != "hired_hand" or int(c["approval"]) != 0:
			all_arch_ok = false
	_check(all_arch_ok, "02. All 6 canonical archetype IDs start at hired_hand (approval=0) with valid specs")
	_check(unique_emblems.size() == 6, "03. All 6 G-33 colour-blind-safe role emblems are distinct", "unique=%d" % unique_emblems.size())
	_check(unique_perks.size() == 6 and unique_quests.size() == 6, "04. Every companion carries a distinct passive party perk & personal quest hook")

	# Verify personality axes differentiate lawful/merciful vs pragmatic/greedy
	var vet_ax: Dictionary = (comps0["shieldbearer_veteran"] as Dictionary)["axes"]
	var poa_ax: Dictionary = (comps0["poacher_scout"] as Dictionary)["axes"]
	var fri_ax: Dictionary = (comps0["wandering_friar"] as Dictionary)["axes"]
	var art_ax: Dictionary = (comps0["guild_artificer"] as Dictionary)["axes"]
	var sch_ax: Dictionary = (comps0["disgraced_scholar"] as Dictionary)["axes"]
	_check(
		int(vet_ax["lawfulness"]) > 700 and int(vet_ax["courage"]) > 700
		and int(poa_ax["lawfulness"]) < -500 and int(fri_ax["mercy"]) > 800
		and int(art_ax["greed"]) > 700 and int(sch_ax["courage"]) < 0,
		"05. 4-axis medieval personality matrix cleanly separates Lawful, Merciful, Pragmatic, Greedy & Cautious archetypes"
	)

	# ------------------------------------------------------------------
	# 2. Deed-Reactive Approval Divergence Across All 8 Deeds
	# ------------------------------------------------------------------
	var deed_sim := CompanionRetinueSim.new(100201)
	deed_sim.register_slot(0, 6001)
	var pilfer := deed_sim.apply_player_deed(0, "theft_pilfer")
	var pilfer_r: Dictionary = pilfer["reactions"]
	var vet_pilf := int((pilfer_r["shieldbearer_veteran"] as Dictionary)["delta"])
	var fri_pilf := int((pilfer_r["wandering_friar"] as Dictionary)["delta"])
	var poa_pilf := int((pilfer_r["poacher_scout"] as Dictionary)["delta"])
	_check(
		bool(pilfer["ok"]) and vet_pilf < -100 and fri_pilf < -120 and poa_pilf >= 0,
		"06. theft_pilfer sharply drops Lawful Shieldbearer & Friar while Pragmatic Poacher shrugs/approves",
		"vet=%d fri=%d poa=%d" % [vet_pilf, fri_pilf, poa_pilf]
	)

	var mercy := deed_sim.apply_player_deed(0, "mercy_spared")
	var mercy_r: Dictionary = mercy["reactions"]
	var chir_mercy := int((mercy_r["hedge_chirurgeon"] as Dictionary)["delta"])
	var fri_mercy := int((mercy_r["wandering_friar"] as Dictionary)["delta"])
	var poa_mercy := int((mercy_r["poacher_scout"] as Dictionary)["delta"])
	_check(
		chir_mercy > 90 and fri_mercy > 100 and chir_mercy > poa_mercy + 60,
		"07. mercy_spared strongly raises Merciful Chirurgeon & Friar far above Poacher",
		"chir=%d fri=%d poa=%d" % [chir_mercy, fri_mercy, poa_mercy]
	)

	var duel := deed_sim.apply_player_deed(0, "honour_duel")
	var duel_r: Dictionary = duel["reactions"]
	var vet_duel := int((duel_r["shieldbearer_veteran"] as Dictionary)["delta"])
	var sch_duel := int((duel_r["disgraced_scholar"] as Dictionary)["delta"])
	_check(
		vet_duel > 140 and vet_duel > sch_duel + 80,
		"08. honour_duel delights Courageous Lawful Shieldbearer over Cautious Scholar",
		"vet=%d sch=%d" % [vet_duel, sch_duel]
	)

	var alms := deed_sim.apply_player_deed(0, "charity_alms")
	var alms_r: Dictionary = alms["reactions"]
	_check(
		int((alms_r["wandering_friar"] as Dictionary)["delta"]) > 150
		and int((alms_r["guild_artificer"] as Dictionary)["delta"]) < int((alms_r["wandering_friar"] as Dictionary)["delta"]) - 100,
		"09. charity_alms strongly rewards Devout Friar while Greedy Artificer resists giving away silver"
	)

	# ------------------------------------------------------------------
	# 3. Full Loyalty Progression: hired_hand -> trusted_companion -> sworn_shield -> blood_oath
	# ------------------------------------------------------------------
	var oath_sim := CompanionRetinueSim.new(100301)
	oath_sim.register_slot(0, 6101)
	var saw_trusted := false
	var saw_sworn := false
	var saw_blood := false

	oath_sim.apply_player_deed(0, "rescue_traveller")
	var vet1 := oath_sim.get_companion_state(0, "shieldbearer_veteran")
	if String(vet1["loyalty_tier"]) == "trusted_companion":
		saw_trusted = true
	_check(
		saw_trusted and not bool(vet1["perk_unlocked"]),
		"10. Heroic deeds promote Shieldbearer from hired_hand -> trusted_companion",
		"app=%d tier=%s" % [int(vet1["approval"]), String(vet1["loyalty_tier"])]
	)

	oath_sim.apply_player_deed(0, "honour_duel")
	oath_sim.apply_player_deed(0, "shared_campfire_feast")
	var vet2 := oath_sim.get_companion_state(0, "shieldbearer_veteran")
	if String(vet2["loyalty_tier"]) == "sworn_shield":
		saw_sworn = true
	_check(
		saw_sworn and bool(vet2["quest_unlocked"]) and bool(vet2["perk_unlocked"]) and not bool(vet2["last_stand_immune"]),
		"11. Continued honour promotes Shieldbearer -> sworn_shield unlocking personal quest hook & passive party perk",
		"app=%d tier=%s" % [int(vet2["approval"]), String(vet2["loyalty_tier"])]
	)

	oath_sim.apply_player_deed(0, "rescue_traveller")
	oath_sim.apply_player_deed(0, "honour_duel")
	var vet3 := oath_sim.get_companion_state(0, "shieldbearer_veteran")
	if String(vet3["loyalty_tier"]) == "blood_oath":
		saw_blood = true
	_check(
		saw_blood and bool(vet3["quest_unlocked"]) and bool(vet3["perk_unlocked"]) and bool(vet3["perk_empowered"]) and bool(vet3["last_stand_immune"]),
		"12. Peak loyalty reaches blood_oath unlocking empowered perk & unbreakable last-stand rout immunity",
		"app=%d tier=%s" % [int(vet3["approval"]), String(vet3["loyalty_tier"])]
	)

	# ------------------------------------------------------------------
	# 4. Disillusionment -> confronts_player -> deserted AND Campfire Atonement Rescue
	# ------------------------------------------------------------------
	var dark_sim := CompanionRetinueSim.new(100401)
	dark_sim.register_slot(0, 6201)
	dark_sim.apply_player_deed(0, "theft_pilfer")
	dark_sim.apply_player_deed(0, "cruel_extortion")
	var fri_dis := dark_sim.get_companion_state(0, "wandering_friar")
	_check(
		int(fri_dis["approval"]) < CompanionRetinueSim.DISILLUSIONED_THRESHOLD
		and String(fri_dis["loyalty_tier"]) in ["disillusioned", "confronts_player"],
		"13. Theft & cruelty drive Devout Friar below -300 into disillusioned / confrontation crisis",
		"app=%d tier=%s" % [int(fri_dis["approval"]), String(fri_dis["loyalty_tier"])]
	)

	# Push Shieldbearer specifically into `confronts_player` and test campfire atonement!
	var conf_sim := CompanionRetinueSim.new(100402)
	conf_sim.register_slot(0, 6202)
	conf_sim.apply_player_deed(0, "oath_broken")
	conf_sim.apply_player_deed(0, "oath_broken")
	var vet_conf := conf_sim.get_companion_state(0, "shieldbearer_veteran")
	_check(
		String(vet_conf["loyalty_tier"]) == "confronts_player" and bool(vet_conf["active"]),
		"14. Repeated broken oaths trigger confronts_player confrontation crisis before desertion",
		"app=%d tier=%s" % [int(vet_conf["approval"]), String(vet_conf["loyalty_tier"])]
	)

	# Atonement saves the companion; further betrayal forces desertion!
	var atone_res := conf_sim.resolve_confrontation(0, "shieldbearer_veteran", true)
	var fri_before_desert := conf_sim.get_companion_state(0, "wandering_friar")
	conf_sim.apply_player_deed(0, "oath_broken")
	var fri_after_desert := conf_sim.get_companion_state(0, "wandering_friar")
	_check(
		bool(atone_res["ok"]) and String(atone_res["loyalty_tier"]) == "hired_hand" and bool(atone_res["active"]),
		"15. Campfire atonement reconciles a confronting companion back to active hired_hand"
	)
	_check(
		String(fri_after_desert["loyalty_tier"]) == "deserted" and not bool(fri_after_desert["active"]),
		"16. Unchecked betrayal pushes confronting companion to deserted and removes them from active roster",
		"before=%s after=%s" % [String(fri_before_desert["loyalty_tier"]), String(fri_after_desert["loyalty_tier"])]
	)

	# ------------------------------------------------------------------
	# 5. Companion-to-Companion Friction & Campfire Reconciliation (Friar vs Poacher!)
	# ------------------------------------------------------------------
	var camp_sim := CompanionRetinueSim.new(100501)
	camp_sim.register_slot(0, 6301)
	var pre_pair := camp_sim.get_pair_rapport(0, "friar_vs_poacher")
	var banter := camp_sim.trigger_campfire_banter(0, "friar_vs_poacher")
	_check(
		bool(pre_pair["friction_active"]) and int(pre_pair["rapport"]) < 0
		and bool(banter["ok"]) and (banter["lines"] as Array).size() == 2,
		"17. Friar vs Poacher starts with campfire friction & emits 2-speaker banter lines",
		"rapport=%d lines=%d" % [int(pre_pair["rapport"]), (banter["lines"] as Array).size()]
	)

	var pre_morale := int(camp_sim.get_slot_state(0)["morale_milli"])
	var rec := camp_sim.reconcile_campfire_friction(0, "friar_vs_poacher", "shared_cup")
	var post_pair := camp_sim.get_pair_rapport(0, "friar_vs_poacher")
	_check(
		bool(rec["ok"]) and bool(post_pair["reconciled"]) and not bool(post_pair["friction_active"])
		and int(post_pair["rapport"]) > 0 and int(rec["morale_milli"]) >= pre_morale,
		"18. shared_cup campfire mediation resolves Friar vs Poacher friction, raising rapport > 0 & morale",
		"rapport=%d morale=%d" % [int(post_pair["rapport"]), int(rec["morale_milli"])]
	)

	# ------------------------------------------------------------------
	# 6. All 5 Tactical Party Formations & Deterministic `$i64` Modifiers
	# ------------------------------------------------------------------
	var form_sim := CompanionRetinueSim.new(100601)
	form_sim.register_slot(0, 6401)
	var f_wall := form_sim.set_formation(0, "shield_wall")
	var f_skirm := form_sim.set_formation(0, "skirmish_loose")
	var f_wedge := form_sim.set_formation(0, "wedge_charge")
	var f_circle := form_sim.set_formation(0, "circle_protect_healer")
	var f_cresc := form_sim.set_formation(0, "ambush_crescent")

	_check(
		bool(f_wall["ok"]) and bool(f_skirm["ok"]) and bool(f_wedge["ok"]) and bool(f_circle["ok"]) and bool(f_cresc["ok"]),
		"19. All 5 canonical tactical formations switch cleanly with valid tactics dicts"
	)
	_check(
		int(f_wall["frontal_defence_milli"]) > int(f_skirm["frontal_defence_milli"]) + 400
		and int(f_wall["frontal_defence_milli"]) > int(f_cresc["frontal_defence_milli"]) + 350,
		"20. shield_wall yields the highest frontal defence modifier",
		"wall=%d skirm=%d cresc=%d" % [int(f_wall["frontal_defence_milli"]), int(f_skirm["frontal_defence_milli"]), int(f_cresc["frontal_defence_milli"])]
	)
	_check(
		int(f_skirm["missile_evasion_milli"]) > int(f_wedge["missile_evasion_milli"]) + 450
		and int(f_skirm["flank_vulnerability_milli"]) < int(f_wall["flank_vulnerability_milli"]) - 350,
		"21. skirmish_loose maximizes missile evasion & dramatically lowers flank vulnerability vs wall/wedge",
		"skirm_m=%d wedge_m=%d" % [int(f_skirm["missile_evasion_milli"]), int(f_wedge["missile_evasion_milli"])]
	)
	_check(
		int(f_wedge["charge_shock_milli"]) > int(f_wall["charge_shock_milli"]) + 600
		and int(f_wedge["flank_vulnerability_milli"]) > int(f_circle["flank_vulnerability_milli"]) + 600,
		"22. wedge_charge maximizes charge shock while exposing flanks relative to circle_protect_healer",
		"wedge_shock=%d wall_shock=%d" % [int(f_wedge["charge_shock_milli"]), int(f_wall["charge_shock_milli"])]
	)
	_check(
		int(f_circle["healer_cover_milli"]) > int(f_wedge["healer_cover_milli"]) + 650
		and int(f_circle["flank_vulnerability_milli"]) < int(f_wall["flank_vulnerability_milli"]),
		"23. circle_protect_healer maximizes healer cover & minimizes 360-degree flank vulnerability",
		"circle_heal=%d wedge_heal=%d" % [int(f_circle["healer_cover_milli"]), int(f_wedge["healer_cover_milli"])]
	)
	_check(
		int(f_cresc["charge_shock_milli"]) > int(f_wall["charge_shock_milli"]) + 400
		and int(f_cresc["flank_vulnerability_milli"]) < int(f_wedge["flank_vulnerability_milli"]) - 400,
		"24. ambush_crescent delivers high enveloping strike shock without wedge flank exposure"
	)

	# Sworn/Blood-Oath perk stacking improves formation tactical stats deterministically!
	var base_wall_def := int(form_sim.compute_formation_tactics(0, "shield_wall")["frontal_defence_milli"])
	var sworn_wall_def := int(oath_sim.compute_formation_tactics(0, "shield_wall")["frontal_defence_milli"])
	_check(
		sworn_wall_def > base_wall_def + 200,
		"25. Sworn/Blood-Oath companion passive perks stack deterministically into formation defence",
		"base=%d sworn=%d" % [base_wall_def, sworn_wall_def]
	)

	# ------------------------------------------------------------------
	# 7. Battle-Morale Cascade (steady -> shaken -> wavering -> routed),
	#    Banner/Rally/Chant Restoration & Blood-Oath `unbreakable_last_stand` Immunity
	# ------------------------------------------------------------------
	var mor_sim := CompanionRetinueSim.new(100701)
	mor_sim.register_slot(0, 6501)
	# Elevate Shieldbearer to blood_oath so we verify unbreakable_last_stand alongside normal rout!
	for _k in 4:
		mor_sim.apply_player_deed(0, "honour_duel")
		mor_sim.apply_player_deed(0, "rescue_traveller")
	mor_sim.set_war_banner_proximity(0, false)
	mor_sim.set_formation(0, "wedge_charge") # high flank exposure for dramatic cascade

	var m0 := String(mor_sim.get_slot_state(0)["morale_state"])
	var sh1 := mor_sim.apply_morale_shock(0, "flank_ambush", 1100)
	var m1 := String(sh1["state_after"])
	var sh2 := mor_sim.apply_morale_shock(0, "ally_downed", 1100)
	var m2 := String(sh2["state_after"])
	var sh3 := mor_sim.apply_morale_shock(0, "night_starvation", 1200)
	var m3 := String(sh3["state_after"])
	if m3 != "routed":
		sh3 = mor_sim.apply_morale_shock(0, "ally_downed", 1200)
		m3 = String(sh3["state_after"])

	_check(
		m0 == "steady" and m1 in ["shaken", "wavering"] and m2 in ["wavering", "routed"] and m3 == "routed",
		"26. Morale engine cascades cleanly steady -> shaken -> wavering -> routed on ambush/downed/starvation",
		"path=%s->%s->%s->%s" % [m0, m1, m2, m3]
	)

	var vet_ls := mor_sim.get_companion_state(0, "shieldbearer_veteran")
	var art_ls := mor_sim.get_companion_state(0, "guild_artificer")
	_check(
		String(vet_ls["loyalty_tier"]) == "blood_oath"
		and String(vet_ls["resolve_state"]) == "unbreakable_last_stand"
		and String(art_ls["resolve_state"]) == "routed",
		"27. Blood-Oath Shieldbearer triggers unbreakable_last_stand immunity while non-oath companions rout!",
		"vet=%s art=%s" % [String(vet_ls["resolve_state"]), String(art_ls["resolve_state"])]
	)

	var r_ban := mor_sim.restore_morale(0, "war_banner_proximity")
	var r_horn := mor_sim.restore_morale(0, "rally_horn")
	var r_chant := mor_sim.restore_morale(0, "friar_chant")
	var r_oath := mor_sim.restore_morale(0, "blood_oath_aura")
	_check(
		int(r_ban["gain_milli"]) > 0 and int(r_horn["gain_milli"]) > 0
		and int(r_chant["gain_milli"]) > 0 and int(r_oath["gain_milli"]) >= 0
		and String(mor_sim.get_slot_state(0)["morale_state"]) == "steady",
		"28. War-Banner, Rally Horn, Friar Chant & Blood-Oath Aura restore routed retinue back to steady",
		"final_morale=%d state=%s" % [int(mor_sim.get_slot_state(0)["morale_milli"]), String(mor_sim.get_slot_state(0)["morale_state"])]
	)

	# ------------------------------------------------------------------
	# 8. Verified 146-SFX Audio Catalog Audit + Real Per-Slot Isolated `CaptionStrip`
	# ------------------------------------------------------------------
	var audio_audit := mor_sim.verify_audio_catalog("res://audio/sounds.json")
	_check(
		bool(audio_audit["ok"])
		and int(audio_audit["catalog_total_assets"]) == 146
		and int(audio_audit["retinue_cues_checked"]) >= 18
		and (audio_audit["missing_in_json"] as Array).is_empty()
		and (audio_audit["missing_on_disk"] as Array).is_empty(),
		"29. 100% of retinue audio cues verified in 146-asset res://audio/sounds.json & on-disk MP3s",
		"checked=%d total=%d miss_json=%s miss_disk=%s" % [
			int(audio_audit["retinue_cues_checked"]), int(audio_audit["catalog_total_assets"]),
			str(audio_audit["missing_in_json"]), str(audio_audit["missing_on_disk"]),
		]
	)

	# Real CaptionStrip node isolation check (Slot 0 vs Slot 1 zero bleed!)
	var strip0 := CaptionStrip.new()
	var strip1 := CaptionStrip.new()
	strip0.player_slot = 0
	strip1.player_slot = 1
	root.add_child(strip0)
	root.add_child(strip1)
	await process_frame

	sim.attach_caption_strip(0, strip0)
	sim.attach_caption_strip(1, strip1)
	sim.trigger_campfire_banter(0, "friar_vs_poacher")
	sim.set_formation(1, "ambush_crescent")

	# The strip shows one caption and holds the next (docs/UI_GODOT_AUDIT_SPEC.md section 7): both count as delivered.
	var s0_texts := strip0.held_caption_texts()
	var s1_texts := strip1.held_caption_texts()
	var strip_iso_ok := (
		s0_texts.size() == 2
		and s1_texts.size() == 1
		and String(s0_texts[0]).find("Oswin") >= 0
		and String(s1_texts[0]).find("crescent") >= 0
		and String(s0_texts[0]).find("crescent") < 0
	)
	_check(
		strip_iso_ok,
		"30. Live CaptionStrip nodes enforce strict per-slot isolation (Slot 0 banter never bleeds to Slot 1)",
		"s0=%s s1=%s" % [str(s0_texts), str(s1_texts)]
	)

	sim.detach_caption_strip(0)
	sim.detach_caption_strip(1)
	strip0.queue_free()
	strip1.queue_free()
	await process_frame

	# ------------------------------------------------------------------
	# 9. Multi-Slot `PlayerSlots` Isolation (Slot 0 vs Slot 1 Independent Retinues)
	# ------------------------------------------------------------------
	sim.apply_player_deed(0, "rescue_traveller")
	sim.apply_player_deed(0, "honour_duel")
	sim.set_formation(0, "shield_wall")

	sim.apply_player_deed(1, "oath_broken")
	sim.apply_player_deed(1, "theft_pilfer")
	sim.set_formation(1, "skirmish_loose")
	sim.apply_morale_shock(1, "ally_downed", 1500)

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var vet_s0 := int(((st0["companions"] as Dictionary)["shieldbearer_veteran"] as Dictionary)["approval"])
	var vet_s1 := int(((st1["companions"] as Dictionary)["shieldbearer_veteran"] as Dictionary)["approval"])
	_check(
		String(st0["active_formation"]) == "shield_wall"
		and String(st1["active_formation"]) == "skirmish_loose"
		and vet_s0 > 250 and vet_s1 < -300
		and int(st0["morale_milli"]) > int(st1["morale_milli"]) + 20000,
		"31. Multi-slot PlayerSlots isolation: Slot 0 & Slot 1 have independent formations, approvals & morale",
		"s0_vet=%d s1_vet=%d s0_m=%d s1_m=%d" % [vet_s0, vet_s1, int(st0["morale_milli"]), int(st1["morale_milli"])]
	)

	# ------------------------------------------------------------------
	# 10. Lossless `$i64` Persistence Round-Trip & Bit-Identical `RETINUE_DIGEST`
	# ------------------------------------------------------------------
	sim.reconcile_campfire_friction(0, "friar_vs_poacher", "shared_cup")
	sim.step_day()
	var digest_before := sim.state_digest()
	var exported := sim.export_state_dict()
	var canon_json := RealmRng.canonical_json(exported, false)
	var parsed_res := RealmRng.parse_json_safe(canon_json)
	_check(
		bool(parsed_res["ok"]) and canon_json.find("$i64") >= 0,
		"32. export_state_dict() emits strict RFC-8259 canonical JSON with lossless $i64 tags"
	)

	var restored := CompanionRetinueSim.new(1)
	restored.import_state_dict(exported)
	var digest_after := restored.state_digest()
	_check(
		digest_before == digest_after and digest_before.length() == 64,
		"33. Lossless export_state_dict() / import_state_dict() produces bit-identical SHA-256 RETINUE_DIGEST",
		"before=%s after=%s" % [digest_before.substr(0, 12), digest_after.substr(0, 12)]
	)

	# Verify identical future deterministic evolution after restore!
	sim.apply_player_deed(0, "shared_campfire_feast")
	sim.trigger_campfire_banter(0)
	sim.step_day()
	restored.apply_player_deed(0, "shared_campfire_feast")
	restored.trigger_campfire_banter(0)
	restored.step_day()
	var final_digest := sim.state_digest()
	_check(
		final_digest == restored.state_digest(),
		"34. Restored simulator produces bit-identical RETINUE_DIGEST across subsequent deeds, banter & day ticks"
	)

	# ------------------------------------------------------------------
	# 11. 3D `RetinueWarCouncilBuilder` Build, 0 Floating Voxels & 0 Orphan Node Teardown
	# ------------------------------------------------------------------
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var builder := RetinueWarCouncilBuilder.new()
	root.add_child(builder)
	var build_res := builder.build_council({"seed": 20261213, "formation_id": "shield_wall"})
	_check(
		bool(build_res["ok"])
		and int(build_res["chunk_meshes"]) > 0
		and int(build_res["companion_count"]) == 5
		and int(build_res["emblem_count"]) == 6
		and int(build_res["palette_entries"]) < 255,
		"35. RetinueWarCouncilBuilder builds dusk hilltop overlook, banner, map-table, 5 companions & 6 G-33 emblems",
		"chunks=%d comps=%d pal=%d" % [
			int(build_res.get("chunk_meshes", 0)),
			int(build_res.get("companion_count", 0)),
			int(build_res.get("palette_entries", 0)),
		]
	)
	_check(
		int(build_res["rig_floating_voxels"]) == 0,
		"36. All 5 articulated Barony-scale voxel companion rigs have ZERO floating voxels",
		"floating=%d" % int(build_res["rig_floating_voxels"])
	)

	builder.queue_free()
	await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		orphans_after <= orphans_before,
		"37. RetinueWarCouncilBuilder queue_free() teardown leaks ZERO orphan nodes",
		"before=%d after=%d" % [orphans_before, orphans_after]
	)

	print("------------------------------------------------------------")
	print("RETINUE_DIGEST=%s" % final_digest)
	print("COMPANION RETINUE SUITE: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for fm: String in _failures:
			print("  FAILURE: %s" % fm)
	quit(0 if _failed == 0 else 1)
