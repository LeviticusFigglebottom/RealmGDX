extends SceneTree
## Step 5b M7 Progression, Companions, Property, Banking/Council & Crime Screens
## Comprehensive Headless + Forward+ Visual Capture Verification Suite.
##
## Headless run (deterministic, run twice for bit-identical DIGEST):
##   godot --headless --path game --script res://ui/screens_m7/tests/test_m7_screens.gd
## Forward+ 1600x900 2x2 quad showcase capture:
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://ui/screens_m7/tests/test_m7_screens.gd -- --capture
## Exit code = number of failed checks (0 = PASS).

const SkinLib := preload("res://ui/ui_skin.gd")
const DataRootLib := preload("res://core/data_root.gd")
const CharacterScreenT := preload("res://ui/screens_m7/character_screen.gd")
const CompPropScreenT := preload("res://ui/screens_m7/companions_property_screen.gd")
const BankCouncilScreenT := preload("res://ui/screens_m7/banking_council_screen.gd")
const CrimeStatusScreenT := preload("res://ui/screens_m7/crime_status_screen.gd")

const SHOWCASE_PATH := "res://ui/screens_m7/tests/results/m7_screens_showcase.png"

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player\b', "static player variable"],
	[r'static var (local_)?(player|controller)s?\s*[:=]', "static player/controller store"],
	[r'static var player_\w+', "static per-player store"],
	[r'/root/(Player|player)\b', "fixed /root/Player path"],
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "node path to Player"],
	[r'get_first_node_in_group\(&?"player"\)', "player group lookup"],
	[r'add_to_group\(&?"player"\)', "player group membership"],
	[r'PlayerController\.(instance|current|singleton)', "controller singleton"],
	[r'Engine\.(register|get)_singleton\(&?"Player', "engine player singleton"],
	[r'\b(is_local_player|local_player|the_player|current_player|active_player|global_player)\b', "player singleton identifier"],
]

const FORBIDDEN_PATTERNS := [
	[r'(?<!\.)\brandf\s*\(', "raw randf()"],
	[r'(?<!\.)\brandi\s*\(', "raw randi()"],
	[r'(?<!\.)\brandomize\s*\(', "raw randomize()"],
	[r'\bRandomNumberGenerator\b', "RandomNumberGenerator"],
	[r'\bvar_to_bytes\b', "var_to_bytes"],
	[r'\bstore_var\s*\(', "store_var"],
]

var _passed := 0
var _failed := 0
var _digest_payload: Dictionary = {}
var _cleanup_nodes: Array[Node] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s" % [gate, msg])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s" % [gate, msg])


func _all_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _all_upright(ch):
			return false
	return true


func _theme_passes_hard_rules(th: Theme, label: String) -> bool:
	if th == null:
		return false
	var sb: StyleBox = th.get_stylebox("panel", "PanelContainer")
	var sbt: StyleBox = sb  # texture-art skins are a nine-slice StyleBox, not a StyleBoxTexture
	var margin_ok: bool = sbt != null \
		and sbt.content_margin_left >= 26.0 \
		and sbt.content_margin_right >= 26.0 \
		and sbt.content_margin_top >= 26.0 \
		and sbt.content_margin_bottom >= 26.0
	var contrast_ok: bool = float(th.get_meta("body_contrast", 0.0)) >= 4.5
	var upright_ok: bool = bool(th.get_meta("upright_text", false))
	var json_ok: bool = String(th.get_meta("source", "")) == "data_json"
	if not (margin_ok and contrast_ok and upright_ok and json_ok):
		print("    [RULE DETAIL] %s margin_ok=%s contrast=%.2f upright=%s source=%s" % [
			label, str(margin_ok), float(th.get_meta("body_contrast", 0.0)), str(upright_ok), String(th.get_meta("source", ""))
		])
	return margin_ok and contrast_ok and upright_ok and json_ok


func _free_tracked_nodes() -> void:
	for n: Node in _cleanup_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_cleanup_nodes.clear()


func _create_demo_chronicle() -> Object:
	if not ClassDB.class_exists("Chronicle"):
		return null
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	if not bool(ch.create(DataRootLib.preset_path("old_empire"), 1, DataRootLib.schema_path())):
		return null
	ch.run_years(3)
	return ch


