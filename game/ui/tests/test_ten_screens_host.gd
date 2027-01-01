extends SceneTree
## Step 4g Unified 10-Screen PlayerScreensHost & WorldHudOrchestrator Verification Suite.
##
## Headless run (deterministic, run TWICE for bit-identical DIGEST):
##   godot --headless --path game --script res://ui/tests/test_ten_screens_host.gd
## Forward+ 1600x900 visual showcase capture:
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://ui/tests/test_ten_screens_host.gd -- --capture
## Exit code = number of failed checks (0 = PASS).

const SkinLib := preload("res://ui/ui_skin.gd")
const DataRootLib := preload("res://core/data_root.gd")
const HostT := preload("res://ui/screens/player_screens_host.gd")
const OrchestratorT := preload("res://ui/world_hud_orchestrator.gd")
const CalendarHudT := preload("res://ui/calendar_hud.gd")
const NoticeToastBarT := preload("res://ui/notice_toast_bar.gd")
const OnboardingT := preload("res://ui/screens/onboarding_overlay.gd")
const DevConsoleT := preload("res://ui/dev_console.gd")

const SHOWCASE_PATH := "res://ui/tests/results/ten_screens_hud_showcase.png"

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

const RAW_KEY_PATTERN := r'\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b'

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


func _cleanup_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for fn: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(fn))
	DirAccess.remove_absolute(dir_path)


func _create_demo_chronicle() -> Dictionary:
	if not ClassDB.class_exists("Chronicle"):
		return {"chronicle": null, "setl_ids": [101, 102, 103], "setl_names": ["Harrow Ford", "Pons Durum", "Frostgate"]}
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var ok_c: bool = bool(ch.create(DataRootLib.preset_path("old_empire"), 1, DataRootLib.schema_path()))
	if not ok_c:
		return {"chronicle": null, "setl_ids": [101, 102, 103], "setl_names": ["Harrow Ford", "Pons Durum", "Frostgate"]}
	ch.run_years(3)
	var setls: Array = ch.get_settlements()
	var ids: Array[int] = []
	var names: Array[String] = []
	for i in mini(4, setls.size()):
		if setls[i] is Dictionary:
			ids.append(int((setls[i] as Dictionary).get("id", 101 + i)))
			names.append(String((setls[i] as Dictionary).get("name", "Settlement %d" % (i + 1))))
	if ids.is_empty():
		ids = [101, 102, 103]
		names = ["Harrow Ford", "Pons Durum", "Frostgate"]
	return {"chronicle": ch, "setl_ids": ids, "setl_names": names}


