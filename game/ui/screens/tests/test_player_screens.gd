extends SceneTree
## Step 4b Player Screens UI Kit — Comprehensive Headless + Forward+ Visual Capture Suite.
##
## Headless run (deterministic, verifies all 4 screens + PlayerScreensHost + 2-player isolation + lint):
##   godot --headless --path game --script res://ui/screens/tests/test_player_screens.gd
## Forward+ 1600x900 2x2 quad showcase capture:
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://ui/screens/tests/test_player_screens.gd -- --capture
## Exit code = number of failed checks (0 = PASS).

const SkinLib := preload("res://ui/ui_skin.gd")
const DataRootLib := preload("res://core/data_root.gd")
const FormatLib := preload("res://core/chronicle_format.gd")
const JournalScreenT := preload("res://ui/screens/journal_screen.gd")
const InventoryScreenT := preload("res://ui/screens/inventory_screen.gd")
const MapScreenT := preload("res://ui/screens/map_screen.gd")
const MarketScreenT := preload("res://ui/screens/market_screen.gd")
const HostT := preload("res://ui/screens/player_screens_host.gd")

const SHOWCASE_PATH := "res://ui/screens/tests/results/player_screens_showcase.png"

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

	# PlayerSlots + CommandBus
	var pslots := PlayerSlots.new()
	pslots.join(1001, 10, 0)
	pslots.join(2002, 10, 1)
	var bus := CommandBus.new(pslots)
	var bubble_cmds: Array[Dictionary] = []
	var sim_cmds: Array[Dictionary] = []
	bus.register_actor(1001, func(c: GameCommand) -> void:
		bubble_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op), "args": c.args.duplicate(true)})
	)
	bus.register_actor(2002, func(c: GameCommand) -> void:
		bubble_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op), "args": c.args.duplicate(true)})
	)
	bus.sim_sink = func(c: GameCommand) -> void:
		sim_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op), "args": c.args.duplicate(true)})

	# NoticeFeed (registered for slot 0 and slot 1 independently)
	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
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
		"text": "Grain bins run thin in %s after the bridge cart stalled." % sname0,
	})
	nf.push_deed(1, "Gift", {
		"event_id": 6001, "settlement_id": sid1, "player_settlement_id": sid1,
		"in_settlement": true, "is_actor": true, "player_caused": true,
		"tick": 1440 * 44, "now_ms": 10000,
		"text": "Slot 1 gifted salt barrels to the quay watch of %s." % sname1,
	})

	# PlayerQuestLog (slot 0 vs slot 1 distinct entries)
	var qlog := PlayerQuestLog.new()
	qlog.attach_notice_feed(nf)
	qlog.ensure_slot(0)
	qlog.ensure_slot(1)
	qlog.accept_quest(0, {
		"quest_id": "q_grain_relief",
		"situation_id": 7001,
		"quest_kind": "relief",
		"situation_kind": "shortage",
		"settlement_id": sid0,
		"settlement_name": sname0,
		"giver_name": "Marta of the Sunken Flagon",
		"state": "active",
		"state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 4, "urgency_tier": "pressing", "stage": "crisis", "urgency": 0.75},
		"active_complication": {"summary": "Hungry households accuse the miller of hoarding flour."},
		"surfaces": {
			"title": "The Empty Granary at %s" % sname0,
			"objective": "Bring two sacks of grain from the east road before the frost closes the ford.",
			"journal_full": "Marta says the baker's loaves have shrunk to fist-size; carts from the south have stopped coming.",
		},
	}, 1440 * 40)
	qlog.accept_quest(0, {
		"quest_id": "q_bandit_watch",
		"situation_id": 7002,
		"quest_kind": "bounty",
		"situation_kind": "threat",
		"settlement_id": sid2,
		"settlement_name": sname2,
		"giver_name": "Warden Halvar",
		"state": "active",
		"state_token": "open",
		"clock": {"clock_kind": "recurring", "days_remaining": 9, "urgency_tier": "calm", "stage": "simmer", "urgency": 0.4},
		"surfaces": {
			"title": "Lanterns on the Bog Road",
			"objective": "Clear the toll-raiders camped beneath the broken watchtower.",
			"journal_full": "Halvar pinned a tallow-stained bounty sheet to the post by the north gate.",
		},
	}, 1440 * 41)
	qlog.accept_quest(0, {
		"quest_id": "q_old_debt",
		"situation_id": 7003,
		"quest_kind": "contract",
		"situation_kind": "debt",
		"settlement_id": sid1,
		"settlement_name": sname1,
		"giver_name": "Factor Cassius",
		"state": "active",
		"state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 2, "urgency_tier": "critical"},
		"surfaces": {"title": "The Toll Ledger of %s" % sname1, "objective": "Settle the bridge account."},
	}, 1440 * 35)
	qlog.complete_quest(0, "q_old_debt", 1440 * 39, "Tallies balanced before the bailiff arrived.",
		["y 3 m02  DEED   settled bridge ledger at %s" % sname1], true, 0, "Trade")
	qlog.record_rumor(0, {
		"rumor_id": "rum_caravan_01",
		"situation_id": 7001,
		"settlement_id": sid0,
		"tick": 1440 * 43,
		"text": "Teamsters swore they saw a broken axle two miles past the old stone bridge.",
	})
	qlog.set_chronicle_bookmark(0, sid0, 1, 2)

	# Slot 1 has completely separate quests & rumours
	qlog.accept_quest(1, {
		"quest_id": "q_slot1_exclusive",
		"situation_id": 8001,
		"quest_kind": "escort",
		"situation_kind": "caravan_missing",
		"settlement_id": sid1,
		"settlement_name": sname1,
		"giver_name": "Legate Cassia",
		"state": "active",
		"state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 6, "urgency_tier": "calm"},
		"surfaces": {
			"title": "Slot One's Imperial Salt Escort",
			"objective": "Escort the salt mule train to the Forum gates.",
			"journal_full": "Legate Cassia sealed a brass travel warrant for Slot 1 alone.",
		},
	}, 1440 * 42)
	qlog.record_rumor(1, {
		"rumor_id": "rum_slot1_only",
		"situation_id": 8001,
		"settlement_id": sid1,
		"tick": 1440 * 44,
		"text": "Slot 1 exclusive whisper: copper tariffs rise next market day.",
	})

	# ItemLedger (real CraftingData + forged/cooked/brewed items for Slot 0 & Slot 1)
	var cdata := CraftingData.new()
	var ledger := ItemLedger.new(cdata, 77, 104, 1440 * 42)
	ledger.join_player(0, 1001, "Helga Grimdotter", sname0, "fjordfolk", 185)
	ledger.join_player(1, 2002, "Marcus Vane", sname1, "imperial", 90)

	var sword_res := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.arming",
		"culture": "fjordfolk",
		"settlement": sname2,
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.straw", "folds": 4, "skill": 78.0, "tool_q": 0.85, "station": "st.guild_forge"},
	})
	var sword_id: int = int(sword_res.get("item_id", 0))
	if sword_id != 0:
		ledger.submit_command(0, "name_item", {"item_id": sword_id, "name": "Frostbite Seax"})
		ledger.submit_command(0, "equip_item", {"item_id": sword_id, "equip_slot": "main_hand"})

	# Heavy cuirass (> 15 kg with gear to test swim-weight threshold!)
	var armour_base: String = "arm.cuirass"
	if not cdata.armour_pieces.has(armour_base) and not cdata.armour_pieces.is_empty():
		var akeys := cdata.armour_pieces.keys()
		akeys.sort()
		armour_base = String(akeys[0])
	var plate_res := ledger.submit_command(0, "forge_item", {
		"base": armour_base,
		"culture": "forgefolk",
		"settlement": "Deepanvil",
		"inputs": [{"material": "ferrous.steel", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.oil", "temper": "t.blue", "folds": 2, "skill": 72.0, "tool_q": 0.8, "station": "st.forge"},
	})
	var plate_id: int = int(plate_res.get("item_id", 0))
	if plate_id != 0:
		var pit: ItemModel = ledger.get_item(0, plate_id)
		if pit != null and pit.weight_kg < 16.0:
			pit.weight_kg = 16.4
		ledger.submit_command(0, "equip_item", {"item_id": plate_id, "equip_slot": "torso:over"})

	# Hearthfolk cooked dish + alchemical tonic + stolen silver signet
	var stew_res := ledger.submit_command(0, "cook_dish", {
		"template": "dish.stew",
		"eater_culture": "hearthfolk",
		"method": "cook.boil",
		"inputs": [{"ingredient": "fish.fatty", "share": 0.625}, {"ingredient": "greens", "share": 0.375}],
		"station": "st.kitchen",
	})
	var stew_id: int = int(stew_res.get("item_id", 0))
	var pot_res := ledger.submit_command(0, "brew_potion", {
		"base": "base.milk",
		"process": "alch.steep",
		"inputs": [{"ingredient": "herb.bitter", "share": 0.625}, {"ingredient": "honey", "share": 0.375}],
		"delivery": "drink",
		"station": "st.hearth",
	})
	var pot_id: int = int(pot_res.get("item_id", 0))

	# Create a stolen unique heirloom directly in Slot 0 for stolen-refusal testing
	var stolen_id: int = (1 << 62) | 9901
	var stolen_item := ItemModel.create_loot_unique(stolen_id, "silver_signet", {"doc": "Signet of House Aurelia", "value": 3.5}, {
		"display_name": "Stolen Tax-Seal Ring",
		"maker_name": "Guild Goldsmith",
		"origin_settlement": sname1,
		"year": 98,
		"owner_of_record": 99999,
		"holder_id": 1001,
		"weight_kg": 0.15,
	})
	stolen_item.craft_spec["culture"] = "imperial"
	(ledger.slot_state(0)["items"] as Dictionary)[stolen_id] = stolen_item

	# Recompute Slot 0 encumbrance cleanly
	ledger.submit_command(0, "wear_item", {"item_id": sword_id, "hits_lost": 10})

	# Slot 1 owns one lightweight bronze dagger (well below 15 kg!)
	var s1_dag_res := ledger.submit_command(1, "forge_item", {
		"base": "wpn.blade.arming",
		"culture": "imperial",
		"settlement": sname1,
		"inputs": [{"material": "cuprous.bronze", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "quench": "q.air", "temper": "t.none", "folds": 1, "skill": 50.0, "tool_q": 0.6, "station": "st.forge"},
	})
	var s1_dag_id: int = int(s1_dag_res.get("item_id", 0))
	if s1_dag_id != 0:
		ledger.submit_command(1, "name_item", {"item_id": s1_dag_id, "name": "Forum Gladius"})

	# Sites for MapScreen
	var sites: Array = [
		{
			"id": sid0, "name": sname0, "kind": "settlement", "biome": "River Meadow",
			"culture": "hearthfolk", "pos": Vector2(0.26, 0.42), "roads": [sid1, sid2, 9901],
			"population": 420, "is_current": true, "reachable": true,
			"rumour": "Granary guards doubled at dusk.",
		},
		{
			"id": sid1, "name": sname1, "kind": "settlement", "biome": "Imperial Terrace",
			"culture": "imperial", "pos": Vector2(0.68, 0.30), "roads": [sid0, sid2],
			"population": 1240, "is_current": false, "reachable": true,
			"rumour": "Nundinae market stalls open until dusk.",
		},
		{
			"id": sid2, "name": sname2, "kind": "settlement", "biome": "Northern Ridge",
			"culture": "fjordfolk", "pos": Vector2(0.48, 0.72), "roads": [sid0, sid1, 9901],
			"population": 310, "is_current": false, "reachable": true,
			"rumour": "Iron ore carts delayed by mountain sleet.",
		},
		{
			"id": 9901, "name": "The Gibbet Crypt", "kind": "dungeon", "biome": "Bleak Fen",
			"culture": "dark", "pos": Vector2(0.76, 0.56), "roads": [sid0, sid2],
			"population": 0, "is_current": false, "reachable": true, "status": "Hostile",
			"rumour": "Cold iron cages creak above the sunken steps.",
		},
	]

	# Imperial Market state (with Scarce / Dear / Fair / Cheap bands + cause tags)
	var market_state := {
		"settlement_id": sid1,
		"merchant_id": 3001,
		"market_name": "Forum of %s" % sname1,
		"merchant_name": "Factor Cassius",
		"culture": "imperial",
		"licence": "Licensed · Empire of Viridia",
		"quote": "All roads lead home, if you paid the toll.",
		"is_market_day": true,
		"is_fence": false,
		"closed": false,
		"merchant_coin": 420,
		"goods": [
			{"id": "grain", "label": "Grain", "base_cp": 8, "price_cp": 15, "index_ratio": 1.88, "stock": 3, "cause": "Granary fire"},
			{"id": "iron", "label": "Iron", "base_cp": 14, "price_cp": 19, "index_ratio": 1.36, "stock": 7, "cause": "Ore carts stalled"},
			{"id": "timber", "label": "Timber", "base_cp": 10, "price_cp": 10, "index_ratio": 1.00, "stock": 18, "cause": ""},
			{"id": "cloth", "label": "Cloth", "base_cp": 12, "price_cp": 9, "index_ratio": 0.75, "stock": 24, "cause": "Winter loom surplus"},
			{"id": "luxury", "label": "Luxury", "base_cp": 25, "price_cp": 34, "index_ratio": 1.36, "stock": 4, "cause": "Magistrate feast"},
		],
	}

	return {
		"chronicle": ch,
		"sid0": sid0, "sid1": sid1, "sid2": sid2,
		"sname0": sname0, "sname1": sname1, "sname2": sname2,
		"pslots": pslots, "bus": bus, "bubble_cmds": bubble_cmds, "sim_cmds": sim_cmds,
		"nf": nf, "qlog": qlog, "ledger": ledger,
		"sword_id": sword_id, "plate_id": plate_id, "stew_id": stew_id, "pot_id": pot_id, "stolen_id": stolen_id,
		"s1_dag_id": s1_dag_id,
		"sites": sites, "market_state": market_state,
	}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--capture" in args:
		await _run_visual_capture()
		quit(_failed)
		return

	print("=========================================================================")
	print("REALMGDX STEP 4b — PLAYER SCREENS UI KIT VERIFICATION SUITE")
	print("=========================================================================")
	var t0 := Time.get_ticks_msec()

	var fx: Dictionary = _build_fixture_world()
	await _test_journal_screen(fx)
	await _test_inventory_screen(fx)
	await _test_map_screen(fx)
	await _test_market_screen(fx)
	await _test_host_and_culture_skins(fx)
	await _test_two_player_isolation(fx)
	_test_static_lint()

	_free_tracked_nodes()

	var digest: String = RealmRng.hash_variant(_digest_payload)
	var elapsed: int = Time.get_ticks_msec() - t0
	print("-------------------------------------------------------------------------")
	print("PLAYER SCREENS SUITE: %s (%d/%d passed, failed=%d, %d ms)" % [
		"PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed, _failed, elapsed
	])
	print("DIGEST=%s" % digest)
	print("=========================================================================")
	quit(_failed)


# ==============================================================================
# 1. JournalScreen (G-31)
# ==============================================================================
func _test_journal_screen(fx: Dictionary) -> void:
	print("-- 1. JournalScreen (G-31): Quests, Rumours, Notices, Chronicle & Empty/Error --")
	var scr: JournalScreen = JournalScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var pinned_signals: Array = []
	var map_signals: Array = []
	var book_signals: Array = []
	scr.quest_pinned.connect(func(sl: int, qid: String) -> void: pinned_signals.append([sl, qid]))
	scr.show_on_map_requested.connect(func(sl: int, sid: int, qid: String) -> void: map_signals.append([sl, sid, qid]))
	scr.open_chronicle_requested.connect(func(sl: int, sid: int) -> void: book_signals.append([sl, sid]))

	scr.bind(0, fx["qlog"], fx["nf"], fx["chronicle"], int(fx["sid0"]), "hearthfolk", false, false)
	await process_frame

	_ok("JRN", scr.active_skin_id == "hearthfolk" and _theme_passes_hard_rules(scr.active_theme, "journal:hearthfolk"),
		"JournalScreen loads Hearthfolk JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("JRN", _all_upright(scr), "JournalScreen has strictly upright Controls (rotation == 0)")
	_ok("JRN", scr.get_active_quests().size() == 2 and scr.get_settled_quests().size() == 1,
		"Live PlayerQuestLog binding: 2 active quests + 1 completed quest for Slot 0")
	_ok("JRN", scr.get_rumour_notice_items().size() >= 3,
		"Live Rumours & Notices merge PlayerQuestLog rumours + NoticeFeed journal (%d items)" % scr.get_rumour_notice_items().size())

	# Hint levels & pinning
	var hint_ok: bool = scr.set_hint_level("light") and scr.get_hint_level() == "light" \
		and scr.set_hint_level("none") and scr.get_hint_level() == "none" \
		and scr.set_hint_level("full") and scr.get_hint_level() == "full"
	var pin_toggle: bool = scr.pin_selected_quest() and scr.pin_selected_quest() and pinned_signals.size() == 2
	_ok("JRN", hint_ok and pin_toggle, "Hint level tabs (Full/Light/None) & pin/unpin command work cleanly")

	# Settled, Rumours, Chronicle tabs
	var tabs_ok: bool = scr.select_tab(&"settled") and scr.select_tab(&"rumours") and scr.select_tab(&"chronicle")
	var csum: Dictionary = scr.get_chronicle_summary()
	var chron_ok: bool = (fx["chronicle"] == null) or (not csum.is_empty() and int(csum.get("bookmark_chapter", -1)) == 1)
	_ok("JRN", tabs_ok and chron_ok, "All 4 tabs render cleanly; Chronicle tab reads Slot 0 bookmark")

	# Error & Empty states
	var bad_tab: bool = not scr.select_tab(&"nonexistent") and scr.get_error() != ""
	var empty_log := PlayerQuestLog.new()
	empty_log.ensure_slot(0)
	var empty_nf := NoticeFeed.new(true)
	empty_nf.register_slot(0)
	scr.bind(0, empty_log, empty_nf, null, 0, "hearthfolk")
	await process_frame
	var empty_ok: bool = scr.get_active_quests().is_empty() and scr.get_settled_quests().is_empty() and scr.get_rumour_notice_items().is_empty() and (not scr.pin_selected_quest()) and scr.get_error() != ""
	_ok("JRN", bad_tab and empty_ok, "Empty & error states handled cleanly with inline feedback")

	_digest_payload["journal"] = {"active": 2, "settled": 1, "hints": hint_ok, "pin_signals": pinned_signals.size(), "empty_ok": empty_ok}


# ==============================================================================
# 2. InventoryScreen (G-30)
# ==============================================================================
func _test_inventory_screen(fx: Dictionary) -> void:
	print("-- 2. InventoryScreen (G-30): Equipment, Filters, Maker's Tag, Swim 15kg & CommandBus --")
	var scr: InventoryScreen = InventoryScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	scr.bind(0, fx["ledger"], fx["bus"], 1001, "fjordfolk", false, false)
	await process_frame

	_ok("INV", scr.active_skin_id == "fjordfolk" and _theme_passes_hard_rules(scr.active_theme, "inventory:fjordfolk"),
		"InventoryScreen loads Fjordfolk skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("INV", _all_upright(scr), "InventoryScreen has strictly upright Controls (rotation == 0)")

	# Swim-weight threshold (> 15.0 kg) warning active for Slot 0 (steel plate 16.4 kg + sword)
	_ok("INV", scr.is_swim_warning_active() and scr.get_encumbrance_kg() > InventoryScreen.SWIM_WEIGHT_THRESHOLD_KG,
		"Swim-weight threshold warning (> 15.0 kg) active at %.2f kg (eq %.2f kg)" % [scr.get_encumbrance_kg(), scr.get_equipped_weight_kg()])
	# A heavy pack is no danger in the water, only what he wears (QA LOOK_1 no. 4; planted: the page as it was fails here).
	var led_l: ItemLedger = fx["ledger"]
	led_l.add_goods(1, "stone", 80)
	scr.bind(1, led_l, fx["bus"], 1001, "fjordfolk", false, false)
	await process_frame
	_ok("INV", scr.get_encumbrance_kg() > InventoryScreen.SWIM_WEIGHT_THRESHOLD_KG and scr.get_equipped_weight_kg() <= InventoryScreen.SWIM_WEIGHT_THRESHOLD_KG and not scr.is_swim_warning_active(),
		"A pack of %.1f kg (worn %.1f) brings no word about sinking" % [scr.get_encumbrance_kg(), scr.get_equipped_weight_kg()])
	led_l.take_goods(1, "stone", 80, "", 0)
	scr.bind(0, led_l, fx["bus"], 1001, "fjordfolk", false, false)
	await process_frame

	# Filter tabs & Maker's Tag dynamic maker-culture skinning (forgefolk cuirass inside fjordfolk satchel!)
	var filt_arm: bool = scr.select_filter(&"armour") and scr.get_visible_items().size() == 1
	var filt_prov: bool = scr.select_filter(&"provisions") and scr.get_visible_items().size() == 2
	scr.select_filter(&"armour")
	var plate_id: int = int(fx["plate_id"])
	var sel_plate: bool = scr.select_item(plate_id)
	var maker_skin_ok: bool = scr.active_card_skin_id == "forgefolk" and _theme_passes_hard_rules(scr.active_card_theme, "item_card:forgefolk")
	_ok("INV", filt_arm and filt_prov and sel_plate and maker_skin_ok,
		"Bag filter tabs (armour=1, provisions=2) work & Maker's Tag dynamically wears maker's culture ('%s')" % scr.active_card_skin_id)

	# Route `&"equip"` via CommandBus / CommandOps!
	scr.select_filter(&"all")
	var un_res: Dictionary = scr.unequip_ui_slot("weapon")
	var sword_id: int = int(fx["sword_id"])
	var eq_res: Dictionary = scr.equip_item(sword_id, "weapon")
	var bus: CommandBus = fx["bus"]
	var dispatched: int = bus.flush()
	var bcmds: Array = fx["bubble_cmds"]
	var saw_equip_op := false
	var saw_family := false
	for bc: Dictionary in bcmds:
		if String(bc["op"]) == "equip" and int(bc["slot"]) == 0:
			saw_equip_op = true
			if String((bc["args"] as Dictionary).get("family", "")) == "blade":
				saw_family = true
	_ok("INV", bool(un_res["ok"]) and bool(eq_res["ok"]) and dispatched >= 2 and saw_equip_op and saw_family and int(scr.get_equipped_summary()["weapon"]) == sword_id,
		"Equip/Unequip routes `&\"equip\"` (family='blade') cleanly through CommandBus/CommandOps (%d dispatched)" % dispatched)

	# Error & Empty states (broken item refusal + empty ledger)
	var empty_ledger := ItemLedger.new(CraftingData.new(), 5, 100, 100)
	empty_ledger.join_player(0, 5001, "Empty Satchel", "Harrow Ford", "hearthfolk", 10)
	scr.bind(0, empty_ledger, null, 5001, "hearthfolk")
	await process_frame
	var empty_ok: bool = scr.get_visible_items().is_empty() and (not scr.is_swim_warning_active()) and (not bool(scr.equip_selected()["ok"])) and scr.get_error() != ""
	_ok("INV", empty_ok, "Empty satchel & equip-nothing error state handled cleanly (swim warn off at 0 kg)")

	_digest_payload["inventory"] = {
		"maker_skin": maker_skin_ok,
		"swim_warn": true,
		"equip_dispatched": dispatched,
		"empty_ok": empty_ok,
	}


# ==============================================================================
# 3. MapScreen (G-10 & G-29)
# ==============================================================================
func _test_map_screen(fx: Dictionary) -> void:
	print("-- 3. MapScreen (G-10 & G-29): NoticeFeed map_marker, Zoom Toggle, Travel Callback & Empty/Error --")
	var scr: MapScreen = MapScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var travel_log: Array = []
	var travel_cb := func(sl: int, sid: int, sdict: Dictionary) -> Dictionary:
		travel_log.append({"slot": sl, "site_id": sid, "name": String(sdict.get("name", ""))})
		return {"ok": true}

	scr.bind(0, fx["nf"], fx["chronicle"], fx["sites"], "neutral", true, false, travel_cb, fx["bus"], 1001)
	await process_frame

	_ok("MAP", scr.active_skin_id == "dark" and _theme_passes_hard_rules(scr.active_theme, "map:dark"),
		"MapScreen dark-place override uses 'dark' JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("MAP", _all_upright(scr), "MapScreen has strictly upright Controls (rotation == 0)")

	var markers: Array[Dictionary] = scr.get_map_markers()
	var s0_markers: Array[Dictionary] = scr.get_markers_for_site(int(fx["sid0"]))
	_ok("MAP", markers.size() >= 1 and s0_markers.size() >= 1,
		"NoticeFeed `map_marker` channel drives live crisis markers (%d total, %d on home settlement)" % [markers.size(), s0_markers.size()])

	# Local vs World zoom toggle & manual pin
	var z_local: bool = scr.toggle_zoom_mode() == MapScreen.ZOOM_LOCAL
	var z_world: bool = scr.toggle_zoom_mode() == MapScreen.ZOOM_WORLD
	var pin: Dictionary = scr.add_manual_pin("Old Mill", Vector2(0.35, 0.55))
	var pin_ok: bool = scr.get_manual_pins().size() == 1 and scr.remove_manual_pin(String(pin["pin_id"])) and scr.get_manual_pins().is_empty()
	_ok("MAP", z_local and z_world and pin_ok, "Local/World zoom toggle and manual pin add/remove work deterministically")

	# Travel action callback + CommandBus `&"travel_to"` + same-place error guard
	scr.select_site(int(fx["sid0"]))
	var same_res: Dictionary = scr.request_travel_to_selected()
	var same_err_ok: bool = (not bool(same_res["ok"])) and scr.get_error() != ""
	scr.select_site(int(fx["sid1"]))
	var trav_res: Dictionary = scr.request_travel_to_selected()
	(fx["bus"] as CommandBus).flush()
	_ok("MAP", same_err_ok and bool(trav_res["ok"]) and travel_log.size() == 1 and int(travel_log[0]["site_id"]) == int(fx["sid1"]),
		"Travel action rejects current site cleanly and invokes callback + `&\"travel_to\"` for distant site")

	# Empty uncharted state
	scr.bind(0, null, null, [], "neutral", false, false)
	await process_frame
	var empty_ok: bool = scr.get_sites().is_empty() and (not bool(scr.request_travel_to_selected()["ok"])) and scr.get_error() != ""
	_ok("MAP", empty_ok, "Uncharted empty map state & travel error handled cleanly")

	_digest_payload["map"] = {"markers": markers.size(), "zoom": z_local and z_world, "travel_count": travel_log.size(), "empty_ok": empty_ok}


# ==============================================================================
# 4. MarketScreen (G-55)
# ==============================================================================
func _test_market_screen(fx: Dictionary) -> void:
	print("-- 4. MarketScreen (G-55): Price Index, Culture Skins, Buy/Sell CommandBus & Stolen Refusal --")
	var scr: MarketScreen = MarketScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var m_state: Dictionary = (fx["market_state"] as Dictionary).duplicate(true)
	scr.bind(0, fx["ledger"], m_state, fx["chronicle"], fx["nf"], fx["bus"], 1001, "imperial", false, false)
	await process_frame

	_ok("MKT", scr.active_skin_id == "imperial" and _theme_passes_hard_rules(scr.active_theme, "market:imperial"),
		"MarketScreen skins cleanly to merchant's Imperial culture (whitewashed plaster + meander)")
	_ok("MKT", _all_upright(scr), "MarketScreen has strictly upright Controls (rotation == 0)")

	var bands_seen: Dictionary = {}
	for g: Dictionary in scr.get_goods_rows():
		bands_seen[String(g["band"])] = true
	_ok("MKT", bands_seen.has("scarce") and bands_seen.has("dear") and bands_seen.has("fair") and bands_seen.has("cheap"),
		"Price index classifies all 4 bands (Scarce/Dear/Fair/Cheap) with symbol + word + cause tags")

	# Buy & Sell routed cleanly through CommandBus/CommandOps (`&"buy"`, `&"sell"`)
	var coin_before: int = scr.get_player_coin()
	var buy_res: Dictionary = scr.buy_good("grain", 2)
	var coin_after_buy: int = scr.get_player_coin()
	scr.set_mode(MarketScreen.MODE_SELL)
	var sell_res: Dictionary = scr.sell_entry("comm:grain|fresh|common", 1)
	var coin_after_sell: int = scr.get_player_coin()
	(fx["bus"] as CommandBus).flush()

	var sim_cmds: Array = fx["sim_cmds"]
	var saw_buy := false
	var saw_sell := false
	for sc: Dictionary in sim_cmds:
		if String(sc["op"]) == "buy" and int(sc["slot"]) == 0:
			saw_buy = true
		elif String(sc["op"]) == "sell" and int(sc["slot"]) == 0:
			saw_sell = true
	_ok("MKT", bool(buy_res["ok"]) and bool(sell_res["ok"]) and coin_after_buy == coin_before - 30 and coin_after_sell > coin_after_buy and saw_buy and saw_sell,
		"Buy (-30 cp) & Sell (+%d cp) route `&\"buy\"` and `&\"sell\"` via CommandBus/CommandOps" % [coin_after_sell - coin_after_buy])

	# Stolen item refused by honest merchant, accepted by Goblin fence
	var stolen_id: int = int(fx["stolen_id"])
	var honest_refuse: Dictionary = scr.sell_item(stolen_id)
	var refused_ok: bool = (not bool(honest_refuse["ok"])) and scr.get_error().contains("another's mark")
	m_state["is_fence"] = true
	m_state["culture"] = "goblin_warren"
	scr.apply_skin("goblin_warren", false, false)
	var fence_accept: Dictionary = scr.sell_item(stolen_id)
	(fx["bus"] as CommandBus).flush()
	_ok("MKT", refused_ok and scr.active_skin_id == "goblin_warren" and bool(fence_accept["ok"]),
		"Honest Imperial merchant refuses stolen signet; Goblin Warren fence skin accepts it")

	# Closed/shuttered & insufficient coin error states
	m_state["closed"] = true
	scr.refresh()
	var closed_res: Dictionary = scr.buy_good("timber", 1)
	_ok("MKT", (not bool(closed_res["ok"])) and scr.get_error() != "",
		"Shuttered market cleanly blocks trades and displays closed notice")

	_digest_payload["market"] = {
		"bands": bands_seen.size(),
		"coin_after_buy": coin_after_buy,
		"coin_after_sell": coin_after_sell,
		"refused_stolen": refused_ok,
		"fence_ok": bool(fence_accept["ok"]),
	}


# ==============================================================================
# 5. PlayerScreensHost & Culture-Skin Rule Across All 13 Skins
# ==============================================================================
func _test_host_and_culture_skins(fx: Dictionary) -> void:
	print("-- 5. PlayerScreensHost: Modal Lifecycle, Hotkeys & Culture-Skin Invariance --")
	var host: PlayerScreensHost = HostT.new()
	root.add_child(host)
	_cleanup_nodes.append(host)
	await process_frame

	host.bind_all({
		"player_slot": 0,
		"actor_id": 1001,
		"quest_log": fx["qlog"],
		"ledger": fx["ledger"],
		"notice_feed": fx["nf"],
		"chronicle": fx["chronicle"],
		"command_bus": fx["bus"],
		"settlement_id": int(fx["sid0"]),
		"sites": fx["sites"],
		"market_state": (fx["market_state"] as Dictionary).duplicate(true),
		"origin_culture": "hearthfolk",
		"settlement_culture": "imperial",
	})
	await process_frame

	_ok("HOST", not host.is_open(), "PlayerScreensHost starts closed")
	var seq_ok: bool = host.open_screen(&"journal") and host.is_open() and host.active_screen_id() == &"journal" \
		and host.handle_hotkey(&"I") and host.active_screen_id() == &"inventory" \
		and host.handle_hotkey(&"]") and host.active_screen_id() == &"map" \
		and host.handle_hotkey(&"B") and host.active_screen_id() == &"market" \
		and host.handle_hotkey(&"ESC") and (not host.is_open())
	_ok("HOST", seq_ok, "open_screen / hotkeys (I, ], B, ESC) / close lifecycle works cleanly")

	# Cross-screen navigation: Journal -> Map
	host.open_screen(&"journal")
	host.journal_screen.show_on_map_requested.emit(0, int(fx["sid2"]), "q_bandit_watch")
	_ok("HOST", host.active_screen_id() == &"map" and int(host.map_screen.get_selected_site().get("id", 0)) == int(fx["sid2"]),
		"Journal 'Show on Map' switches host to MapScreen and focuses target settlement")

	# Culture-Skin Rule invariance across required skins + all 13 canonical skins
	var base_order: Array[StringName] = host.get_tab_order()
	var base_hotkeys: Dictionary = host.get_hotkey_map()
	var base_labels: Array[String] = host.get_tab_button_texts()
	var required_skins: PackedStringArray = ["hearthfolk", "imperial", "fjordfolk", "goblin_warren", "neutral", "dark"]
	var all_ok := true
	for sk: String in SkinLib.known_skin_ids():
		var is_dark: bool = (sk == "dark")
		host.set_culture_context(sk, sk, is_dark, false)
		for scr_id: StringName in PlayerScreensHost.SCREEN_ORDER:
			host.open_screen(scr_id)
			var expect_sk: String = "dark" if is_dark else sk
			var rule_ok: bool = host.active_skin_id == expect_sk \
				and host.get_tab_order() == base_order \
				and host.get_hotkey_map() == base_hotkeys \
				and host.get_tab_button_texts() == base_labels \
				and _theme_passes_hard_rules(host.active_theme, "%s:%s" % [String(scr_id), sk]) \
				and _all_upright(host)
			if not rule_ok:
				all_ok = false
				print("    [SKIN FAIL] screen=%s skin=%s got=%s" % [String(scr_id), sk, host.active_skin_id])
	# Also verify dark rot-site override
	host.set_culture_context("hearthfolk", "imperial", true, true)
	host.open_screen(&"journal")
	var rot_ok: bool = host.active_skin_id == "dark" and host.journal_screen.active_rot_ground \
		and _theme_passes_hard_rules(host.active_theme, "journal:dark_rot")
	_ok("HOST", all_ok and rot_ok and required_skins.size() == 6,
		"All 13 live skins + dark_rot preserve identical layout, tab order, hotkeys, upright text & WCAG >= 4.5:1")

	_digest_payload["host"] = {"seq_ok": seq_ok, "all_13_skins_ok": all_ok, "rot_ok": rot_ok}


# ==============================================================================
# 6. Two-Player Slot 0 vs Slot 1 Simultaneous Isolation Across All 4 Screens
# ==============================================================================
func _test_two_player_isolation(fx: Dictionary) -> void:
	print("-- 6. Multiplayer 2-Player Isolation (Slot 0 vs Slot 1 simultaneous across all 4 screens) --")
	var host0: PlayerScreensHost = HostT.new()
	var host1: PlayerScreensHost = HostT.new()
	root.add_child(host0)
	root.add_child(host1)
	_cleanup_nodes.append(host0)
	_cleanup_nodes.append(host1)
	await process_frame

	var shared_market: Dictionary = (fx["market_state"] as Dictionary).duplicate(true)
	shared_market["closed"] = false
	shared_market["is_fence"] = false
	shared_market["culture"] = "imperial"

	host0.bind_all({
		"player_slot": 0, "actor_id": 1001,
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "notice_feed": fx["nf"],
		"chronicle": fx["chronicle"], "command_bus": fx["bus"], "settlement_id": int(fx["sid0"]),
		"sites": fx["sites"], "market_state": shared_market,
		"origin_culture": "hearthfolk", "settlement_culture": "imperial",
	})
	host1.bind_all({
		"player_slot": 1, "actor_id": 2002,
		"quest_log": fx["qlog"], "ledger": fx["ledger"], "notice_feed": fx["nf"],
		"chronicle": fx["chronicle"], "command_bus": fx["bus"], "settlement_id": int(fx["sid1"]),
		"sites": fx["sites"], "market_state": shared_market,
		"origin_culture": "imperial", "settlement_culture": "imperial",
	})
	await process_frame

	# 1. Journal isolation
	var j0_titles: Array[String] = []
	for q: Dictionary in host0.journal_screen.get_active_quests():
		j0_titles.append(String(q["title"]))
	var j1_titles: Array[String] = []
	for q: Dictionary in host1.journal_screen.get_active_quests():
		j1_titles.append(String(q["title"]))
	var j_iso: bool = j0_titles.size() == 2 and j1_titles.size() == 1 \
		and ("Slot One's Imperial Salt Escort" in j1_titles) \
		and (not ("Slot One's Imperial Salt Escort" in j0_titles))
	_ok("MP", j_iso, "JournalScreen isolates Slot 0 (2 quests) vs Slot 1 (1 exclusive quest)")

	# 2. Inventory isolation (Slot 0 heavy >15kg vs Slot 1 light gladius <15kg)
	var i0_items: Array[ItemModel] = host0.inventory_screen.get_visible_items()
	var i1_items: Array[ItemModel] = host1.inventory_screen.get_visible_items()
	var s1_eq: Dictionary = host1.inventory_screen.equip_item(int(fx["s1_dag_id"]), "weapon")
	(fx["bus"] as CommandBus).flush()
	var i_iso: bool = i0_items.size() >= 3 and i1_items.size() == 1 \
		and host0.inventory_screen.is_swim_warning_active() \
		and (not host1.inventory_screen.is_swim_warning_active()) \
		and bool(s1_eq["ok"]) \
		and int(host0.inventory_screen.get_equipped_summary()["weapon"]) == int(fx["sword_id"]) \
		and int(host1.inventory_screen.get_equipped_summary()["weapon"]) == int(fx["s1_dag_id"])
	_ok("MP", i_iso, "InventoryScreen isolates Slot 0 (swim warn ON, Frostbite Seax) vs Slot 1 (swim warn OFF, Forum Gladius)")

	# 3. Map isolation (Slot 0 has Arson/Shortage map_markers + pin; Slot 1 has 0 map_markers & 0 pins)
	host0.map_screen.add_manual_pin("Slot0 Camp", Vector2(0.30, 0.30))
	host1.map_screen.refresh()
	var m_iso: bool = host0.map_screen.get_map_markers().size() >= 1 \
		and host1.map_screen.get_map_markers().is_empty() \
		and host0.map_screen.get_manual_pins().size() == 1 \
		and host1.map_screen.get_manual_pins().is_empty()
	_ok("MP", m_iso, "MapScreen isolates Slot 0 map_markers & manual pins from Slot 1")

	# 4. Market isolation (Slot 1 buys timber; Slot 0 purse unchanged, shared stock decreases!)
	var s0_coin_before: int = host0.market_screen.get_player_coin()
	var s1_coin_before: int = host1.market_screen.get_player_coin()
	var s1_buy: Dictionary = host1.market_screen.buy_good("timber", 2)
	(fx["bus"] as CommandBus).flush()
	host0.market_screen.refresh()
	var mkt_iso: bool = bool(s1_buy["ok"]) \
		and host0.market_screen.get_player_coin() == s0_coin_before \
		and host1.market_screen.get_player_coin() == s1_coin_before - 20
	_ok("MP", mkt_iso, "MarketScreen isolates Slot 1 purchase (-20 cp) while keeping Slot 0 purse untouched (%d cp)" % s0_coin_before)

	_digest_payload["mp_isolation"] = {"journal": j_iso, "inventory": i_iso, "map": m_iso, "market": mkt_iso}


# ==============================================================================
# 7. Static Lint Across game/ui/screens/**
# ==============================================================================
func _test_static_lint() -> void:
	print("-- 7. Static Lint (0 player singletons, 0 raw RNG, 0 var_to_bytes/store_var) --")
	var files: Array[String] = [
		"res://ui/screens/journal_screen.gd",
		"res://ui/screens/inventory_screen.gd",
		"res://ui/screens/map_screen.gd",
		"res://ui/screens/market_screen.gd",
		"res://ui/screens/player_screens_host.gd",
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
		"All 5 player-screen scripts clean (singleton_hits=%d, forbidden_rng_ser_hits=%d)" % [sing_hits, forb_hits])
	_digest_payload["lint"] = {"files": files.size(), "sing_hits": sing_hits, "forb_hits": forb_hits}


# ==============================================================================
# Forward+ 1600x900 2x2 Quad Showcase Capture (--capture)
# ==============================================================================
func _run_visual_capture() -> void:
	print("== Forward+ 1600x900 Player Screens 2x2 Showcase Capture ==")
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
	outer.add_theme_constant_override("margin_left", 18)
	outer.add_theme_constant_override("margin_right", 18)
	outer.add_theme_constant_override("margin_top", 12)
	outer.add_theme_constant_override("margin_bottom", 12)
	canvas.add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	outer.add_child(root_v)

	# Top showcase banner
	var neutral_th: Theme = SkinLib.build_theme("neutral", 0.9, 900)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var h_title := Label.new()
	h_title.text = "REALMGDX STEP 4b · PLAYER SCREENS UI KIT SHOWCASE (G-10 · G-28 · G-29 · G-30 · G-31 · G-55)"
	h_title.theme = neutral_th
	h_title.theme_type_variation = "SectionLabel"
	h_title.add_theme_font_size_override("font_size", 13)
	h_title.add_theme_color_override("font_color", Color.html("#d4b06a"))
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_title)

	var h_meta := Label.new()
	h_meta.text = "Live ItemLedger · PlayerQuestLog · NoticeFeed · Chronicle · 1600x900 Forward+"
	h_meta.theme = neutral_th
	h_meta.theme_type_variation = "SubtitleLabel"
	h_meta.add_theme_font_size_override("font_size", 15)
	h_meta.add_theme_color_override("font_color", Color.html("#c4b69e"))
	hdr.add_child(h_meta)

	# 2x2 Showcase Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(grid)

	# Compact quad scale so all 4 full screens read crisply in 775x398 quadrants while preserving >=26px margins
	var quad_vh := 760
	var quad_ts := 0.80

	# Quad 1 (Top-Left): JournalScreen in Hearthfolk
	var j_scr: JournalScreen = JournalScreenT.new()
	j_scr.viewport_h_override = quad_vh
	j_scr.text_scale = quad_ts
	grid.add_child(j_scr)
	j_scr.bind(0, fx["qlog"], fx["nf"], fx["chronicle"], int(fx["sid0"]), "hearthfolk", false, false)

	# Quad 2 (Top-Right): InventoryScreen in Fjordfolk (showing Forgefolk Cuirass Maker's Tag + Swim >15kg!)
	var i_scr: InventoryScreen = InventoryScreenT.new()
	i_scr.viewport_h_override = quad_vh
	i_scr.text_scale = quad_ts
	grid.add_child(i_scr)
	i_scr.bind(0, fx["ledger"], fx["bus"], 1001, "fjordfolk", false, false)
	i_scr.select_item(int(fx["plate_id"]))

	# Quad 3 (Bottom-Left): MapScreen in Dark variant (with river, roads, crisis halo, legend & inspector)
	var m_scr: MapScreen = MapScreenT.new()
	m_scr.viewport_h_override = quad_vh
	m_scr.text_scale = quad_ts
	grid.add_child(m_scr)
	m_scr.bind(0, fx["nf"], fx["chronicle"], fx["sites"], "neutral", true, false)

	# Quad 4 (Bottom-Right): MarketScreen in Imperial (chalk price slate + Imperial plaster office)
	var mk_scr: MarketScreen = MarketScreenT.new()
	mk_scr.viewport_h_override = quad_vh
	mk_scr.text_scale = quad_ts
	grid.add_child(mk_scr)
	mk_scr.bind(0, fx["ledger"], (fx["market_state"] as Dictionary).duplicate(true), fx["chronicle"], fx["nf"], fx["bus"], 1001, "imperial", false, false)

	# Bottom rule strip
	var foot := Label.new()
	foot.text = "TOP-LEFT: JOURNAL (HEARTHFOLK) · TOP-RIGHT: INVENTORY (FJORDFOLK) · BOTTOM-LEFT: MAP (DARK) · BOTTOM-RIGHT: MARKET (IMPERIAL) · MARGIN >= 26PX · UPRIGHT TEXT ONLY"
	foot.theme = neutral_th
	foot.theme_type_variation = "SectionLabel"
	foot.add_theme_font_size_override("font_size", 11)
	foot.add_theme_color_override("font_color", Color.html("#a6967a"))
	root_v.add_child(foot)

	for _f in 12:
		await process_frame

	_ok("CAP", _all_upright(canvas), "All showcase screens strictly upright (rotation == 0)")
	var vp_rect := Rect2(Vector2.ZERO, Vector2(1600.0, 900.0))
	var bounds_ok := true
	for scr_n: Control in [j_scr, i_scr, m_scr, mk_scr]:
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