func _build_fixture_world() -> Dictionary:
	var ch: Object = _create_demo_chronicle()

	# 1. PlayerSlots + CommandBus (Slot 0 = 1001, Slot 1 = 2002)
	var pslots := PlayerSlots.new()
	pslots.join(1001, 10, 0)
	pslots.join(2002, 10, 1)
	var bus := CommandBus.new(pslots)
	var sim_cmds: Array[Dictionary] = []
	bus.sim_sink = func(c: GameCommand) -> void:
		sim_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op), "args": c.args.duplicate(true)})

	# 2. ProgressionWorld (WeaponSkills + FactionLedger + CompanionParty + PropertyDeeds)
	var prog := ProgressionWorld.new(7701)
	prog.join_player(0, "Callum MacBain", 1400, 1001, 1001)
	prog.join_player(1, "Aurelia Vance", 900, 1002, 2002)

	# Slot 0 weapon mastery across all 6 families
	for _i in 175:
		prog.weapon_skills.record_combat_use(0, "wpn.blade.arming", "riposte", {"target_kind": "live_foe", "threat_mult": 1.25})
	for _i in 95:
		prog.weapon_skills.record_combat_use(0, "wpn.polearm.spear", "brace_stop", {"target_kind": "live_foe", "threat_mult": 1.1})
	for _i in 45:
		prog.weapon_skills.record_combat_use(0, "wpn.ranged.longbow", "headshot", {"target_kind": "live_foe"})
	for _i in 22:
		prog.weapon_skills.record_combat_use(0, "wpn.blunt.mace", "heavy_hit", {"target_kind": "live_foe"})
	for _i in 10:
		prog.weapon_skills.record_combat_use(0, "wpn.short.dagger", "light_hit", {"target_kind": "live_foe"})
	for _i in 6:
		prog.weapon_skills.record_combat_use(0, "wpn.unarmed.fists", "grapple", {"target_kind": "live_foe"})

	# Slot 1 distinct weapon mastery (Short + Unarmed)
	for _i in 105:
		prog.weapon_skills.record_combat_use(1, "wpn.short.dagger", "backstab", {"target_kind": "live_foe", "threat_mult": 1.15})
	for _i in 42:
		prog.weapon_skills.record_combat_use(1, "wpn.unarmed.fists", "shove_hazard", {"target_kind": "live_foe"})

	# Slot 0 faction standing: Iron Crown -> Councillor (rank 5), Hearth Watch -> Sworn (rank 2)
	for _i in 9:
		prog.faction_ledger.record_deed(0, "iron_crown", "defend_town", 1001, 1.5)
	prog.faction_ledger.promote_rank(0, "iron_crown", true, prog.current_tick)
	for _i in 3:
		prog.faction_ledger.record_deed(0, "hearth_watch", "escort_caravan", 1003, 1.2)
	prog.faction_ledger.promote_rank(0, "hearth_watch", false, prog.current_tick)
	# Propose an open council motion on Iron Crown
	var mot_res := prog.faction_ledger.propose_motion(0, "iron_crown", "lower_tariff", "Lower Bridge & Grain Tariff")
	var motion_id := String(mot_res.get("motion_id", ""))

	# Slot 1 faction standing: Free Guild -> Initiate (rank 1); Iron Crown stays Outsider (cannot vote!)
	for _i in 2:
		prog.faction_ledger.record_deed(1, "free_guild", "civic_service", 1002, 1.3)
	prog.faction_ledger.promote_rank(1, "free_guild", false, prog.current_tick)

	# Slot 0 companions (Alden -> Loyal, Bram -> Warm/Loyal, Vespera -> Strained)
	prog.companion_party.recruit_companion(0, "comp_alden", prog.current_tick)
	prog.companion_party.recruit_companion(0, "comp_bram", prog.current_tick)
	prog.companion_party.recruit_companion(0, "comp_vespera", prog.current_tick)
	prog.companion_party.apply_deed(0, "help_poor", 2.4)
	prog.companion_party.apply_deed(0, "help_poor", 1.8)
	prog.companion_party.issue_order(0, "hold", "comp_bram")

	# Slot 1 companion (Torin only)
	prog.companion_party.recruit_companion(1, "comp_torin", prog.current_tick)

	# Slot 0 properties: buy Oaklane Cottage #12 + inherit Chalkridge Townhouse #19
	prog.buy_property(0, 12)
	prog.property_deeds.stash_deposit(0, 12, "hearth_salt", 4)
	prog.property_deeds.stash_deposit(0, 12, "steel_ingot", 2)
	prog.property_deeds.record_notable_death(72057594037929019, prog.current_tick)
	prog.property_deeds.claim_inheritance(0, 19, 0.10, false, prog.current_tick)

	# Slot 1 property: buy Moorstone Croft #31
	prog.buy_property(1, 31)

	# 3. M8Session / M8EconomySiege (real Chronicle-seeded Counting Houses, Loans, LoCs, Siege & Embargo)
	var m8 := M8Session.new(7701)
	var branch_ids: Array[int] = []
	var walled_id := 0
	var embargo_id := 0
	if ch != null:
		m8.seed_from_chronicle(ch, 8)
		for sid: int in WorldSilhouettes.sorted_int_keys(m8.world.settlements):
			var s: Dictionary = m8.world.settlements[sid]
			if bool(s.get("has_counting_house", false)) and branch_ids.size() < 2:
				branch_ids.append(sid)
			if bool(s.get("has_walls", false)) and walled_id == 0:
				walled_id = sid
			if embargo_id == 0 and sid != walled_id:
				embargo_id = sid
	if branch_ids.is_empty():
		# Fallback synthetic settlements if Chronicle DLL unavailable
		m8.world.settlements[201] = {"id": 201, "name": "Ashilwyn", "tier": 3, "has_counting_house": true, "has_walls": true, "owner": 1, "grain_price": 1.0, "luxury_price": 20.0}
		m8.world.settlements[202] = {"id": 202, "name": "Belorgard", "tier": 2, "has_counting_house": true, "has_walls": true, "owner": 1, "grain_price": 1.0, "luxury_price": 20.0}
		m8.civic.sync_from_world()
		branch_ids = [201, 202]
		walled_id = 201
		embargo_id = 202
	var b0: int = branch_ids[0]
	var b1: int = branch_ids[1] if branch_ids.size() > 1 else branch_ids[0]
	m8.join_slot(0, "Callum MacBain", b0, 1500)
	m8.join_slot(1, "Aurelia Vance", b1, 800)

	m8.civic.bank_deposit(0, b0, 450, m8.travel)
	m8.civic.bank_deposit(0, b1, 200, m8.travel)
	var loc_res := m8.civic.bank_issue_letter_of_credit(0, b0, 150, m8.travel, true)
	var loc_id := int(loc_res.get("loc_id", 0))
	var loan_res := m8.civic.bank_take_loan(0, b0, 200, 14, 150, m8.travel)
	var loan_id := int(loan_res.get("loan_id", 0))
	m8.civic.advance_bank_days(3)

	# Slot 1 bank account (strictly isolated)
	m8.civic.bank_deposit(1, b1, 90, m8.travel)

	# Active siege & embargo
	if walled_id != 0:
		m8.civic.start_siege(walled_id, 99, "trebuchet")
		m8.civic.bombard_wall(walled_id, "north_wall", "trebuchet", 3)
	if embargo_id != 0:
		m8.civic.set_embargo(embargo_id, true, "grain_dispute")

	# 4. NotablesV2Sim + PoliticalActions (Succession & Notable Ambitions)
	var nsim := NotablesV2Sim.new(101)
	nsim.seed_synthetic_fixture("imperial_succession")
	nsim.assign_ambition(100005, "claim_seat", 500001)
	nsim.assign_ambition(100008, "monopolize_trade", 300002)
	nsim.assign_ambition(100006, "crush_rival", 100005, 100005)
	nsim.step_days(8)
	var politics := PoliticalActions.new(nsim)
	politics.join_slot(0, "Callum MacBain", 500001, 300001, 300, 24.0)
	politics.join_slot(1, "Aurelia Vance", 500001, 300002, 200, 12.0)

	# 5. CcSession (TrialSim + DisguiseSim + UnderworldSim)
	var cc_data := CcData.new()
	var cc := CcSession.new(cc_data, 7701)
	cc.join_slot(0, "Callum MacBain", 420, "clanfolk", 1001)
	cc.join_slot(1, "Aurelia Vance", 260, "imperial", 2002)

	# Slot 0 crimes across 2 jurisdictions + disguise + underworld + active court trial
	cc.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "crown_watch", "bounty_delta": 90, "hops": 0, "confidence": 230, "tick": 1440})
	cc.trials.record_crime(0, {"deed_kind": "Smuggle", "faction_id": "crown_watch", "bounty_delta": 50, "hops": 1, "confidence": 160, "tick": 1500})
	cc.trials.record_crime(0, {"deed_kind": "Bribe", "faction_id": "merchant_guild", "bounty_delta": 80, "hops": 1, "confidence": 175, "tick": 1560})
	cc.disguise.set_wanted_profile(0, true, 220, 0.62, 1, [9001, 9002], 1001, 1560)
	cc.disguise.equip_disguise(0, {
		"garb_faction": "crown_watch",
		"garb_culture": "imperial",
		"garb_role": "guard",
		"hood_mask_cover": 0.65,
		"badge_kind": "forged",
		"badge_quality": 0.72,
		"integrity": 0.84,
		"voice_accent_match": 0.88,
		"soot_or_marks": 0.08,
	})
	cc.underworld.set_standing(0, "thieves_guild", 38)
	cc.underworld.set_standing(0, "smugglers_ring", 16)
	cc.underworld.register_item(0, {"item_id": "stolen_chalice", "name": "Gilded Tax Chalice", "base_value_cp": 180, "stolen": true, "notoriety": 0.45})
	cc.underworld.register_item(0, {"item_id": "stolen_seal", "name": "Warden Signet", "base_value_cp": 120, "stolen": true, "notoriety": 0.35})
	cc.underworld.start_launder_item(0, "thieves_guild", "stolen_seal", 1560)
	cc.underworld.accept_contract(0, "thieves_guild", "Intercept Toll Ledgers", 140, 14)

	cc.trials.begin_trial(
		0,
		"crown_watch",
		{"judge_id": 8801, "name": "Magistrate Severus", "culture_id": "imperial", "honest": 40, "cruel": 20, "greedy": -10, "lawful": 65},
		[
			{"witness_id": 9001, "name": "Gatewarden Corin", "hops": 0, "confidence": 225, "distortion": 5, "credibility": 1.0},
			{"witness_id": 9002, "name": "Dockhand Pip", "hops": 2, "confidence": 140, "distortion": 45, "credibility": 0.8},
		],
		[{"item_id": "ev_ledger", "label": "Smudged Gate Tallies", "weight": 11.0}],
		"arrested",
		1600
	)

	# Slot 1 isolated crime state (1 small merchant_guild bounty, no disguise, no trial, different syndicate)
	cc.trials.record_crime(1, {"deed_kind": "Theft", "faction_id": "merchant_guild", "bounty_delta": 45, "hops": 1, "confidence": 170, "tick": 1520})
	cc.underworld.set_standing(1, "smugglers_ring", 60)

	var stewardship := {
		12: {"building_id": 12, "leased": true, "tenant": "Weaver Bram", "rent_cp": 14, "steward": "Factor-Leased"},
		19: {"building_id": 19, "leased": false, "tenant": "", "rent_cp": 0, "steward": "Owner-Kept"},
	}

	return {
		"chronicle": ch,
		"pslots": pslots, "bus": bus, "sim_cmds": sim_cmds,
		"prog": prog, "motion_id": motion_id,
		"m8": m8, "branch0": b0, "branch1": b1, "loc_id": loc_id, "loan_id": loan_id,
		"walled_id": walled_id, "embargo_id": embargo_id,
		"nsim": nsim, "politics": politics,
		"cc": cc, "stewardship": stewardship,
	}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--capture" in args:
		await _run_visual_capture()
		await process_frame
		quit(_failed)
		return

	print("=========================================================================")
	print("REALMGDX STEP 5b — M7 PROGRESSION, BANKING/COUNCIL & CRIME SCREENS SUITE")
	print("=========================================================================")
	var t0 := Time.get_ticks_msec()

	var fx: Dictionary = _build_fixture_world()
	await _test_character_screen(fx)
	await _test_companions_property_screen(fx)
	await _test_banking_council_screen(fx)
	await _test_crime_status_screen(fx)
	await _test_all_13_skins_invariance(fx)
	await _test_two_player_isolation(fx)
	_test_static_lint()

	_free_tracked_nodes()
	await process_frame

	var digest: String = RealmRng.hash_variant(_digest_payload)
	var elapsed: int = Time.get_ticks_msec() - t0
	print("-------------------------------------------------------------------------")
	print("M7 SCREENS SUITE: %s (%d/%d passed, failed=%d, %d ms)" % [
		"PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed, _failed, elapsed
	])
	print("DIGEST=%s" % digest)
	print("=========================================================================")
	quit(_failed)