func _build_fixture_world() -> Dictionary:
	var tmp_dir: String = OS.get_user_data_dir().path_join("step4g_ten_screens_test")
	_cleanup_dir(tmp_dir)
	DirAccess.make_dir_recursive_absolute(tmp_dir)

	var chron_pack: Dictionary = _create_demo_chronicle()
	var ch: Object = chron_pack["chronicle"]
	var sids: Array = chron_pack["setl_ids"]
	var snames: Array = chron_pack["setl_names"]
	var sid0: int = int(sids[0])
	var sid1: int = int(sids[1]) if sids.size() > 1 else 102
	var sid2: int = int(sids[2]) if sids.size() > 2 else 103
	var sname0: String = String(snames[0])
	var sname1: String = String(snames[1]) if snames.size() > 1 else "Pons Durum"
	var sname2: String = String(snames[2]) if snames.size() > 2 else "Frostgate"

	# GameSession (for live DevConsole commands & CalendarHud sync)
	var gs := GameSession.new(0x4754454E, "step4g-ten-screens")
	gs.create_world(0x4754454E, "old_empire", {"time.days_per_season": 90})
	gs.join_slot(1001, sid0, 0)
	gs.join_slot(2002, sid1, 1)

	# PlayerSlots + CommandBus (Slot 0 = 1001, Slot 1 = 2002)
	var pslots := PlayerSlots.new()
	pslots.join(1001, 10, 0)
	pslots.join(2002, 10, 1)
	var bus := CommandBus.new(pslots)
	var bubble_cmds: Array[Dictionary] = []
	var sim_cmds: Array[Dictionary] = []
	bus.register_actor(1001, func(c: GameCommand) -> void:
		bubble_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op)})
	)
	bus.register_actor(2002, func(c: GameCommand) -> void:
		bubble_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op)})
	)
	bus.sim_sink = func(c: GameCommand) -> void:
		sim_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op)})

	# NoticeFeed (use gs.notice_feed so DevConsole & NoticeToastBar share live feed per slot!)
	var nf: NoticeFeed = gs.notice_feed
	if not nf.has_slot(0):
		nf.register_slot(0)
	if not nf.has_slot(1):
		nf.register_slot(1)
	nf.push_deed(0, "Arson", {
		"event_id": 5001, "settlement_id": sid0, "player_settlement_id": sid0,
		"in_settlement": true, "witnessed": true, "is_actor": true, "player_caused": true,
		"tick": 1440 * 42, "now_ms": 10000,
		"text": "Smoke rises over the north granary of %s — folk saw you at the yard." % sname0,
	})
	nf.push_situation(0, "shortage", "crisis", {
		"event_id": 5002, "settlement_id": sid0, "player_settlement_id": sid0,
		"in_settlement": true, "tick": 1440 * 43, "now_ms": 20000,
		"text": "Grain bins run thin in %s after the east bridge cart stalled." % sname0,
	})
	nf.push_deed(1, "Gift", {
		"event_id": 6001, "settlement_id": sid1, "player_settlement_id": sid1,
		"in_settlement": true, "is_actor": true, "player_caused": true,
		"tick": 1440 * 44, "now_ms": 10000,
		"text": "Slot 1 gifted salt barrels to the quay watch of %s." % sname1,
	})

	# PlayerQuestLog (Slot 0 vs Slot 1 distinct quests & bookmarks)
	var qlog := PlayerQuestLog.new()
	qlog.attach_notice_feed(nf)
	qlog.ensure_slot(0)
	qlog.ensure_slot(1)
	qlog.accept_quest(0, {
		"quest_id": "q_grain_relief", "situation_id": 7001, "quest_kind": "relief", "situation_kind": "shortage",
		"settlement_id": sid0, "settlement_name": sname0, "giver_name": "Marta of the Sunken Flagon",
		"state": "active", "state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 4, "urgency_tier": "pressing", "stage": "crisis", "urgency": 0.75},
		"surfaces": {"title": "The Empty Granary at %s" % sname0, "objective": "Bring two sacks of grain before frost."},
	}, 1440 * 40)
	qlog.accept_quest(0, {
		"quest_id": "q_bandit_watch", "situation_id": 7002, "quest_kind": "bounty", "situation_kind": "threat",
		"settlement_id": sid2, "settlement_name": sname2, "giver_name": "Warden Halvar",
		"state": "active", "state_token": "open",
		"clock": {"clock_kind": "recurring", "days_remaining": 9, "urgency_tier": "calm", "stage": "simmer", "urgency": 0.4},
		"surfaces": {"title": "Lanterns on the Bog Road", "objective": "Clear the toll-raiders at the north tower."},
	}, 1440 * 41)
	qlog.set_chronicle_bookmark(0, sid0, 1, 0)

	qlog.accept_quest(1, {
		"quest_id": "q_slot1_salt", "situation_id": 8001, "quest_kind": "escort", "situation_kind": "caravan_missing",
		"settlement_id": sid1, "settlement_name": sname1, "giver_name": "Legate Cassia",
		"state": "active", "state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 6, "urgency_tier": "calm"},
		"surfaces": {"title": "Slot One's Imperial Salt Escort", "objective": "Escort the salt mule train."},
	}, 1440 * 42)
	qlog.set_chronicle_bookmark(1, sid1, 2, 0)

	# CraftingData + ItemLedger (Slot 0 heavy gear + iron stock; Slot 1 light gladius)
	var cdata := CraftingData.new()
	var ledger := ItemLedger.new(cdata, 77, 104, 1440 * 42)
	ledger.join_player(0, 1001, "Callum MacBain", sname0, "hearthfolk", 240)
	ledger.join_player(1, 2002, "Aurelia Vance", sname1, "imperial", 140)
	(ledger.slot_state(0)["knowledge"]["skills"] as Dictionary)["craft"] = 76.0
	(ledger.slot_state(1)["knowledge"]["skills"] as Dictionary)["craft"] = 60.0
	CraftingScreen.grant_material_stock(ledger, 0, "iron", 12)
	CraftingScreen.grant_material_stock(ledger, 0, "timber", 6)
	CraftingScreen.grant_material_stock(ledger, 1, "iron", 6)
	CraftingScreen.grant_material_stock(ledger, 1, "timber", 4)

	var sword_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming", "culture": "fjordfolk", "settlement": sname2,
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 4, "skill": 78.0, "tool_q": 0.85, "station": "st.guild_forge"},
	})
	var sword_id: int = int(sword_res.get("item_id", 0))
	if sword_id != 0:
		ledger.submit_command(0, "name_item", {"item_id": sword_id, "name": "Frostbite Seax"})
		ledger.submit_command(0, "equip_item", {"item_id": sword_id, "equip_slot": "main_hand"})
	var armour_base: String = "arm.cuirass"
	if not cdata.armour_pieces.has(armour_base) and not cdata.armour_pieces.is_empty():
		var akeys := cdata.armour_pieces.keys()
		akeys.sort()
		armour_base = String(akeys[0])
	var plate_res := ledger.submit_command(0, "forge_item", {
		"base": armour_base, "culture": "forgefolk", "settlement": "Deepanvil",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.blue", "folds": 2, "skill": 72.0, "tool_q": 0.8, "station": "st.forge"},
	})
	var plate_id: int = int(plate_res.get("item_id", 0))
	if plate_id != 0:
		var pit: ItemModel = ledger.get_item(0, plate_id)
		if pit != null and pit.weight_kg < 16.0:
			pit.weight_kg = 16.4
		ledger.submit_command(0, "equip_item", {"item_id": plate_id, "equip_slot": "torso:over"})
	ledger.submit_command(0, "wear_item", {"item_id": sword_id, "hits_lost": 6})

	var s1_dag_res := ledger.submit_command(1, "forge_item", {
		"base": "wpn.blade.arming", "culture": "imperial", "settlement": sname1,
		"inputs": [{"material": "cuprous.bronze", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.air", "temper": "t.none", "folds": 1, "skill": 50.0, "tool_q": 0.6, "station": "st.forge"},
	})
	var s1_dag_id: int = int(s1_dag_res.get("item_id", 0))
	if s1_dag_id != 0:
		ledger.submit_command(1, "name_item", {"item_id": s1_dag_id, "name": "Forum Gladius"})

	# Sites & Market
	var sites: Array = [
		{"id": sid0, "name": sname0, "kind": "settlement", "biome": "River Meadow", "culture": "hearthfolk", "pos": Vector2(0.26, 0.42), "roads": [sid1, sid2], "population": 420, "is_current": true, "reachable": true},
		{"id": sid1, "name": sname1, "kind": "settlement", "biome": "Imperial Terrace", "culture": "imperial", "pos": Vector2(0.68, 0.30), "roads": [sid0, sid2], "population": 1240, "is_current": false, "reachable": true},
		{"id": sid2, "name": sname2, "kind": "settlement", "biome": "Northern Ridge", "culture": "fjordfolk", "pos": Vector2(0.48, 0.72), "roads": [sid0, sid1], "population": 310, "is_current": false, "reachable": true},
		{"id": 9901, "name": "The Gibbet Crypt", "kind": "dungeon", "biome": "Bleak Fen", "culture": "dark", "pos": Vector2(0.76, 0.56), "roads": [sid0, sid2], "population": 0, "is_current": false, "reachable": true, "status": "Hostile"},
	]
	var market_state := {
		"settlement_id": sid1, "merchant_id": 3001, "market_name": "Forum of %s" % sname1,
		"merchant_name": "Factor Cassius", "culture": "imperial", "licence": "Licensed · Empire of Viridia",
		"is_market_day": true, "is_fence": false, "closed": false, "merchant_coin": 420,
		"goods": [
			{"id": "grain", "label": "Grain", "base_cp": 8, "price_cp": 15, "index_ratio": 1.88, "stock": 5, "cause": "Granary fire"},
			{"id": "iron", "label": "Iron", "base_cp": 14, "price_cp": 19, "index_ratio": 1.36, "stock": 7, "cause": "Ore carts stalled"},
			{"id": "timber", "label": "Timber", "base_cp": 10, "price_cp": 10, "index_ratio": 1.00, "stock": 18, "cause": ""},
			{"id": "cloth", "label": "Cloth", "base_cp": 12, "price_cp": 9, "index_ratio": 0.75, "stock": 24, "cause": "Winter loom surplus"},
			{"id": "luxury", "label": "Luxury", "base_cp": 25, "price_cp": 34, "index_ratio": 1.36, "stock": 4, "cause": "Magistrate feast"},
		],
	}

	# M7 ProgressionWorld (Slot 0 vs Slot 1)
	var prog := ProgressionWorld.new(7701)
	prog.join_player(0, "Callum MacBain", 1400, 1001, 1001)
	prog.join_player(1, "Aurelia Vance", 900, 1002, 2002)
	for _i in 175:
		prog.weapon_skills.record_combat_use(0, "wpn.blade.arming", "riposte", {"target_kind": "live_foe", "threat_mult": 1.25})
	for _i in 95:
		prog.weapon_skills.record_combat_use(0, "wpn.polearm.spear", "brace_stop", {"target_kind": "live_foe", "threat_mult": 1.1})
	for _i in 45:
		prog.weapon_skills.record_combat_use(0, "wpn.ranged.longbow", "headshot", {"target_kind": "live_foe"})
	for _i in 105:
		prog.weapon_skills.record_combat_use(1, "wpn.short.dagger", "backstab", {"target_kind": "live_foe", "threat_mult": 1.15})

	for _i in 9:
		prog.faction_ledger.record_deed(0, "iron_crown", "defend_town", 1001, 1.5)
	prog.faction_ledger.promote_rank(0, "iron_crown", true, prog.current_tick)
	for _i in 3:
		prog.faction_ledger.record_deed(0, "hearth_watch", "escort_caravan", 1003, 1.2)
	prog.faction_ledger.promote_rank(0, "hearth_watch", false, prog.current_tick)
	var mot_res := prog.faction_ledger.propose_motion(0, "iron_crown", "lower_tariff", "Lower Bridge & Grain Tariff")
	var motion_id := String(mot_res.get("motion_id", ""))
	for _i in 2:
		prog.faction_ledger.record_deed(1, "free_guild", "civic_service", 1002, 1.3)
	prog.faction_ledger.promote_rank(1, "free_guild", false, prog.current_tick)

	prog.companion_party.recruit_companion(0, "comp_alden", prog.current_tick)
	prog.companion_party.recruit_companion(0, "comp_bram", prog.current_tick)
	prog.companion_party.recruit_companion(0, "comp_vespera", prog.current_tick)
	prog.companion_party.apply_deed(0, "help_poor", 2.4)
	prog.companion_party.recruit_companion(1, "comp_torin", prog.current_tick)

	prog.buy_property(0, 12)
	prog.property_deeds.stash_deposit(0, 12, "hearth_salt", 4)
	prog.property_deeds.record_notable_death(72057594037929019, prog.current_tick)
	prog.property_deeds.claim_inheritance(0, 19, 0.10, false, prog.current_tick)
	prog.buy_property(1, 31)

	# M8Session / M8EconomySiege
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
	m8.civic.bank_issue_letter_of_credit(0, b0, 150, m8.travel, true)
	m8.civic.bank_take_loan(0, b0, 200, 14, 150, m8.travel)
	m8.civic.advance_bank_days(3)
	m8.civic.bank_deposit(1, b1, 90, m8.travel)
	if walled_id != 0:
		m8.civic.start_siege(walled_id, 99, "trebuchet")
		m8.civic.bombard_wall(walled_id, "north_wall", "trebuchet", 3)
	if embargo_id != 0:
		m8.civic.set_embargo(embargo_id, true, "grain_dispute")

	# NotablesV2Sim + PoliticalActions
	var nsim := NotablesV2Sim.new(101)
	nsim.seed_synthetic_fixture("imperial_succession")
	nsim.assign_ambition(100005, "claim_seat", 500001)
	nsim.assign_ambition(100008, "monopolize_trade", 300002)
	nsim.assign_ambition(100006, "crush_rival", 100005, 100005)
	nsim.step_days(8)
	var politics := PoliticalActions.new(nsim)
	politics.join_slot(0, "Callum MacBain", 500001, 300001, 300, 24.0)
	politics.join_slot(1, "Aurelia Vance", 500001, 300002, 200, 12.0)

	# CcSession (Slot 0 vs Slot 1)
	var cc := CcSession.new(CcData.new(), 7701)
	cc.join_slot(0, "Callum MacBain", 420, "clanfolk", 1001)
	cc.join_slot(1, "Aurelia Vance", 260, "imperial", 2002)
	cc.trials.record_crime(0, {"deed_kind": "Theft", "faction_id": "crown_watch", "bounty_delta": 90, "hops": 0, "confidence": 230, "tick": 1440})
	cc.trials.record_crime(0, {"deed_kind": "Smuggle", "faction_id": "crown_watch", "bounty_delta": 50, "hops": 1, "confidence": 160, "tick": 1500})
	cc.trials.record_crime(0, {"deed_kind": "Bribe", "faction_id": "merchant_guild", "bounty_delta": 80, "hops": 1, "confidence": 175, "tick": 1560})
	cc.disguise.set_wanted_profile(0, true, 220, 0.62, 1, [9001, 9002], 1001, 1560)
	cc.disguise.equip_disguise(0, {
		"garb_faction": "crown_watch", "garb_culture": "imperial", "garb_role": "guard",
		"hood_mask_cover": 0.65, "badge_kind": "forged", "badge_quality": 0.72, "integrity": 0.84,
	})
	cc.underworld.set_standing(0, "thieves_guild", 38)
	cc.underworld.set_standing(0, "smugglers_ring", 16)
	cc.trials.begin_trial(0, "crown_watch",
		{"judge_id": 8801, "name": "Magistrate Severus", "culture_id": "imperial", "honest": 40, "cruel": 20, "greedy": -10, "lawful": 65},
		[{"witness_id": 9001, "name": "Gatewarden Corin", "hops": 0, "confidence": 225, "distortion": 5, "credibility": 1.0}],
		[{"item_id": "ev_ledger", "label": "Smudged Gate Tallies", "weight": 11.0}],
		"arrested", 1600
	)
	cc.trials.record_crime(1, {"deed_kind": "Theft", "faction_id": "merchant_guild", "bounty_delta": 45, "hops": 1, "confidence": 170, "tick": 1520})
	cc.underworld.set_standing(1, "smugglers_ring", 60)

	var stewardship := {
		12: {"building_id": 12, "leased": true, "tenant": "Weaver Bram", "rent_cp": 14, "steward": "Factor-Leased"},
		19: {"building_id": 19, "leased": false, "tenant": "", "rent_cp": 0, "steward": "Owner-Kept"},
	}

	var prefs := ClientPrefsStore.new(true, "", tmp_dir)
	var binder := InputBinder.new(true, "", tmp_dir)

	return {
		"tmp_dir": tmp_dir,
		"gs": gs,
		"chronicle": ch,
		"sid0": sid0, "sid1": sid1, "sid2": sid2,
		"sname0": sname0, "sname1": sname1, "sname2": sname2,
		"pslots": pslots, "bus": bus, "bubble_cmds": bubble_cmds, "sim_cmds": sim_cmds,
		"nf": nf, "qlog": qlog, "cdata": cdata, "ledger": ledger,
		"sword_id": sword_id, "plate_id": plate_id, "s1_dag_id": s1_dag_id,
		"sites": sites, "market_state": market_state,
		"prog": prog, "motion_id": motion_id,
		"m8": m8, "branch0": b0, "branch1": b1,
		"nsim": nsim, "politics": politics,
		"cc": cc, "stewardship": stewardship,
		"prefs": prefs, "binder": binder,
	}


func _make_action_event(action_name: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	ev.strength = 1.0
	return ev


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--capture" in args:
		await _run_visual_capture()
		quit(_failed)
		return

	print("=========================================================================")
	print("REALMGDX STEP 4g — 10-SCREEN HOST & WORLD HUD ORCHESTRATOR SUITE")
	print("=========================================================================")
	var t0 := Time.get_ticks_msec()

	var fx: Dictionary = _build_fixture_world()
	await _test_ten_screens_host(fx)
	await _test_inputmap_action_routing(fx)
	await _test_all_13_skins_ten_screens(fx)
	await _test_world_hud_orchestrator_suppression(fx)
	await _test_two_player_isolation(fx)
	_test_static_hygiene()

	_free_tracked_nodes()
	await process_frame
	_cleanup_dir(String(fx["tmp_dir"]))

	var digest: String = RealmRng.hash_variant(_digest_payload)
	var elapsed: int = Time.get_ticks_msec() - t0
	print("-------------------------------------------------------------------------")
	print("TEN SCREENS & HUD SUITE: %s (%d/%d passed, failed=%d, %d ms)" % [
		"PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed, _failed, elapsed
	])
	print("DIGEST=%s" % digest)
	print("=========================================================================")
	quit(_failed)


# ==============================================================================
# 1. Unified 10-Tab PlayerScreensHost & bind_m7_m8 + Responsive 1280x720 / 1600x900
# ==============================================================================
func _test_ten_screens_host(fx: Dictionary) -> void:
	print("-- 1. PlayerScreensHost: All 10 Tabs, bind_m7_m8, Live Data & 1280x720 / 1600x900 Fit --")
	# The hub window lays itself out against its viewport's canvas, so each size is a real canvas.
	var box := SubViewport.new()
	box.size = Vector2i(1280, 720)
	box.disable_3d = true
	root.add_child(box)
	_cleanup_nodes.append(box)

	var host: PlayerScreensHost = HostT.new()
	host.manage_mouse_mode = false
	box.add_child(host)
	await process_frame

	host.bind_all({
		"player_slot": 0, "actor_id": 1001,
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "crafting_data": fx["cdata"],
		"notice_feed": fx["nf"], "chronicle": fx["chronicle"], "command_bus": fx["bus"],
		"settlement_id": int(fx["sid0"]), "sites": fx["sites"],
		"market_state": (fx["market_state"] as Dictionary).duplicate(true),
		"origin_culture": "hearthfolk", "settlement_culture": "imperial",
		"crafting_culture": "forgefolk", "writer_culture": "hearthfolk",
		"jurisdiction_culture": "goblin_warren",
	})
	host.bind_m7_m8(fx["prog"], fx["cc"], fx["m8"], fx["politics"], fx["nsim"], {
		"stewardship": fx["stewardship"],
		"extra_honours": [{"kind": "deed", "glyph": "❖", "title": "Defender of Harrow Ford", "detail": "Held the bridge"}],
	})
	await process_frame

	var expected_order: Array[StringName] = [
		&"journal", &"inventory", &"map", &"crafting", &"character", &"companions", &"market", &"council", &"crime", &"chronicle",
	]
	_ok("TEN", host.get_tab_order() == expected_order and host.get_tab_button_texts().size() == 10,
		"PlayerScreensHost exposes all 10 pages in the order of its seven sections")

	# Open all 10 screens and verify live data bindings
	var opened_all := true
	for sid: StringName in expected_order:
		if not host.open_screen(sid) or host.active_screen_id() != sid or host.active_screen() == null:
			opened_all = false
	await process_frame

	var data_ok: bool = host.journal_screen.get_active_quests().size() == 2 \
		and host.inventory_screen.get_visible_items().size() >= 2 \
		and host.map_screen.get_sites().size() == 4 \
		and host.market_screen.get_goods_rows().size() == 5 \
		and host.crafting_screen.get_all_blueprints().size() >= 15 \
		and host.character_screen.get_weapon_skills_summary().size() == 6 \
		and host.companions_screen.get_party_summary().size() == 3 \
		and host.companions_screen.get_deeds_summary().size() == 2 \
		and host.council_screen.get_council_motions().size() >= 1 \
		and host.council_screen.get_notable_ambitions().size() >= 3 \
		and host.crime_screen.get_total_bounty_cp() == 220 \
		and (not host.crime_screen.get_active_trial().is_empty())
	_ok("TEN", opened_all and data_ok,
		"All 10 screens open cleanly with live data across Journal..Crime (bounty=220cp, 3 comp, 2 deeds, 6 skills)")

	# Verify bind_m7_m8 accepts raw M8EconomySiege + notables_sim fallback (political_actions == null)
	var host_alt: PlayerScreensHost = HostT.new()
	host_alt.manage_mouse_mode = false
	root.add_child(host_alt)
	_cleanup_nodes.append(host_alt)
	await process_frame
	var m8_sess: M8Session = fx["m8"]
	host_alt.bind_m7_m8(fx["prog"], fx["cc"], m8_sess.civic, null, fx["nsim"], {"player_slot": 0})
	host_alt.open_screen(&"council")
	var alt_ok: bool = float(host_alt.council_screen.get_bank_summary().get("total_deposits", 0.0)) > 400.0 \
		and host_alt.council_screen.get_succession_summary().size() >= 1 \
		and host_alt.get_tab_order().size() == 10
	_ok("TEN", alt_ok, "bind_m7_m8 accepts raw M8EconomySiege and auto-wraps NotablesV2Sim when PoliticalActions is null")

	# One tab row, inside the window, at both canvases: every page's tab is shown when its page is open,
	# is never narrower than its text needs, and the window stays inside the safe frame and its maximum size.
	var fit_1280: bool = await _hub_tabs_fit(host, box, Vector2i(1280, 720), expected_order)
	var fit_1600: bool = await _hub_tabs_fit(host, box, Vector2i(1600, 900), expected_order)
	var was_scale := host.text_scale
	host.set_culture_context(host.origin_culture, host.settlement_culture, host.is_dark_place, host.is_rot_site, 1.5)
	var map_big: bool = await _hub_tabs_fit(host, box, Vector2i(1280, 720), [&"map"] as Array[StringName])
	host.set_culture_context(host.origin_culture, host.settlement_culture, host.is_dark_place, host.is_rot_site, was_scale)
	_ok("TEN", map_big, "The map's larger window stays inside the safe frame at 1280x720 with large text")
	_ok("TEN", fit_1280 and fit_1600 and _all_upright(host),
		"One tab row fits inside the hub window (<= 1180 x 780, the map <= 1480 x 850, inside the safe frame) at BOTH 1280x720 and 1600x900")

	# Cross-screen navigation & cycling across all 10 tabs
	host.open_screen(&"journal")
	var cycled: Array[StringName] = []
	for _step in 10:
		cycled.append(host.cycle_tab(1))
	var cycle_wraps: bool = cycled[9] == &"journal" and cycled[3] == &"character" and cycled[7] == &"crime" and cycled[8] == &"chronicle"
	host.open_screen(&"journal")
	host.journal_screen.show_on_map_requested.emit(0, int(fx["sid2"]), "q_bandit_watch")
	var j2m: bool = host.active_screen_id() == &"map"
	host.open_screen(&"journal")
	host.journal_screen.open_chronicle_requested.emit(0, int(fx["sid0"]))
	var j2c: bool = host.active_screen_id() == &"chronicle"
	_ok("TEN", cycle_wraps and j2m and j2c,
		"Tab cycling wraps across all 10 screens cleanly and cross-screen Journal->Map / Journal->Chronicle routes work")

	_digest_payload["ten_host"] = {
		"tabs": host.get_tab_order().size(),
		"data_ok": data_ok,
		"alt_ok": alt_ok,
		"fit_1280": fit_1280,
		"fit_1600": fit_1600,
		"cycle_wraps": cycle_wraps,
	}


func _hub_tabs_fit(host: PlayerScreensHost, vp: SubViewport, canvas: Vector2i, order: Array[StringName]) -> bool:
	vp.size = canvas
	for _f in 3:
		await process_frame
	var ok := true
	for sid: StringName in order:
		host.open_screen(sid)
		for _f in 2:
			await process_frame
		var win: Control = host.get_node("HubWindow/Window") as Control
		var wr: Rect2 = win.get_global_rect()
		# The map is looked at, not read: its chart shall have three quarters of the page, so it alone may be larger.
		var most := Vector2(1480, 850) if sid == &"map" else Vector2(1180, 780)
		var win_ok: bool = wr.size.x <= most.x + 0.5 and wr.size.y <= most.y + 0.5 and wr.position.x >= 31.5 and wr.position.y >= 31.5 \
			and wr.end.x <= float(canvas.x) - 31.5 and wr.end.y <= float(canvas.y) - 31.5
		var tb: Button = host.get_tab_button(sid) if sid != &"chronicle" else host.find_child("HostTab_books", true, false) as Button      # (it lies on the shelf of books)
		var gr: Rect2 = tb.get_global_rect()
		var tab_ok: bool = tb.is_visible_in_tree() and tb.get_theme_font_size("font_size") >= 13 \
			and tb.size.x + 0.5 >= tb.get_minimum_size().x and wr.grow(0.5).encloses(gr) \
			and tb.get_theme_font("font").get_string_size(tb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tb.get_theme_font_size("font_size")).x <= tb.size.x - 8.0
		if not (win_ok and tab_ok):
			ok = false
			print("    [%dx%d FIT] tab=%s window=%s tab_rect=%s visible=%s" % [canvas.x, canvas.y, String(sid), str(wr), str(gr), str(tb.is_visible_in_tree())])
	return ok


# ==============================================================================
# 2. InputMap / InputBinder Canonical Action Routing (ZERO raw KEY_*)
# ==============================================================================
func _test_inputmap_action_routing(fx: Dictionary) -> void:
	print("-- 2. InputMap / InputBinder Action Routing (Canonical open_* / menu_* Actions) --")
	var binder: InputBinder = fx["binder"]
	var app_res: Dictionary = binder.apply_slot_to_input_map(0)
	_ok("INP", bool(app_res["ok"]) and int(app_res["registered"]) >= 50,
		"InputBinder applied %d canonical actions into InputMap for Slot 0" % int(app_res["registered"]))

	# Ensure extended screen actions exist in InputMap for event dispatch testing
	for ext_act: StringName in [&"open_market", &"open_crafting", &"open_companions", &"open_council", &"open_crime"]:
		if not InputMap.has_action(ext_act):
			InputMap.add_action(ext_act)

	var host: PlayerScreensHost = HostT.new()
	host.manage_mouse_mode = false
	root.add_child(host)
	_cleanup_nodes.append(host)
	await process_frame
	host.set_input_binder(binder)
	host.set_m7_tabs_enabled(true)

	# Test canonical InputEventAction dispatch for all 10 screens + tab cycling + menu_back
	var action_pairs: Array = [
		[&"open_journal", &"journal"],
		[&"open_inventory", &"inventory"],
		[&"open_map", &"map"],
		[&"open_market", &"market"],
		[&"open_crafting", &"crafting"],
		[&"open_chronicle", &"chronicle"],
		[&"open_character", &"character"],
		[&"open_companions", &"companions"],
		[&"open_council", &"council"],
		[&"open_crime", &"crime"],
	]
	var all_actions_ok := true
	for pair: Array in action_pairs:
		var act: StringName = pair[0]
		var target: StringName = pair[1]
		var handled: bool = host.dispatch_input_event(_make_action_event(act))
		if not handled or not host.is_open() or host.active_screen_id() != target:
			all_actions_ok = false
			print("    [INP FAIL] action=%s target=%s got=%s" % [String(act), String(target), String(host.active_screen_id())])

	# Next/prev tab + menu_back close + toggle off same screen
	var prev_ok: bool = host.dispatch_input_event(_make_action_event(&"menu_tab_prev")) and host.active_screen_id() == &"council"
	var next_ok: bool = host.dispatch_input_event(_make_action_event(&"menu_tab_next")) and host.active_screen_id() == &"crime"
	var back_ok: bool = host.dispatch_input_event(_make_action_event(&"menu_back")) and (not host.is_open())
	var tog_on: bool = host.dispatch_input_event(_make_action_event(&"open_character")) and host.active_screen_id() == &"character"
	var tog_off: bool = host.dispatch_input_event(_make_action_event(&"open_character")) and (not host.is_open())
	_ok("INP", all_actions_ok and prev_ok and next_ok and back_ok and tog_on and tog_off,
		"All 10 open_* actions + menu_tab_prev/next + menu_back + toggle-close dispatch cleanly via InputMap")

	# Verify live InputBinder per-slot rebinding reflects on tab badge
	binder.rebind_keys(0, "open_character", ["KEY_H"], true)
	host.set_input_binder(binder)
	var rebind_lbl_ok: bool = host.get_tab_button(&"character").tooltip_text == "Character [H]" \
		and host.get_tab_button(&"character").text == "Character"
	binder.reset_slot(0)
	binder.apply_slot_to_input_map(0)
	host.set_input_binder(binder)
	var reset_lbl_ok: bool = host.get_tab_button(&"character").tooltip_text == "Character [K]"
	_ok("INP", rebind_lbl_ok and reset_lbl_ok,
		"InputBinder per-slot rebinding updates the tab's key hint live (K -> H -> K); the tab text stays the page name")

	_digest_payload["input_routing"] = {
		"all_10_actions": all_actions_ok,
		"nav_and_back": prev_ok and next_ok and back_ok and tog_on and tog_off,
		"rebind_badge": rebind_lbl_ok and reset_lbl_ok,
	}


# ==============================================================================
# 3. All 13 Live JOB-036 Culture Skins + dark_rot Across All 10 Screens
# ==============================================================================
func _test_all_13_skins_ten_screens(fx: Dictionary) -> void:
	print("-- 3. Culture-Skin Invariance: All 13 Live JOB-036 Skins + dark_rot × All 10 Screens --")
	var host: PlayerScreensHost = HostT.new()
	host.manage_mouse_mode = false
	root.add_child(host)
	_cleanup_nodes.append(host)
	await process_frame

	host.bind_all({
		"player_slot": 0, "actor_id": 1001,
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "crafting_data": fx["cdata"],
		"notice_feed": fx["nf"], "chronicle": fx["chronicle"], "command_bus": fx["bus"],
		"settlement_id": int(fx["sid0"]), "sites": fx["sites"],
		"market_state": (fx["market_state"] as Dictionary).duplicate(true),
		"progression_world": fx["prog"], "cc_session": fx["cc"],
		"m8_econ": fx["m8"], "political_actions": fx["politics"], "notables_sim": fx["nsim"],
		"stewardship": fx["stewardship"],
		"origin_culture": "hearthfolk", "settlement_culture": "imperial",
	})
	await process_frame

	var base_order: Array[StringName] = host.get_tab_order()
	var base_hotkeys: Dictionary = host.get_hotkey_map()
	var base_labels: Array[String] = host.get_tab_button_texts()
	var checked := 0
	var all_ok := true
	for sk: String in SkinLib.known_skin_ids():
		var is_dark: bool = (sk == "dark")
		host.set_culture_context(sk, sk, is_dark, false)
		for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
			host.open_screen(sid)
			var expect_sk: String = "dark" if is_dark else sk
			var ok_s: bool = host.active_skin_id == expect_sk \
				and host.get_tab_order() == base_order \
				and host.get_hotkey_map() == base_hotkeys \
				and host.get_tab_button_texts() == base_labels \
				and _theme_passes_hard_rules(host.active_theme, "%s:%s" % [String(sid), sk]) \
				and _all_upright(host)
			if not ok_s:
				all_ok = false
				print("    [SKIN FAIL] screen=%s skin=%s got=%s" % [String(sid), sk, host.active_skin_id])
			checked += 1

	_ok("SKIN", all_ok and checked == 130 and base_order.size() == 10,
		"All 10 screens × 13 live JOB-036 skins (%d combos) preserve tab order, hotkeys, margin>=26px, WCAG>=4.5:1 & upright" % checked)

	# Verify dark_rot across all 10 screens
	var rot_ok := true
	var rot_checked := 0
	host.set_culture_context("hearthfolk", "imperial", true, true)
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		host.open_screen(sid)
		if host.active_skin_id != "dark" or (not host.active_rot_ground) or (not _theme_passes_hard_rules(host.active_theme, "%s:dark_rot" % String(sid))):
			rot_ok = false
			print("    [ROT FAIL] screen=%s skin=%s rot=%s" % [String(sid), host.active_skin_id, str(host.active_rot_ground)])
		rot_checked += 1
	_ok("SKIN", rot_ok and rot_checked == 10,
		"All 10 screens support dark_rot ground override with WCAG >= 4.5:1 & upright Controls")

	_digest_payload["skins_10x13"] = {"combos": checked, "all_ok": all_ok, "rot_checked": rot_checked, "rot_ok": rot_ok}


# ==============================================================================
# 4. WorldHudOrchestrator Mounting, Zero-Overlap Layout & Mutual Suppression
# ==============================================================================
func _test_world_hud_orchestrator_suppression(fx: Dictionary) -> void:
	print("-- 4. WorldHudOrchestrator: Mounting, Layout & Automatic Mutual Suppression --")
	var orch: WorldHudOrchestrator = OrchestratorT.new()
	orch.manage_mouse_mode = false
	root.add_child(orch)
	_cleanup_nodes.append(orch)
	await process_frame

	orch.bind_world({
		"player_slot": 0, "actor_id": 1001,
		"game_session": fx["gs"],
		"chronicle": fx["chronicle"], "notice_feed": fx["nf"],
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "crafting_data": fx["cdata"],
		"command_bus": fx["bus"], "prefs_store": fx["prefs"], "input_binder": fx["binder"],
		"opening_hook": "You owe Marta twelve crowns, and she knows your face.",
		"storage_dir": String(fx["tmp_dir"]),
		"settlement_id": int(fx["sid0"]), "place_name": String(fx["sname0"]),
		"sites": fx["sites"], "market_state": (fx["market_state"] as Dictionary).duplicate(true),
		"progression_world": fx["prog"], "cc_session": fx["cc"],
		"m8_econ": fx["m8"], "political_actions": fx["politics"], "notables_sim": fx["nsim"],
		"stewardship": fx["stewardship"],
		"origin_culture": "hearthfolk", "settlement_culture": "imperial",
		"tick": 180 * 1440 + 14 * 60 + 35, "festival": "Harvest Fair", "weather": "Clear",
	})
	await process_frame

	# Register a scene HUD interact prompt & verify initial unsuppressed state
	var interact_prompt := Label.new()
	interact_prompt.name = "InteractPrompt"
	interact_prompt.text = "[E] Speak to Marta"
	root.add_child(interact_prompt)
	_cleanup_nodes.append(interact_prompt)
	orch.register_hud_prompt(interact_prompt)
	orch.notice_toast_bar.poll()
	await process_frame

	var mounted_ok: bool = orch.calendar_hud != null and orch.notice_toast_bar != null \
		and orch.onboarding_overlay != null and orch.screens_host != null and orch.dev_console != null \
		and orch.screens_host.get_tab_order().size() == 10 \
		and (not orch.is_any_modal_open()) \
		and (not orch.is_hud_suppressed()) \
		and orch.onboarding_overlay.is_effectively_visible(0) \
		and orch.notice_toast_bar.is_effectively_visible() \
		and interact_prompt.visible \
		and orch.is_all_upright()
	_ok("ORCH", mounted_ok,
		"WorldHudOrchestrator mounts all 5 HUD layers for Slot 0 (10-tab host, upright, unsuppressed initial state)")

	# Verify NoticeToastBar sits strictly underneath CalendarHud (ZERO overlap!)
	var cal_rect: Rect2 = orch.calendar_hud.get_global_rect()
	var toast_stack: Control = orch.notice_toast_bar.get_node_or_null("ToastStack") as Control
	var toast_top_y: float = toast_stack.get_global_rect().position.y if toast_stack != null else 0.0
	# The ambient calendar is opt-in: toasts hang under it while it shows, else from the HUD frame's top edge (32 du).
	var cal_showing: bool = orch.calendar_hud.is_visible_in_tree()
	var toast_floor_y: float = (cal_rect.end.y - 0.5) if cal_showing else 32.0
	_ok("ORCH", toast_stack != null and toast_top_y >= toast_floor_y,
		"NoticeToastBar (y=%.1f) sits cleanly below CalendarHud bottom (y=%.1f, showing=%s) with ZERO overlap" % [toast_top_y, cal_rect.end.y, str(cal_showing)])

	# A. Mutual suppression: Opening ANY of the 10 PlayerScreens suppresses Onboarding + Toasts + Prompts & restores on close
	var scr_supp_ok := true
	for sample_sid: StringName in [&"journal", &"crafting", &"character", &"council", &"crime"]:
		if not orch.open_screen(sample_sid):
			scr_supp_ok = false
		if not orch.is_hud_suppressed() or orch.onboarding_overlay.is_effectively_visible(0) or orch.notice_toast_bar.is_effectively_visible() or interact_prompt.visible:
			scr_supp_ok = false
		orch.close_screens()
		if orch.is_hud_suppressed() or (not orch.onboarding_overlay.is_effectively_visible(0)) or (not orch.notice_toast_bar.is_effectively_visible()) or (not interact_prompt.visible):
			scr_supp_ok = false
	_ok("ORCH", scr_supp_ok,
		"Opening/closing PlayerScreens (Core + M7/M8) suppresses Onboarding, NoticeToastBar & HUD prompts and restores cleanly")

	# B. Mutual suppression: DevConsole toggled via canonical `dev_console` action + closes open PlayerScreen + live callbacks
	orch.open_screen(&"inventory")
	var con_opened: bool = orch.dispatch_input_event(_make_action_event(&"dev_console"))
	var con_supp: bool = con_opened and orch.is_dev_console_open() and (not orch.is_screens_open()) \
		and (not orch.screens_host.input_enabled) and orch.is_hud_suppressed() \
		and (not orch.onboarding_overlay.is_effectively_visible(0)) \
		and (not orch.notice_toast_bar.is_effectively_visible()) \
		and (not interact_prompt.visible)
	# Live DevConsole commands propagate to CalendarHud & Skins!
	var tick_before: int = int(orch.calendar_hud.get_snapshot()["tick"])
	var r_tick: Dictionary = orch.dev_console.run_command("tick 120")
	var tick_after: int = int(orch.calendar_hud.get_snapshot()["tick"])
	var r_skin: Dictionary = orch.dev_console.run_command("skin dark_rot")
	var dark_sync: bool = bool(r_skin["ok"]) and orch.calendar_hud.active_skin_id == "dark" and orch.calendar_hud.use_rot_ground \
		and orch.notice_toast_bar.active_skin_id == "dark" and orch.screens_host.is_dark_place and orch.screens_host.is_rot_site
	orch.dev_console.run_command("skin hearthfolk")
	var con_closed: bool = orch.dispatch_input_event(_make_action_event(&"menu_back"))
	var con_restored: bool = con_closed and (not orch.is_dev_console_open()) and orch.screens_host.input_enabled \
		and (not orch.is_hud_suppressed()) and orch.onboarding_overlay.is_effectively_visible(0) \
		and orch.notice_toast_bar.is_effectively_visible() and interact_prompt.visible
	_ok("ORCH", con_supp and bool(r_tick["ok"]) and tick_after != tick_before and dark_sync and con_restored,
		"DevConsole toggles via `dev_console` action, closes open screens, suppresses HUD, propagates tick/skin live, and restores on `menu_back`")

	# C. Mutual suppression: Connected DialoguePanel & PauseMenu (CanvasLayer visibility_changed) + stacked suppression!
	var mock_dialogue := CanvasLayer.new()
	mock_dialogue.visible = false
	root.add_child(mock_dialogue)
	_cleanup_nodes.append(mock_dialogue)
	var mock_pause := CanvasLayer.new()
	mock_pause.visible = false
	root.add_child(mock_pause)
	_cleanup_nodes.append(mock_pause)
	orch.connect_dialogue_panel(mock_dialogue)
	orch.connect_pause_menu(mock_pause)

	orch.open_screen(&"council")
	mock_dialogue.visible = true
	var dial_supp: bool = orch.is_dialogue_open() and (not orch.is_screens_open()) \
		and (not orch.open_screen(&"map")) \
		and orch.is_hud_suppressed() and (not orch.onboarding_overlay.is_effectively_visible(0)) \
		and (not orch.notice_toast_bar.is_effectively_visible()) and (not interact_prompt.visible)

	# Stack Pause on top of Dialogue, then close Dialogue while Pause stays open -> MUST STAY SUPPRESSED!
	mock_pause.visible = true
	mock_dialogue.visible = false
	var still_supp_pause: bool = (not orch.is_dialogue_open()) and orch.is_pause_open() \
		and orch.is_hud_suppressed() and (not orch.onboarding_overlay.is_effectively_visible(0)) \
		and (not orch.notice_toast_bar.is_effectively_visible()) and (not interact_prompt.visible) \
		and (not orch.open_screen(&"journal"))

	# Close Pause -> everything restores cleanly!
	mock_pause.visible = false
	var all_restored: bool = (not orch.is_any_modal_open()) and (not orch.is_hud_suppressed()) \
		and orch.onboarding_overlay.is_effectively_visible(0) \
		and orch.notice_toast_bar.is_effectively_visible() \
		and interact_prompt.visible \
		and orch.screens_host.input_enabled
	_ok("ORCH", dial_supp and still_supp_pause and all_restored,
		"Dialogue & PauseMenu mutual suppression (including stacked Dialogue+Pause) closes screens, blocks hotkeys, and restores cleanly")

	_digest_payload["orchestrator"] = {
		"mounted_ok": mounted_ok,
		"no_clock_toast_overlap": toast_top_y >= cal_rect.end.y - 0.5,
		"scr_supp_ok": scr_supp_ok,
		"console_ok": con_supp and dark_sync and con_restored,
		"dialogue_pause_ok": dial_supp and still_supp_pause and all_restored,
	}


# ==============================================================================
# 5. Simultaneous 2-Player Slot 0 vs Slot 1 Isolation Across All 10 Screens & Dual HUDs
# ==============================================================================
func _test_two_player_isolation(fx: Dictionary) -> void:
	print("-- 5. Multiplayer 2-Player Isolation (Dual WorldHudOrchestrator × All 10 Screens) --")
	var hud0: WorldHudOrchestrator = OrchestratorT.new()
	var hud1: WorldHudOrchestrator = OrchestratorT.new()
	hud0.manage_mouse_mode = false
	hud1.manage_mouse_mode = false
	root.add_child(hud0)
	root.add_child(hud1)
	_cleanup_nodes.append(hud0)
	_cleanup_nodes.append(hud1)
	await process_frame

	var shared_market: Dictionary = (fx["market_state"] as Dictionary).duplicate(true)
	hud0.bind_world({
		"player_slot": 0, "actor_id": 1001, "game_session": fx["gs"],
		"chronicle": fx["chronicle"], "notice_feed": fx["nf"],
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "crafting_data": fx["cdata"],
		"command_bus": fx["bus"], "prefs_store": fx["prefs"], "input_binder": fx["binder"],
		"opening_hook": "Slot 0 owes Marta twelve crowns.",
		"settlement_id": int(fx["sid0"]), "place_name": String(fx["sname0"]),
		"sites": fx["sites"], "market_state": shared_market,
		"progression_world": fx["prog"], "cc_session": fx["cc"],
		"m8_econ": fx["m8"], "political_actions": fx["politics"], "notables_sim": fx["nsim"],
		"stewardship": fx["stewardship"],
		"origin_culture": "hearthfolk", "settlement_culture": "imperial",
		"jurisdiction_culture": "goblin_warren",
	})
	hud1.bind_world({
		"player_slot": 1, "actor_id": 2002, "game_session": fx["gs"],
		"chronicle": fx["chronicle"], "notice_feed": fx["nf"],
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "crafting_data": fx["cdata"],
		"command_bus": fx["bus"], "prefs_store": fx["prefs"], "input_binder": fx["binder"],
		"opening_hook": "Slot 1 is kin to Legate Cassia.",
		"settlement_id": int(fx["sid1"]), "place_name": String(fx["sname1"]),
		"sites": fx["sites"], "market_state": shared_market,
		"progression_world": fx["prog"], "cc_session": fx["cc"],
		"m8_econ": fx["m8"], "political_actions": fx["politics"], "notables_sim": fx["nsim"],
		"origin_culture": "imperial", "settlement_culture": "imperial",
		"jurisdiction_culture": "imperial",
	})
	await process_frame

	# Verify core 6 screens isolation
	var h0: PlayerScreensHost = hud0.screens_host
	var h1: PlayerScreensHost = hud1.screens_host
	h0.map_screen.add_manual_pin("Slot0 Watch", Vector2(0.30, 0.30))
	h1.map_screen.refresh()
	var s0_coin_before: int = h0.market_screen.get_player_coin()
	var s1_buy: Dictionary = h1.market_screen.buy_good("timber", 1)
	(fx["bus"] as CommandBus).flush()
	h0.market_screen.refresh()
	var core_iso: bool = h0.journal_screen.get_active_quests().size() == 2 \
		and h1.journal_screen.get_active_quests().size() == 1 \
		and h0.inventory_screen.is_swim_warning_active() \
		and (not h1.inventory_screen.is_swim_warning_active()) \
		and h0.map_screen.get_manual_pins().size() == 1 and h1.map_screen.get_manual_pins().is_empty() \
		and bool(s1_buy["ok"]) and h0.market_screen.get_player_coin() == s0_coin_before \
		and h0.chronicle_screen.get_chapter_index() != h1.chronicle_screen.get_chapter_index()
	_ok("MP", core_iso, "Dual hosts isolate Core 6 screens between Slot 0 and Slot 1")

	# Verify M7/M8 4 screens isolation
	var s0_blade := 0
	var s1_blade := 0
	for sk: Dictionary in h0.character_screen.get_weapon_skills_summary():
		if String(sk["family"]) == "blade": s0_blade = int(sk["level"])
	for sk: Dictionary in h1.character_screen.get_weapon_skills_summary():
		if String(sk["family"]) == "blade": s1_blade = int(sk["level"])
	var s1_vote := h1.council_screen.cast_vote("nay", "iron_crown", String(fx["motion_id"]))
	var m7_iso: bool = s0_blade >= 75 and s1_blade == 0 \
		and h0.companions_screen.get_party_summary().size() == 3 \
		and h1.companions_screen.get_party_summary().size() == 1 \
		and h0.companions_screen.get_deeds_summary().size() == 2 \
		and h1.companions_screen.get_deeds_summary().size() == 1 \
		and float(h0.council_screen.get_bank_summary().get("total_deposits", 0.0)) > 400.0 \
		and float(h1.council_screen.get_bank_summary().get("total_deposits", 0.0)) < 120.0 \
		and (not bool(s1_vote["ok"])) \
		and h0.crime_screen.get_total_bounty_cp() == 220 \
		and h1.crime_screen.get_total_bounty_cp() == 45
	_ok("MP", m7_iso, "Dual hosts isolate M7/M8 4 screens (Character, Companions/Property, Council/Bank, Crime)")

	# Verify HUD suppression & skin isolation (mutating Slot 0 NEVER touches Slot 1!)
	hud0.set_culture_context("hearthfolk", "imperial", true, true)
	hud0.open_screen(&"crime")
	hud0.onboarding_overlay.dismiss_all(0)
	var hud_iso: bool = hud0.is_hud_suppressed() and (not hud1.is_hud_suppressed()) \
		and hud0.is_screens_open() and (not hud1.is_screens_open()) \
		and hud0.calendar_hud.active_skin_id == "dark" and hud1.calendar_hud.active_skin_id == "neutral" \
		and (not hud0.onboarding_overlay.is_effectively_visible(0)) \
		and hud1.onboarding_overlay.is_effectively_visible(1)
	_ok("MP", hud_iso, "Slot 0 modal suppression, dark_rot skin & onboarding dismissal never leak into Slot 1 HUD")

	_digest_payload["mp_isolation"] = {"core": core_iso, "m7": m7_iso, "hud": hud_iso}


# ==============================================================================
# 6. Static Hygiene Lint (0 player singletons, 0 raw KEY_*, 0 raw RNG/ser)
# ==============================================================================
func _test_static_hygiene() -> void:
	print("-- 6. Static Hygiene Lint (0 Singletons, 0 Raw KEY_*/MOUSE_BUTTON_*, 0 Raw RNG/Ser) --")
	var files: Array[String] = [
		"res://ui/screens/player_screens_host.gd",
		"res://ui/world_hud_orchestrator.gd",
	]
	var sing_hits := 0
	var forb_hits := 0
	var raw_key_hits := 0
	var raw_re := RegEx.new()
	raw_re.compile(RAW_KEY_PATTERN)
	var str_re := RegEx.new()
	str_re.compile(r'"[^"\\]*(?:\\.[^"\\]*)*"|\'[^\'\\]*(?:\\.[^\'\\]*)*\'')

	for fpath: String in files:
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for idx in lines.size():
			var ln: String = lines[idx]
			if ln.strip_edges().begins_with("#"):
				continue
			var code_no_comment: String = ln.split("#")[0]
			for p: Array in SINGLETON_PATTERNS:
				var re := RegEx.new()
				re.compile(String(p[0]))
				if re.search(code_no_comment) != null:
					sing_hits += 1
					print("    [LINT SING] %s:%d %s" % [fpath, idx + 1, String(p[1])])
			for p2: Array in FORBIDDEN_PATTERNS:
				var re2 := RegEx.new()
				re2.compile(String(p2[0]))
				if re2.search(code_no_comment) != null:
					forb_hits += 1
					print("    [LINT FORB] %s:%d %s" % [fpath, idx + 1, String(p2[1])])
			var code_no_strings: String = str_re.sub(code_no_comment, "", true)
			if raw_re.search(code_no_strings) != null:
				raw_key_hits += 1
				print("    [LINT KEY] %s:%d %s" % [fpath, idx + 1, code_no_comment.strip_edges()])

	_ok("LINT", sing_hits == 0 and forb_hits == 0 and raw_key_hits == 0,
		"Both owned scripts pass static hygiene (singletons=%d, raw_keys=%d, forbidden_rng_ser=%d)" % [
			sing_hits, raw_key_hits, forb_hits
		])
	_digest_payload["lint"] = {"singletons": sing_hits, "raw_keys": raw_key_hits, "forbidden": forb_hits}


# ==============================================================================
# Forward+ 1600x900 Visual Showcase Capture (--capture)
# ==============================================================================
func _run_visual_capture() -> void:
	print("== Forward+ 1600x900 Unified 10-Screen Host & World HUD Showcase Capture ==")
	var fx: Dictionary = _build_fixture_world()
	var out_abs: String = ProjectSettings.globalize_path(SHOWCASE_PATH)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())

	var canvas := CanvasLayer.new()
	root.add_child(canvas)
	_cleanup_nodes.append(canvas)

	var bg := ColorRect.new()
	bg.color = Color.html("#130e0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 14)
	outer.add_theme_constant_override("margin_right", 14)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 8)
	canvas.add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 8)
	outer.add_child(root_v)

	# 1. Top Banner
	var neutral_th: Theme = SkinLib.build_theme("neutral", 0.9, 900)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var h_title := Label.new()
	h_title.text = "REALMGDX STEP 4g · UNIFIED 10-SCREEN PLAYER HOST & WORLD HUD ORCHESTRATOR"
	h_title.theme = neutral_th
	h_title.theme_type_variation = "SectionLabel"
	h_title.add_theme_font_size_override("font_size", 13)
	h_title.add_theme_color_override("font_color", Color.html("#d4b06a"))
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_title)

	var h_meta := Label.new()
	h_meta.text = "10 Tabs · CalendarHud · NoticeToastBar · Onboarding · DevConsole · 1600x900 Forward+"
	h_meta.theme = neutral_th
	h_meta.theme_type_variation = "SubtitleLabel"
	h_meta.add_theme_font_size_override("font_size", 15)
	h_meta.add_theme_color_override("font_color", Color.html("#c4b69e"))
	hdr.add_child(h_meta)

	# 2. Upper Stage (Top-Left: 10-Tab PlayerScreensHost | Top-Right: CalendarHud + NoticeToastBar)
	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 12)
	root_v.add_child(top_row)

	# Top-Left: Unified 10-Tab PlayerScreensHost open on BankingCouncilScreen (Regal Imperial)
	var host_wrap := Control.new()
	host_wrap.name = "HostStage"
	host_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.add_child(host_wrap)

	var host: PlayerScreensHost = HostT.new()
	host.manage_mouse_mode = false
	host.set_embed_mode(true)
	host.viewport_h_override = 760
	host.text_scale = 0.78
	host_wrap.add_child(host)
	host.bind_all({
		"player_slot": 0, "actor_id": 1001,
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "crafting_data": fx["cdata"],
		"notice_feed": fx["nf"], "chronicle": fx["chronicle"], "command_bus": fx["bus"],
		"settlement_id": int(fx["sid0"]), "sites": fx["sites"],
		"market_state": (fx["market_state"] as Dictionary).duplicate(true),
		"progression_world": fx["prog"], "cc_session": fx["cc"],
		"m8_econ": fx["m8"], "political_actions": fx["politics"], "notables_sim": fx["nsim"],
		"stewardship": fx["stewardship"],
		"origin_culture": "clanfolk", "settlement_culture": "imperial",
		"crafting_culture": "forgefolk", "writer_culture": "hearthfolk",
		"jurisdiction_culture": "goblin_warren",
		"text_scale": 0.78, "viewport_h": 760,
	})
	host.open_screen(&"council")

	# Top-Right: CalendarHud + Live NoticeToastBar tucked cleanly underneath (aligned 336 px column)
	var right_hud := VBoxContainer.new()
	right_hud.name = "RightHudColumn"
	right_hud.custom_minimum_size = Vector2(336.0, 0.0)
	right_hud.size_flags_horizontal = Control.SIZE_SHRINK_END
	right_hud.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_hud.add_theme_constant_override("separation", 10)
	top_row.add_child(right_hud)

	var cal: CalendarHud = CalendarHudT.new()
	cal.player_slot = 0
	cal.set_text_scale(0.84)
	cal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_hud.add_child(cal)
	cal.update_from_tick(180 * 1440 + 14 * 60 + 35, String(fx["sname0"]), {"festival": "Harvest Fair", "weather": "Clear"})

	# Live NoticeToastBar container directly underneath CalendarHud (zero overlap)
	var toast_holder := Control.new()
	toast_holder.name = "ToastHolder"
	toast_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toast_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_hud.add_child(toast_holder)

	var tbar: NoticeToastBar = NoticeToastBarT.new()
	tbar.text_scale = 0.80
	tbar.auto_poll = false
	tbar.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast_holder.add_child(tbar)
	tbar.bind_feed(fx["nf"], 0)

	# 3. Bottom Stage (Bottom-Left: DevConsole | Bottom-Right: OnboardingOverlay + Orchestrator Card)
	var bot_row := HBoxContainer.new()
	bot_row.custom_minimum_size = Vector2(0.0, 416.0)
	bot_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_row.size_flags_vertical = Control.SIZE_SHRINK_END
	bot_row.add_theme_constant_override("separation", 12)
	root_v.add_child(bot_row)

	# Bottom-Left: Live DevConsole with real executed commands
	var con_wrap := Control.new()
	con_wrap.name = "DevConsoleStage"
	con_wrap.custom_minimum_size = Vector2(896.0, 416.0)
	con_wrap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	con_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_row.add_child(con_wrap)

	var con: DevConsole = DevConsoleT.new()
	con.text_scale = 0.84
	con.bind_session(fx["gs"], 0, String(fx["tmp_dir"]))
	con_wrap.add_child(con)
	con.set_open(true)
	con.run_command("status")
	con.run_command("tick 120")
	con.run_command("deed Gift settlement_id=1 text=\"Shared bread at the gate\"")
	con.run_command("skin neutral")

	# Bottom-Right: Live OnboardingOverlay + WorldHudOrchestrator Mutual Suppression Card
	var bot_right := VBoxContainer.new()
	bot_right.name = "BottomRightColumn"
	bot_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_right.add_theme_constant_override("separation", 10)
	bot_row.add_child(bot_right)

	var onb: OnboardingOverlay = OnboardingT.new()
	onb.embed_mode = true
	onb.viewport_h_override = 760
	onb.text_scale = 0.80
	onb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_right.add_child(onb)
	onb.bind_slot(0, null, fx["binder"], "You owe Marta twelve crowns, and she knows your face.")
	onb.advance_step(0)

	var orch_card := PanelContainer.new()
	orch_card.name = "OrchestratorSummaryCard"
	orch_card.theme = SkinLib.build_theme("neutral", 0.80, 760)
	orch_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orch_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	orch_card.rotation = 0.0
	bot_right.add_child(orch_card)

	var ovb := VBoxContainer.new()
	ovb.add_theme_constant_override("separation", 4)
	orch_card.add_child(ovb)

	var o_eye := Label.new()
	o_eye.text = "WORLD HUD ORCHESTRATOR · PER-SLOT MUTUAL SUPPRESSION"
	o_eye.theme_type_variation = "SectionLabel"
	ovb.add_child(o_eye)

	var o_body := Label.new()
	o_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	o_body.text = "◆ 10-Screen Host: Journal · Inventory · Map · Market · Crafting · Chronicle · Character · Companions · Council · Crime\n◆ Mutual Suppression: Dialogue / Pause / DevConsole / 10-Screens auto-hide Onboarding + NoticeToastBar + HUD Prompts\n◆ InputMap Actions Only (0 Raw KEY_*) · 13 Skins + dark_rot Invariant · Slot 0 / Slot 1 Isolated"
	ovb.add_child(o_body)

	# 4. Footer
	var foot := Label.new()
	foot.text = "TOP-LEFT: 10-TAB PLAYER SCREENS HOST (IMPERIAL) · TOP-RIGHT: CALENDAR HUD + NOTICE TOAST BAR · BOTTOM-LEFT: DEV CONSOLE · BOTTOM-RIGHT: ONBOARDING + ORCHESTRATOR"
	foot.theme = neutral_th
	foot.theme_type_variation = "SectionLabel"
	foot.add_theme_font_size_override("font_size", 11)
	foot.add_theme_color_override("font_color", Color.html("#a6967a"))
	root_v.add_child(foot)

	# Position NoticeToastBar's ToastStack cleanly inside toast_holder aligned with CalendarHud
	for _f in 6:
		await process_frame
	var tstack: Control = tbar.get_node_or_null("ToastStack") as Control
	if tstack != null:
		var tw: float = cal.size.x if cal.size.x > 0.0 else 336.0
		tstack.position = Vector2(0.0, 0.0)
		tstack.custom_minimum_size = Vector2(tw, 0.0)
		tstack.size = Vector2(tw, tstack.get_combined_minimum_size().y)

	for _f in 8:
		await process_frame

	# Verify visual invariants on the rendered showcase frame!
	_ok("CAP", _all_upright(canvas), "All showcase panels and 10 tabs strictly upright (rotation == 0)")

	var tabs_fit := true
	var host_rect: Rect2 = host_wrap.get_global_rect()
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		var tb: Button = host.get_tab_button(sid)
		var gr: Rect2 = tb.get_global_rect()
		if tb.size.x + 0.5 < tb.get_combined_minimum_size().x or gr.end.x > host_rect.end.x + 1.0 or gr.position.x < host_rect.position.x - 1.0:
			tabs_fit = false
			print("    [CAP TAB CLIP] tab=%s size=%.1f min=%.1f rect=%s host=%s" % [String(sid), tb.size.x, tb.get_combined_minimum_size().x, str(gr), str(host_rect)])
	_ok("CAP", tabs_fit, "All 10 tabs in showcase fit inside host bounds with ZERO horizontal clipping")

	var vp_rect := Rect2(Vector2.ZERO, Vector2(1600.0, 900.0))
	var bounds_ok := true
	for ctrl: Control in [host_wrap, cal, toast_holder, con_wrap, con, onb, orch_card, foot]:
		var gr: Rect2 = ctrl.get_global_rect()
		if gr.end.x > vp_rect.end.x + 1.0 or gr.end.y > vp_rect.end.y + 1.0 or gr.position.x < -1.0 or gr.position.y < -1.0:
			bounds_ok = false
			print("    [CAP BOUNDS] %s rect=%s exceeds 1600x900" % [ctrl.name, str(gr)])
	var cal_toast_clear: bool = tstack == null or tstack.get_global_rect().position.y >= cal.get_global_rect().end.y - 0.5
	var con_frame: Control = con.get_node_or_null("ConsoleFrame") as Control
	var con_foot_clear: bool = con_frame == null or con_frame.get_global_rect().end.y <= foot.get_global_rect().position.y - 1.0
	_ok("CAP", bounds_ok and cal_toast_clear and con_foot_clear,
		"All showcase stages fit inside 1600x900 with ZERO overlap (Clock/Toasts and DevConsole/Footer clear)")

	var img := root.get_texture().get_image()
	var err: Error = img.save_png(out_abs)
	_ok("CAP", err == OK and img.get_width() == 1600 and img.get_height() == 900,
		"Saved showcase %dx%d to %s" % [img.get_width(), img.get_height(), out_abs])

	_free_tracked_nodes()
	await process_frame
	_cleanup_dir(String(fx["tmp_dir"]))