# ==============================================================================
# 1. CharacterScreen (WeaponSkills + FactionLedger + Personal Honours)
# ==============================================================================
func _test_character_screen(fx: Dictionary) -> void:
	print("-- 1. CharacterScreen: Weapon Mastery, Perks, Faction Ranks & Personal Honours --")
	var scr: CharacterScreen = CharacterScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var promote_calls: Array = []
	var promote_cb := func(sl: int, fid: String, res: Dictionary) -> Dictionary:
		promote_calls.append({"slot": sl, "faction": fid, "ok": bool(res.get("ok", false))})
		return res

	var extra_h: Array = [
		{"kind": "deed", "glyph": "❖", "title": "Defender of Draidor Gate", "detail": "Held the north ford against raiders"},
	]
	scr.bind(0, fx["prog"], "clanfolk", false, false, fx["bus"], 1001, extra_h, promote_cb)
	await process_frame

	_ok("CHR", scr.active_skin_id == "clanfolk" and _theme_passes_hard_rules(scr.active_theme, "char:clanfolk"),
		"CharacterScreen loads Clanfolk JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("CHR", _all_upright(scr), "CharacterScreen has strictly upright Controls (rotation == 0)")

	var skills := scr.get_weapon_skills_summary()
	var blade_lvl := 0
	for s: Dictionary in skills:
		if String(s["family"]) == "blade":
			blade_lvl = int(s["level"])
	var perks := scr.get_unlocked_perk_ids("blade")
	var facs := scr.get_factions_summary()
	var honours := scr.get_personal_honours()
	_ok("CHR", skills.size() == 6 and blade_lvl >= 75 and perks.size() >= 3 and facs.size() >= 4 and honours.size() >= 4,
		"Live ProgressionWorld binding: 6 weapon families (Blade Lv %d, %d perks), %d factions, %d honours" % [
			blade_lvl, perks.size(), facs.size(), honours.size()
		])

	# Tabs + Rank promotion + Rank verb through CommandBus
	var tabs_ok := scr.select_tab(&"skills") and scr.select_family("polearm") \
		and scr.select_tab(&"factions") and scr.select_faction("hearth_watch") \
		and scr.select_tab(&"honours") and scr.select_tab(&"overview")
	var prom_res := scr.request_promote_rank("hearth_watch")
	var verb_res := scr.invoke_faction_verb("iron_crown", "requisition_supplies")
	var flushed := (fx["bus"] as CommandBus).flush()
	var saw_prom := false
	var saw_verb := false
	for sc: Dictionary in (fx["sim_cmds"] as Array):
		if String(sc["op"]) == "promote_rank" and int(sc["slot"]) == 0:
			saw_prom = true
		elif String(sc["op"]) == "invoke_rank_verb" and int(sc["slot"]) == 0:
			saw_verb = true
	_ok("CHR", tabs_ok and bool(prom_res["ok"]) and bool(verb_res["ok"]) and flushed >= 2 and saw_prom and saw_verb and promote_calls.size() == 1,
		"Tabs, rank promotion (Hearth Watch -> %s) & rank verb route via CommandBus" % String(prom_res.get("rank_id", "")))

	# Error & Empty states (already max rank on Iron Crown, unknown tab, null world)
	var max_res := scr.request_promote_rank("iron_crown")
	var bad_tab := not scr.select_tab(&"nonexistent") and scr.get_error() != ""
	scr.bind(0, null, "clanfolk")
	await process_frame
	var empty_ok := scr.get_weapon_skills_summary().is_empty() and scr.get_factions_summary().is_empty() and scr.get_personal_honours().is_empty()
	_ok("CHR", (not bool(max_res["ok"])) and bad_tab and empty_ok,
		"Error states (max-rank refusal, bad tab) & empty unbound state handled cleanly")

	_digest_payload["character"] = {
		"blade_lvl": blade_lvl,
		"blade_perks": perks.size(),
		"honours": honours.size(),
		"promote_ok": bool(prom_res["ok"]),
		"empty_ok": empty_ok,
	}


# ==============================================================================
# 2. CompanionsPropertyScreen (CompanionParty + PropertyDeeds)
# ==============================================================================
func _test_companions_property_screen(fx: Dictionary) -> void:
	print("-- 2. CompanionsPropertyScreen: Roster, Morale/Bond, Orders/Dismiss & Property Deeds --")
	var scr: CompanionsPropertyScreen = CompPropScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var cb_log: Array = []
	var cbs := {
		"order": func(sl: int, cid: String, ord_s: String, res: Dictionary) -> Dictionary:
			cb_log.append(["order", sl, cid, ord_s])
			return res,
		"dismiss": func(sl: int, cid: String, res: Dictionary) -> Dictionary:
			cb_log.append(["dismiss", sl, cid])
			return res,
		"lease": func(sl: int, bid: int, info: Dictionary) -> Dictionary:
			cb_log.append(["lease", sl, bid, bool(info["leased"])])
			return {"ok": true},
		"transfer": func(sl: int, bid: int, to_sl: int) -> Dictionary:
			cb_log.append(["transfer", sl, bid, to_sl])
			return {"ok": true},
	}

	scr.bind(0, fx["prog"], "hearthfolk", false, false, fx["bus"], 1001, fx["stewardship"], cbs)
	await process_frame

	_ok("CMP", scr.active_skin_id == "hearthfolk" and _theme_passes_hard_rules(scr.active_theme, "cp:hearthfolk"),
		"CompanionsPropertyScreen loads Hearthfolk JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("CMP", _all_upright(scr), "CompanionsPropertyScreen has strictly upright Controls (rotation == 0)")

	var party := scr.get_party_summary()
	var deeds := scr.get_deeds_summary()
	_ok("CMP", party.size() == 3 and deeds.size() == 2,
		"Live CompanionParty (3 active companions) & PropertyDeeds (2 deeds: bought + inherited) bound")

	# Orders, Lease toggle, Set Hearth, Dismiss, Transfer (use a fresh isolated ProgressionWorld for destructive actions)
	var ord_res := scr.issue_companion_order("charge", "comp_alden")
	var hearth_res := scr.set_selected_hearth(19)
	var lease_res := scr.toggle_property_lease(19, "Miller Oswin", 16)
	var tabs_ok := scr.select_tab(&"companions") and scr.select_tab(&"properties") and scr.select_tab(&"overview")
	(fx["bus"] as CommandBus).flush()
	var stw19 := scr.get_property_stewardship(19)
	_ok("CMP", tabs_ok and bool(ord_res["ok"]) and bool(hearth_res["ok"]) and bool(lease_res["ok"]) and bool(stw19["leased"]),
		"Companion order ('charge'), Set Hearth (#19) & Property Lease ('Miller Oswin') update live + callbacks")

	# Test dismiss & transfer on a scratch copy so Slot 0 fixture stays intact for showcase/MP tests
	var scratch_prog := ProgressionWorld.new(8801)
	scratch_prog.join_player(0, "Test Owner", 1200, 1001, 1001)
	scratch_prog.join_player(1, "Heir Slot", 500, 1002, 2002)
	scratch_prog.companion_party.recruit_companion(0, "comp_hilda", 100)
	scratch_prog.buy_property(0, 31)
	scr.bind(0, scratch_prog, "hearthfolk", false, false, null, 0, {}, cbs)
	await process_frame
	var dis_res := scr.dismiss_selected_companion("comp_hilda")
	var trf_res := scr.transfer_property_deed(31, 1)
	var after_empty := scr.get_party_summary().is_empty() and scr.get_deeds_summary().is_empty() \
		and scratch_prog.property_deeds.get_slot_deeds(1).size() == 1
	_ok("CMP", bool(dis_res["ok"]) and bool(trf_res["ok"]) and after_empty,
		"Dismiss companion & Transfer deed (Slot 0 -> Slot 1) work cleanly with callbacks")

	# Error & Empty states (order empty party, dismiss missing companion, invalid tab)
	var err_ord := not bool(scr.issue_companion_order("hold")["ok"]) and scr.get_error() != ""
	var err_dis := not bool(scr.dismiss_selected_companion("comp_hilda")["ok"])
	var err_tab := not scr.select_tab(&"bogus")
	_ok("CMP", err_ord and err_dis and err_tab,
		"Empty party/deeds & error states (order on empty, double dismiss, bad tab) handled cleanly")

	_digest_payload["companions_property"] = {
		"party_n": party.size(),
		"deeds_n": deeds.size(),
		"cb_count": cb_log.size(),
		"transfer_ok": after_empty,
	}


# ==============================================================================
# 3. BankingCouncilScreen (M8EconomySiege + FactionLedger + PoliticalActions)
# ==============================================================================
func _test_banking_council_screen(fx: Dictionary) -> void:
	print("-- 3. BankingCouncilScreen: Vaults, Loans, LoCs, Sieges/Embargoes, Council Votes & Succession --")
	var scr: BankingCouncilScreen = BankCouncilScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var vote_log: Array = []
	var cbs := {
		"vote": func(sl: int, fid: String, mid: String, vc: String, res: Dictionary) -> Dictionary:
			vote_log.append([sl, fid, mid, vc, bool(res.get("ok", false))])
			return res,
	}
	var m8: M8Session = fx["m8"]
	scr.bind(0, m8.civic, fx["prog"], fx["politics"], "imperial", false, false, m8.travel, fx["bus"], 1001, cbs)
	await process_frame

	_ok("BKC", scr.active_skin_id == "imperial" and _theme_passes_hard_rules(scr.active_theme, "bc:imperial"),
		"BankingCouncilScreen loads Imperial regal JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("BKC", _all_upright(scr), "BankingCouncilScreen has strictly upright Controls (rotation == 0)")

	var bank := scr.get_bank_summary()
	var locs := scr.get_letters_of_credit()
	var sieges := scr.get_active_sieges()
	var embargoes := scr.get_active_embargoes()
	var motions := scr.get_council_motions()
	var succ := scr.get_succession_summary()
	var ambs := scr.get_notable_ambitions()
	_ok("BKC", float(bank.get("total_deposits", 0.0)) > 400.0 and (bank.get("loans", []) as Array).size() == 1
		and locs.size() == 1 and sieges.size() >= 1 and embargoes.size() >= 1
		and motions.size() >= 1 and succ.size() >= 1 and ambs.size() >= 3,
		"Live binding: deposits=%.1f cp, 1 loan, 1 LoC, %d sieges, %d embargoes, %d motions, %d ambitions" % [
			float(bank.get("total_deposits", 0.0)), sieges.size(), embargoes.size(), motions.size(), ambs.size()
		])

	# Cast Vote, Deposit/Withdraw, Back Ambition via CommandBus
	var tabs_ok := scr.select_tab(&"banking") and scr.select_tab(&"council") and scr.select_tab(&"succession") and scr.select_tab(&"overview")
	var dep_res := scr.deposit_coin(int(fx["branch0"]), 40)
	var wd_res := scr.withdraw_coin(int(fx["branch0"]), 40)
	var amb_res := scr.back_notable_ambition(100005, "claim_seat", 20)
	var vote_res := scr.cast_vote("aye", "iron_crown", String(fx["motion_id"]))
	var dup_vote := scr.cast_vote("nay", "iron_crown", String(fx["motion_id"]))
	var flushed := (fx["bus"] as CommandBus).flush()
	_ok("BKC", tabs_ok and bool(dep_res["ok"]) and bool(wd_res["ok"]) and bool(amb_res["ok"]) and bool(vote_res["ok"])
		and (not bool(dup_vote["ok"])) and flushed >= 4 and vote_log.size() == 2,
		"Deposit/Withdraw, Back Ambition & Cast Vote (Aye) work via CommandBus; duplicate vote rejected cleanly")

	# Overdraft error + Empty unbound state
	var over_res := scr.withdraw_coin(int(fx["branch0"]), 999999)
	var over_err := (not bool(over_res["ok"])) and scr.get_error() != ""
	scr.bind(0, null, null, null, "imperial")
	await process_frame
	var empty_ok := scr.get_council_motions().is_empty() and scr.get_letters_of_credit().is_empty() and scr.get_succession_summary().is_empty()
	_ok("BKC", over_err and empty_ok, "Overdraft guard & empty unbound Banking/Council state handled cleanly")

	_digest_payload["banking_council"] = {
		"locs": locs.size(),
		"sieges": sieges.size(),
		"embargoes": embargoes.size(),
		"vote_ok": bool(vote_res["ok"]),
		"dup_rejected": not bool(dup_vote["ok"]),
		"amb_ok": bool(amb_res["ok"]),
	}


# ==============================================================================
# 4. CrimeStatusScreen (CcSession: TrialSim + DisguiseSim + UnderworldSim)
# ==============================================================================
func _test_crime_status_screen(fx: Dictionary) -> void:
	print("-- 4. CrimeStatusScreen: Bounties, Disguise/Heat, Fences, Court Docket & Plea/Fine Actions --")
	var scr: CrimeStatusScreen = CrimeStatusScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var cb_events: Array = []
	var cbs := {
		"pay_fine": func(sl: int, jur: String, amt: int, res: Dictionary) -> Dictionary:
			cb_events.append(["pay_fine", sl, jur, amt, bool(res.get("ok", false))])
			return res,
		"plea": func(sl: int, vb: String, _args: Dictionary, res: Dictionary) -> Dictionary:
			cb_events.append(["plea", sl, vb, bool(res.get("ok", false))])
			return res,
	}

	scr.bind(0, fx["cc"], "goblin_warren", false, false, fx["bus"], 1001, cbs)
	await process_frame

	_ok("CRM", scr.active_skin_id == "goblin_warren" and _theme_passes_hard_rules(scr.active_theme, "crime:goblin_warren"),
		"CrimeStatusScreen loads Goblin Warren scavenged JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("CRM", _all_upright(scr), "CrimeStatusScreen has strictly upright Controls (rotation == 0)")

	var bounties := scr.get_bounties_by_jurisdiction()
	var disg := scr.get_disguise_summary()
	var fences := scr.get_fence_standings()
	var trial := scr.get_active_trial()
	_ok("CRM", bounties.size() == 2 and scr.get_total_bounty_cp() == 220 and scr.is_wanted()
		and bool(disg.get("active", false)) and scr.get_heat_ratio() > 0.5
		and fences.size() == 2 and not trial.is_empty(),
		"Live CcSession binding: 2 jurisdictions (220 cp), active disguise, heat=%.0f%%, 2 fences, active trial" % [scr.get_heat_ratio() * 100.0])

	# Also verify dark & dark_rot skins on CrimeStatusScreen
	var dark_id := scr.apply_skin("goblin_warren", true, false)
	var dark_ok := dark_id == "dark" and _theme_passes_hard_rules(scr.active_theme, "crime:dark")
	var rot_id := scr.apply_skin("goblin_warren", true, true)
	var rot_ok := rot_id == "dark" and scr.active_rot_ground and _theme_passes_hard_rules(scr.active_theme, "crime:dark_rot")
	scr.apply_skin("goblin_warren", false, false)
	_ok("CRM", dark_ok and rot_ok, "CrimeStatusScreen supports dark & dark_rot overrides with WCAG >= 4.5:1")

	# Plea + Challenge Witness + Pay Fine + Clear Disguise on an isolated scratch CcSession
	var scratch_cc := CcSession.new(CcData.new(), 9901)
	scratch_cc.join_slot(0, "Rogue", 400, "clanfolk", 1001)
	scratch_cc.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "crown_watch", "bounty_delta": 100, "hops": 1, "confidence": 160, "tick": 200})
	scratch_cc.disguise.equip_disguise(0, {"garb_faction": "crown_watch", "garb_culture": "hearthfolk", "garb_role": "guard", "integrity": 0.9})
	scratch_cc.trials.begin_trial(0, "crown_watch", {"judge_id": 1, "name": "Bailiff", "culture_id": "hearthfolk", "honest": 10, "cruel": 0, "greedy": 0, "lawful": 10},
		[{"witness_id": 50, "name": "Hearsay Ned", "hops": 2, "confidence": 120, "distortion": 40, "credibility": 0.8}], [], "surrender", 220)

	scr.bind(0, scratch_cc, "goblin_warren", false, false, fx["bus"], 1001, cbs)
	await process_frame
	var tabs_ok := scr.select_tab(&"bounties") and scr.select_tab(&"disguise") and scr.select_tab(&"underworld") and scr.select_tab(&"docket") and scr.select_tab(&"overview")
	var p1 := scr.submit_plea("challenge_witness")
	var p2 := scr.submit_plea("argue_alibi", {"speech": 65.0, "wits": 60.0, "corroborated": true})
	var r_tr := scr.resolve_active_trial()
	var clr_d := scr.clear_active_disguise()
	# Add a fresh fine to test pay_fine cleanly
	scratch_cc.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "merchant_guild", "bounty_delta": 40, "hops": 0, "confidence": 200, "tick": 300})
	scr.refresh()
	var pay_r := scr.pay_fine(40, "merchant_guild")
	var flushed := (fx["bus"] as CommandBus).flush()
	_ok("CRM", tabs_ok and bool(p1["ok"]) and bool(p2["ok"]) and bool(r_tr["ok"]) and bool(clr_d["ok"])
		and bool(pay_r["ok"]) and scr.get_total_bounty_cp() == 0 and flushed >= 4 and cb_events.size() >= 3,
		"Trial pleas (challenge + alibi), verdict ('%s'), clear disguise & pay fine route via CommandBus + callbacks" % String(r_tr.get("verdict", "")))

	# Clean writ empty state & error guards (pay when 0 bounty, plea when no trial, drop cover when undisguised)
	var err_pay := not bool(scr.pay_fine()["ok"]) and scr.get_error() != ""
	var err_plea := not bool(scr.submit_plea("plead_guilty")["ok"])
	var err_disg := not bool(scr.clear_active_disguise()["ok"])
	_ok("CRM", err_pay and err_plea and err_disg and (not scr.is_wanted()),
		"Clean-writ empty state & error guards (0 bounty, no trial, no disguise) handled cleanly")

	_digest_payload["crime"] = {
		"bounties_n": bounties.size(),
		"fences_n": fences.size(),
		"verdict": String(r_tr.get("verdict", "")),
		"cb_events": cb_events.size(),
		"clean_after_pay": scr.get_total_bounty_cp() == 0,
	}


# ==============================================================================
# 5. All 13 Live JOB-036 Skins + dark_rot Invariance Across All 4 Screens
# ==============================================================================
func _test_all_13_skins_invariance(fx: Dictionary) -> void:
	print("-- 5. Culture-Skin Invariance Across All 13 JOB-036 Skins + dark_rot --")
	var m8: M8Session = fx["m8"]
	var c_scr: CharacterScreen = CharacterScreenT.new()
	var cp_scr: CompanionsPropertyScreen = CompPropScreenT.new()
	var bc_scr: BankingCouncilScreen = BankCouncilScreenT.new()
	var cr_scr: CrimeStatusScreen = CrimeStatusScreenT.new()
	for s: Control in [c_scr, cp_scr, bc_scr, cr_scr]:
		root.add_child(s)
		_cleanup_nodes.append(s)
	await process_frame

	c_scr.bind(0, fx["prog"], "clanfolk")
	cp_scr.bind(0, fx["prog"], "hearthfolk", false, false, null, 0, fx["stewardship"])
	bc_scr.bind(0, m8.civic, fx["prog"], fx["politics"], "imperial", false, false, m8.travel)
	cr_scr.bind(0, fx["cc"], "goblin_warren")

	var base_orders := [c_scr.get_tab_order(), cp_scr.get_tab_order(), bc_scr.get_tab_order(), cr_scr.get_tab_order()]
	var screens: Array = [c_scr, cp_scr, bc_scr, cr_scr]
	var all_ok := true
	var checked := 0

	for sk: String in SkinLib.known_skin_ids():
		var is_dark := (sk == "dark")
		for idx in screens.size():
			var s = screens[idx]
			var resolved: String = s.apply_skin(sk, is_dark, false)
			var expect: String = "dark" if is_dark else sk
			var ok_s: bool = resolved == expect \
				and s.get_tab_order() == base_orders[idx] \
				and _theme_passes_hard_rules(s.active_theme, "%s:%s" % [s.name, sk]) \
				and _all_upright(s)
			if not ok_s:
				all_ok = false
				print("    [SKIN FAIL] %s skin=%s resolved=%s" % [s.name, sk, resolved])
			checked += 1

	# Verify dark_rot on all 4 screens
	var rot_all_ok := true
	for s in screens:
		var r_sk: String = s.apply_skin("hearthfolk", true, true)
		if r_sk != "dark" or (not s.active_rot_ground) or (not _theme_passes_hard_rules(s.active_theme, "%s:dark_rot" % s.name)):
			rot_all_ok = false

	_ok("SKIN", all_ok and rot_all_ok and checked == 52,
		"All 4 screens × 13 live skins (%d combos) + dark_rot preserve tab order, margin >= 26px, WCAG >= 4.5:1 & upright text" % checked)
	_digest_payload["skins"] = {"combos": checked, "all_ok": all_ok, "rot_ok": rot_all_ok}


# ==============================================================================
# 6. Simultaneous 2-Player Isolation (Slot 0 vs Slot 1 Across All 4 Screens)
# ==============================================================================
func _test_two_player_isolation(fx: Dictionary) -> void:
	print("-- 6. Multiplayer 2-Player Isolation (Slot 0 vs Slot 1 Simultaneous Across All 4 Screens) --")
	var m8: M8Session = fx["m8"]

	# 1. CharacterScreen Slot 0 vs Slot 1
	var c0: CharacterScreen = CharacterScreenT.new()
	var c1: CharacterScreen = CharacterScreenT.new()
	# 2. CompanionsPropertyScreen Slot 0 vs Slot 1
	var cp0: CompanionsPropertyScreen = CompPropScreenT.new()
	var cp1: CompanionsPropertyScreen = CompPropScreenT.new()
	# 3. BankingCouncilScreen Slot 0 vs Slot 1
	var bc0: BankingCouncilScreen = BankCouncilScreenT.new()
	var bc1: BankingCouncilScreen = BankCouncilScreenT.new()
	# 4. CrimeStatusScreen Slot 0 vs Slot 1
	var cr0: CrimeStatusScreen = CrimeStatusScreenT.new()
	var cr1: CrimeStatusScreen = CrimeStatusScreenT.new()

	for n: Control in [c0, c1, cp0, cp1, bc0, bc1, cr0, cr1]:
		root.add_child(n)
		_cleanup_nodes.append(n)
	await process_frame

	c0.bind(0, fx["prog"], "clanfolk")
	c1.bind(1, fx["prog"], "imperial")
	cp0.bind(0, fx["prog"], "hearthfolk", false, false, null, 0, fx["stewardship"])
	cp1.bind(1, fx["prog"], "fjordfolk")
	bc0.bind(0, m8.civic, fx["prog"], fx["politics"], "imperial", false, false, m8.travel)
	bc1.bind(1, m8.civic, fx["prog"], fx["politics"], "imperial", false, false, m8.travel)
	cr0.bind(0, fx["cc"], "goblin_warren")
	cr1.bind(1, fx["cc"], "dark", true, false)
	await process_frame

	# Character isolation: Slot 0 Blade >= 75 vs Slot 1 Blade == 0 & Short >= 50
	var c0_blade := 0
	var c1_blade := 0
	var c1_short := 0
	for s: Dictionary in c0.get_weapon_skills_summary():
		if String(s["family"]) == "blade": c0_blade = int(s["level"])
	for s: Dictionary in c1.get_weapon_skills_summary():
		if String(s["family"]) == "blade": c1_blade = int(s["level"])
		if String(s["family"]) == "short": c1_short = int(s["level"])
	var char_iso := c0_blade >= 75 and c1_blade == 0 and c1_short >= 50
	_ok("MP", char_iso, "CharacterScreen isolates Slot 0 (Blade Lv %d) vs Slot 1 (Blade Lv %d, Short Lv %d)" % [c0_blade, c1_blade, c1_short])

	# Companions & Property isolation: Slot 0 (3 companions, 2 deeds) vs Slot 1 (1 companion Torin, 1 deed #31)
	var cp_iso := cp0.get_party_summary().size() == 3 and cp1.get_party_summary().size() == 1 \
		and String(cp1.get_party_summary()[0]["companion_id"]) == "comp_torin" \
		and cp0.get_deeds_summary().size() == 2 and cp1.get_deeds_summary().size() == 1 \
		and int(cp1.get_deeds_summary()[0]["building_id"]) == 31
	_ok("MP", cp_iso, "CompanionsPropertyScreen isolates Slot 0 (3 comp, 2 deeds) vs Slot 1 (Torin, Deed #31)")

	# Banking & Council isolation: Slot 0 (vault > 400, 1 LoC, 1 loan) vs Slot 1 (vault ~90, 0 LoC, 0 loans, Iron Crown vote refused!)
	var b0_dep := float(bc0.get_bank_summary().get("total_deposits", 0.0))
	var b1_dep := float(bc1.get_bank_summary().get("total_deposits", 0.0))
	var s1_vote := bc1.cast_vote("nay", "iron_crown", String(fx["motion_id"]))
	var bc_iso := b0_dep > 400.0 and b1_dep >= 89.0 and b1_dep < 120.0 \
		and bc0.get_letters_of_credit().size() == 1 and bc1.get_letters_of_credit().is_empty() \
		and (not bool(s1_vote["ok"]))
	_ok("MP", bc_iso, "BankingCouncilScreen isolates Slot 0 (vault %.1f, 1 LoC) vs Slot 1 (vault %.1f, 0 LoC, non-councillor vote refused)" % [b0_dep, b1_dep])

	# Crime isolation: Slot 0 (220 cp, disguise active, trial active) vs Slot 1 (45 cp, undisguised, no trial)
	var cr_iso := cr0.get_total_bounty_cp() == 220 and cr1.get_total_bounty_cp() == 45 \
		and bool(cr0.get_disguise_summary().get("active", false)) \
		and (not bool(cr1.get_disguise_summary().get("active", false))) \
		and (not cr0.get_active_trial().is_empty()) and cr1.get_active_trial().is_empty()
	_ok("MP", cr_iso, "CrimeStatusScreen isolates Slot 0 (220 cp, disguised, trial) vs Slot 1 (45 cp, undisguised, no trial)")

	_digest_payload["mp_isolation"] = {"char": char_iso, "cp": cp_iso, "bc": bc_iso, "crime": cr_iso}


# ==============================================================================
# 7. Static Lint Across game/ui/screens_m7/**
# ==============================================================================
func _test_static_lint() -> void:
	print("-- 7. Static Lint (0 player singletons, 0 raw RNG, 0 var_to_bytes/store_var) --")
	var files: Array[String] = [
		"res://ui/screens_m7/character_screen.gd",
		"res://ui/screens_m7/companions_property_screen.gd",
		"res://ui/screens_m7/banking_council_screen.gd",
		"res://ui/screens_m7/crime_status_screen.gd",
	]
	var sing_hits := 0
	var forb_hits := 0
	for fpath: String in files:
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for idx in lines.size():
			var ln: String = lines[idx]
			if ln.strip_edges().begins_with("#"):
				continue
			for p: Array in SINGLETON_PATTERNS:
				var re := RegEx.new()
				re.compile(String(p[0]))
				if re.search(ln) != null:
					sing_hits += 1
					print("    [LINT] %s:%d %s" % [fpath, idx + 1, String(p[1])])
			for p2: Array in FORBIDDEN_PATTERNS:
				var re2 := RegEx.new()
				re2.compile(String(p2[0]))
				if re2.search(ln) != null:
					forb_hits += 1
					print("    [LINT] %s:%d %s" % [fpath, idx + 1, String(p2[1])])
	_ok("LINT", sing_hits == 0 and forb_hits == 0,
		"All 4 M7 screen scripts clean (singleton_hits=%d, forbidden_rng_ser_hits=%d)" % [sing_hits, forb_hits])
	_digest_payload["lint"] = {"files": files.size(), "sing_hits": sing_hits, "forb_hits": forb_hits}


# ==============================================================================
# Forward+ 1600x900 2x2 Quad Showcase Capture (--capture)
# ==============================================================================
func _run_visual_capture() -> void:
	print("== Forward+ 1600x900 Step 5b M7 Screens 2x2 Showcase Capture ==")
	var fx: Dictionary = _build_fixture_world()
	var m8: M8Session = fx["m8"]
	var out_abs: String = ProjectSettings.globalize_path(SHOWCASE_PATH)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())

	var canvas := CanvasLayer.new()
	root.add_child(canvas)
	_cleanup_nodes.append(canvas)

	var bg := ColorRect.new()
	bg.color = Color.html("#120e0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 16)
	outer.add_theme_constant_override("margin_right", 16)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 10)
	canvas.add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	outer.add_child(root_v)

	var neutral_th: Theme = SkinLib.build_theme("neutral", 0.9, 900)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var h_title := Label.new()
	h_title.text = "REALMGDX STEP 5b · PROGRESSION, COMPANIONS, BANKING/COUNCIL & CRIME SCREENS SHOWCASE"
	h_title.theme = neutral_th
	h_title.theme_type_variation = "SectionLabel"
	h_title.add_theme_font_size_override("font_size", 13)
	h_title.add_theme_color_override("font_color", Color.html("#d4b06a"))
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_title)

	var h_meta := Label.new()
	h_meta.text = "ProgressionWorld · M8EconomySiege · PoliticalActions · CcSession · 1600x900"
	h_meta.theme = neutral_th
	h_meta.theme_type_variation = "SubtitleLabel"
	h_meta.add_theme_font_size_override("font_size", 14)
	h_meta.add_theme_color_override("font_color", Color.html("#c4b69e"))
	hdr.add_child(h_meta)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(grid)

	var quad_vh := 760
	var quad_ts := 0.80

	# Top-Left: CharacterScreen in Clanfolk
	var c_scr: CharacterScreen = CharacterScreenT.new()
	c_scr.viewport_h_override = quad_vh
	c_scr.text_scale = quad_ts
	grid.add_child(c_scr)
	c_scr.bind(0, fx["prog"], "clanfolk", false, false, fx["bus"], 1001, [
		{"kind": "deed", "glyph": "❖", "title": "Defender of Draidor Gate", "detail": "Held the north ford"},
	])

	# Top-Right: CompanionsPropertyScreen in Hearthfolk
	var cp_scr: CompanionsPropertyScreen = CompPropScreenT.new()
	cp_scr.viewport_h_override = quad_vh
	cp_scr.text_scale = quad_ts
	grid.add_child(cp_scr)
	cp_scr.bind(0, fx["prog"], "hearthfolk", false, false, fx["bus"], 1001, fx["stewardship"])

	# Bottom-Left: BankingCouncilScreen in Imperial
	var bc_scr: BankingCouncilScreen = BankCouncilScreenT.new()
	bc_scr.viewport_h_override = quad_vh
	bc_scr.text_scale = quad_ts
	grid.add_child(bc_scr)
	bc_scr.bind(0, m8.civic, fx["prog"], fx["politics"], "imperial", false, false, m8.travel, fx["bus"], 1001)

	# Bottom-Right: CrimeStatusScreen in Goblin Warren (scavenged dark register!)
	var cr_scr: CrimeStatusScreen = CrimeStatusScreenT.new()
	cr_scr.viewport_h_override = quad_vh
	cr_scr.text_scale = quad_ts
	grid.add_child(cr_scr)
	cr_scr.bind(0, fx["cc"], "goblin_warren", false, false, fx["bus"], 1001)

	var foot := Label.new()
	foot.text = "TL: CHARACTER (CLANFOLK) · TR: COMPANIONS & PROPERTY (HEARTHFOLK) · BL: BANKING & COUNCIL (IMPERIAL) · BR: CRIME & UNDERWORLD (GOBLIN WARREN) · MARGIN >= 26PX · UPRIGHT"
	foot.theme = neutral_th
	foot.theme_type_variation = "SectionLabel"
	foot.add_theme_font_size_override("font_size", 10)
	foot.add_theme_color_override("font_color", Color.html("#a6967a"))
	foot.clip_text = true
	root_v.add_child(foot)

	for _f in 12:
		await process_frame

	_ok("CAP", _all_upright(canvas), "All 4 showcase screens strictly upright (rotation == 0)")
	var vp_rect := Rect2(Vector2.ZERO, Vector2(1600.0, 900.0))
	var bounds_ok := true
	for scr_n: Control in [c_scr, cp_scr, bc_scr, cr_scr]:
		var gr: Rect2 = scr_n.get_global_rect()
		if gr.end.x > vp_rect.end.x + 1.0 or gr.end.y > vp_rect.end.y + 1.0 or gr.position.x < -1.0 or gr.position.y < -1.0:
			bounds_ok = false
			print("    [BOUNDS FAIL] %s rect=%s exceeds 1600x900" % [scr_n.name, str(gr)])
	_ok("CAP", bounds_ok, "All 4 showcase quadrants fit strictly inside 1600x900 bounds (0 overflow)")

	var img := root.get_texture().get_image()
	var err: Error = img.save_png(out_abs)
	_ok("CAP", err == OK and img.get_width() == 1600 and img.get_height() == 900,
		"Saved showcase %dx%d to %s" % [img.get_width(), img.get_height(), out_abs])
	_free_tracked_nodes()
